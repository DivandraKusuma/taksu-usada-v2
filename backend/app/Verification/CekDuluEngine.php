<?php

namespace App\Verification;

/**
 * Mesin verifikator Cek Dulu — lapisan kepercayaan yang terintegrasi pada
 * seluruh ekosistem Taksu Usada (pengajuan produk UMKM, pindai produk luar
 * platform, halaman produk, dan ringkasan untuk praktisi).
 *
 * Tidak bergantung pada framework sehingga dapat diuji secara terpisah.
 * Batasan: tidak mendiagnosis, tidak memberi dosis, dan hanya memakai basis
 * pengetahuan terkurasi.
 */
final class CekDuluEngine
{
    public const VERDICT_LABELS = [
        'terverifikasi' => 'Terverifikasi',
        'perlu_ditinjau' => 'Perlu ditinjau',
        'belum_terverifikasi' => 'Belum terverifikasi',
        'berisiko' => 'Berisiko',
    ];

    public const EVIDENCE_LABELS = [
        'empiris' => 'Empiris (penggunaan turun-temurun)',
        'praklinik' => 'Praklinik (uji pada hewan/laboratorium)',
        'klinik' => 'Klinik (uji pada manusia)',
    ];

    /**
     * @param  array{weights:array, levels:array, claim_penalties:array, labeling_requirements:array, cek_bpom_url?:string, disclaimer?:string}  $config
     */
    public function __construct(
        private DataSource $data,
        private array $config,
        private ?string $today = null,
    ) {}

    /**
     * @param  array<string,mixed>  $fields
     * @param  list<string>  $conditionCodes
     */
    public function run(array $fields, array $conditionCodes = []): array
    {
        $fields = $this->normalizeFields($fields);
        $name = (string) ($fields['name'] ?? '');

        // L — legalitas
        $legality = (new LegalityChecker($this->data, $this->today))
            ->check($fields['nie'] ?? null, $name, $fields['product_type'] ?? null);

        // Kategori produk: dari kemasan, atau disimpulkan dari prefiks NIE.
        $productType = $fields['product_type'] ?: ($legality['registry']['product_type'] ?? null) ?: $legality['nie']['type'];

        // K — kesesuaian klaim
        $claims = (new ClaimChecker($this->data->claimRules(), $this->config['claim_penalties']))
            ->check($fields['claims'] ?? null, $productType);

        // P — kelengkapan penandaan
        // Kategori yang hanya disimpulkan dari NIE tidak dihitung sebagai logo yang tercantum.
        $labeling = (new LabelingChecker($this->config['labeling_requirements']))->check($fields);

        // Pencocokan komposisi & Cek Aman
        $ingredients = HerbMatcher::splitComposition($fields['composition'] ?? []);
        $herbs = (new HerbMatcher($this->data->herbs()))->match($ingredients);
        $safety = (new SafetyChecker($this->data))->check($herbs['matched'], $conditionCodes);
        $safety['route_note'] = ($fields['route'] ?? null) === 'topikal' && $safety['conditions'] !== []
            ? 'Matriks keamanan disusun untuk penggunaan oral. Produk ini untuk pemakaian luar; tetap konsultasikan bila ragu.'
            : null;

        // Trust Score
        $w = $this->config['weights'];
        $L = $legality['score'];
        $K = $claims['score'];
        $P = $labeling['score'];
        $trustScore = $L === null ? null : round($w['legality'] * $L + $w['claims'] * $K + $w['labeling'] * $P, 3);
        $trustLevel = $this->level($trustScore);

        $verdict = $this->verdict($legality['status'], $trustLevel, $claims['flags']);

        $evidence = $fields['evidence_level'] ?? null;
        $reasons = array_merge($legality['reasons'], $claims['reasons'], $labeling['reasons']);
        if ($herbs['unmatched'] !== []) {
            $reasons[] = 'Bahan berikut belum ada di basis pengetahuan: '.implode(', ', $herbs['unmatched']).'.';
        }

        return [
            'verdict' => $verdict,
            'verdict_label' => self::VERDICT_LABELS[$verdict],
            'summary' => $this->summary($verdict, $trustScore, $safety),
            'trust_score' => $trustScore,
            'trust_level' => $trustLevel,
            'scores' => ['L' => $L, 'K' => $K, 'P' => $P],
            'weights' => $w,
            'product_type' => $productType,
            'product_type_label' => $productType ? LegalityChecker::typeLabel($productType) : null,
            'evidence_level' => $evidence,
            'evidence_label' => $evidence ? (self::EVIDENCE_LABELS[$evidence] ?? null) : null,
            'legality' => $legality,
            'claims' => $claims,
            'labeling' => $labeling,
            'herbs' => $herbs,
            'safety' => $safety,
            'reasons' => $reasons,
            'needs_review' => $verdict !== 'terverifikasi' || ($safety['needs_practitioner'] ?? false),
            'cek_bpom_url' => $this->config['cek_bpom_url'] ?? 'https://cekbpom.pom.go.id/',
            'disclaimer' => $this->config['disclaimer'] ?? '',
            'fields' => $fields,
        ];
    }

    public function level(?float $score): ?string
    {
        if ($score === null) {
            return null;
        }
        if ($score >= ($this->config['levels']['tinggi'] ?? 0.8)) {
            return 'tinggi';
        }
        if ($score >= ($this->config['levels']['sedang'] ?? 0.6)) {
            return 'sedang';
        }

        return 'rendah';
    }

    private function verdict(string $legalityStatus, ?string $level, array $claimFlags): string
    {
        if ($legalityStatus === 'illegal') {
            return 'berisiko';
        }
        if (in_array($legalityStatus, ['missing', 'invalid_format', 'not_found'], true)) {
            return 'belum_terverifikasi';
        }
        $highFlag = count(array_filter($claimFlags, fn ($f) => $f['severity'] === 'tinggi')) > 0;
        if (in_array($legalityStatus, ['mismatch', 'expired'], true) || $level === 'rendah' || $highFlag) {
            return 'perlu_ditinjau';
        }

        return 'terverifikasi';
    }

    private function summary(string $verdict, ?float $ts, array $safety): string
    {
        $text = match ($verdict) {
            'terverifikasi' => 'Izin edar cocok dengan data terverifikasi. Trust Score '.$this->percent($ts).'.',
            'perlu_ditinjau' => 'Ada temuan yang perlu ditinjau. Trust Score '.$this->percent($ts).'.',
            'belum_terverifikasi' => 'Izin edar belum dapat diverifikasi sehingga Trust Score tidak diberikan. Periksa di Cek BPOM.',
            'berisiko' => 'Produk cocok dengan daftar produk ilegal BPOM. Jangan dikonsumsi.',
        };

        if (($safety['overall'] ?? null) === 'hindari') {
            $text .= ' Cek Aman: ada bahan yang sebaiknya dihindari untuk kondisi Anda.';
        } elseif (($safety['overall'] ?? null) === 'hati_hati') {
            $text .= ' Cek Aman: ada bahan yang perlu kehati-hatian untuk kondisi Anda.';
        } elseif (($safety['overall'] ?? null) === 'belum_ada_data') {
            $text .= ' Cek Aman: sebagian bahan belum memiliki data keamanan untuk kondisi Anda.';
        }

        return $text;
    }

    private function percent(?float $v): string
    {
        return $v === null ? '-' : (string) round($v * 100).'/100';
    }

    private function normalizeFields(array $fields): array
    {
        $keys = ['name', 'nie', 'product_type', 'composition', 'manufacturer', 'manufacturer_address', 'netto',
            'claims', 'usage_instructions', 'warnings', 'expiry', 'batch', 'evidence_level', 'route'];
        $out = [];
        foreach ($keys as $k) {
            $v = $fields[$k] ?? null;
            $out[$k] = is_string($v) ? trim($v) : $v;
        }

        $type = is_string($out['product_type']) ? strtolower($out['product_type']) : null;
        $type = match ($type) {
            'jamu' => 'jamu',
            'oht', 'obat herbal terstandar' => 'oht',
            'fitofarmaka' => 'fitofarmaka',
            default => null,
        };
        $out['product_type'] = $type;

        $ev = is_string($out['evidence_level']) ? strtolower($out['evidence_level']) : null;
        $out['evidence_level'] = in_array($ev, ['empiris', 'praklinik', 'klinik'], true) ? $ev : null;

        $out['route'] = in_array($out['route'], ['oral', 'topikal'], true) ? $out['route'] : null;

        if (is_array($out['composition'])) {
            $out['composition'] = HerbMatcher::splitComposition($out['composition']);
        }

        return $out;
    }
}
