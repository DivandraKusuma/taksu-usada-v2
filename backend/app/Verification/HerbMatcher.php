<?php

namespace App\Verification;

/** Mencocokkan bahan pada komposisi dengan tanaman di basis pengetahuan. */
final class HerbMatcher
{
    /** @var list<array{herb:array, terms:list<string>}> */
    private array $index = [];

    /** @param list<array> $herbs */
    public function __construct(array $herbs)
    {
        foreach ($herbs as $herb) {
            $terms = array_merge(
                [$herb['name'] ?? '', $herb['latin_name'] ?? '', $herb['local_name'] ?? ''],
                is_array($herb['aliases'] ?? null) ? $herb['aliases'] : []
            );
            $terms = array_values(array_unique(array_filter(array_map(
                fn ($t) => Text::normalize((string) $t),
                $terms
            ), fn ($t) => mb_strlen($t) >= 3)));

            // Istilah terpanjang dicek lebih dulu agar "kunyit putih" tidak tertukar dengan "kunyit".
            usort($terms, fn ($a, $b) => mb_strlen($b) <=> mb_strlen($a));
            $this->index[] = ['herb' => $herb, 'terms' => $terms];
        }
    }

    /**
     * @param  list<string>  $ingredients
     * @return array{matched:list<array>, unmatched:list<string>}
     */
    public function match(array $ingredients): array
    {
        $matched = [];
        $unmatched = [];

        foreach ($ingredients as $ingredient) {
            $label = trim((string) $ingredient);
            $name = Text::ingredientName($label);
            if ($name === '') {
                continue;
            }

            $best = null;
            $bestLen = 0;
            foreach ($this->index as $entry) {
                foreach ($entry['terms'] as $term) {
                    if ($this->contains($name, $term) && mb_strlen($term) > $bestLen) {
                        $best = $entry['herb'];
                        $bestLen = mb_strlen($term);
                    }
                }
            }

            if ($best === null) {
                $unmatched[] = $label;

                continue;
            }

            $id = $best['id'];
            if (! isset($matched[$id])) {
                $matched[$id] = [
                    'herb_id' => $id,
                    'name' => $best['name'],
                    'slug' => $best['slug'] ?? null,
                    'latin_name' => $best['latin_name'] ?? null,
                    'ingredient_label' => $label,
                ];
            }
        }

        return ['matched' => array_values($matched), 'unmatched' => array_values(array_unique($unmatched))];
    }

    private function contains(string $haystack, string $needle): bool
    {
        return preg_match('/(^|\s)'.preg_quote($needle, '/').'(\s|$)/u', $haystack) === 1;
    }

    /**
     * Memecah teks komposisi bebas menjadi daftar bahan.
     *
     * @return list<string>
     */
    public static function splitComposition(mixed $composition): array
    {
        if (is_array($composition)) {
            $items = [];
            foreach ($composition as $c) {
                if (is_array($c)) {
                    $items[] = trim(($c['name'] ?? '').' '.($c['amount'] ?? ''));
                } else {
                    $items[] = trim((string) $c);
                }
            }

            return array_values(array_filter($items, fn ($i) => $i !== ''));
        }

        $text = (string) $composition;
        $text = preg_replace('/^\s*(komposisi|composition|tiap|setiap)[^:]*:/iu', '', $text) ?? $text;
        // Koma desimal ("1,5 g") tidak dianggap pemisah.
        $parts = preg_split('/(?<!\d),|,(?!\d)|[;\n]+|\s+dan\s+/u', $text) ?: [];

        return array_values(array_filter(array_map('trim', $parts), fn ($p) => $p !== ''));
    }
}
