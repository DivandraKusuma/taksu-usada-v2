<?php

namespace App\Verification;

/** Sumber data berbasis array — untuk pengujian unit dan demo luring. */
final class ArrayDataSource implements DataSource
{
    public function __construct(
        private array $registry = [],
        private array $illegal = [],
        private array $rules = [],
        private array $herbs = [],
        private array $conditions = [],
        private array $safety = [],
    ) {}

    public function findRegistryByNie(string $normalizedNie): ?array
    {
        foreach ($this->registry as $r) {
            if (NieParser::parse($r['nie'])['normalized'] === $normalizedNie) {
                return $r;
            }
        }

        return null;
    }

    public function findIllegal(?string $normalizedNie, string $productName): ?array
    {
        $name = Text::normalize($productName);
        foreach ($this->illegal as $i) {
            $iNie = ! empty($i['nie']) ? NieParser::parse($i['nie'])['normalized'] : null;
            if ($normalizedNie && $iNie && $iNie === $normalizedNie) {
                return $i;
            }
            if ($name !== '' && Text::normalize($i['product_name']) === $name) {
                return $i;
            }
        }

        return null;
    }

    public function claimRules(): array
    {
        return $this->rules;
    }

    public function herbs(): array
    {
        return $this->herbs;
    }

    public function conditions(): array
    {
        return $this->conditions;
    }

    public function safetyEntries(array $herbIds, array $conditionCodes): array
    {
        return array_values(array_filter(
            $this->safety,
            fn ($e) => in_array($e['herb_id'], $herbIds, true) && in_array($e['condition_code'], $conditionCodes, true)
        ));
    }
}
