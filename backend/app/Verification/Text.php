<?php

namespace App\Verification;

/** Utilitas normalisasi teks untuk pencocokan nama dan frasa. */
final class Text
{
    public static function normalize(?string $text): string
    {
        $text = mb_strtolower(trim((string) $text));
        $text = preg_replace('/[^\p{L}\p{N}\s%]/u', ' ', $text) ?? '';

        return trim(preg_replace('/\s+/u', ' ', $text) ?? '');
    }

    /** Menghapus angka, satuan, dan persen dari nama bahan: "Curcuma Rhizoma 30%" → "curcuma rhizoma". */
    public static function ingredientName(?string $text): string
    {
        $t = self::normalize($text);
        $t = preg_replace('/\b\d+([.,]\d+)?\s*(%|mg|g|gr|gram|ml|mcg|kg)?\b/u', ' ', $t) ?? '';
        $t = str_replace('%', ' ', $t);

        return trim(preg_replace('/\s+/u', ' ', $t) ?? '');
    }

    /** Kemiripan dua nama produk 0..1 berbasis token. */
    public static function similarity(?string $a, ?string $b): float
    {
        $ta = array_values(array_filter(explode(' ', self::normalize($a))));
        $tb = array_values(array_filter(explode(' ', self::normalize($b))));
        if ($ta === [] || $tb === []) {
            return 0.0;
        }

        $common = count(array_intersect(array_unique($ta), array_unique($tb)));
        $total = count(array_unique(array_merge($ta, $tb)));

        return $total > 0 ? $common / $total : 0.0;
    }

    public static function isFilled(mixed $value): bool
    {
        if (is_array($value)) {
            return count(array_filter($value, fn ($v) => self::isFilled($v))) > 0;
        }

        return trim((string) $value) !== '';
    }
}
