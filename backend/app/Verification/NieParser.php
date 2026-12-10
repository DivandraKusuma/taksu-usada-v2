<?php

namespace App\Verification;

/**
 * Memeriksa format Nomor Izin Edar (NIE) obat bahan alam BPOM.
 *
 * Format umum: [POM] <prefiks 2 huruf> <9–12 digit>, contoh "POM TR 123456781".
 *  - TR, TI, TL, TC → Jamu (lokal, impor, lisensi, kontrak)
 *  - HT             → Obat Herbal Terstandar (OHT)
 *  - FF             → Fitofarmaka
 */
final class NieParser
{
    public const TYPE_BY_PREFIX = [
        'TR' => 'jamu',
        'TI' => 'jamu',
        'TL' => 'jamu',
        'TC' => 'jamu',
        'HT' => 'oht',
        'FF' => 'fitofarmaka',
    ];

    /**
     * @return array{raw:string, normalized:?string, prefix:?string, type:?string, valid:bool, message:string}
     */
    public static function parse(?string $raw): array
    {
        $raw = trim((string) $raw);

        if ($raw === '') {
            return [
                'raw' => '',
                'normalized' => null,
                'prefix' => null,
                'type' => null,
                'valid' => false,
                'message' => 'Nomor izin edar tidak tercantum.',
            ];
        }

        $compact = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', $raw) ?? '');
        if (str_starts_with($compact, 'POM')) {
            $compact = substr($compact, 3);
        }

        if (! preg_match('/^([A-Z]{2})(\d{9,12})$/', $compact, $m)) {
            return [
                'raw' => $raw,
                'normalized' => $compact !== '' ? $compact : null,
                'prefix' => null,
                'type' => null,
                'valid' => false,
                'message' => 'Format nomor izin edar tidak sesuai pola BPOM untuk obat bahan alam.',
            ];
        }

        $prefix = $m[1];
        $type = self::TYPE_BY_PREFIX[$prefix] ?? null;

        if ($type === null) {
            return [
                'raw' => $raw,
                'normalized' => $compact,
                'prefix' => $prefix,
                'type' => null,
                'valid' => false,
                'message' => "Prefiks {$prefix} bukan prefiks obat bahan alam (TR/TI/TL/TC/HT/FF).",
            ];
        }

        return [
            'raw' => $raw,
            'normalized' => $compact,
            'prefix' => $prefix,
            'type' => $type,
            'valid' => true,
            'message' => 'Format nomor izin edar sesuai.',
        ];
    }

    /** Bentuk tampilan, contoh "POM TR 123456781". */
    public static function display(?string $normalized): ?string
    {
        if (! $normalized || strlen($normalized) < 3) {
            return $normalized;
        }

        return 'POM '.substr($normalized, 0, 2).' '.substr($normalized, 2);
    }
}
