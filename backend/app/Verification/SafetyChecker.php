<?php

namespace App\Verification;

/**
 * Cek Aman: mencocokkan komposisi dengan matriks keamanan tanaman × kondisi.
 *
 * Status per pasangan: hindari | hati_hati | umumnya_aman | belum_ada_data,
 * selalu disertai sumber. Bila tidak ada entri, status = belum_ada_data.
 */
final class SafetyChecker
{
    public const SEVERITY = [
        'hindari' => 3,
        'hati_hati' => 2,
        'belum_ada_data' => 1,
        'umumnya_aman' => 0,
    ];

    public const LABELS = [
        'hindari' => 'Hindari',
        'hati_hati' => 'Hati-hati',
        'umumnya_aman' => 'Umumnya aman',
        'belum_ada_data' => 'Belum ada data',
    ];

    public function __construct(private DataSource $data) {}

    /**
     * @param  list<array>  $matchedHerbs  hasil HerbMatcher::match()['matched']
     * @param  list<string>  $conditionCodes
     * @return array{overall:?string, overall_label:?string, conditions:list<array>, has_draft:bool, needs_practitioner:bool}
     */
    public function check(array $matchedHerbs, array $conditionCodes): array
    {
        $allConditions = [];
        foreach ($this->data->conditions() as $c) {
            $allConditions[$c['code']] = $c;
        }

        $codes = array_values(array_unique(array_filter(
            $conditionCodes,
            fn ($code) => isset($allConditions[$code])
        )));

        if ($codes === []) {
            return [
                'overall' => null,
                'overall_label' => null,
                'conditions' => [],
                'has_draft' => false,
                'needs_practitioner' => false,
            ];
        }

        $herbIds = array_map(fn ($h) => (int) $h['herb_id'], $matchedHerbs);
        $entries = [];
        foreach ($this->data->safetyEntries($herbIds, $codes) as $e) {
            $entries[$e['herb_id'].'|'.$e['condition_code']] = $e;
        }

        $results = [];
        $overall = 'umumnya_aman';
        $hasDraft = false;

        foreach ($codes as $code) {
            $items = [];
            $worst = $matchedHerbs === [] ? 'belum_ada_data' : 'umumnya_aman';

            foreach ($matchedHerbs as $herb) {
                $entry = $entries[$herb['herb_id'].'|'.$code] ?? null;
                $status = $entry['status'] ?? 'belum_ada_data';
                if (! isset(self::SEVERITY[$status])) {
                    $status = 'belum_ada_data';
                }
                $hasDraft = $hasDraft || (bool) ($entry['is_draft'] ?? false);

                $items[] = [
                    'herb_id' => $herb['herb_id'],
                    'herb_name' => $herb['name'],
                    'status' => $status,
                    'status_label' => self::LABELS[$status],
                    'note' => $entry['note'] ?? null,
                    'source' => $entry['source'] ?? null,
                    'source_url' => $entry['source_url'] ?? null,
                    'is_draft' => (bool) ($entry['is_draft'] ?? false),
                ];

                if (self::SEVERITY[$status] > self::SEVERITY[$worst]) {
                    $worst = $status;
                }
            }

            if (self::SEVERITY[$worst] > self::SEVERITY[$overall]) {
                $overall = $worst;
            }

            $results[] = [
                'condition_code' => $code,
                'condition_name' => $allConditions[$code]['name'],
                'status' => $worst,
                'status_label' => self::LABELS[$worst],
                'items' => $items,
            ];
        }

        return [
            'overall' => $overall,
            'overall_label' => self::LABELS[$overall],
            'conditions' => $results,
            'has_draft' => $hasDraft,
            // Lapisan verifikasi manusia untuk status Hindari, Hati-hati, atau Belum ada data.
            'needs_practitioner' => $overall !== 'umumnya_aman',
        ];
    }
}
