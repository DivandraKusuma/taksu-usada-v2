<?php

use Database\Seeders\DatabaseSeeder;
use Illuminate\Support\Facades\Http;

beforeEach(function () {
    $this->seed(DatabaseSeeder::class);
    config(['taksu.ai.driver' => 'gemini', 'taksu.ai.gemini.api_key' => null]);
});

test('peta tubuh memuat zona dan topik', function () {
    $this->getJson('/api/wellness/body-map')
        ->assertOk()
        ->assertJsonPath('data.zones.0.id', 'kepala')
        ->assertJsonStructure(['data' => ['zones' => [['id', 'label', 'side', 'topics']], 'topics' => [['id', 'label', 'icon', 'summary']]]]);
});

test('detail topik menyembunyikan produk yang harus dihindari saat hamil', function () {
    $res = $this->getJson('/api/wellness/topics/pegal_linu?conditions=kehamilan')->assertOk();

    $shown = collect($res->json('data.products'))->pluck('name');
    $hidden = collect($res->json('data.hidden_products'))->pluck('name');

    expect($hidden)->toContain('Minyak Usada Sereh')
        ->and($shown)->not->toContain('Minyak Usada Sereh')
        ->and(collect($res->json('data.herbs'))->firstWhere('slug', 'sereh')['safety']['status'])->toBe('hindari');
});

test('asisten tanpa AI memakai aturan dan merekomendasikan katalog', function () {
    $res = $this->postJson('/api/assistant/chat', ['message' => 'badan pegal habis kerja'])->assertOk();

    expect($res->json('data.type'))->toBe('jawaban')
        ->and($res->json('data.source'))->toBe('aturan')
        ->and($res->json('data.topic.id'))->toBe('pegal_linu')
        ->and(collect($res->json('data.products'))->pluck('name'))->toContain('Boreh Usada Hangat');
});

test('kondisi yang disebut di pesan ikut menyaring produk', function () {
    $res = $this->postJson('/api/assistant/chat', ['message' => 'saya sedang hamil, badan pegal'])->assertOk();

    expect($res->json('data.detected_conditions'))->toBe(['kehamilan'])
        ->and(collect($res->json('data.products'))->pluck('name'))->not->toContain('Minyak Usada Sereh');
});

test('asisten berhenti dan mengarahkan ke darurat saat ada tanda bahaya', function () {
    $this->postJson('/api/assistant/chat', ['message' => 'dada saya nyeri dan sesak'])
        ->assertOk()
        ->assertJsonPath('data.type', 'darurat')
        ->assertJsonPath('data.products', [])
        ->assertJsonPath('data.emergency_number', '119');
});

test('keluhan tanpa produk katalog dirujuk ke praktisi', function () {
    $res = $this->postJson('/api/assistant/chat', ['topic' => 'sulit_tidur'])->assertOk();

    expect($res->json('data.practitioner.needed'))->toBeTrue()
        ->and(count($res->json('data.practitioners')))->toBeGreaterThan(0);
});

test('jawaban AI disaring: produk di luar katalog dibuang', function () {
    config(['taksu.ai.gemini.api_key' => 'uji']);
    $boreh = \App\Models\Product::where('name', 'Boreh Usada Hangat')->first();

    Http::fake(['generativelanguage.googleapis.com/*' => Http::response([
        'candidates' => [['content' => ['parts' => [['text' => json_encode([
            'reply' => 'Boreh hangat bisa membantu.',
            'topic_id' => 'pegal_linu',
            'product_ids' => [$boreh->id, 999999],
            'confidence' => 'tinggi',
            'needs_practitioner' => false,
            'out_of_scope' => false,
            'quick_replies' => ['Cara pakainya?'],
        ])]]]]],
    ])]);

    $res = $this->postJson('/api/assistant/chat', ['message' => 'pegal di punggung'])->assertOk();

    expect($res->json('data.source'))->toBe('ai')
        ->and(collect($res->json('data.products'))->pluck('id')->all())->toBe([$boreh->id]);
});

test('contoh label booth tersedia', function () {
    $this->getJson('/api/cek-dulu/samples')->assertOk()->assertJsonCount(3, 'data');
});
