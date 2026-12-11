<?php

namespace App\Services;

use App\Models\Condition;
use App\Models\Product;
use App\Support\AssistantGuard;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/**
 * Asisten Usada: membantu memilih produk katalog untuk keluhan ringan
 * berdasarkan kondisi pengguna, dan menyerahkan ke praktisi bila ragu.
 *
 * Urutan keputusan:
 *  1. Tanda bahaya → arahkan ke darurat/tenaga kesehatan, tanpa produk.
 *  2. AI (bila aktif) memilih dari kandidat katalog; AssistantGuard menyaring.
 *  3. Bila AI mati/gagal → aturan berbasis kata kunci dan data wellness.
 */
class AssistantService
{
    public function __construct(private AiClient $ai, private WellnessService $wellness) {}

    /**
     * @param  list<array{role:string,text:string}>  $history
     */
    public function reply(string $message, ?string $topicId, array $conditions, array $history = []): array
    {
        $data = $this->wellness->data();
        $profile = $this->wellness->validConditions($conditions);
        // Kondisi yang disebut di percakapan ("saya sedang hamil") ikut dipakai untuk menyaring.
        $mentioned = $data->detectConditions(trim($message.' '.implode(' ', array_column(array_filter($history, fn ($h) => ($h['role'] ?? '') === 'user'), 'text'))));
        $conditions = array_values(array_unique(array_merge($profile, $this->wellness->validConditions($mentioned))));
        $detected = array_values(array_diff($conditions, $profile));

        // 1) Tanda bahaya: pesan sekarang + pesan pengguna sebelumnya.
        $userTexts = trim($message.' '.implode(' ', array_column(array_filter($history, fn ($h) => ($h['role'] ?? '') === 'user'), 'text')));
        if ($flag = $data->redFlag($message) ?? $data->redFlag($userTexts)) {
            return $this->redFlagResponse($flag) + ['conditions_used' => $conditions, 'detected_conditions' => $detected];
        }

        $topicId = $data->topic($topicId) ? $topicId : $data->detectTopic($message);

        // 2) AI
        $extra = ['conditions_used' => $conditions, 'detected_conditions' => $detected];
        if ($this->ai->enabled() && trim($message) !== '') {
            try {
                return $this->aiReply($message, $topicId, $conditions, $history) + $extra;
            } catch (RuntimeException $e) {
                Log::info('Asisten beralih ke mode aturan', ['error' => $e->getMessage()]);
            }
        }

        // 3) Aturan
        return $this->rulesReply($topicId, $conditions, $history) + $extra;
    }

    private function aiReply(string $message, ?string $topicId, array $conditions, array $history): array
    {
        $data = $this->wellness->data();
        $topic = $data->topic($topicId);

        $products = $topic ? $this->wellness->topicProducts($topic) : collect();
        if ($products->isEmpty()) {
            $products = $this->wellness->catalog();
        }
        $products->loadMissing('herbs');

        $candidates = [];
        $catalogLines = [];
        foreach ($products as $p) {
            $safety = $this->wellness->productStatus($p, $conditions);
            $status = $safety['overall'] ?? null;
            $candidates[$p->id] = $status;
            $catalogLines[] = [
                'id' => $p->id,
                'nama' => $p->name,
                'kategori' => $p->category?->name,
                'pemakaian' => $p->route === 'topikal' ? 'obat luar' : 'diminum',
                'klaim_label' => $p->claims,
                'bahan' => $p->herbs->pluck('name')->all(),
                'trust_score' => $p->trust_score !== null ? (int) round($p->trust_score * 100) : null,
                'keamanan_untuk_kondisi_pengguna' => $status ?? 'pengguna tidak mengisi kondisi',
            ];
        }

        $topicLines = [];
        foreach ($data->topics() as $id => $t) {
            $topicLines[] = ['id' => $id, 'keluhan' => $t['label'], 'ringkas' => $t['summary']];
        }

        $conditionNames = Condition::whereIn('code', $conditions)->pluck('name')->all();
        $transcript = collect(array_slice($history, -6))
            ->map(fn ($h) => (($h['role'] ?? '') === 'user' ? 'Pengguna' : 'Asisten').': '.mb_substr((string) ($h['text'] ?? ''), 0, 300))
            ->implode("\n");

        $system = <<<'SYS'
Anda adalah "Asisten Usada" di aplikasi Taksu Usada, marketplace herbal Bali yang setiap produknya lolos verifikasi Cek Dulu.
Tugas: membantu pengguna dengan KELUHAN RINGAN memilih produk dari KATALOG yang diberikan, dengan memperhatikan kondisi kesehatannya.

Aturan wajib:
- Hanya boleh merekomendasikan produk dari daftar KATALOG, dirujuk dengan "id". Jangan menyebut merek/produk lain.
- Jangan pernah merekomendasikan produk dengan keamanan "hindari".
- Jangan mendiagnosis penyakit, jangan memberi dosis, jangan menyuruh berhenti/mengganti obat dokter.
- Penggunaan tanaman disebut sebagai "secara tradisional", bukan klaim menyembuhkan.
- Jika keluhan tidak ringan, tidak jelas, di luar kesehatan herbal, atau Anda tidak yakin: confidence "rendah", needs_practitioner true, product_ids kosong. Lebih baik merujuk ke praktisi daripada menebak.
- Jika produk berstatus "hati_hati" atau "belum_ada_data" untuk kondisi pengguna, boleh disebut tetapi WAJIB needs_practitioner true dan sarankan bertanya ke apoteker.
- Jawaban hangat, ringkas (maks. 60 kata), Bahasa Indonesia sehari-hari. Boleh satu sapaan khas Bali di awal percakapan.

Balas HANYA JSON:
{"reply": string, "topic_id": string|null, "product_ids": [int], "confidence": "tinggi"|"sedang"|"rendah",
 "needs_practitioner": boolean, "practitioner_type": "balian"|"apoteker"|"dokter"|null,
 "out_of_scope": boolean, "quick_replies": [string]}
quick_replies: 2–4 pilihan jawaban singkat (maks. 5 kata) yang mungkin dipilih pengguna berikutnya.
SYS;

        $prompt = "KONDISI PENGGUNA: ".($conditionNames === [] ? 'tidak diisi' : implode('; ', $conditionNames))."\n"
            .'TOPIK KELUHAN YANG DIKENAL: '.json_encode($topicLines, JSON_UNESCAPED_UNICODE)."\n"
            .'TOPIK TERDETEKSI: '.($topicId ?? 'belum')."\n"
            .'KATALOG: '.json_encode($catalogLines, JSON_UNESCAPED_UNICODE)."\n"
            .($transcript !== '' ? "PERCAKAPAN SEBELUMNYA:\n{$transcript}\n" : '')
            .'PESAN PENGGUNA: '.mb_substr($message, 0, 500);

        $raw = $this->ai->json($system, $prompt, null, 800);
        $safe = AssistantGuard::sanitize($raw, $candidates, $conditions !== [], array_keys($data->topics()));

        $finalTopic = $topicId ?? $safe['topic_id'];

        return $this->answer(
            reply: $safe['reply'],
            topicId: $finalTopic,
            productIds: $safe['product_ids'],
            conditions: $conditions,
            needs: $safe['needs_practitioner'],
            type: $safe['practitioner_type'],
            reason: $safe['reason'],
            quick: $safe['quick_replies'],
            source: 'ai',
            hidden: $topic ? collect($products)->filter(fn ($p) => ($candidates[$p->id] ?? null) === 'hindari')
                ->map(fn ($p) => ['id' => $p->id, 'name' => $p->name, 'reason' => 'Mengandung bahan yang sebaiknya dihindari untuk kondisimu.'])
                ->values()->all() : [],
        );
    }

    private function rulesReply(?string $topicId, array $conditions, array $history): array
    {
        $data = $this->wellness->data();
        $topic = $data->topic($topicId);

        if ($topic === null) {
            $askedBefore = collect($history)->contains(fn ($h) => ($h['role'] ?? '') === 'assistant' && str_contains((string) ($h['text'] ?? ''), 'Pilih yang paling mendekati'));
            if ($askedBefore) {
                return $this->answer(
                    reply: 'Maaf, asisten belum bisa memahami keluhan ini. Biar lebih tepat, ceritakan langsung ke praktisi mitra kami ya.',
                    topicId: null, productIds: [], conditions: $conditions, needs: true, type: 'balian',
                    reason: 'Keluhan belum dikenali asisten.', quick: [], source: 'aturan',
                );
            }

            return [
                'type' => 'klarifikasi',
                'reply' => 'Boleh ceritakan keluhannya? Pilih yang paling mendekati, atau ketik dengan kata-katamu sendiri.',
                'topic' => null,
                'quick_topics' => collect($data->topics())->map(fn ($t, $id) => $this->wellness->topicSummary($id, $t))->values(),
                'quick_replies' => [],
                'products' => [],
                'hidden_products' => [],
                'practitioner' => ['needed' => false, 'type' => null, 'reason' => null],
                'practitioners' => [],
                'source' => 'aturan',
                'disclaimer' => $this->disclaimer(),
            ];
        }

        [$cards, $hidden] = $this->wellness->productsWithSafety($this->wellness->topicProducts($topic), $conditions);
        $ids = array_slice(array_column($cards, 'id'), 0, AssistantGuard::MAX_PRODUCTS);
        $herbNames = collect($topic['herbs'])->pluck('slug')->map(fn ($s) => str_replace('-', ' ', $s))->implode(', ');

        $needs = $ids === [];
        $reason = $needs ? 'Belum ada produk katalog yang pas dan aman untuk keluhan ini.' : null;
        foreach ($cards as $c) {
            if ($conditions !== [] && in_array($c['safety']['overall'], ['hati_hati', 'belum_ada_data'], true)) {
                $needs = true;
                $reason = 'Ada bahan yang perlu ditinjau untuk kondisimu. Tanyakan dulu ke apoteker.';
                break;
            }
        }

        $reply = "Untuk {$topic['label']}, tradisi usada biasa memakai {$herbNames}. "
            .($ids !== [] ? 'Ini pilihan dari katalog terverifikasi yang sudah disaring sesuai kondisimu.' : 'Produknya belum tersedia di katalog, jadi praktisi mitra bisa bantu meracik saran yang pas.');

        return $this->answer(
            reply: $reply, topicId: $topic['id'], productIds: $ids, conditions: $conditions,
            needs: $needs, type: $needs ? ($conditions !== [] ? 'apoteker' : $topic['practitioner']) : null,
            reason: $reason, quick: ['Ada kondisi khusus', 'Cara pakainya?', 'Tanya praktisi'], source: 'aturan',
            hidden: $hidden,
        );
    }

    private function answer(string $reply, ?string $topicId, array $productIds, array $conditions, bool $needs, ?string $type, ?string $reason, array $quick, string $source, array $hidden = []): array
    {
        $data = $this->wellness->data();
        $topic = $data->topic($topicId);

        $products = $productIds === [] ? collect() : Product::published()->with(['umkm', 'category'])->whereIn('id', $productIds)->get()
            ->sortBy(fn ($p) => array_search($p->id, $productIds, true));
        [$cards] = $this->wellness->productsWithSafety($products, $conditions);

        return [
            'type' => 'jawaban',
            'reply' => $reply,
            'topic' => $topic ? $this->wellness->topicSummary($topic['id'], $topic) + [
                'self_care' => $topic['self_care'],
                'see_doctor' => $topic['see_doctor'],
            ] : null,
            'quick_topics' => [],
            'quick_replies' => $quick,
            'products' => $cards,
            'hidden_products' => $hidden,
            'practitioner' => ['needed' => $needs || $cards === [], 'type' => $type ?? ($topic['practitioner'] ?? 'balian'), 'reason' => $reason],
            'practitioners' => ($needs || $cards === []) ? $this->wellness->practitioners($type ?? ($topic['practitioner'] ?? null), 2) : [],
            'source' => $source,
            'disclaimer' => $this->disclaimer(),
        ];
    }

    private function redFlagResponse(array $flag): array
    {
        $number = (string) config('taksu.emergency_number', '119');
        [$type, $reply, $prefer] = match ($flag['level']) {
            'krisis' => ['krisis', "Terima kasih sudah bercerita. Kamu tidak sendirian. Hubungi layanan darurat {$number} (ekstensi 8 untuk dukungan kesehatan jiwa) atau orang terdekat yang kamu percaya sekarang juga.", 'dokter'],
            'rujuk' => ['rujuk', "Keluhan dengan {$flag['label']} perlu diperiksa langsung oleh tenaga kesehatan. Asisten tidak merekomendasikan produk untuk kondisi ini.", 'dokter'],
            default => ['darurat', "Keluhan {$flag['label']} bisa jadi tanda kondisi serius. Segera ke IGD terdekat atau hubungi {$number}. Jangan menunda dengan ramuan herbal.", 'dokter'],
        };

        return [
            'type' => $type,
            'reply' => $reply,
            'topic' => null,
            'quick_topics' => [],
            'quick_replies' => [],
            'products' => [],
            'hidden_products' => [],
            'practitioner' => ['needed' => true, 'type' => $prefer, 'reason' => 'Terdeteksi tanda yang perlu penanganan tenaga kesehatan: '.$flag['label'].'.'],
            'practitioners' => $type === 'rujuk' ? $this->wellness->practitioners($prefer, 2) : [],
            'emergency_number' => $number,
            'red_flag' => $flag['label'],
            'source' => 'aturan',
            'disclaimer' => $this->disclaimer(),
        ];
    }

    private function disclaimer(): string
    {
        return 'Asisten Usada bukan pengganti dokter: tidak mendiagnosis dan tidak memberi dosis. Rekomendasi hanya dari katalog terverifikasi.';
    }
}
