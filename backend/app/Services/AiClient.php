<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/**
 * Klien model bahasa untuk Pindai Kemasan dan Asisten Usada.
 *
 * Driver:
 *  - gemini    : Google Gemini API (punya tier gratis; kunci dari aistudio.google.com)
 *  - anthropic : Claude API (berbayar, opsional)
 *  - none      : AI dimatikan, aplikasi memakai mode manual/aturan
 *
 * Selalu meminta jawaban JSON dan mengembalikannya sebagai array.
 */
class AiClient
{
    public function driver(): string
    {
        return (string) config('taksu.ai.driver', 'gemini');
    }

    public function enabled(): bool
    {
        return match ($this->driver()) {
            'gemini' => ! empty(config('taksu.ai.gemini.api_key')),
            'anthropic' => ! empty(config('taksu.ai.anthropic.api_key')),
            default => false,
        };
    }

    /**
     * @param  string  $system  instruksi sistem
     * @param  string  $prompt  isi permintaan
     * @param  array{mime:string,data:string}|null  $image  gambar (data = base64)
     * @return array<string,mixed>
     */
    public function json(string $system, string $prompt, ?array $image = null, int $maxTokens = 1500): array
    {
        if (! $this->enabled()) {
            throw new RuntimeException('AI belum dikonfigurasi.');
        }

        $text = $this->driver() === 'anthropic'
            ? $this->anthropic($system, $prompt, $image, $maxTokens)
            : $this->gemini($system, $prompt, $image, $maxTokens);

        $data = self::decodeJson($text);
        if ($data === null) {
            throw new RuntimeException('Jawaban AI tidak dapat dibaca.');
        }

        return $data;
    }

    /** Mengambil objek JSON pertama dari teks (toleran terhadap pagar ``` dan teks pengantar). */
    public static function decodeJson(string $text): ?array
    {
        $text = trim($text);
        $text = preg_replace('/^```(?:json)?\s*|\s*```$/i', '', $text) ?? $text;
        $data = json_decode($text, true);
        if (is_array($data)) {
            return $data;
        }
        if (preg_match('/\{.*\}/s', $text, $m)) {
            $data = json_decode($m[0], true);

            return is_array($data) ? $data : null;
        }

        return null;
    }

    private function gemini(string $system, string $prompt, ?array $image, int $maxTokens): string
    {
        $cfg = config('taksu.ai.gemini');
        $models = array_values(array_filter(array_map('trim', explode(',', (string) $cfg['models']))));
        if ($models === []) {
            $models = ['gemini-flash-latest'];
        }

        $parts = [['text' => $prompt]];
        if ($image) {
            $parts[] = ['inline_data' => ['mime_type' => $image['mime'], 'data' => $image['data']]];
        }

        $body = [
            'system_instruction' => ['parts' => [['text' => $system]]],
            'contents' => [['role' => 'user', 'parts' => $parts]],
            'generationConfig' => [
                'temperature' => 0.2,
                'maxOutputTokens' => $maxTokens,
                'responseMimeType' => 'application/json',
            ],
        ];

        $lastStatus = null;
        foreach ($models as $model) {
            $url = rtrim((string) $cfg['base_url'], '/').'/v1beta/models/'.rawurlencode($model).':generateContent';
            try {
                $res = Http::timeout((int) config('taksu.ai.timeout', 25))
                    ->withHeaders(['x-goog-api-key' => (string) $cfg['api_key']])
                    ->post($url, $body);
            } catch (\Throwable $e) {
                Log::warning('Gemini tidak terjangkau', ['model' => $model, 'error' => $e->getMessage()]);
                $lastStatus = 0;

                continue;
            }

            if ($res->successful()) {
                $text = collect($res->json('candidates.0.content.parts', []))
                    ->pluck('text')->filter()->implode("\n");
                if ($text !== '') {
                    return $text;
                }
                Log::warning('Gemini menjawab kosong', ['model' => $model, 'finish' => $res->json('candidates.0.finishReason')]);
                $lastStatus = 200;

                continue;
            }

            $lastStatus = $res->status();
            Log::warning('Gemini gagal', ['model' => $model, 'status' => $lastStatus, 'body' => mb_substr($res->body(), 0, 500)]);
            // 400 karena permintaan salah tidak akan berhasil di model lain.
            if ($lastStatus === 400 || $lastStatus === 401 || $lastStatus === 403) {
                break;
            }
        }

        throw new RuntimeException($lastStatus === 429
            ? 'Kuota AI gratis sedang habis. Coba lagi sebentar lagi.'
            : 'Layanan AI sedang tidak tersedia.');
    }

    private function anthropic(string $system, string $prompt, ?array $image, int $maxTokens): string
    {
        $cfg = config('taksu.ai.anthropic');
        $content = [];
        if ($image) {
            $content[] = ['type' => 'image', 'source' => ['type' => 'base64', 'media_type' => $image['mime'], 'data' => $image['data']]];
        }
        $content[] = ['type' => 'text', 'text' => $prompt];

        try {
            $res = Http::timeout((int) config('taksu.ai.timeout', 25))
                ->withHeaders(['x-api-key' => (string) $cfg['api_key'], 'anthropic-version' => '2023-06-01'])
                ->post(rtrim((string) $cfg['base_url'], '/').'/v1/messages', [
                    'model' => $cfg['model'],
                    'max_tokens' => $maxTokens,
                    'system' => $system,
                    'messages' => [['role' => 'user', 'content' => $content]],
                ]);
        } catch (\Throwable $e) {
            throw new RuntimeException('Layanan AI sedang tidak tersedia.');
        }

        if (! $res->successful()) {
            Log::warning('Anthropic gagal', ['status' => $res->status(), 'body' => mb_substr($res->body(), 0, 500)]);
            throw new RuntimeException('Layanan AI sedang tidak tersedia.');
        }

        return collect($res->json('content', []))->where('type', 'text')->pluck('text')->implode("\n");
    }
}
