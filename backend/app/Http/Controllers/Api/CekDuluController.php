<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Condition;
use App\Models\CurationItem;
use App\Models\Herb;
use App\Models\Product;
use App\Models\Verification;
use App\Services\AlternativeFinder;
use App\Services\LabelExtractor;
use App\Services\VerificationService;
use App\Support\Composition;
use App\Support\Media;
use App\Support\WellnessData;
use App\Verification\SafetyChecker;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use RuntimeException;

/**
 * Cek Dulu untuk pengguna: pindai kemasan → koreksi → Trust Score & Cek Aman → alternatif.
 */
class CekDuluController extends Controller
{
    public function __construct(
        private VerificationService $verifier,
        private LabelExtractor $extractor,
        private AlternativeFinder $alternatives,
    ) {}

    /** Status layanan pindai otomatis (dipakai aplikasi untuk menampilkan opsi). */
    public function status()
    {
        return $this->ok([
            'ai_enabled' => $this->extractor->enabled(),
            'labeling_requirements' => config('taksu.labeling_requirements'),
            'weights' => config('taksu.weights'),
            'cek_bpom_url' => config('taksu.cek_bpom_url'),
            'disclaimer' => config('taksu.disclaimer'),
        ]);
    }

    /** Contoh label untuk demo booth (bila kamera/AI sedang tidak tersedia). */
    public function samples()
    {
        return $this->ok(collect(WellnessData::load()->samples())->map(fn ($s) => [
            'key' => $s['key'],
            'title' => $s['title'],
            'hint' => $s['hint'],
            'tone' => $s['tone'],
            'fields' => $s['fields'],
        ])->values());
    }

    /** Langkah 1 — Pindai Kemasan: unggah foto → kolom label (dapat dikoreksi pengguna). */
    public function extract(Request $request)
    {
        $request->validate([
            'image' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:8192'],
        ], [
            'image.required' => 'Foto kemasan wajib diunggah.',
            'image.max' => 'Ukuran foto maksimal 8 MB.',
        ]);

        $file = $request->file('image');
        $started = microtime(true);

        try {
            $extracted = $this->extractor->extract($file);
        } catch (RuntimeException $e) {
            return $this->fail($e->getMessage(), 422, ['manual_required' => [true]]);
        }

        $path = Media::store($file, 'scans');

        return $this->ok($extracted + [
            'image_path' => $path,
            'image_url' => Media::url($path),
            'elapsed_ms' => (int) round((microtime(true) - $started) * 1000),
        ], 'Label terbaca. Periksa dan koreksi bila perlu.');
    }

    /** Langkah 2 — Verifikasi data label (hasil pindai yang sudah dikoreksi atau isian manual). */
    public function verify(Request $request)
    {
        $codes = Condition::pluck('code')->all();
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'nie' => ['nullable', 'string', 'max:40'],
            'product_type' => ['nullable', Rule::in(['jamu', 'oht', 'fitofarmaka'])],
            'composition' => ['nullable'],
            'manufacturer' => ['nullable', 'string', 'max:255'],
            'manufacturer_address' => ['nullable', 'string', 'max:500'],
            'netto' => ['nullable', 'string', 'max:100'],
            'claims' => ['nullable', 'string', 'max:3000'],
            'usage_instructions' => ['nullable', 'string', 'max:2000'],
            'warnings' => ['nullable', 'string', 'max:2000'],
            'expiry' => ['nullable', 'string', 'max:100'],
            'batch' => ['nullable', 'string', 'max:100'],
            'route' => ['nullable', Rule::in(['oral', 'topikal'])],
            'conditions' => ['nullable', 'array'],
            'conditions.*' => ['string', Rule::in($codes)],
            'image_path' => ['nullable', 'string', 'max:255', 'regex:/^scans\/[A-Za-z0-9._-]+$/'],
            'extraction_method' => ['nullable', Rule::in(['ai', 'manual'])],
            'extraction_confidence' => ['nullable', 'numeric', 'between:0,1'],
        ], [
            'name.required' => 'Nama produk wajib diisi.',
        ]);

        $user = auth('sanctum')->user();
        $conditions = $data['conditions'] ?? ($user?->conditionCodes() ?? []);
        $data['composition'] = Composition::normalize($data['composition'] ?? null);

        $verification = $this->verifier->verifyExternal($data, $conditions, $user, [
            'image_path' => $data['image_path'] ?? null,
            'extraction_method' => $data['extraction_method'] ?? 'manual',
            'extraction_confidence' => $data['extraction_confidence'] ?? null,
        ]);

        return $this->ok($this->present($verification), 'Pemeriksaan selesai.');
    }

    /** Hasil pemeriksaan berdasarkan UUID (dapat dibuka ulang/dibagikan). */
    public function show(string $uuid)
    {
        $verification = Verification::where('uuid', $uuid)->firstOrFail();

        return $this->ok($this->present($verification));
    }

    public function history(Request $request)
    {
        $page = $request->user()->verifications()
            ->where('source', 'external_scan')
            ->latest()
            ->paginate($this->perPage($request));

        return $this->paginated($page, fn (Verification $v) => $v->toSummaryArray());
    }

    /** Cek Aman mandiri: daftar tanaman/bahan × kondisi. */
    public function cekAman(Request $request)
    {
        $codes = Condition::pluck('code')->all();
        $data = $request->validate([
            'herb_ids' => ['nullable', 'array'],
            'herb_ids.*' => ['integer', 'exists:herbs,id'],
            'ingredients' => ['nullable'],
            'conditions' => ['required', 'array', 'min:1'],
            'conditions.*' => ['string', Rule::in($codes)],
        ], ['conditions.required' => 'Pilih minimal satu kondisi.']);

        $composition = Composition::normalize($data['ingredients'] ?? null);
        if (! empty($data['herb_ids'])) {
            $composition = array_merge($composition, Herb::whereIn('id', $data['herb_ids'])->pluck('name')->all());
        }
        if ($composition === []) {
            return $this->fail('Pilih tanaman atau tulis bahan yang ingin diperiksa.');
        }

        $result = $this->verifier->evaluate(['name' => 'Cek Aman', 'composition' => $composition], $data['conditions']);

        return $this->ok([
            'safety' => $result['safety'],
            'herbs' => $result['herbs'],
            'labels' => SafetyChecker::LABELS,
            'disclaimer' => config('taksu.disclaimer'),
        ]);
    }

    /** Umpan balik pengguna → antrean kurasi. */
    public function feedback(Request $request)
    {
        $data = $request->validate([
            'type' => ['required', Rule::in(['feedback', 'safety_report', 'claim_report'])],
            'message' => ['required', 'string', 'max:2000'],
            'verification_uuid' => ['nullable', 'string', 'exists:verifications,uuid'],
            'product_id' => ['nullable', 'integer', 'exists:products,id'],
        ]);

        $verification = isset($data['verification_uuid']) ? Verification::where('uuid', $data['verification_uuid'])->first() : null;
        $product = isset($data['product_id']) ? Product::find($data['product_id']) : null;

        $titles = ['feedback' => 'Umpan balik', 'safety_report' => 'Laporan keamanan', 'claim_report' => 'Laporan klaim'];
        $item = CurationItem::create([
            'user_id' => $request->user()->id,
            'verification_id' => $verification?->id,
            'product_id' => $product?->id ?? $verification?->product_id,
            'type' => $data['type'],
            'title' => $titles[$data['type']].': '.($product?->name ?? $verification?->product_name ?? 'umum'),
            'message' => $data['message'],
        ]);

        return $this->ok(['id' => $item->id], 'Terima kasih, laporan Anda masuk ke antrean kurasi.', 201);
    }

    private function present(Verification $verification): array
    {
        $result = $verification->result;
        $conditions = $verification->conditions ?? [];

        $alternatives = $this->alternatives->shouldSuggest($result)
            ? $this->alternatives->find($result, $conditions)->map(fn (Product $p) => $p->toCardArray())->values()
            : collect();

        return $verification->toApiArray() + [
            'alternatives' => $alternatives,
            'condition_names' => Condition::whereIn('code', $conditions)->pluck('name', 'code'),
        ];
    }
}
