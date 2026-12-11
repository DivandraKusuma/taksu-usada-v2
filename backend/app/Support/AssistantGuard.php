<?php

namespace App\Support;

/**
 * Pagar pengaman Asisten Usada. Jawaban model TIDAK dipercaya begitu saja:
 *  - produk hanya boleh dari daftar kandidat katalog,
 *  - produk berstatus "hindari" untuk kondisi pengguna selalu dibuang,
 *  - "hati-hati"/"belum ada data" untuk kondisi pengguna → wajib tawarkan praktisi,
 *  - keyakinan rendah, di luar cakupan, atau tanpa produk → rujuk praktisi.
 */
final class AssistantGuard
{
    public const MAX_PRODUCTS = 3;

    public const PRACTITIONER_TYPES = ['balian', 'apoteker', 'dokter'];

    /**
     * @param  array<string,mixed>  $ai  jawaban mentah model
     * @param  array<int,?string>  $candidates  id produk → status keamanan keseluruhan (null bila tanpa kondisi)
     * @param  bool  $hasConditions  pengguna mengisi kondisi kesehatan
     * @return array{reply:string, product_ids:list<int>, needs_practitioner:bool, practitioner_type:?string, reason:?string, quick_replies:list<string>, topic_id:?string, confidence:string}
     */
    public static function sanitize(array $ai, array $candidates, bool $hasConditions, array $topicIds = []): array
    {
        $reply = trim((string) ($ai['reply'] ?? ''));
        $reply = mb_substr(preg_replace('/\s+\n/u', "\n", $reply) ?? $reply, 0, 700);

        $confidence = in_array($ai['confidence'] ?? null, ['tinggi', 'sedang', 'rendah'], true) ? $ai['confidence'] : 'rendah';
        $outOfScope = (bool) ($ai['out_of_scope'] ?? false);

        $ids = [];
        foreach ((array) ($ai['product_ids'] ?? []) as $id) {
            $id = is_numeric($id) ? (int) $id : 0;
            if ($id > 0 && array_key_exists($id, $candidates) && $candidates[$id] !== 'hindari' && ! in_array($id, $ids, true)) {
                $ids[] = $id;
            }
            if (count($ids) >= self::MAX_PRODUCTS) {
                break;
            }
        }
        if ($outOfScope || $confidence === 'rendah') {
            $ids = [];
        }

        $reason = null;
        $needs = (bool) ($ai['needs_practitioner'] ?? false);
        if ($outOfScope) {
            $needs = true;
            $reason = 'Pertanyaan ini di luar keluhan ringan yang bisa dibantu asisten.';
        } elseif ($confidence === 'rendah') {
            $needs = true;
            $reason = 'Asisten belum cukup yakin. Praktisi mitra bisa menjawab lebih tepat.';
        } elseif ($ids === []) {
            $needs = true;
            $reason = 'Belum ada produk katalog yang pas dan aman untuk keluhan ini.';
        } elseif ($hasConditions) {
            foreach ($ids as $id) {
                if (in_array($candidates[$id], ['hati_hati', 'belum_ada_data'], true)) {
                    $needs = true;
                    $reason = 'Ada bahan yang perlu ditinjau untuk kondisimu. Tanyakan dulu ke apoteker.';
                    break;
                }
            }
        }
        if ($needs && $reason === null) {
            $reason = 'Asisten menyarankan memastikan dulu dengan praktisi mitra.';
        }

        $type = in_array($ai['practitioner_type'] ?? null, self::PRACTITIONER_TYPES, true) ? $ai['practitioner_type'] : null;
        if ($needs && $type === null) {
            $type = $hasConditions ? 'apoteker' : 'balian';
        }

        $quick = [];
        foreach ((array) ($ai['quick_replies'] ?? []) as $q) {
            $q = trim((string) $q);
            if ($q !== '' && mb_strlen($q) <= 40) {
                $quick[] = $q;
            }
            if (count($quick) >= 4) {
                break;
            }
        }

        $topic = is_string($ai['topic_id'] ?? null) && in_array($ai['topic_id'], $topicIds, true) ? $ai['topic_id'] : null;

        if ($reply === '') {
            $reply = $needs
                ? 'Untuk keluhan ini sebaiknya kamu bicara langsung dengan praktisi mitra kami.'
                : 'Ini pilihan dari katalog terverifikasi yang cocok untukmu.';
        }

        return [
            'reply' => $reply,
            'product_ids' => $ids,
            'needs_practitioner' => $needs,
            'practitioner_type' => $needs ? $type : null,
            'reason' => $needs ? $reason : null,
            'quick_replies' => $quick,
            'topic_id' => $topic,
            'confidence' => $confidence,
        ];
    }

    /** Status yang dianggap boleh tampil sebagai rekomendasi. */
    public static function allowed(?string $status): bool
    {
        return $status !== 'hindari';
    }
}
