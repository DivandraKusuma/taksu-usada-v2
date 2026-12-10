<?php

namespace App\Services;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/**
 * Pindai Kemasan: mengekstrak kolom label dari foto memakai model vision-language.
 * Hasil selalu dapat dikoreksi pengguna sebelum diperiksa.
 */
class LabelExtractor
{
    public const FIELDS = [
        'name', 'nie', 'product_type', 'composition', 'manufacturer', 'manufacturer_address', 'netto',
        'claims', 'usage_instructions', 'warnings', 'expiry', 'batch',
    ];

    public function enabled(): bool
    {
        return match (config('taksu.ai.driver')) {
            'openrouter' => ! empty(config('taksu.ai.openrouter.api_key')),
            'anthropic' => ! empty(config('taksu.ai.api_key')),
            default => false,
        };
    }

    /**
     * @return array{fields:array, confidence:array<string,float>, overall_confidence:float, low_confidence:list<string>, raw_text:?string}
     */
    public function extract(UploadedFile $image): array
    {
        if (! $this->enabled()) {
            throw new RuntimeException('Pindai otomatis belum dikonfigurasi. Silakan isi data label secara manual.');
        }

        $mime = $image->getMimeType() ?: 'image/jpeg';
        if (! in_array($mime, ['image/jpeg', 'image/png', 'image/webp', 'image/gif'], true)) {
            throw new RuntimeException('Format gambar tidak didukung. Gunakan JPG, PNG, atau WEBP.');
        }

        $prompt = <<<'PROMPT'
Anda membaca foto label/kemasan produk obat bahan alam Indonesia (jamu, OHT, fitofarmaka).
Salin HANYA teks yang benar-benar terlihat pada label. Jangan menebak atau menambahkan informasi.
Kembalikan JSON valid saja (tanpa penjelasan) dengan struktur:
{
  "fields": {
    "name": string|null,
    "nie": string|null,            // nomor izin edar, contoh "POM TR 123456789"
    "product_type": "jamu"|"oht"|"fitofarmaka"|null,  // dari logo/tulisan kategori
    "composition": [string],       // tiap bahan beserta jumlahnya bila ada
    "manufacturer": string|null,
    "manufacturer_address": string|null,
    "netto": string|null,
    "claims": string|null,         // kegunaan/khasiat persis seperti tertulis
    "usage_instructions": string|null,
    "warnings": string|null,
    "expiry": string|null,
    "batch": string|null
  },
  "confidence": { "<nama kolom>": angka 0..1 }
}
Gunakan null untuk kolom yang tidak terbaca.
PROMPT;

        $b64 = base64_encode((string) file_get_contents($image->getRealPath()));
        $timeout = (int) config('taksu.ai.timeout', 25);

        try {
            if (config('taksu.ai.driver') === 'openrouter') {
                $cfg = config('taksu.ai.openrouter');
                $response = Http::timeout($timeout)
                    ->withToken($cfg['api_key'])
                    ->withHeaders(['HTTP-Referer' => config('app.url'), 'X-Title' => 'Taksu Usada'])
                    ->post(rtrim($cfg['base_url'], '/').'/chat/completions', [
                        'model' => $cfg['model'],
                        'max_tokens' => 4096,
                        'temperature' => 0,
                        'reasoning' => ['effort' => 'minimal'],
                        'messages' => [[
                            'role' => 'user',
                            'content' => [
                                ['type' => 'text', 'text' => $prompt],
                                ['type' => 'image_url', 'image_url' => ['url' => "data:{$mime};base64,{$b64}"]],
                            ],
                        ]],
                    ]);

                if (! $response->successful()) {
                    Log::warning('LabelExtractor gagal', ['status' => $response->status(), 'body' => $response->body()]);
                    throw new RuntimeException('Pindai otomatis sedang tidak tersedia. Silakan isi data label secara manual.');
                }

                return $this->parse((string) $response->json('choices.0.message.content', ''));
            }

            $response = Http::timeout($timeout)
                ->withHeaders([
                    'x-api-key' => config('taksu.ai.api_key'),
                    'anthropic-version' => '2023-06-01',
                ])
                ->post(rtrim(config('taksu.ai.base_url'), '/').'/v1/messages', [
                    'model' => config('taksu.ai.model'),
                    'max_tokens' => 1500,
                    'messages' => [[
                        'role' => 'user',
                        'content' => [
                            ['type' => 'image', 'source' => [
                                'type' => 'base64',
                                'media_type' => $mime,
                                'data' => $b64,
                            ]],
                            ['type' => 'text', 'text' => $prompt],
                        ],
                    ]],
                ]);

            if (! $response->successful()) {
                Log::warning('LabelExtractor gagal', ['status' => $response->status(), 'body' => $response->body()]);
                throw new RuntimeException('Pindai otomatis sedang tidak tersedia. Silakan isi data label secara manual.');
            }

            $text = collect($response->json('content', []))
                ->where('type', 'text')
                ->pluck('text')
                ->implode("\n");

            return $this->parse($text);
        } catch (RuntimeException $e) {
            throw $e;
        } catch (\Throwable $e) {
            // ConnectionException / timeout jaringan: laporkan sebagai layanan
            // tidak tersedia, jangan biarkan exception mentas sebagai 422 + trace.
            Log::warning('LabelExtractor error jaringan', ['error' => $e->getMessage()]);
            throw new RuntimeException('Pindai otomatis sedang lambat atau tidak dapat dijangkau. Silakan coba lagi atau isi data label secara manual.');
        }
    }

    /** Mengurai jawaban model menjadi kolom yang aman dipakai. */
    public function parse(string $text): array
    {
        $json = null;
        if (preg_match('/\{.*\}/s', $text, $m)) {
            $json = json_decode($m[0], true);
        }
        if (! is_array($json)) {
            throw new RuntimeException('Label tidak dapat dibaca dengan jelas. Coba foto ulang dengan cahaya cukup atau isi manual.');
        }

        $rawFields = is_array($json['fields'] ?? null) ? $json['fields'] : $json;
        $rawConf = is_array($json['confidence'] ?? null) ? $json['confidence'] : [];
        $min = (float) config('taksu.ai.min_confidence', 0.7);

        $fields = [];
        $confidence = [];
        $low = [];
        foreach (self::FIELDS as $key) {
            $v = $rawFields[$key] ?? null;
            if ($key === 'composition') {
                $v = is_array($v) ? array_values(array_filter(array_map(fn ($x) => trim((string) (is_array($x) ? implode(' ', $x) : $x)), $v)))
                    : (is_string($v) && trim($v) !== '' ? [trim($v)] : []);
            } elseif ($key === 'product_type') {
                $v = in_array(strtolower((string) $v), ['jamu', 'oht', 'fitofarmaka'], true) ? strtolower((string) $v) : null;
            } else {
                $v = is_scalar($v) && trim((string) $v) !== '' ? trim((string) $v) : null;
            }
            $fields[$key] = $v;

            $c = $rawConf[$key] ?? null;
            $c = is_numeric($c) ? max(0.0, min(1.0, (float) $c)) : ($v ? 0.5 : 0.0);
            $confidence[$key] = round($c, 2);
            if (($v !== null && $v !== []) && $c < $min) {
                $low[] = $key;
            }
        }

        $filled = array_filter($confidence, fn ($c, $k) => $fields[$k] !== null && $fields[$k] !== [], ARRAY_FILTER_USE_BOTH);
        $overall = $filled === [] ? 0.0 : round(array_sum($filled) / count($filled), 2);

        return [
            'fields' => $fields,
            'confidence' => $confidence,
            'overall_confidence' => $overall,
            'low_confidence' => $low,
            'raw_text' => null,
        ];
    }
}
