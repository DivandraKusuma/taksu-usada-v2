<?php

use App\Verification\NieParser;
use Tests\Support\EngineFixture;

/*
 * Pengujian mesin verifikator Cek Dulu (tanpa database).
 * Jalankan: php artisan test --testsuite=Unit
 * Tanpa composer: php tests/run_engine_selftest.php
 */

function verifiedFields(array $override = []): array
{
    return array_merge([
        'name' => 'Jamu Kunyit Asam Taksu',
        'nie' => 'POM TR 213000102',
        'product_type' => 'jamu',
        'composition' => ['Kunyit (Curcuma longa) 40%', 'Asam jawa 30%', 'Gula aren 30%'],
        'manufacturer' => 'UMKM Loloh Lestari Bangli',
        'manufacturer_address' => 'Jl. Merdeka No. 10, Bangli',
        'netto' => '250 ml',
        'claims' => 'Secara tradisional membantu meredakan nyeri haid.',
        'usage_instructions' => 'Minum 1 botol sehari.',
        'warnings' => 'Konsultasikan dengan dokter bila sedang hamil.',
        'expiry' => '12/2027',
        'batch' => 'KA01',
    ], $override);
}

test('format NIE dikenali beserta kategorinya', function () {
    expect(NieParser::parse('POM TR 213000102')['type'])->toBe('jamu')
        ->and(NieParser::parse('pom ht-213000301')['type'])->toBe('oht')
        ->and(NieParser::parse('FF123456789')['type'])->toBe('fitofarmaka')
        ->and(NieParser::parse('MD 123456789')['valid'])->toBeFalse()
        ->and(NieParser::parse('')['valid'])->toBeFalse();
});

test('produk terverifikasi lengkap mendapat Trust Score tinggi', function () {
    $r = EngineFixture::engine()->run(verifiedFields());

    expect($r['verdict'])->toBe('terverifikasi')
        ->and($r['scores']['L'])->toBe(1.0)
        ->and($r['scores']['K'])->toBe(1.0)
        ->and($r['scores']['P'])->toBe(1.0)
        ->and($r['trust_score'])->toBe(1.0)
        ->and($r['trust_level'])->toBe('tinggi');
});

test('NIE di luar basis data tidak diberi skor', function () {
    $r = EngineFixture::engine()->run(verifiedFields(['nie' => 'POM TR 111222333', 'name' => 'Produk Luar']));

    expect($r['verdict'])->toBe('belum_terverifikasi')
        ->and($r['trust_score'])->toBeNull()
        ->and($r['legality']['status'])->toBe('not_found')
        // Analisis klaim tetap ditampilkan
        ->and($r['scores']['K'])->toBe(1.0);
});

test('produk ilegal ditandai berisiko', function () {
    $r = EngineFixture::engine()->run(verifiedFields(['nie' => 'POM TR 999999991', 'name' => 'Apa Saja']));

    expect($r['verdict'])->toBe('berisiko')
        ->and($r['scores']['L'])->toBe(0.0);
});

test('klaim berlebihan menurunkan skor K', function () {
    $r = EngineFixture::engine()->run(verifiedFields([
        'claims' => 'Menyembuhkan diabetes 100% sembuh tanpa efek samping.',
    ]));

    expect($r['scores']['K'])->toBe(0.0)
        ->and(count($r['claims']['flags']))->toBeGreaterThanOrEqual(3)
        ->and($r['verdict'])->toBe('perlu_ditinjau');
});

test('frasa yang dinegasikan tidak ditandai', function () {
    $r = EngineFixture::engine()->run(verifiedFields([
        'claims' => 'Produk ini tidak menyembuhkan penyakit, hanya membantu memelihara kesehatan.',
    ]));

    expect($r['claims']['flags'])->toBe([]);
});

test('kelengkapan penandaan dihitung', function () {
    $r = EngineFixture::engine()->run(verifiedFields(['batch' => '', 'expiry' => null, 'warnings' => '']));

    expect($r['scores']['P'])->toBe(round(9 / 12, 3))
        ->and(count($r['labeling']['missing']))->toBe(3);
});

test('nama berbeda dengan registri menjadi perlu ditinjau', function () {
    $r = EngineFixture::engine()->run(verifiedFields(['name' => 'Minyak Gosok Ajaib']));

    expect($r['legality']['status'])->toBe('mismatch')
        ->and($r['scores']['L'])->toBe(0.5)
        ->and($r['verdict'])->toBe('perlu_ditinjau');
});

test('Cek Aman menandai hindari dan belum ada data', function () {
    $r = EngineFixture::engine()->run(verifiedFields([
        'composition' => 'Komposisi: Sambiloto 50%, Kencur 50%',
    ]), ['kehamilan']);

    expect($r['safety']['overall'])->toBe('hindari')
        ->and($r['safety']['needs_practitioner'])->toBeTrue();

    $items = collect($r['safety']['conditions'][0]['items'])->keyBy('herb_name');
    expect($items['Sambiloto']['status'])->toBe('hindari')
        ->and($items['Kencur']['status'])->toBe('belum_ada_data');
});

test('kategori disimpulkan dari prefiks NIE bila tidak tercantum', function () {
    $r = EngineFixture::engine()->run(verifiedFields(['product_type' => null]));

    expect($r['product_type'])->toBe('jamu')
        ->and(collect($r['labeling']['missing'])->pluck('key')->all())->toContain('product_type');
});
