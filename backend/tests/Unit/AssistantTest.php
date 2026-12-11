<?php

use App\Support\AssistantGuard;
use App\Support\WellnessData;
use Tests\Support\EngineFixture;

/*
 * Pagar pengaman Asisten Usada, deteksi keluhan, dan contoh label booth (tanpa database).
 * Tanpa composer: php tests/run_engine_selftest.php
 */

test('tanda bahaya terdeteksi dan diberi tingkat yang tepat', function () {
    $w = WellnessData::load();

    expect($w->redFlag('Dada saya nyeri dan sesak sejak tadi')['level'])->toBe('darurat')
        ->and($w->redFlag('Saya sesak napas')['label'])->toBe('sesak napas')
        ->and($w->redFlag('anak saya bayi 8 bulan demam')['level'])->toBe('rujuk')
        ->and($w->redFlag('rasanya ingin mati saja')['level'])->toBe('krisis')
        ->and($w->redFlag('badan pegal setelah kerja'))->toBeNull()
        ->and($w->redFlag('perut kembung habis makan'))->toBeNull();
});

test('keluhan dikenali dari kata sehari-hari', function () {
    $w = WellnessData::load();

    expect($w->detectTopic('badanku pegal pegal habis angkat galon'))->toBe('pegal_linu')
        ->and($w->detectTopic('lagi datang bulan, perut kram'))->toBe('nyeri_haid')
        ->and($w->detectTopic('perut kembung dan begah'))->toBe('pencernaan')
        ->and($w->detectTopic('susah tidur terus akhir-akhir ini'))->toBe('sulit_tidur')
        ->and($w->detectTopic('halo apa kabar'))->toBeNull();
});

test('kondisi kesehatan dikenali dari pesan, penyangkalan diabaikan', function () {
    $w = WellnessData::load();

    expect($w->detectConditions('saya sedang hamil 5 bulan, badan pegal'))->toBe(['kehamilan'])
        ->and($w->detectConditions('saya tidak hamil tapi minum obat darah tinggi'))->toBe(['antihipertensi'])
        ->and($w->detectConditions('rutin minum warfarin dan punya diabetes'))->toContain('antikoagulan')
        ->and($w->detectConditions('hati-hati ya, perut kembung'))->toBe([]);
});

test('setiap zona peta tubuh merujuk topik yang ada', function () {
    $w = WellnessData::load();
    foreach ($w->zones() as $zone) {
        foreach ($zone['topics'] as $t) {
            expect($w->topic($t) !== null)->toBeTrue();
        }
    }
    expect(count($w->zones()))->toBeGreaterThanOrEqual(8);
});

test('asisten tidak boleh merekomendasikan produk di luar katalog atau berstatus hindari', function () {
    $r = AssistantGuard::sanitize([
        'reply' => 'Coba ini ya.',
        'product_ids' => [1, 2, 99, '3', 4],
        'confidence' => 'tinggi',
        'needs_practitioner' => false,
    ], [1 => 'umumnya_aman', 2 => 'hindari', 3 => 'umumnya_aman', 4 => 'umumnya_aman', 5 => null], true);

    expect($r['product_ids'])->toBe([1, 3, 4])
        ->and($r['needs_practitioner'])->toBeFalse();
});

test('keyakinan rendah atau di luar cakupan selalu dirujuk ke praktisi tanpa produk', function () {
    $low = AssistantGuard::sanitize(['reply' => 'Mungkin ini.', 'product_ids' => [1], 'confidence' => 'rendah'], [1 => null], false);
    $out = AssistantGuard::sanitize(['reply' => 'x', 'product_ids' => [1], 'confidence' => 'tinggi', 'out_of_scope' => true], [1 => null], false);
    $none = AssistantGuard::sanitize(['reply' => 'x', 'product_ids' => [], 'confidence' => 'tinggi'], [1 => null], false);

    expect($low['product_ids'])->toBe([])->and($low['needs_practitioner'])->toBeTrue()
        ->and($out['product_ids'])->toBe([])->and($out['needs_practitioner'])->toBeTrue()
        ->and($none['needs_practitioner'])->toBeTrue()
        ->and($none['practitioner_type'])->toBe('balian');
});

test('produk hati-hati untuk kondisi pengguna memaksa saran ke apoteker', function () {
    $r = AssistantGuard::sanitize(['reply' => 'x', 'product_ids' => [7], 'confidence' => 'tinggi'], [7 => 'hati_hati'], true);

    expect($r['product_ids'])->toBe([7])
        ->and($r['needs_practitioner'])->toBeTrue()
        ->and($r['practitioner_type'])->toBe('apoteker');
});

test('jawaban AI yang rusak tetap menghasilkan respons aman', function () {
    $r = AssistantGuard::sanitize(['product_ids' => 'bukan-list', 'confidence' => 'yakin'], [1 => null], false);

    expect($r['product_ids'])->toBe([])
        ->and($r['needs_practitioner'])->toBeTrue()
        ->and($r['reply'] !== '')->toBeTrue();
});

test('contoh label booth menghasilkan tiga warna hasil yang berbeda', function () {
    $verdicts = [];
    foreach (WellnessData::load()->samples() as $s) {
        $verdicts[$s['key']] = EngineFixture::engine()->run($s['fields'])['verdict'];
    }

    expect($verdicts['terverifikasi'])->toBe('terverifikasi')
        ->and(in_array($verdicts['klaim_berlebihan'], ['belum_terverifikasi', 'perlu_ditinjau'], true))->toBeTrue()
        ->and($verdicts['ilegal'])->toBe('berisiko');
});
