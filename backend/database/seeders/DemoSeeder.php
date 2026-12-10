<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\IllegalProduct;
use App\Models\Practitioner;
use App\Models\Product;
use App\Models\RegistryEntry;
use App\Models\UmkmProfile;
use App\Models\User;
use App\Services\VerificationService;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Storage;

/**
 * DATA DEMO untuk uji coba. Semua akun memakai kata sandi "password" — GANTI sebelum produksi.
 * NIE, daftar ilegal, UMKM, dan praktisi di sini adalah contoh, bukan data resmi BPOM.
 */
class DemoSeeder extends Seeder
{
    public function run(): void
    {
        $kb = require database_path('data/knowledge_base.php');

        $admin = User::updateOrCreate(['email' => 'admin@taksuusada.id'], [
            'name' => 'Admin Kurasi', 'password' => 'password', 'role' => 'admin',
        ]);

        User::updateOrCreate(['email' => 'user@taksuusada.id'], [
            'name' => 'Ni Kadek Ayu', 'password' => 'password', 'role' => 'user', 'phone' => '081234567890',
            'conditions' => ['kehamilan'],
        ]);

        foreach ($kb['registry'] as $r) {
            $entry = new RegistryEntry($r + ['verified_by' => $admin->id, 'verified_at' => now(),
                'notes' => 'DATA DEMO — ganti dengan data yang dicek di Cek BPOM.', 'source_url' => config('taksu.cek_bpom_url')]);
            RegistryEntry::updateOrCreate(['nie' => $entry->nie], $entry->getAttributes());
        }

        foreach ($kb['illegal'] as $i) {
            IllegalProduct::updateOrCreate(['product_name' => $i['product_name']], $i);
        }

        $profiles = [];
        foreach ($kb['umkm'] as $u) {
            $user = User::updateOrCreate(['email' => $u['email']], [
                'name' => $u['owner_name'], 'password' => 'password', 'role' => 'umkm',
            ]);
            $profiles[] = UmkmProfile::updateOrCreate(['user_id' => $user->id], [
                'business_name' => $u['business_name'], 'owner_name' => $u['owner_name'], 'city' => $u['city'],
                'address' => $u['address'], 'status' => 'verified', 'verified_at' => now(),
                'description' => 'UMKM herbal lokal Bali (data demo).',
            ]);
        }

        foreach ($kb['practitioners'] as $p) {
            $user = User::updateOrCreate(['email' => $p['email']], [
                'name' => $p['name'], 'password' => 'password', 'role' => 'practitioner',
            ]);
            $data = $p;
            unset($data['email']);
            Practitioner::updateOrCreate(['user_id' => $user->id], $data + [
                'available_days' => ['Senin', 'Rabu', 'Jumat'], 'available_hours' => '09.00–15.00',
                'status' => 'verified', 'verified_at' => now(),
            ]);
        }

        $categories = Category::pluck('id', 'slug');
        $verifier = app(VerificationService::class);

        foreach ($kb['products'] as $p) {
            $profile = $profiles[$p['umkm_index']];
            $image = $p['image'] ?? null;
            $path = null;
            if ($image && is_file(database_path('data/images/'.$image))) {
                $path = 'products/demo-'.$image;
                Storage::disk('public')->put($path, file_get_contents(database_path('data/images/'.$image)));
            }

            $data = $p;
            unset($data['umkm_index'], $data['category'], $data['image']);

            $product = Product::updateOrCreate(
                ['umkm_profile_id' => $profile->id, 'name' => $p['name']],
                $data + [
                    'category_id' => $categories[$p['category']] ?? null,
                    'images' => $path ? [$path] : [],
                    'status' => 'pending_review',
                ]
            );

            $verification = $verifier->verifyProduct($product, 'submission', $admin);
            if ($verification->verdict === 'terverifikasi') {
                $product->update(['status' => 'published', 'published_at' => now()]);
            }
        }
    }
}
