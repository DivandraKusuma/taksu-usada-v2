<?php

use Illuminate\Support\Facades\Route;

Route::get('/', fn () => response()->json([
    'app' => 'Taksu Usada API',
    'description' => 'Marketplace herbal Usada Bali dengan verifikator Cek Dulu terintegrasi.',
    'api' => url('/api'),
    'health' => url('/api/health'),
]));
