<?php

namespace App\Verification;

/**
 * Indikator L (legalitas): kecocokan NIE dengan basis data produk yang telah
 * diverifikasi admin melalui Cek BPOM, serta pencocokan dengan daftar produk ilegal BPOM.
 *
 * Status:
 *  - verified        L = 1,0   NIE cocok dengan registri terverifikasi
 *  - mismatch        L = 0,5   NIE ada, tetapi nama/kategori tidak sesuai
 *  - expired         L = 0,5   NIE ada, tetapi masa berlaku di registri telah lewat
 *  - illegal         L = 0,0   tercantum di daftar produk ilegal BPOM
 *  - not_found       L = null  belum ada di basis data → "belum terverifikasi"
 *  - invalid_format  L = null
 *  - missing         L = null
 */
final class LegalityChecker
{
    public function __construct(private DataSource $data, private ?string $today = null) {}

    /**
     * @return array{score:?float, status:string, nie:array, registry:?array, illegal:?array, reasons:list<string>}
     */
    public function check(?string $nie, string $productName, ?string $declaredType): array
    {
        $parsed = NieParser::parse($nie);
        $reasons = [];

        $illegal = $this->data->findIllegal($parsed['normalized'], $productName);
        if ($illegal !== null) {
            $reasons[] = 'Produk cocok dengan daftar produk ilegal yang diumumkan BPOM: '.$illegal['reason']
                .($illegal['announcement_ref'] ? ' ('.$illegal['announcement_ref'].')' : '').'.';

            return $this->result(0.0, 'illegal', $parsed, null, $illegal, $reasons);
        }

        if ($parsed['normalized'] === null && ! $parsed['valid']) {
            $reasons[] = $parsed['message'].' Produk belum dapat diverifikasi; periksa langsung di Cek BPOM.';

            return $this->result(null, 'missing', $parsed, null, null, $reasons);
        }

        if (! $parsed['valid']) {
            $reasons[] = $parsed['message'].' Produk belum dapat diverifikasi; periksa langsung di Cek BPOM.';

            return $this->result(null, 'invalid_format', $parsed, null, null, $reasons);
        }

        $registry = $this->data->findRegistryByNie($parsed['normalized']);
        if ($registry === null) {
            $reasons[] = 'Nomor izin edar '.NieParser::display($parsed['normalized'])
                .' belum ada di basis data terverifikasi Taksu Usada. Status: belum terverifikasi — silakan cek di Cek BPOM.';

            return $this->result(null, 'not_found', $parsed, null, null, $reasons);
        }

        $score = 1.0;
        $status = 'verified';
        $reasons[] = 'Nomor izin edar cocok dengan data registrasi yang diverifikasi admin melalui Cek BPOM.';

        $nameSimilarity = Text::similarity($productName, $registry['product_name']);
        $a = Text::normalize($productName);
        $b = Text::normalize($registry['product_name']);
        $contains = $a !== '' && $b !== '' && (str_contains($a, $b) || str_contains($b, $a));
        if ($productName !== '' && $nameSimilarity < 0.34 && ! $contains) {
            $score = 0.5;
            $status = 'mismatch';
            $reasons[] = "Nama produk berbeda dengan data registrasi (\"{$registry['product_name']}\"). Pastikan kemasan asli.";
        }

        $registryType = $registry['product_type'] ?: $parsed['type'];
        if ($declaredType && $registryType && $declaredType !== $registryType) {
            $score = min($score, 0.5);
            $status = 'mismatch';
            $reasons[] = 'Kategori pada kemasan ('.self::typeLabel($declaredType).') tidak sesuai dengan kategori izin edar ('
                .self::typeLabel($registryType).').';
        }

        $today = $this->today ?? date('Y-m-d');
        if (! empty($registry['valid_until']) && $registry['valid_until'] < $today) {
            $score = min($score, 0.5);
            if ($status === 'verified') {
                $status = 'expired';
            }
            $reasons[] = 'Masa berlaku izin edar pada registri tercatat telah lewat ('.$registry['valid_until'].'). Periksa pembaruan di Cek BPOM.';
        }

        return $this->result($score, $status, $parsed, $registry, null, $reasons);
    }

    public static function typeLabel(?string $type): string
    {
        return match ($type) {
            'jamu' => 'Jamu',
            'oht' => 'Obat Herbal Terstandar',
            'fitofarmaka' => 'Fitofarmaka',
            default => 'Tidak diketahui',
        };
    }

    private function result(?float $score, string $status, array $parsed, ?array $registry, ?array $illegal, array $reasons): array
    {
        return [
            'score' => $score,
            'status' => $status,
            'nie' => $parsed,
            'registry' => $registry,
            'illegal' => $illegal,
            'reasons' => $reasons,
        ];
    }
}
