<?php

namespace App\Services;

use App\Models\Condition;
use App\Models\Herb;
use App\Models\Practitioner;
use App\Models\Product;
use App\Models\SafetyEntry;
use App\Support\WellnessData;
use App\Verification\SafetyChecker;
use Illuminate\Support\Collection;

/**
 * Menyusun isi Peta Tubuh dan konteks Asisten Usada dari data wellness,
 * katalog tayang, dan matriks keamanan (sumber yang sama dengan Cek Aman).
 */
class WellnessService
{
    public function __construct(private VerificationService $verifier) {}

    public function data(): WellnessData
    {
        return WellnessData::load();
    }

    /** @return list<string> kode kondisi yang valid */
    public function validConditions(array $codes): array
    {
        if ($codes === []) {
            return [];
        }

        return Condition::whereIn('code', $codes)->pluck('code')->all();
    }

    public function topicSummary(string $id, array $topic): array
    {
        return [
            'id' => $id,
            'label' => $topic['label'],
            'icon' => $topic['icon'],
            'summary' => $topic['summary'],
        ];
    }

    /** Detail satu topik untuk panel Peta Tubuh / kartu asisten. */
    public function topicDetail(string $id, array $conditions): ?array
    {
        $topic = $this->data()->topic($id);
        if ($topic === null) {
            return null;
        }

        $herbs = $this->herbsWithSafety($topic['herbs'], $conditions);
        [$products, $hidden] = $this->productsWithSafety($this->topicProducts($topic), $conditions);

        return $this->topicSummary($id, $topic) + [
            'herbs' => $herbs,
            'products' => $products,
            'hidden_products' => $hidden,
            'self_care' => $topic['self_care'],
            'see_doctor' => $topic['see_doctor'],
            'practitioner_type' => $topic['practitioner'],
            'conditions' => $conditions,
            'condition_names' => Condition::whereIn('code', $conditions)->pluck('name', 'code'),
        ];
    }

    /** @return Collection<int,Product> */
    public function topicProducts(array $topic): Collection
    {
        if (($topic['products'] ?? []) === []) {
            return collect();
        }

        return Product::published()->with(['umkm', 'category'])
            ->whereIn('name', $topic['products'])
            ->orderByDesc('trust_score')
            ->get();
    }

    /** @return Collection<int,Product> */
    public function catalog(int $limit = 30): Collection
    {
        return Product::published()->with(['umkm', 'category', 'herbs'])
            ->orderByDesc('trust_score')->limit($limit)->get();
    }

    /** Status keamanan keseluruhan satu produk untuk kondisi pengguna (null bila tanpa kondisi). */
    public function productStatus(Product $product, array $conditions): array
    {
        return $this->verifier->productSafety($product, $conditions);
    }

    /**
     * @param  iterable<Product>  $products
     * @return array{0:list<array>, 1:list<array>} [tampil, disembunyikan]
     */
    public function productsWithSafety(iterable $products, array $conditions): array
    {
        $shown = [];
        $hidden = [];
        foreach ($products as $p) {
            $safety = $this->productStatus($p, $conditions);
            if (($safety['overall'] ?? null) === 'hindari') {
                $hidden[] = ['id' => $p->id, 'name' => $p->name, 'reason' => 'Mengandung bahan yang sebaiknya dihindari untuk kondisimu.'];

                continue;
            }
            $shown[] = $this->card($p, $safety);
        }

        return [$shown, $hidden];
    }

    public function card(Product $p, array $safety): array
    {
        return $p->toCardArray() + [
            'safety' => [
                'overall' => $safety['overall'] ?? null,
                'overall_label' => $safety['overall_label'] ?? null,
                'needs_practitioner' => (bool) ($safety['needs_practitioner'] ?? false),
            ],
        ];
    }

    /**
     * @param  list<array{slug:string,use:string}>  $items
     */
    public function herbsWithSafety(array $items, array $conditions): array
    {
        $slugs = array_column($items, 'slug');
        $herbs = Herb::whereIn('slug', $slugs)->get()->keyBy('slug');

        $entries = collect();
        if ($conditions !== [] && $herbs->isNotEmpty()) {
            $entries = SafetyEntry::with('condition')
                ->whereIn('herb_id', $herbs->pluck('id'))
                ->whereHas('condition', fn ($q) => $q->whereIn('code', $conditions))
                ->get()
                ->groupBy('herb_id');
        }

        $out = [];
        foreach ($items as $item) {
            $herb = $herbs->get($item['slug']);
            if (! $herb) {
                continue;
            }
            $out[] = $herb->toApiArray() + [
                'use' => $item['use'],
                'safety' => $this->herbSafety($entries->get($herb->id, collect()), $conditions),
            ];
        }

        return $out;
    }

    private function herbSafety(Collection $entries, array $conditions): ?array
    {
        if ($conditions === []) {
            return null;
        }

        $worst = 'umumnya_aman';
        $notes = [];
        $covered = [];
        foreach ($entries as $e) {
            $code = $e->condition?->code;
            $covered[] = $code;
            if (SafetyChecker::SEVERITY[$e->status] > SafetyChecker::SEVERITY[$worst]) {
                $worst = $e->status;
            }
            $notes[] = [
                'condition' => $e->condition?->name,
                'status' => $e->status,
                'status_label' => SafetyChecker::LABELS[$e->status] ?? $e->status,
                'note' => $e->note,
                'source' => $e->source,
            ];
        }
        $missing = array_diff($conditions, array_filter($covered));
        if ($missing !== [] && SafetyChecker::SEVERITY['belum_ada_data'] > SafetyChecker::SEVERITY[$worst]) {
            $worst = 'belum_ada_data';
        }

        return ['status' => $worst, 'label' => SafetyChecker::LABELS[$worst], 'notes' => $notes];
    }

    /** Praktisi terverifikasi, jenis yang diminta lebih dulu. */
    public function practitioners(?string $preferType, int $limit = 3): array
    {
        return Practitioner::verified()->get()
            ->sortBy(fn (Practitioner $p) => [$p->type === $preferType ? 0 : 1, $p->fee])
            ->take($limit)
            ->map(fn (Practitioner $p) => $p->toApiArray())
            ->values()
            ->all();
    }
}
