<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\Product;
use App\Models\RegistryEntry;
use App\Services\VerificationService;
use App\Verification\NieParser;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Antrean kurasi produk. Produk hanya tayang setelah lolos Cek Dulu dan diverifikasi
 * admin (izin edar, komposisi, klaim). Admin dapat mencatat NIE yang telah dicek
 * di laman resmi Cek BPOM langsung dari layar keputusan.
 */
class AdminProductController extends Controller
{
    public function __construct(private VerificationService $verifier) {}

    public function index(Request $request)
    {
        $query = Product::with(['umkm', 'category'])->latest('updated_at');
        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }
        if ($q = trim((string) $request->query('q', ''))) {
            $query->where('name', 'like', "%{$q}%");
        }

        return $this->paginated($query->paginate($this->perPage($request)), fn (Product $p) => $p->toCardArray());
    }

    public function show(int $id)
    {
        $product = Product::with(['umkm', 'category', 'herbs', 'latestVerification'])->findOrFail($id);
        $nie = NieParser::parse($product->nie)['normalized'];

        return $this->ok($product->toDetailArray() + [
            'umkm_status' => $product->umkm?->status,
            'verification' => $product->latestVerification?->toApiArray(),
            'registry_entry' => $nie ? RegistryEntry::where('nie', $nie)->first()?->toApiArray() : null,
            'cek_bpom_url' => config('taksu.cek_bpom_url'),
        ]);
    }

    public function reverify(Request $request, int $id)
    {
        $product = Product::findOrFail($id);
        $v = $this->verifier->verifyProduct($product, 'recheck', $request->user());

        return $this->ok($v->toApiArray(), 'Produk diperiksa ulang.');
    }

    public function decide(Request $request, int $id)
    {
        $product = Product::with('umkm')->findOrFail($id);
        $data = $request->validate([
            'action' => ['required', Rule::in(['approve', 'reject', 'suspend'])],
            'note' => ['required_if:action,reject', 'required_if:action,suspend', 'nullable', 'string', 'max:2000'],
            'override_review' => ['nullable', 'boolean'],
            // Catat NIE ke registri setelah dicek manual di Cek BPOM
            'register' => ['nullable', 'array'],
            'register.product_name' => ['required_with:register', 'string', 'max:255'],
            'register.manufacturer' => ['nullable', 'string', 'max:255'],
            'register.product_type' => ['nullable', Rule::in(Product::TYPES)],
            'register.valid_until' => ['nullable', 'date'],
            'register.source_url' => ['nullable', 'url', 'max:255'],
        ], [
            'note.required_if' => 'Tuliskan alasan untuk UMKM.',
        ]);

        if ($data['action'] !== 'approve') {
            $product->update([
                'status' => $data['action'] === 'reject' ? 'rejected' : 'suspended',
                'admin_note' => $data['note'],
            ]);

            return $this->ok($product->fresh(['umkm', 'category'])->toCardArray(), 'Keputusan tersimpan.');
        }

        if (! $product->umkm?->isVerified()) {
            return $this->fail('UMKM pemilik produk belum diverifikasi.');
        }

        return DB::transaction(function () use ($product, $data, $request) {
            if (! empty($data['register'])) {
                $nie = NieParser::parse($product->nie);
                if (! $nie['valid']) {
                    return $this->fail('NIE produk tidak valid sehingga tidak dapat dicatat ke registri.');
                }
                RegistryEntry::updateOrCreate(['nie' => $nie['normalized']], [
                    'product_name' => $data['register']['product_name'],
                    'manufacturer' => $data['register']['manufacturer'] ?? $product->umkm->business_name,
                    'product_type' => $data['register']['product_type'] ?? $nie['type'],
                    'valid_until' => $data['register']['valid_until'] ?? null,
                    'source_url' => $data['register']['source_url'] ?? config('taksu.cek_bpom_url'),
                    'verified_by' => $request->user()->id,
                    'verified_at' => now(),
                ]);
            }

            $verification = $this->verifier->verifyProduct($product, 'recheck', $request->user());
            $verdict = $verification->verdict;

            if (in_array($verdict, ['belum_terverifikasi', 'berisiko'], true)) {
                return $this->fail(
                    $verdict === 'berisiko'
                        ? 'Produk cocok dengan daftar produk ilegal BPOM dan tidak dapat ditayangkan.'
                        : 'Izin edar belum terverifikasi. Cek NIE di Cek BPOM lalu catat ke registri.'
                );
            }
            if ($verdict === 'perlu_ditinjau' && ! ($data['override_review'] ?? false)) {
                return $this->fail('Cek Dulu menandai temuan yang perlu ditinjau. Centang "tetap tayangkan" dan tulis catatan bila sudah ditinjau.');
            }
            if ($verdict === 'perlu_ditinjau' && empty($data['note'])) {
                return $this->fail('Tuliskan catatan peninjauan untuk produk dengan temuan.');
            }

            $product->update([
                'status' => 'published',
                'admin_note' => $data['note'] ?? null,
                'published_at' => $product->published_at ?? now(),
            ]);

            return $this->ok($product->fresh(['umkm', 'category'])->toCardArray(), 'Produk ditayangkan.');
        });
    }
}
