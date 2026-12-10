<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('categories', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('slug')->unique();
            $table->string('icon', 50)->nullable();
            $table->text('description')->nullable();
            $table->timestamps();
        });

        Schema::create('herbs', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('slug')->unique();
            $table->string('latin_name')->nullable();
            $table->string('local_name')->nullable();
            $table->json('aliases')->nullable();
            $table->string('part_used')->nullable();
            $table->timestamps();
        });

        Schema::create('conditions', function (Blueprint $table) {
            $table->id();
            $table->string('code', 50)->unique();
            $table->string('name');
            $table->string('group', 30)->default('obat_rutin'); // obat_rutin | kehamilan | organ
            $table->text('description')->nullable();
            $table->timestamps();
        });

        // Matriks keamanan tanaman × kondisi (Cek Aman)
        Schema::create('safety_entries', function (Blueprint $table) {
            $table->id();
            $table->foreignId('herb_id')->constrained()->cascadeOnDelete();
            $table->foreignId('condition_id')->constrained()->cascadeOnDelete();
            $table->string('status', 20); // hindari | hati_hati | umumnya_aman
            $table->text('note')->nullable();
            $table->text('source');
            $table->string('source_url')->nullable();
            $table->boolean('is_draft')->default(true);
            $table->string('validated_by')->nullable();
            $table->timestamp('validated_at')->nullable();
            $table->timestamps();
            $table->unique(['herb_id', 'condition_id']);
        });

        // Basis data produk yang diverifikasi admin melalui laman resmi Cek BPOM
        Schema::create('registry_entries', function (Blueprint $table) {
            $table->id();
            $table->string('nie', 30)->unique(); // dinormalisasi, contoh TR213000101
            $table->string('product_name');
            $table->string('manufacturer')->nullable();
            $table->string('product_type', 20)->nullable(); // jamu | oht | fitofarmaka
            $table->date('valid_until')->nullable();
            $table->string('source_url')->nullable();
            $table->text('notes')->nullable();
            $table->foreignId('verified_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('verified_at')->nullable();
            $table->timestamps();
        });

        // Daftar produk ilegal yang diumumkan BPOM
        Schema::create('illegal_products', function (Blueprint $table) {
            $table->id();
            $table->string('product_name');
            $table->string('normalized_name')->index();
            $table->string('nie', 30)->nullable()->index();
            $table->string('manufacturer')->nullable();
            $table->text('reason');
            $table->string('announcement_ref')->nullable();
            $table->date('announced_at')->nullable();
            $table->string('source_url')->nullable();
            $table->timestamps();
        });

        // Aturan klaim dari Pedoman Klaim Khasiat Obat Bahan Alam
        Schema::create('claim_rules', function (Blueprint $table) {
            $table->id();
            $table->string('phrase');
            $table->string('match_type', 10)->default('contains'); // contains | regex
            $table->json('applies_to')->nullable(); // null = semua kategori
            $table->string('severity', 10)->default('sedang'); // tinggi | sedang | rendah
            $table->text('message');
            $table->string('reference')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        // Edukasi Usada Bali tiga lapis
        Schema::create('articles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('herb_id')->nullable()->constrained()->nullOnDelete();
            $table->string('title');
            $table->string('slug')->unique();
            $table->string('category', 100)->nullable()->index();
            $table->string('image')->nullable();
            $table->text('summary')->nullable();
            $table->longText('traditional_text')->nullable();
            $table->string('traditional_source')->nullable();
            $table->longText('scientific_text')->nullable();
            $table->json('scientific_refs')->nullable();
            $table->longText('safety_text')->nullable();
            $table->boolean('is_published')->default(true)->index();
            $table->unsignedInteger('views_count')->default(0);
            $table->timestamp('published_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('articles');
        Schema::dropIfExists('claim_rules');
        Schema::dropIfExists('illegal_products');
        Schema::dropIfExists('registry_entries');
        Schema::dropIfExists('safety_entries');
        Schema::dropIfExists('conditions');
        Schema::dropIfExists('herbs');
        Schema::dropIfExists('categories');
    }
};
