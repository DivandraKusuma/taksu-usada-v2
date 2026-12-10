<?php

use App\Services\VerificationService;
use Illuminate\Support\Facades\Artisan;

// php artisan taksu:reverify — terapkan ulang basis pengetahuan terbaru ke semua produk aktif.
Artisan::command('taksu:reverify', function (VerificationService $verifier) {
    $summary = $verifier->reverifyAll();
    $this->info("Diperiksa: {$summary['checked']} | berubah: {$summary['changed']} | ditangguhkan: {$summary['suspended']}");
})->purpose('Periksa ulang semua produk dengan verifikator Cek Dulu');
