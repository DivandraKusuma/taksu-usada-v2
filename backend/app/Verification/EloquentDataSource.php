<?php

namespace App\Verification;

use App\Models\ClaimRule;
use App\Models\Condition;
use App\Models\Herb;
use App\Models\IllegalProduct;
use App\Models\RegistryEntry;
use App\Models\SafetyEntry;

/** Sumber data produksi: basis pengetahuan terkurasi di database. */
final class EloquentDataSource implements DataSource
{
    private ?array $herbs = null;

    private ?array $conditions = null;

    private ?array $rules = null;

    public function findRegistryByNie(string $normalizedNie): ?array
    {
        $r = RegistryEntry::where('nie', $normalizedNie)->first();

        return $r ? [
            'id' => $r->id,
            'nie' => $r->nie,
            'product_name' => $r->product_name,
            'manufacturer' => $r->manufacturer,
            'product_type' => $r->product_type,
            'valid_until' => $r->valid_until?->toDateString(),
            'source_url' => $r->source_url,
        ] : null;
    }

    public function findIllegal(?string $normalizedNie, string $productName): ?array
    {
        $name = Text::normalize($productName);

        $q = IllegalProduct::query();
        $hasCondition = false;
        if ($normalizedNie) {
            $q->where('nie', $normalizedNie);
            $hasCondition = true;
        }
        if ($name !== '') {
            $hasCondition ? $q->orWhere('normalized_name', $name) : $q->where('normalized_name', $name);
            $hasCondition = true;
        }
        if (! $hasCondition) {
            return null;
        }

        $i = $q->first();

        return $i ? [
            'id' => $i->id,
            'product_name' => $i->product_name,
            'nie' => $i->nie,
            'reason' => $i->reason,
            'announcement_ref' => $i->announcement_ref,
            'source_url' => $i->source_url,
        ] : null;
    }

    public function claimRules(): array
    {
        return $this->rules ??= ClaimRule::where('is_active', true)->get()->map(fn (ClaimRule $r) => [
            'id' => $r->id,
            'phrase' => $r->phrase,
            'match_type' => $r->match_type,
            'applies_to' => $r->applies_to,
            'severity' => $r->severity,
            'message' => $r->message,
            'reference' => $r->reference,
        ])->all();
    }

    public function herbs(): array
    {
        return $this->herbs ??= Herb::all()->map(fn (Herb $h) => [
            'id' => $h->id,
            'name' => $h->name,
            'slug' => $h->slug,
            'latin_name' => $h->latin_name,
            'local_name' => $h->local_name,
            'aliases' => $h->aliases ?? [],
        ])->all();
    }

    public function conditions(): array
    {
        return $this->conditions ??= Condition::orderBy('id')->get()->map(fn (Condition $c) => [
            'code' => $c->code,
            'name' => $c->name,
            'group' => $c->group,
        ])->all();
    }

    public function safetyEntries(array $herbIds, array $conditionCodes): array
    {
        if ($herbIds === [] || $conditionCodes === []) {
            return [];
        }

        return SafetyEntry::with('condition')
            ->whereIn('herb_id', $herbIds)
            ->whereHas('condition', fn ($q) => $q->whereIn('code', $conditionCodes))
            ->get()
            ->map(fn (SafetyEntry $e) => [
                'herb_id' => $e->herb_id,
                'condition_code' => $e->condition->code,
                'status' => $e->status,
                'note' => $e->note,
                'source' => $e->source,
                'source_url' => $e->source_url,
                'is_draft' => $e->is_draft,
            ])->all();
    }
}
