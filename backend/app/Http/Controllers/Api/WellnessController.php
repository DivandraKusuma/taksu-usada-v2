<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\AssistantService;
use App\Services\WellnessService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** Peta Tubuh Usada & Asisten Usada (publik, boleh tanpa login). */
class WellnessController extends Controller
{
    public function __construct(private WellnessService $wellness, private AssistantService $assistant) {}

    /** Zona tubuh + ringkasan topik keluhan. */
    public function bodyMap()
    {
        $data = $this->wellness->data();

        return $this->ok([
            'zones' => $data->zones(),
            'topics' => collect($data->topics())->map(fn ($t, $id) => $this->wellness->topicSummary($id, $t))->values(),
        ]);
    }

    /** Detail topik: ramuan tradisional + keamanan untuk kondisi + produk katalog yang lolos saringan. */
    public function topic(Request $request, string $id)
    {
        $detail = $this->wellness->topicDetail($id, $this->conditions($request));

        return $detail ? $this->ok($detail) : $this->fail('Topik tidak ditemukan.', 404);
    }

    /** Asisten Usada. */
    public function chat(Request $request)
    {
        $data = $request->validate([
            'message' => ['nullable', 'string', 'max:500'],
            'topic' => ['nullable', 'string', 'max:40'],
            'conditions' => ['nullable', 'array', 'max:10'],
            'conditions.*' => ['string', 'max:40'],
            'history' => ['nullable', 'array', 'max:12'],
            'history.*.role' => ['required_with:history', Rule::in(['user', 'assistant'])],
            'history.*.text' => ['required_with:history', 'string', 'max:1500'],
        ]);

        if (trim((string) ($data['message'] ?? '')) === '' && empty($data['topic'])) {
            return $this->fail('Tulis keluhan atau pilih salah satu topik.');
        }

        $conditions = $data['conditions'] ?? (auth('sanctum')->user()?->conditionCodes() ?? []);

        return $this->ok($this->assistant->reply(
            (string) ($data['message'] ?? ''),
            $data['topic'] ?? null,
            $conditions,
            $data['history'] ?? [],
        ));
    }

    private function conditions(Request $request): array
    {
        $raw = $request->query('conditions');
        $codes = is_array($raw) ? $raw : array_filter(array_map('trim', explode(',', (string) $raw)));
        if ($codes === []) {
            $codes = auth('sanctum')->user()?->conditionCodes() ?? [];
        }

        return $this->wellness->validConditions(array_values($codes));
    }
}
