<?php

namespace App\Support;

/**
 * Data Asisten Usada & Peta Tubuh (database/data/wellness.php) beserta
 * pencocokan keluhan dan tanda bahaya. Murni PHP agar mudah diuji.
 */
final class WellnessData
{
    private static ?self $instance = null;

    /** @param array{topics:array, zones:array, red_flags:array, samples:array} $data */
    public function __construct(private array $data) {}

    public static function load(): self
    {
        return self::$instance ??= new self(require dirname(__DIR__, 2).'/database/data/wellness.php');
    }

    /** @return array<string,array> */
    public function topics(): array
    {
        return $this->data['topics'];
    }

    public function topic(?string $id): ?array
    {
        return $id !== null && isset($this->data['topics'][$id]) ? ['id' => $id] + $this->data['topics'][$id] : null;
    }

    public function zones(): array
    {
        return $this->data['zones'];
    }

    public function samples(): array
    {
        return $this->data['samples'];
    }

    public static function normalize(string $text): string
    {
        $text = mb_strtolower($text);
        $text = preg_replace('/[^\p{L}\p{N}\s]+/u', ' ', $text) ?? $text;

        return trim(preg_replace('/\s+/u', ' ', $text) ?? $text);
    }

    /**
     * Tanda bahaya pertama yang cocok.
     *
     * @return array{label:string, level:string}|null
     */
    public function redFlag(string $text): ?array
    {
        $norm = self::normalize($text);
        if ($norm === '') {
            return null;
        }
        foreach ($this->data['red_flags'] as $flag) {
            if (preg_match('/\b(?:'.$flag['pattern'].')/u', $norm) === 1) {
                return ['label' => $flag['label'], 'level' => $flag['level'] ?? 'darurat'];
            }
        }

        return null;
    }

    /** Kata dalam pesan yang menandakan kondisi kesehatan (kode kondisi Cek Aman). */
    private const CONDITION_PATTERNS = [
        'kehamilan' => 'hamil|mengandung|trimester|ibu hamil',
        'menyusui' => 'menyusui|asi eksklusif|ibu menyusui',
        'antihipertensi' => 'darah tinggi|hipertensi|obat tensi|amlodipin|captopril',
        'antidiabetes' => 'diabetes|kencing manis|gula darah|metformin|insulin',
        'antikoagulan' => 'pengencer darah|warfarin|aspirin|clopidogrel|antikoagulan',
        'gangguan_ginjal' => 'ginjal|cuci darah|hemodialisa',
        'gangguan_hati' => 'gangguan hati|penyakit hati|liver|hepatitis|sirosis',
    ];

    /**
     * Kondisi kesehatan yang disebut dalam pesan, mis. "saya sedang hamil" → kehamilan.
     * Kalimat yang menyangkal ("tidak hamil", "bukan diabetes") diabaikan.
     *
     * @return list<string>
     */
    public function detectConditions(string $text): array
    {
        $norm = self::normalize($text);
        $found = [];
        foreach (self::CONDITION_PATTERNS as $code => $pattern) {
            if (preg_match_all('/(\b\w+\s+)?(\w+\s+)?\b(?:'.$pattern.')/u', $norm, $m, PREG_SET_ORDER) < 1) {
                continue;
            }
            foreach ($m as $match) {
                $before = trim(($match[1] ?? '').' '.($match[2] ?? ''));
                if (! preg_match('/\b(tidak|tak|bukan|belum|nggak|gak|enggak)\b/u', $before)) {
                    $found[] = $code;
                    break;
                }
            }
        }

        return $found;
    }

    /** Topik keluhan dengan kata kunci paling banyak cocok (frasa lebih panjang lebih berbobot). */
    public function detectTopic(string $text): ?string
    {
        $norm = ' '.self::normalize($text).' ';
        if (trim($norm) === '') {
            return null;
        }

        $best = null;
        $bestScore = 0;
        foreach ($this->data['topics'] as $id => $topic) {
            $score = 0;
            foreach (array_merge($topic['keywords'], [$topic['label']]) as $kw) {
                $kw = self::normalize($kw);
                if ($kw !== '' && str_contains($norm, ' '.$kw)) {
                    $score += 1 + substr_count($kw, ' ');
                }
            }
            if ($score > $bestScore) {
                $best = $id;
                $bestScore = $score;
            }
        }

        return $best;
    }
}
