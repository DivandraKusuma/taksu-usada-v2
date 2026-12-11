<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;

class CorsForStorage
{
    public function handle(Request $request, Closure $next)
    {
        $response = $next($request);

        // Hanya untuk file di storage/public (gambar produk)
        if ($request->is('storage/*')) {
            $response->headers->set('Access-Control-Allow-Origin', '*');
            $response->headers->set('Access-Control-Allow-Methods', 'GET, OPTIONS');
            $response->headers->set('Access-Control-Allow-Headers', '*');
            $response->headers->set('Access-Control-Max-Age', '86400');
        }

        return $response;
    }
}
