<?php

namespace App\Services;

use App\Models\Product;
use App\Models\SafetyEntry;
use Illuminate\Support\Collection;

/**
 * Menawarkan produk terkurasi yang lebih aman ketika produk yang dipindai
 * berisiko, belum terverifikasi, atau bermasalah untuk kondisi pengguna.
 */
class AlternativeFinder
{
    public function shouldSuggest(array $result): bool
    {
        return $result['verdict'] !== 'terverifikasi'
            || in_array($result['safety']['overall'] ?? null, ['hindari', 'hati_hati'], true);
    }

    /** @return Collection<int, Product> */
    public function find(array $result, array $conditions, int $limit = 4): Collection
    {
        $herbIds = array_column($result['herbs']['matched'] ?? [], 'herb_id');
        $type = $result['product_type'] ?? null;

        $query = Product::published()
            ->with(['umkm', 'category'])
            ->where('verdict', 'terverifikasi')
            ->where('stock', '>', 0);

        // Kecualikan produk yang memuat bahan berstatus Hindari/Hati-hati untuk kondisi pengguna.
        if ($conditions !== []) {
            $riskyHerbIds = SafetyEntry::whereIn('status', ['hindari', 'hati_hati'])
                ->whereHas('condition', fn ($q) => $q->whereIn('code', $conditions))
                ->pluck('herb_id')
                ->unique()
                ->all();

            if ($riskyHerbIds !== []) {
                $query->whereDoesntHave('herbs', fn ($q) => $q->whereIn('herbs.id', $riskyHerbIds));
            }
        }

        // Utamakan produk dengan bahan atau kategori serupa.
        $similar = (clone $query)
            ->where(function ($q) use ($herbIds, $type) {
                if ($herbIds !== []) {
                    $q->orWhereHas('herbs', fn ($h) => $h->whereIn('herbs.id', $herbIds));
                }
                if ($type) {
                    $q->orWhere('product_type', $type);
                }
            })
            ->orderByDesc('trust_score')
            ->limit($limit)
            ->get();

        if ($similar->count() >= $limit || ($herbIds === [] && ! $type)) {
            return $similar->isEmpty() ? $query->orderByDesc('trust_score')->limit($limit)->get() : $similar;
        }

        $more = $query->whereNotIn('id', $similar->pluck('id'))
            ->orderByDesc('trust_score')
            ->limit($limit - $similar->count())
            ->get();

        return $similar->concat($more)->values();
    }
}
