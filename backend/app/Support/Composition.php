<?php

namespace App\Support;

use App\Verification\HerbMatcher;

final class Composition
{
    /** Komposisi boleh berupa array, JSON string, atau teks bebas (dipisah koma/baris). */
    public static function normalize(mixed $value): array
    {
        if (is_string($value)) {
            $decoded = json_decode($value, true);
            if (is_array($decoded)) {
                $value = $decoded;
            } else {
                return HerbMatcher::splitComposition($value);
            }
        }

        return HerbMatcher::splitComposition(is_array($value) ? $value : []);
    }
}
