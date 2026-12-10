<?php

namespace Tests\Support;

use App\Verification\ArrayDataSource;
use App\Verification\CekDuluEngine;

/** Membangun mesin Cek Dulu dari database/data/knowledge_base.php tanpa database. */
final class EngineFixture
{
    public static function config(): array
    {
        $config = require __DIR__.'/../../config/taksu.php';

        // config/taksu.php memakai env(); saat dijalankan tanpa Laravel, isi nilai bawaan.
        return $config;
    }

    public static function dataSource(): ArrayDataSource
    {
        $kb = require __DIR__.'/../../database/data/knowledge_base.php';

        $herbs = [];
        $idBySlug = [];
        foreach ($kb['herbs'] as $i => $h) {
            $id = $i + 1;
            $idBySlug[$h['slug']] = $id;
            $herbs[] = $h + ['id' => $id];
        }

        $safety = [];
        foreach ($kb['safety'] as [$slug, $code, $status, $note, $source]) {
            $safety[] = [
                'herb_id' => $idBySlug[$slug],
                'condition_code' => $code,
                'status' => $status,
                'note' => $note,
                'source' => $source,
                'source_url' => null,
                'is_draft' => true,
            ];
        }

        $rules = [];
        foreach ($kb['claim_rules'] as $i => $r) {
            $rules[] = $r + ['id' => $i + 1, 'reference' => 'Peraturan BPOM No. 30 Tahun 2023'];
        }

        $registry = [];
        foreach ($kb['registry'] as $i => $r) {
            $registry[] = $r + ['id' => $i + 1, 'source_url' => null];
        }

        $illegal = [];
        foreach ($kb['illegal'] as $i => $r) {
            $illegal[] = $r + ['id' => $i + 1, 'source_url' => null];
        }

        return new ArrayDataSource($registry, $illegal, $rules, $herbs, $kb['conditions'], $safety);
    }

    public static function engine(string $today = '2026-12-10'): CekDuluEngine
    {
        return new CekDuluEngine(self::dataSource(), self::config(), $today);
    }
}
