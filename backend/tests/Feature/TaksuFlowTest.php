<?php

use App\Models\Practitioner;
use App\Models\Product;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    Storage::fake('public');
    $this->seed(DatabaseSeeder::class);
});

test('produk demo tayang dengan Trust Score', function () {
    $res = $this->getJson('/api/products')->assertOk();

    expect($res->json('meta.total'))->toBe(5);
    expect($res->json('data.0.trust_score'))->toEqual(1.0);
});

test('detail produk memuat hasil Cek Dulu dan Cek Aman', function () {
    $product = Product::where('name', 'Jamu Kunyit Asam Taksu')->first();

    $this->getJson("/api/products/{$product->slug}?conditions=kehamilan,antikoagulan")
        ->assertOk()
        ->assertJsonPath('data.verification.verdict', 'terverifikasi')
        ->assertJsonPath('data.safety.overall', 'hati_hati');
});

test('filter Cek Aman menyembunyikan produk berisiko', function () {
    $names = collect($this->getJson('/api/products?safe_for=kehamilan')->json('data'))->pluck('name');

    expect($names)->not->toContain('Minyak Usada Sereh')   // sereh: hindari saat hamil
        ->and($names)->toContain('Loloh Cemcem Lestari');
});

test('tamu dapat Cek Dulu produk luar platform dan produk masuk antrean kurasi', function () {
    $this->postJson('/api/cek-dulu/verify', [
        'name' => 'Jamu Pegal Luar',
        'nie' => 'POM TR 123123123',
        'composition' => 'Sambiloto 50%, Jahe 50%',
        'claims' => 'Menyembuhkan rematik 100% sembuh',
        'conditions' => ['kehamilan'],
    ])->assertOk()
        ->assertJsonPath('data.verdict', 'belum_terverifikasi')
        ->assertJsonPath('data.trust_score', null)
        ->assertJsonPath('data.result.safety.overall', 'hindari');

    $this->assertDatabaseHas('curation_items', ['type' => 'unknown_product']);
});

test('alur UMKM: draf → ajukan (Cek Dulu otomatis) → admin catat NIE → tayang', function () {
    $umkmUser = User::where('email', 'umkm@taksuusada.id')->first();
    Sanctum::actingAs($umkmUser);

    $create = $this->post('/api/umkm/products', [
        'name' => 'Loloh Daun Sirih Baru',
        'price' => 20000,
        'stock' => 10,
        'nie' => 'POM TR 213000999',
        'product_type' => 'jamu',
        'composition' => json_encode(['Daun cemcem 50%', 'Kunyit 50%']),
        'claims' => 'Membantu memelihara kesehatan pencernaan.',
        'usage_instructions' => 'Minum 1 botol sehari.',
        'warnings' => 'Simpan dingin.',
        'netto' => '250 ml',
        'manufacturer_address' => 'Bangli',
        'expiry' => '12/2027',
        'batch' => 'X1',
        'images' => [UploadedFile::fake()->image('loloh.jpg')],
    ], ['Accept' => 'application/json'])->assertCreated();

    $id = $create->json('data.id');

    $this->postJson("/api/umkm/products/{$id}/submit")
        ->assertOk()
        ->assertJsonPath('data.verification.verdict', 'belum_terverifikasi');

    $admin = User::where('email', 'admin@taksuusada.id')->first();
    Sanctum::actingAs($admin);

    // Tanpa registri: ditolak
    $this->postJson("/api/admin/products/{$id}/decision", ['action' => 'approve'])->assertStatus(422);

    // Admin mencatat NIE setelah mengecek Cek BPOM
    $this->postJson("/api/admin/products/{$id}/decision", [
        'action' => 'approve',
        'register' => ['product_name' => 'Loloh Daun Sirih Baru'],
    ])->assertOk();

    expect(Product::find($id)->status)->toBe('published')
        ->and(Product::find($id)->trust_score)->toEqual(1.0);
});

test('alur pesanan: checkout → bayar simulasi → UMKM kirim → selesai', function () {
    $user = User::where('email', 'user@taksuusada.id')->first();
    Sanctum::actingAs($user);
    $product = Product::published()->first();
    $stock = $product->stock;

    $res = $this->postJson('/api/orders', [
        'items' => [['product_id' => $product->id, 'quantity' => 2]],
        'recipient_name' => 'Ayu', 'phone' => '0812', 'address' => 'Jl. Test', 'city' => 'Denpasar',
    ])->assertCreated();

    $orderId = $res->json('data.orders.0.id');
    expect($product->fresh()->stock)->toBe($stock - 2);

    $this->postJson("/api/orders/{$orderId}/pay")->assertOk()->assertJsonPath('data.status', 'paid');

    Sanctum::actingAs($product->umkm->user);
    $this->postJson("/api/umkm/orders/{$orderId}/status", ['status' => 'processing'])->assertOk();
    $this->postJson("/api/umkm/orders/{$orderId}/status", ['status' => 'shipped', 'tracking_number' => 'JNE1'])->assertOk();

    Sanctum::actingAs($user);
    $this->postJson("/api/orders/{$orderId}/complete")->assertOk()->assertJsonPath('data.status', 'completed');
});

test('konsultasi meneruskan ringkasan Cek Dulu ke praktisi', function () {
    $user = User::where('email', 'user@taksuusada.id')->first();
    Sanctum::actingAs($user);

    $uuid = $this->postJson('/api/cek-dulu/verify', [
        'name' => 'Jamu Kunyit Asam Taksu', 'nie' => 'POM TR 213000102', 'composition' => 'Kunyit, Asam jawa',
    ])->json('data.uuid');

    $practitioner = Practitioner::verified()->first();
    $this->postJson('/api/consultations', [
        'practitioner_id' => $practitioner->id,
        'scheduled_at' => now()->addDay()->toIso8601String(),
        'mode' => 'online',
        'complaint' => 'Apakah aman diminum saat hamil trimester dua?',
        'verification_uuid' => $uuid,
    ])->assertCreated()
        ->assertJsonPath('data.summary.cek_dulu.product_name', 'Jamu Kunyit Asam Taksu');

    Sanctum::actingAs($practitioner->user);
    $list = $this->getJson('/api/practitioner/consultations')->assertOk();
    $cid = $list->json('data.0.id');
    $this->postJson("/api/practitioner/consultations/{$cid}/respond", ['action' => 'accept'])->assertOk();
    $this->postJson("/api/practitioner/consultations/{$cid}/complete", ['note' => 'Boleh dalam jumlah makanan.'])->assertOk();
});

test('peran dibatasi', function () {
    Sanctum::actingAs(User::where('email', 'user@taksuusada.id')->first());
    $this->getJson('/api/admin/dashboard')->assertForbidden();
    $this->getJson('/api/umkm/products')->assertForbidden();
});

test('produk tayang yang masuk daftar ilegal ditangguhkan saat pemeriksaan ulang', function () {
    $product = Product::where('name', 'Loloh Cemcem Lestari')->first();
    Sanctum::actingAs(User::where('email', 'admin@taksuusada.id')->first());

    $this->postJson('/api/admin/kb/illegal-products', [
        'product_name' => 'Tiruan', 'nie' => $product->nie, 'reason' => 'NIE dipalsukan (uji)',
    ])->assertCreated();

    $this->postJson('/api/admin/reverify-all')->assertOk();

    expect($product->fresh()->status)->toBe('suspended');
});
