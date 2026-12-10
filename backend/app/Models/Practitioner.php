<?php

namespace App\Models;

use App\Support\Media;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Practitioner extends Model
{
    public const TYPES = ['balian', 'apoteker', 'dokter', 'herbalis'];

    protected $fillable = [
        'user_id', 'name', 'title', 'type', 'credential', 'specialization', 'bio', 'city', 'fee',
        'available_days', 'available_hours', 'photo', 'status', 'admin_note', 'verified_at',
    ];

    protected $casts = [
        'available_days' => 'array',
        'fee' => 'integer',
        'verified_at' => 'datetime',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function consultations(): HasMany
    {
        return $this->hasMany(Consultation::class);
    }

    public function scopeVerified($query)
    {
        return $query->where('status', 'verified');
    }

    public function toApiArray(bool $admin = false): array
    {
        $data = [
            'id' => $this->id,
            'name' => $this->name,
            'title' => $this->title,
            'type' => $this->type,
            'credential' => $this->credential,
            'specialization' => $this->specialization,
            'bio' => $this->bio,
            'city' => $this->city,
            'fee' => $this->fee,
            'available_days' => $this->available_days ?? [],
            'available_hours' => $this->available_hours,
            'photo_url' => Media::url($this->photo),
            'status' => $this->status,
            'completed_consultations' => (int) ($this->completed_count ?? 0),
        ];

        if ($admin) {
            $data['admin_note'] = $this->admin_note;
            $data['email'] = $this->user?->email;
            $data['verified_at'] = $this->verified_at?->toIso8601String();
        }

        return $data;
    }
}
