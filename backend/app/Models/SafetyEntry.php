<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SafetyEntry extends Model
{
    public const STATUSES = ['hindari', 'hati_hati', 'umumnya_aman'];

    protected $fillable = [
        'herb_id', 'condition_id', 'status', 'note', 'source', 'source_url', 'is_draft', 'validated_by', 'validated_at',
    ];

    protected $casts = ['is_draft' => 'boolean', 'validated_at' => 'datetime'];

    public function herb(): BelongsTo
    {
        return $this->belongsTo(Herb::class);
    }

    public function condition(): BelongsTo
    {
        return $this->belongsTo(Condition::class);
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'herb_id' => $this->herb_id,
            'condition_id' => $this->condition_id,
            'condition_code' => $this->condition?->code,
            'condition_name' => $this->condition?->name,
            'herb_name' => $this->herb?->name,
            'status' => $this->status,
            'note' => $this->note,
            'source' => $this->source,
            'source_url' => $this->source_url,
            'is_draft' => $this->is_draft,
            'validated_by' => $this->validated_by,
            'validated_at' => $this->validated_at?->toIso8601String(),
        ];
    }
}
