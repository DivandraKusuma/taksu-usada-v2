<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Consultation extends Model
{
    public const STATUS_LABELS = [
        'requested' => 'Menunggu konfirmasi',
        'accepted' => 'Dijadwalkan',
        'rejected' => 'Ditolak',
        'completed' => 'Selesai',
        'cancelled' => 'Dibatalkan',
    ];

    protected $fillable = [
        'user_id', 'practitioner_id', 'verification_id', 'scheduled_at', 'mode', 'complaint', 'status', 'fee',
        'summary', 'practitioner_note', 'responded_at', 'completed_at',
    ];

    protected $casts = [
        'scheduled_at' => 'datetime',
        'responded_at' => 'datetime',
        'completed_at' => 'datetime',
        'summary' => 'array',
        'fee' => 'integer',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function practitioner(): BelongsTo
    {
        return $this->belongsTo(Practitioner::class);
    }

    public function verification(): BelongsTo
    {
        return $this->belongsTo(Verification::class);
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'status' => $this->status,
            'status_label' => self::STATUS_LABELS[$this->status] ?? $this->status,
            'scheduled_at' => $this->scheduled_at?->toIso8601String(),
            'mode' => $this->mode,
            'complaint' => $this->complaint,
            'fee' => $this->fee,
            'summary' => $this->summary,
            'practitioner_note' => $this->practitioner_note,
            'practitioner' => $this->practitioner ? [
                'id' => $this->practitioner->id,
                'name' => $this->practitioner->name,
                'title' => $this->practitioner->title,
                'type' => $this->practitioner->type,
            ] : null,
            'user' => $this->user ? ['id' => $this->user->id, 'name' => $this->user->name, 'phone' => $this->user->phone] : null,
            'responded_at' => $this->responded_at?->toIso8601String(),
            'completed_at' => $this->completed_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
