<?php

namespace Database\Seeders;

use App\Models\Article;
use App\Models\Category;
use App\Models\ClaimRule;
use App\Models\Condition;
use App\Models\Herb;
use App\Models\SafetyEntry;
use Illuminate\Database\Seeder;

/** Basis pengetahuan awal: kondisi, tanaman, matriks keamanan (draf), aturan klaim, kategori, artikel. */
class KnowledgeBaseSeeder extends Seeder
{
    public function run(): void
    {
        $kb = require database_path('data/knowledge_base.php');

        foreach ($kb['conditions'] as $c) {
            Condition::updateOrCreate(['code' => $c['code']], $c);
        }

        foreach ($kb['herbs'] as $h) {
            Herb::updateOrCreate(['slug' => $h['slug']], $h);
        }

        $herbIds = Herb::pluck('id', 'slug');
        $conditionIds = Condition::pluck('id', 'code');
        foreach ($kb['safety'] as [$slug, $code, $status, $note, $source]) {
            SafetyEntry::updateOrCreate(
                ['herb_id' => $herbIds[$slug], 'condition_id' => $conditionIds[$code]],
                ['status' => $status, 'note' => $note, 'source' => $source, 'is_draft' => true]
            );
        }

        foreach ($kb['claim_rules'] as $r) {
            ClaimRule::updateOrCreate(['phrase' => $r['phrase']], $r + [
                'reference' => 'Peraturan BPOM No. 30 Tahun 2023 tentang Pedoman Klaim Khasiat Obat Bahan Alam',
                'is_active' => true,
            ]);
        }

        foreach ($kb['categories'] as $c) {
            Category::updateOrCreate(['slug' => $c['slug']], $c);
        }

        foreach (require database_path('data/articles.php') as $a) {
            $herbSlug = $a['herb'];
            unset($a['herb']);
            Article::updateOrCreate(['title' => $a['title']], $a + [
                'slug' => \Illuminate\Support\Str::slug($a['title']),
                'herb_id' => $herbIds[$herbSlug] ?? null,
                'is_published' => true,
                'published_at' => now(),
            ]);
        }
    }
}
