<?php

namespace App\Models;

use App\Support\Media;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class UmkmProfile extends Model
{
    protected $fillable = [
        'user_id', 'business_name', 'owner_name', 'phone', 'address', 'city', 'description', 'logo',
        'status', 'admin_note', 'verified_at',
    ];

    protected $casts = ['verified_at' => 'datetime'];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function products(): HasMany
    {
        return $this->hasMany(Product::class);
    }

    public function orders(): HasMany
    {
        return $this->hasMany(Order::class);
    }

    public function isVerified(): bool
    {
        return $this->status === 'verified';
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'business_name' => $this->business_name,
            'owner_name' => $this->owner_name,
            'phone' => $this->phone,
            'address' => $this->address,
            'city' => $this->city,
            'description' => $this->description,
            'logo_url' => Media::url($this->logo),
            'status' => $this->status,
            'admin_note' => $this->admin_note,
            'verified_at' => $this->verified_at?->toIso8601String(),
        ];
    }
}
