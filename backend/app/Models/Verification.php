<?php

namespace App\Models;

use App\Support\Media;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Str;

class Verification extends Model
{
    protected $fillable = [
        'uuid', 'user_id', 'product_id', 'source', 'image_path', 'extraction_method', 'extraction_confidence',
        'product_name', 'nie', 'nie_status', 'score_l', 'score_k', 'score_p', 'trust_score', 'trust_level',
        'verdict', 'safety_overall', 'conditions', 'result',
    ];

    protected $casts = [
        'result' => 'array',
        'conditions' => 'array',
        'score_l' => 'float',
        'score_k' => 'float',
        'score_p' => 'float',
        'trust_score' => 'float',
        'extraction_confidence' => 'float',
    ];

    protected static function booted(): void
    {
        static::creating(function (Verification $v) {
            $v->uuid = $v->uuid ?: (string) Str::uuid();
        });
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }

    public function toSummaryArray(): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'source' => $this->source,
            'product_name' => $this->product_name,
            'nie' => $this->nie,
            'verdict' => $this->verdict,
            'verdict_label' => $this->result['verdict_label'] ?? null,
            'trust_score' => $this->trust_score,
            'trust_level' => $this->trust_level,
            'safety_overall' => $this->safety_overall,
            'product_id' => $this->product_id,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }

    public function toApiArray(): array
    {
        return $this->toSummaryArray() + [
            'image_url' => Media::url($this->image_path),
            'extraction_method' => $this->extraction_method,
            'extraction_confidence' => $this->extraction_confidence,
            'conditions' => $this->conditions ?? [],
            'result' => $this->result,
        ];
    }

    /** Ringkasan ringkas yang diteruskan kepada praktisi saat konsultasi. */
    public function practitionerSummary(): array
    {
        $r = $this->result ?? [];

        return [
            'verification_uuid' => $this->uuid,
            'product_name' => $this->product_name,
            'verdict_label' => $r['verdict_label'] ?? null,
            'trust_score' => $this->trust_score,
            'summary' => $r['summary'] ?? null,
            'product_type_label' => $r['product_type_label'] ?? null,
            'composition' => $r['fields']['composition'] ?? [],
            'matched_herbs' => array_column($r['herbs']['matched'] ?? [], 'name'),
            'claim_flags' => array_column($r['claims']['flags'] ?? [], 'message'),
            'safety' => array_map(fn ($c) => [
                'condition' => $c['condition_name'],
                'status_label' => $c['status_label'],
                'items' => array_map(fn ($i) => $i['herb_name'].': '.$i['status_label'], $c['items']),
            ], $r['safety']['conditions'] ?? []),
        ];
    }
}
