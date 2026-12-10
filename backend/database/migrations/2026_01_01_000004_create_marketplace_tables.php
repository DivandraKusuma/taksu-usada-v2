<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('products', function (Blueprint $table) {
            $table->id();
            $table->foreignId('umkm_profile_id')->constrained()->cascadeOnDelete();
            $table->foreignId('category_id')->nullable()->constrained()->nullOnDelete();
            $table->string('name');
            $table->string('slug')->unique();
            $table->text('description')->nullable();
            $table->unsignedInteger('price');
            $table->unsignedInteger('stock')->default(0);
            $table->json('images')->nullable();

            // Data label/kemasan yang diperiksa Cek Dulu
            $table->string('nie', 30)->nullable()->index();
            $table->string('product_type', 20)->nullable();
            $table->json('composition')->nullable();
            $table->text('claims')->nullable();
            $table->text('usage_instructions')->nullable();
            $table->text('warnings')->nullable();
            $table->string('netto', 50)->nullable();
            $table->string('manufacturer_address')->nullable();
            $table->string('expiry', 50)->nullable();
            $table->string('batch', 50)->nullable();
            $table->string('route', 10)->default('oral'); // oral | topikal
            $table->string('evidence_level', 20)->nullable(); // empiris | praklinik | klinik

            // Indikator dampak lokal
            $table->unsignedTinyInteger('local_ingredient_pct')->nullable();
            $table->string('local_impact_note')->nullable();

            // draft | pending_review | published | rejected | suspended
            $table->string('status', 20)->default('draft')->index();
            $table->text('admin_note')->nullable();
            $table->decimal('trust_score', 4, 3)->nullable()->index();
            $table->string('verdict', 30)->nullable();
            $table->unsignedBigInteger('latest_verification_id')->nullable();
            $table->timestamp('published_at')->nullable();
            $table->unsignedInteger('sold_count')->default(0);
            $table->timestamps();
        });

        Schema::create('herb_product', function (Blueprint $table) {
            $table->foreignId('product_id')->constrained()->cascadeOnDelete();
            $table->foreignId('herb_id')->constrained()->cascadeOnDelete();
            $table->primary(['product_id', 'herb_id']);
        });

        // Hasil Cek Dulu (pengajuan UMKM, pindai luar platform, pemeriksaan ulang)
        Schema::create('verifications', function (Blueprint $table) {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('product_id')->nullable()->constrained()->nullOnDelete();
            $table->string('source', 20); // submission | external_scan | precheck | recheck
            $table->string('image_path')->nullable();
            $table->string('extraction_method', 10)->default('manual'); // ai | manual
            $table->decimal('extraction_confidence', 4, 3)->nullable();
            $table->string('product_name')->nullable();
            $table->string('nie', 30)->nullable();
            $table->string('nie_status', 20)->nullable();
            $table->decimal('score_l', 4, 3)->nullable();
            $table->decimal('score_k', 4, 3)->nullable();
            $table->decimal('score_p', 4, 3)->nullable();
            $table->decimal('trust_score', 4, 3)->nullable();
            $table->string('trust_level', 10)->nullable();
            $table->string('verdict', 30)->index();
            $table->string('safety_overall', 20)->nullable();
            $table->json('conditions')->nullable();
            $table->json('result');
            $table->timestamps();
        });

        // Antrean kurasi: produk baru hasil pindai, umpan balik, laporan keamanan
        Schema::create('curation_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('verification_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('product_id')->nullable()->constrained()->nullOnDelete();
            $table->string('type', 30); // unknown_product | feedback | safety_report | claim_report
            $table->string('title');
            $table->text('message')->nullable();
            $table->string('status', 20)->default('open')->index(); // open | resolved | dismissed
            $table->foreignId('resolved_by')->nullable()->constrained('users')->nullOnDelete();
            $table->text('resolution_note')->nullable();
            $table->timestamp('resolved_at')->nullable();
            $table->timestamps();
        });

        // Satu checkout dipecah menjadi satu pesanan per UMKM
        Schema::create('orders', function (Blueprint $table) {
            $table->id();
            $table->string('code', 30)->unique();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('umkm_profile_id')->constrained()->cascadeOnDelete();
            // pending_payment | paid | processing | shipped | completed | cancelled
            $table->string('status', 20)->default('pending_payment')->index();
            $table->unsignedInteger('subtotal');
            $table->unsignedInteger('shipping_fee')->default(0);
            $table->unsignedInteger('total');
            $table->unsignedInteger('commission')->default(0);
            $table->string('recipient_name');
            $table->string('phone', 30);
            $table->text('address');
            $table->string('city', 100);
            $table->string('postal_code', 10)->nullable();
            $table->text('notes')->nullable();
            $table->string('payment_method', 30)->default('simulasi');
            $table->string('tracking_number', 50)->nullable();
            $table->timestamp('paid_at')->nullable();
            $table->timestamp('shipped_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->timestamp('cancelled_at')->nullable();
            $table->timestamps();
        });

        Schema::create('order_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->foreignId('product_id')->nullable()->constrained()->nullOnDelete();
            $table->string('product_name');
            $table->unsignedInteger('price');
            $table->unsignedInteger('quantity');
            $table->unsignedInteger('subtotal');
            $table->timestamps();
        });

        Schema::create('consultations', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('practitioner_id')->constrained()->cascadeOnDelete();
            $table->foreignId('verification_id')->nullable()->constrained()->nullOnDelete();
            $table->dateTime('scheduled_at');
            $table->string('mode', 10)->default('online'); // online | offline
            $table->text('complaint');
            // requested | accepted | rejected | completed | cancelled
            $table->string('status', 20)->default('requested')->index();
            $table->unsignedInteger('fee')->default(0);
            $table->json('summary')->nullable(); // ringkasan Cek Dulu & Cek Aman yang diteruskan
            $table->text('practitioner_note')->nullable();
            $table->timestamp('responded_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('consultations');
        Schema::dropIfExists('order_items');
        Schema::dropIfExists('orders');
        Schema::dropIfExists('curation_items');
        Schema::dropIfExists('verifications');
        Schema::dropIfExists('herb_product');
        Schema::dropIfExists('products');
    }
};
