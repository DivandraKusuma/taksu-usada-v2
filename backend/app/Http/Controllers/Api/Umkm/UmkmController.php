<?php

namespace App\Http\Controllers\Api\Umkm;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Product;
use App\Models\UmkmProfile;
use App\Services\VerificationService;
use App\Support\Composition;
use App\Support\Media;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Panel UMKM: profil usaha, produk, pra-pemeriksaan label (Cek Dulu), pengajuan, dan pesanan.
 * Setiap pengajuan otomatis diperiksa Cek Dulu sebelum masuk antrean admin.
 */
class UmkmController extends Controller
{
    public function __construct(private VerificationService $verifier) {}

    private function profile(Request $request): UmkmProfile
    {
        $profile = $request->user()->umkmProfile;
        abort_if(! $profile, 404, 'Profil UMKM tidak ditemukan.');

        return $profile;
    }

    public function showProfile(Request $request)
    {
        return $this->ok($this->profile($request)->toApiArray());
    }

    public function updateProfile(Request $request)
    {
        $profile = $this->profile($request);
        $data = $request->validate([
            'business_name' => ['sometimes', 'required', 'string', 'max:255'],
            'owner_name' => ['nullable', 'string', 'max:255'],
            'phone' => ['nullable', 'string', 'max:30'],
            'address' => ['nullable', 'string', 'max:255'],
            'city' => ['nullable', 'string', 'max:100'],
            'description' => ['nullable', 'string', 'max:2000'],
            'logo' => ['nullable', 'image', 'max:4096'],
        ]);

        if ($request->hasFile('logo')) {
            Media::delete($profile->logo);
            $data['logo'] = Media::store($request->file('logo'), 'umkm');
        } else {
            unset($data['logo']);
        }

        // Perubahan nama usaha pada UMKM yang ditolak membuka kembali peninjauan.
        if ($profile->status === 'rejected') {
            $data['status'] = 'pending';
        }

        $profile->update($data);

        return $this->ok($profile->fresh()->toApiArray(), 'Profil usaha diperbarui.');
    }

    public function dashboard(Request $request)
    {
        $profile = $this->profile($request);
        $products = $profile->products();

        $byStatus = (clone $products)->select('status', DB::raw('count(*) as total'))->groupBy('status')->pluck('total', 'status');
        $orders = $profile->orders();

        return $this->ok([
            'profile' => $profile->toApiArray(),
            'products' => [
                'total' => (clone $products)->count(),
                'by_status' => $byStatus,
                'average_trust_score' => round((float) (clone $products)->whereNotNull('trust_score')->avg('trust_score'), 3),
            ],
            'orders' => [
                'need_action' => (clone $orders)->whereIn('status', ['paid', 'processing'])->count(),
                'completed' => (clone $orders)->where('status', 'completed')->count(),
                'revenue' => (int) (clone $orders)->whereIn('status', ['paid', 'processing', 'shipped', 'completed'])->sum('subtotal'),
                'commission' => (int) (clone $orders)->whereIn('status', ['paid', 'processing', 'shipped', 'completed'])->sum('commission'),
            ],
        ]);
    }

    // ===== Produk =====

    public function products(Request $request)
    {
        $query = $this->profile($request)->products()->with(['category', 'umkm'])->latest();
        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        return $this->paginated($query->paginate($this->perPage($request)), fn (Product $p) => $p->toCardArray());
    }

    public function product(Request $request, int $id)
    {
        $product = $this->profile($request)->products()->with(['category', 'umkm', 'herbs', 'latestVerification'])->findOrFail($id);

        return $this->ok($product->toDetailArray() + [
            'verification' => $product->latestVerification?->toApiArray(),
        ]);
    }

    public function storeProduct(Request $request)
    {
        $profile = $this->profile($request);
        $data = $this->validated($request, true);

        $data['images'] = $this->storeImages($request, []);
        $data['umkm_profile_id'] = $profile->id;
        $data['status'] = 'draft';

        $product = Product::create($data);

        return $this->ok($product->load(['category', 'umkm'])->toDetailArray(), 'Produk disimpan sebagai draf.', 201);
    }

    /** POST (multipart) agar unggah foto dapat dipakai. */
    public function updateProduct(Request $request, int $id)
    {
        $product = $this->profile($request)->products()->findOrFail($id);
        $data = $this->validated($request, false);

        // keep_images boleh berisi URL (dari respons API) atau path penyimpanan.
        $keep = $request->has('keep_images')
            ? array_map(fn ($v) => Media::pathFromUrl($v), $this->stringList($request->input('keep_images')))
            : ($product->images ?? []);
        $keep = array_values(array_intersect($product->images ?? [], $keep));
        foreach (array_diff($product->images ?? [], $keep) as $removed) {
            Media::delete($removed);
        }
        $data['images'] = $this->storeImages($request, $keep);

        $labelChanged = collect(Product::LABEL_FIELDS)->contains(
            fn ($f) => array_key_exists($f, $data) && $data[$f] != $product->{$f}
        );

        $product->update($data);

        // Perubahan data label pada produk tayang wajib diperiksa ulang oleh Cek Dulu dan admin.
        $message = 'Produk diperbarui.';
        if ($labelChanged && in_array($product->status, ['published', 'pending_review', 'rejected'], true)) {
            $product->update(['status' => 'pending_review', 'admin_note' => null]);
            $this->verifier->verifyProduct($product->fresh(), 'submission', $request->user());
            $message = 'Data label berubah: produk diperiksa ulang oleh Cek Dulu dan menunggu kurasi admin.';
        }

        return $this->ok($product->fresh(['category', 'umkm', 'herbs', 'latestVerification'])->toDetailArray(), $message);
    }

    public function destroyProduct(Request $request, int $id)
    {
        $product = $this->profile($request)->products()->findOrFail($id);
        if ($product->status === 'published') {
            // Produk yang sudah tayang tidak dihapus agar riwayat pesanan tetap utuh.
            $product->update(['status' => 'draft']);

            return $this->ok(null, 'Produk ditarik dari marketplace.');
        }

        foreach ($product->images ?? [] as $path) {
            Media::delete($path);
        }
        $product->delete();

        return $this->ok(null, 'Produk dihapus.');
    }

    /** Ajukan produk: Cek Dulu otomatis → antrean kurasi admin. */
    public function submit(Request $request, int $id)
    {
        $product = $this->profile($request)->products()->findOrFail($id);
        if (! in_array($product->status, ['draft', 'rejected'], true)) {
            return $this->fail('Produk ini sudah diajukan atau sudah tayang.');
        }
        if (empty($product->images)) {
            return $this->fail('Tambahkan minimal satu foto produk sebelum mengajukan.');
        }

        $product->update(['status' => 'pending_review', 'admin_note' => null]);
        $verification = $this->verifier->verifyProduct($product->fresh(), 'submission', $request->user());

        return $this->ok([
            'product' => $product->fresh(['category', 'umkm', 'herbs'])->toDetailArray(),
            'verification' => $verification->toApiArray(),
        ], 'Produk diajukan dan telah diperiksa Cek Dulu. Menunggu kurasi admin.');
    }

    /** Pra-pemeriksaan label & klaim tanpa menyimpan (Paket UMKM). */
    public function precheck(Request $request)
    {
        $profile = $this->profile($request);
        // Harga & stok tidak dinilai pada pra-pemeriksaan.
        $request->mergeIfMissing(['price' => 1000, 'stock' => 0]);
        $data = $this->validated($request, true, false);
        $data['composition'] = $data['composition'] ?? [];
        $data['manufacturer'] = $profile->business_name;

        return $this->ok($this->verifier->evaluate($data, []), 'Pra-pemeriksaan selesai.');
    }

    // ===== Pesanan =====

    public function orders(Request $request)
    {
        $query = $this->profile($request)->orders()->with(['items.product', 'umkm', 'user'])->latest();
        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        return $this->paginated($query->paginate($this->perPage($request)), fn (Order $o) => $o->toApiArray());
    }

    public function updateOrder(Request $request, int $id)
    {
        $order = $this->profile($request)->orders()->findOrFail($id);
        $data = $request->validate([
            'status' => ['required', Rule::in(['processing', 'shipped'])],
            'tracking_number' => ['nullable', 'string', 'max:50'],
        ]);

        $allowed = ['paid' => 'processing', 'processing' => 'shipped'];
        if (($allowed[$order->status] ?? null) !== $data['status']) {
            return $this->fail('Perubahan status tidak valid untuk pesanan ini.');
        }

        $updates = ['status' => $data['status']];
        if ($data['status'] === 'shipped') {
            $updates['shipped_at'] = now();
            $updates['tracking_number'] = $data['tracking_number'] ?? null;
        }
        $order->update($updates);

        return $this->ok($order->fresh(['items.product', 'umkm', 'user'])->toApiArray(), 'Status pesanan diperbarui.');
    }

    // ===== Helper =====

    private function validated(Request $request, bool $creating, bool $withImages = true): array
    {
        $req = $creating ? 'required' : 'sometimes';
        $rules = [
            'name' => [$req, 'string', 'max:255'],
            'category_id' => ['nullable', 'integer', 'exists:categories,id'],
            'description' => ['nullable', 'string', 'max:5000'],
            'price' => [$req, 'integer', 'min:1000', 'max:100000000'],
            'stock' => [$req, 'integer', 'min:0', 'max:1000000'],
            'nie' => ['nullable', 'string', 'max:40'],
            'product_type' => ['nullable', Rule::in(Product::TYPES)],
            'composition' => ['nullable'],
            'claims' => ['nullable', 'string', 'max:3000'],
            'usage_instructions' => ['nullable', 'string', 'max:2000'],
            'warnings' => ['nullable', 'string', 'max:2000'],
            'netto' => ['nullable', 'string', 'max:50'],
            'manufacturer_address' => ['nullable', 'string', 'max:255'],
            'expiry' => ['nullable', 'string', 'max:50'],
            'batch' => ['nullable', 'string', 'max:50'],
            'route' => ['nullable', Rule::in(['oral', 'topikal'])],
            'evidence_level' => ['nullable', Rule::in(['empiris', 'praklinik', 'klinik'])],
            'local_ingredient_pct' => ['nullable', 'integer', 'min:0', 'max:100'],
            'local_impact_note' => ['nullable', 'string', 'max:255'],
        ];
        if ($withImages) {
            $rules['images'] = ['nullable', 'array', 'max:5'];
            $rules['images.*'] = ['image', 'mimes:jpg,jpeg,png,webp', 'max:4096'];
        }

        $data = $request->validate($rules, [
            'price.min' => 'Harga minimal Rp1.000.',
            'images.max' => 'Maksimal 5 foto produk.',
            'images.*.max' => 'Ukuran tiap foto maksimal 4 MB.',
        ]);
        unset($data['images']);

        if (array_key_exists('composition', $data) || $creating) {
            $data['composition'] = Composition::normalize($data['composition'] ?? null);
        }
        if (array_key_exists('route', $data) && $data['route'] === null) {
            $data['route'] = 'oral';
        }

        return $data;
    }

    private function storeImages(Request $request, array $existing): array
    {
        $images = $existing;
        foreach ((array) $request->file('images', []) as $file) {
            if (count($images) >= 5) {
                break;
            }
            $images[] = Media::store($file, 'products');
        }

        return array_values($images);
    }

    private function stringList(mixed $value): array
    {
        if (is_string($value)) {
            $decoded = json_decode($value, true);
            $value = is_array($decoded) ? $decoded : ($value === '' ? [] : [$value]);
        }

        return array_values(array_filter((array) $value, 'is_string'));
    }
}
