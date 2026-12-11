<?php

use App\Http\Controllers\Api\Admin\AdminCurationController;
use App\Http\Controllers\Api\Admin\AdminDashboardController;
use App\Http\Controllers\Api\Admin\AdminPartnerController;
use App\Http\Controllers\Api\Admin\AdminProductController;
use App\Http\Controllers\Api\Admin\KnowledgeBaseController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CatalogController;
use App\Http\Controllers\Api\CekDuluController;
use App\Http\Controllers\Api\ConsultationController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\Practitioner\PractitionerController;
use App\Http\Controllers\Api\Umkm\UmkmController;
use App\Http\Controllers\Api\WellnessController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API Taksu Usada  (prefiks otomatis: /api)
|--------------------------------------------------------------------------
| Format respons: { success, message, data, meta? }
*/

Route::get('/files/{path}', function (\Illuminate\Http\Request $request, $path) {
    $fullPath = storage_path('app/public/' . $path);
    if (! file_exists($fullPath)) {
        abort(404, 'File not found');
    }

    $mime = mime_content_type($fullPath) ?: 'application/octet-stream';
    $headers = [
        'Content-Type' => $mime,
        'Access-Control-Allow-Origin' => '*',
        'Access-Control-Allow-Methods' => 'GET, OPTIONS',
        'Access-Control-Allow-Headers' => '*',
        'Cache-Control' => 'public, max-age=86400',
    ];

    return response()->file($fullPath, $headers);
})->where('path', '.*');

Route::get('/health', fn () => response()->json(['success' => true, 'message' => 'OK', 'data' => ['time' => now()->toIso8601String()]]));

// ===== Autentikasi =====
Route::prefix('auth')->group(function () {
    Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
    Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1');
});

// ===== Publik: marketplace, edukasi, direktori praktisi =====
Route::get('/categories', [CatalogController::class, 'categories']);
Route::get('/conditions', [CatalogController::class, 'conditions']);
Route::get('/products', [CatalogController::class, 'products']);
Route::get('/products/{idOrSlug}', [CatalogController::class, 'product']);
Route::get('/herbs', [CatalogController::class, 'herbs']);
Route::get('/herbs/{slug}', [CatalogController::class, 'herb']);
Route::get('/articles', [CatalogController::class, 'articles']);
Route::get('/article-categories', [CatalogController::class, 'articleCategories']);
Route::get('/articles/{slug}', [CatalogController::class, 'article']);
Route::get('/practitioners', [CatalogController::class, 'practitioners']);
Route::get('/practitioners/{id}', [CatalogController::class, 'practitioner'])->whereNumber('id');

// ===== Cek Dulu (gratis, boleh tanpa login) =====
Route::prefix('cek-dulu')->group(function () {
    Route::get('/status', [CekDuluController::class, 'status']);
    Route::post('/extract', [CekDuluController::class, 'extract'])->middleware('throttle:10,1');
    Route::post('/verify', [CekDuluController::class, 'verify'])->middleware('throttle:30,1');
    Route::post('/cek-aman', [CekDuluController::class, 'cekAman'])->middleware('throttle:60,1');
    Route::get('/result/{uuid}', [CekDuluController::class, 'show'])->whereUuid('uuid');
    Route::get('/samples', [CekDuluController::class, 'samples']);
});

// ===== Wellness: Peta Tubuh & Asisten Usada (gratis, boleh tanpa login) =====
Route::get('/wellness/body-map', [WellnessController::class, 'bodyMap']);
Route::get('/wellness/topics/{id}', [WellnessController::class, 'topic'])->where('id', '[a-z_]+');
Route::post('/assistant/chat', [WellnessController::class, 'chat'])->middleware('throttle:30,1');

// ===== Pengguna masuk =====
Route::middleware('auth:sanctum')->group(function () {
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::get('/me', [AuthController::class, 'me']);
    Route::put('/me', [AuthController::class, 'updateMe']);
    Route::put('/me/password', [AuthController::class, 'changePassword']);

    Route::get('/cek-dulu/history', [CekDuluController::class, 'history']);
    Route::post('/feedback', [CekDuluController::class, 'feedback']);

    Route::prefix('orders')->middleware('role:user')->group(function () {
        Route::get('/', [OrderController::class, 'index']);
        Route::post('/', [OrderController::class, 'store']);
        Route::get('/{id}', [OrderController::class, 'show'])->whereNumber('id');
        Route::post('/{id}/pay', [OrderController::class, 'pay'])->whereNumber('id');
        Route::post('/{id}/cancel', [OrderController::class, 'cancel'])->whereNumber('id');
        Route::post('/{id}/complete', [OrderController::class, 'complete'])->whereNumber('id');
    });

    Route::prefix('consultations')->middleware('role:user')->group(function () {
        Route::get('/', [ConsultationController::class, 'index']);
        Route::post('/', [ConsultationController::class, 'store']);
        Route::get('/{id}', [ConsultationController::class, 'show'])->whereNumber('id');
        Route::post('/{id}/cancel', [ConsultationController::class, 'cancel'])->whereNumber('id');
    });

    // ===== Panel UMKM =====
    Route::prefix('umkm')->middleware('role:umkm')->group(function () {
        Route::get('/profile', [UmkmController::class, 'showProfile']);
        Route::post('/profile', [UmkmController::class, 'updateProfile']);
        Route::get('/dashboard', [UmkmController::class, 'dashboard']);
        Route::get('/products', [UmkmController::class, 'products']);
        Route::post('/products', [UmkmController::class, 'storeProduct']);
        Route::post('/products/precheck', [UmkmController::class, 'precheck']);
        Route::get('/products/{id}', [UmkmController::class, 'product'])->whereNumber('id');
        Route::post('/products/{id}', [UmkmController::class, 'updateProduct'])->whereNumber('id');
        Route::delete('/products/{id}', [UmkmController::class, 'destroyProduct'])->whereNumber('id');
        Route::post('/products/{id}/submit', [UmkmController::class, 'submit'])->whereNumber('id');
        Route::get('/orders', [UmkmController::class, 'orders']);
        Route::post('/orders/{id}/status', [UmkmController::class, 'updateOrder'])->whereNumber('id');
    });

    // ===== Panel praktisi =====
    Route::prefix('practitioner')->middleware('role:practitioner')->group(function () {
        Route::get('/profile', [PractitionerController::class, 'show']);
        Route::post('/profile', [PractitionerController::class, 'update']);
        Route::get('/consultations', [PractitionerController::class, 'consultations']);
        Route::post('/consultations/{id}/respond', [PractitionerController::class, 'respond'])->whereNumber('id');
        Route::post('/consultations/{id}/complete', [PractitionerController::class, 'complete'])->whereNumber('id');
    });

    // ===== Panel admin kurasi =====
    Route::prefix('admin')->middleware('role:admin')->group(function () {
        Route::get('/dashboard', AdminDashboardController::class);
        Route::post('/reverify-all', [AdminDashboardController::class, 'reverifyAll']);

        Route::get('/umkm', [AdminPartnerController::class, 'umkm']);
        Route::post('/umkm/{id}/verify', [AdminPartnerController::class, 'verifyUmkm'])->whereNumber('id');
        Route::get('/practitioners', [AdminPartnerController::class, 'practitioners']);
        Route::post('/practitioners/{id}/verify', [AdminPartnerController::class, 'verifyPractitioner'])->whereNumber('id');

        Route::get('/products', [AdminProductController::class, 'index']);
        Route::get('/products/{id}', [AdminProductController::class, 'show'])->whereNumber('id');
        Route::post('/products/{id}/reverify', [AdminProductController::class, 'reverify'])->whereNumber('id');
        Route::post('/products/{id}/decision', [AdminProductController::class, 'decide'])->whereNumber('id');

        Route::get('/safety-matrix', [KnowledgeBaseController::class, 'safetyMatrix']);
        Route::post('/safety-matrix', [KnowledgeBaseController::class, 'upsertSafety']);

        Route::get('/kb/{resource}', [KnowledgeBaseController::class, 'index']);
        Route::post('/kb/{resource}', [KnowledgeBaseController::class, 'store']);
        Route::get('/kb/{resource}/{id}', [KnowledgeBaseController::class, 'show'])->whereNumber('id');
        Route::post('/kb/{resource}/{id}', [KnowledgeBaseController::class, 'update'])->whereNumber('id');
        Route::delete('/kb/{resource}/{id}', [KnowledgeBaseController::class, 'destroy'])->whereNumber('id');

        Route::get('/curation', [AdminCurationController::class, 'index']);
        Route::post('/curation/{id}', [AdminCurationController::class, 'resolve'])->whereNumber('id');
        Route::get('/orders', [AdminCurationController::class, 'orders']);
    });
});
