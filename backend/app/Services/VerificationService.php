<?php

namespace App\Services;

use App\Models\CurationItem;
use App\Models\Product;
use App\Models\User;
use App\Models\Verification;
use App\Verification\CekDuluEngine;
use App\Verification\EloquentDataSource;
use Illuminate\Support\Facades\DB;

/**
 * Verifikator Cek Dulu yang terintegrasi:
 *  - pengajuan produk UMKM diperiksa otomatis sebelum masuk antrean admin,
 *  - produk tayang selalu membawa hasil pemeriksaan terbaru (Trust Score + alasan),
 *  - pindai produk luar platform memakai mesin yang sama dan produk yang belum
 *    dikenal masuk ke antrean kurasi,
 *  - perubahan basis pengetahuan (registri, daftar ilegal, aturan klaim, matriks)
 *    dapat diterapkan ulang ke seluruh produk.
 */
class VerificationService
{
    public function engine(): CekDuluEngine
    {
        return new CekDuluEngine(new EloquentDataSource, config('taksu'));
    }

    /** Menjalankan Cek Dulu tanpa menyimpan (pra-pemeriksaan). */
    public function evaluate(array $fields, array $conditions = []): array
    {
        return $this->engine()->run($fields, $conditions);
    }

    /** Pindai/cek produk dari luar platform oleh pengguna. */
    public function verifyExternal(array $fields, array $conditions, ?User $user, array $meta = []): Verification
    {
        $result = $this->evaluate($fields, $conditions);

        $verification = $this->store($result, $conditions, [
            'user_id' => $user?->id,
            'source' => 'external_scan',
            'image_path' => $meta['image_path'] ?? null,
            'extraction_method' => $meta['extraction_method'] ?? 'manual',
            'extraction_confidence' => $meta['extraction_confidence'] ?? null,
        ]);

        // Produk yang belum ada di basis data masuk antrean kurasi agar basis data bertambah.
        if (in_array($result['legality']['status'], ['not_found', 'invalid_format', 'missing'], true)) {
            $nie = $result['legality']['nie']['normalized'] ?? null;
            $exists = $nie && CurationItem::where('type', 'unknown_product')
                ->where('status', 'open')
                ->whereHas('verification', fn ($q) => $q->where('nie', $nie))
                ->exists();

            if (! $exists) {
                CurationItem::create([
                    'user_id' => $user?->id,
                    'verification_id' => $verification->id,
                    'type' => 'unknown_product',
                    'title' => 'Produk belum terverifikasi: '.($fields['name'] ?? 'tanpa nama'),
                    'message' => 'Dipindai pengguna dari luar platform. NIE: '.($fields['nie'] ?? '-'),
                ]);
            }
        }

        return $verification;
    }

    /**
     * Memeriksa produk UMKM dan menyimpan hasilnya pada produk.
     * Produk tayang yang ternyata cocok dengan daftar ilegal otomatis ditangguhkan.
     */
    public function verifyProduct(Product $product, string $source = 'submission', ?User $by = null): Verification
    {
        $product->loadMissing('umkm');
        $result = $this->evaluate($product->labelFields(), []);

        return DB::transaction(function () use ($product, $result, $source, $by) {
            $verification = $this->store($result, [], [
                'user_id' => $by?->id,
                'product_id' => $product->id,
                'source' => $source,
                'extraction_method' => 'manual',
            ]);

            $product->herbs()->sync(array_column($result['herbs']['matched'], 'herb_id'));

            $updates = [
                'trust_score' => $result['trust_score'],
                'verdict' => $result['verdict'],
                'latest_verification_id' => $verification->id,
            ];

            if ($result['verdict'] === 'berisiko' && $product->status === 'published') {
                $updates['status'] = 'suspended';
                $updates['admin_note'] = 'Ditangguhkan otomatis: produk cocok dengan daftar produk ilegal BPOM.';
            }

            $product->update($updates);

            return $verification;
        });
    }

    /** Menerapkan ulang basis pengetahuan terbaru ke semua produk aktif. */
    public function reverifyAll(?User $by = null): array
    {
        $summary = ['checked' => 0, 'changed' => 0, 'suspended' => 0];

        Product::whereIn('status', ['pending_review', 'published'])->with('umkm')->chunkById(100, function ($products) use (&$summary, $by) {
            foreach ($products as $product) {
                $before = [$product->verdict, $product->trust_score, $product->status];
                $this->verifyProduct($product, 'recheck', $by);
                $product->refresh();
                $summary['checked']++;
                if ($before !== [$product->verdict, $product->trust_score, $product->status]) {
                    $summary['changed']++;
                }
                if ($before[2] !== 'suspended' && $product->status === 'suspended') {
                    $summary['suspended']++;
                }
            }
        });

        return $summary;
    }

    /**
     * Ringkasan Cek Aman untuk produk tayang berdasarkan kondisi pengguna,
     * dihitung langsung dari matriks keamanan terbaru.
     */
    public function productSafety(Product $product, array $conditions): array
    {
        if ($conditions === []) {
            return ['overall' => null, 'overall_label' => null, 'conditions' => [], 'has_draft' => false, 'needs_practitioner' => false];
        }

        $result = $this->engine()->run($product->labelFields(), $conditions);

        return $result['safety'];
    }

    private function store(array $result, array $conditions, array $attrs): Verification
    {
        return Verification::create($attrs + [
            'product_name' => $result['fields']['name'] ?? null,
            'nie' => $result['legality']['nie']['normalized'] ?? null,
            'nie_status' => $result['legality']['status'],
            'score_l' => $result['scores']['L'],
            'score_k' => $result['scores']['K'],
            'score_p' => $result['scores']['P'],
            'trust_score' => $result['trust_score'],
            'trust_level' => $result['trust_level'],
            'verdict' => $result['verdict'],
            'safety_overall' => $result['safety']['overall'],
            'conditions' => array_values($conditions),
            'result' => $result,
        ]);
    }
}
