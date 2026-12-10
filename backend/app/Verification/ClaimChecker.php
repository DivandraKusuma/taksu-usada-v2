<?php

namespace App\Verification;

/**
 * Indikator K (kesesuaian klaim) terhadap Pedoman Klaim Khasiat Obat Bahan Alam
 * (Peraturan BPOM No. 30 Tahun 2023) menurut kategori produk.
 *
 * Aturan berupa frasa/pola yang tidak layak untuk kategori tertentu. Hasilnya
 * adalah penanda "klaim perlu ditinjau", bukan putusan hukum.
 */
final class ClaimChecker
{
    private const NEGATIONS = ['tidak', 'bukan', 'tak', 'belum'];

    /**
     * @param  list<array>  $rules
     * @param  array<string,float>  $penalties
     */
    public function __construct(private array $rules, private array $penalties) {}

    /**
     * @return array{score:float, flags:list<array>, reasons:list<string>, assumed_type:?string}
     */
    public function check(?string $claimsText, ?string $productType): array
    {
        $text = Text::normalize($claimsText);
        $reasons = [];
        $assumed = null;

        if ($text === '') {
            return [
                'score' => 1.0,
                'flags' => [],
                'reasons' => ['Tidak ada klaim khasiat yang terbaca untuk dinilai.'],
                'assumed_type' => null,
            ];
        }

        $type = $productType;
        if (! $type) {
            $type = 'jamu';
            $assumed = 'jamu';
            $reasons[] = 'Kategori produk tidak diketahui; klaim dinilai dengan batasan kategori Jamu (paling ketat).';
        }

        $flags = [];
        $penalty = 0.0;

        foreach ($this->rules as $rule) {
            $applies = $rule['applies_to'] ?? null;
            if (is_array($applies) && $applies !== [] && ! in_array($type, $applies, true)) {
                continue;
            }

            $match = $this->match($text, $rule);
            if ($match === null) {
                continue;
            }

            $severity = $rule['severity'] ?? 'sedang';
            $penalty += $this->penalties[$severity] ?? 0.25;
            $flags[] = [
                'rule_id' => $rule['id'] ?? null,
                'phrase' => $match,
                'severity' => $severity,
                'message' => $rule['message'],
                'reference' => $rule['reference'] ?? null,
            ];
        }

        $score = max(0.0, round(1.0 - $penalty, 3));

        if ($flags === []) {
            $reasons[] = 'Klaim khasiat sesuai dengan batasan kategori '.LegalityChecker::typeLabel($type).'.';
        } else {
            $reasons[] = count($flags).' frasa klaim perlu ditinjau terhadap Pedoman Klaim Khasiat Obat Bahan Alam.';
        }

        return ['score' => $score, 'flags' => $flags, 'reasons' => $reasons, 'assumed_type' => $assumed];
    }

    private function match(string $text, array $rule): ?string
    {
        $phrase = Text::normalize($rule['phrase'] ?? '');
        if ($phrase === '') {
            return null;
        }

        if (($rule['match_type'] ?? 'contains') === 'regex') {
            $pattern = '/'.str_replace('/', '\/', $rule['phrase']).'/iu';
            if (@preg_match($pattern, $text, $m) === 1) {
                return $m[0];
            }

            return null;
        }

        $offset = 0;
        while (($pos = mb_strpos($text, $phrase, $offset)) !== false) {
            $before = trim(mb_substr($text, 0, $pos));
            $boundaryOk = $before === '' || preg_match('/[\s]$/u', mb_substr($text, 0, $pos)) === 1;
            $words = $before === '' ? [] : explode(' ', $before);
            $prev = array_slice($words, -2);
            $negated = count(array_intersect($prev, self::NEGATIONS)) > 0;

            if ($boundaryOk && ! $negated) {
                return $phrase;
            }
            $offset = $pos + 1;
        }

        return null;
    }
}
