<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class CurationItem extends Model
{
    public const TYPES = ['unknown_product', 'feedback', 'safety_report', 'claim_report'];

    protected $fillable = [
        'user_id', 'verification_id', 'product_id', 'type', 'title', 'message', 'status',
        'resolved_by', 'resolution_note', 'resolved_at',
    ];

    protected $casts = ['resolved_at' => 'datetime'];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function verification(): BelongsTo
    {
        return $this->belongsTo(Verification::class);
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'type' => $this->type,
            'title' => $this->title,
            'message' => $this->message,
            'status' => $this->status,
            'user' => $this->user ? ['id' => $this->user->id, 'name' => $this->user->name] : null,
            'verification' => $this->verification?->toSummaryArray(),
            'verification_fields' => $this->verification?->result['fields'] ?? null,
            'product_id' => $this->product_id,
            'resolution_note' => $this->resolution_note,
            'resolved_at' => $this->resolved_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
