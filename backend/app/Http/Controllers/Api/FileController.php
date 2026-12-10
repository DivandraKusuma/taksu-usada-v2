<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Support\Facades\Storage;

/**
 * Sajikan file di disk "public" melalui pipeline API sehingga respons
 * membawa header CORS. File statis (symlink /storage/*) di-serve langsung
 * oleh server dan melewati middleware; rute ini memastikannya ikut aturan
 * CORS yang sama dengan /api/*.
 */
class FileController extends Controller
{
    public function __invoke(string $path)
    {
        $path = ltrim($path, '/');

        if (! Storage::disk('public')->exists($path)) {
            abort(404, 'File tidak ditemukan.');
        }

        return Storage::disk('public')->response($path);
    }
}
