<?php

namespace App\Verification;

/**
 * Indikator P (kelengkapan penandaan) menurut Peraturan BPOM No. 10 Tahun 2024.
 * P = jumlah unsur wajib yang tercantum / jumlah unsur wajib.
 */
final class LabelingChecker
{
    /** @param array<string,string> $requirements kunci kolom => label */
    public function __construct(private array $requirements) {}

    /**
     * @return array{score:float, present:list<array>, missing:list<array>, reasons:list<string>}
     */
    public function check(array $fields): array
    {
        $present = [];
        $missing = [];

        foreach ($this->requirements as $key => $label) {
            $item = ['key' => $key, 'label' => $label];
            if (Text::isFilled($fields[$key] ?? null)) {
                $present[] = $item;
            } else {
                $missing[] = $item;
            }
        }

        $total = count($this->requirements);
        $score = $total > 0 ? round(count($present) / $total, 3) : 1.0;

        $reasons = $missing === []
            ? ['Seluruh unsur penandaan wajib tercantum.']
            : [count($present).' dari '.$total.' unsur penandaan wajib tercantum. Belum terbaca: '
                .implode(', ', array_column($missing, 'label')).'.'];

        return ['score' => $score, 'present' => $present, 'missing' => $missing, 'reasons' => $reasons];
    }
}
