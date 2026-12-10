<?php

namespace App\Support;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

final class Media
{
    /** URL publik untuk path di disk "public" (atau URL penuh apa adanya). */
    public static function url(?string $path): ?string
    {
        if (! $path) {
            return null;
        }
        if (str_starts_with($path, 'http://') || str_starts_with($path, 'https://')) {
            return $path;
        }

        // Lewat rute API (bukan /storage/* statis) agar respons membawa header
        // CORS saat aplikasi web mengambil gambar lintas-origin (dev server).
        return rtrim((string) config('app.url'), '/').'/api/files/'.ltrim($path, '/');
    }

    /** Kebalikan url(): "http://host/api/files/products/a.jpg" → "products/a.jpg". */
    public static function pathFromUrl(string $value): string
    {
        foreach (['/api/files/', '/storage/'] as $marker) {
            $pos = strpos($value, $marker);
            if ($pos !== false && (str_starts_with($value, 'http://') || str_starts_with($value, 'https://'))) {
                return substr($value, $pos + strlen($marker));
            }
        }

        return ltrim($value, '/');
    }

    public static function store(UploadedFile $file, string $dir): string
    {
        return $file->store($dir, 'public');
    }

    public static function delete(?string $path): void
    {
        if ($path && ! str_starts_with($path, 'http') && Storage::disk('public')->exists($path)) {
            Storage::disk('public')->delete($path);
        }
    }
}
