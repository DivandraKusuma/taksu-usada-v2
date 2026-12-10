<?php

/*
|--------------------------------------------------------------------------
| Konfigurasi Verifikator Cek Dulu — Taksu Usada
|--------------------------------------------------------------------------
|
| Semua angka di sini adalah rancangan awal (lihat proposal Bagian 2) dan
| akan dikalibrasi saat uji. Ubah lewat file ini atau variabel .env.
|
*/

return [

    // TS = 0,40·L + 0,35·K + 0,25·P
    'weights' => [
        'legality' => (float) env('TAKSU_WEIGHT_L', 0.40),
        'claims' => (float) env('TAKSU_WEIGHT_K', 0.35),
        'labeling' => (float) env('TAKSU_WEIGHT_P', 0.25),
    ],

    // Batas tingkat Trust Score
    'levels' => [
        'tinggi' => 0.80,
        'sedang' => 0.60,
    ],

    // Pengurang skor K per tingkat keparahan aturan klaim
    'claim_penalties' => [
        'tinggi' => 0.50,
        'sedang' => 0.25,
        'rendah' => 0.10,
    ],

    // Indikator P — kelengkapan penandaan (Peraturan BPOM No. 10 Tahun 2024)
    'labeling_requirements' => [
        'name' => 'Nama produk',
        'nie' => 'Nomor izin edar (NIE)',
        'product_type' => 'Kategori/logo (Jamu, OHT, Fitofarmaka)',
        'composition' => 'Komposisi',
        'manufacturer' => 'Nama produsen/pendaftar',
        'manufacturer_address' => 'Alamat produsen',
        'netto' => 'Netto/isi bersih',
        'claims' => 'Kegunaan/khasiat',
        'usage_instructions' => 'Cara pakai/aturan pakai',
        'warnings' => 'Peringatan/perhatian',
        'expiry' => 'Tanggal kedaluwarsa',
        'batch' => 'Nomor bets',
    ],

    // Ekstraksi label via model vision-language (Pindai Kemasan)
    'ai' => [
        'driver' => env('TAKSU_AI_DRIVER', 'openrouter'), // openrouter | anthropic | none
        'api_key' => env('ANTHROPIC_API_KEY'),
        'model' => env('ANTHROPIC_MODEL', 'claude-sonnet-5-5'),
        'base_url' => env('ANTHROPIC_BASE_URL', 'https://api.anthropic.com'),
        'openrouter' => [
            'api_key' => env('OPENROUTER_API_KEY'),
            'model' => env('OPENROUTER_MODEL', 'nvidia/nemotron-3.5-super-vl:free'),
            'base_url' => env('OPENROUTER_BASE_URL', 'https://openrouter.ai/api/v1'),
        ],
        'timeout' => (int) env('TAKSU_AI_TIMEOUT', 25),
        // Kolom dengan keyakinan di bawah nilai ini ditandai "perlu verifikasi"
        'min_confidence' => 0.70,
    ],

    // Marketplace
    'commission_rate' => 0.10,
    'shipping_fee' => (int) env('TAKSU_SHIPPING_FEE', 15000),

    'cek_bpom_url' => 'https://cekbpom.pom.go.id/',

    'disclaimer' => 'Cek Dulu bukan diagnosis, tidak memberikan dosis, dan tidak menggantikan Cek BPOM. '
        .'Data izin edar merujuk ke sumber resmi BPOM. Konsultasikan dengan praktisi atau apoteker untuk keputusan kesehatan.',
];
