<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    public const ROLES = ['user', 'umkm', 'practitioner', 'admin'];

    protected $fillable = ['name', 'email', 'phone', 'password', 'role', 'conditions'];

    protected $hidden = ['password', 'remember_token'];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'conditions' => 'array',
        ];
    }

    public function umkmProfile(): HasOne
    {
        return $this->hasOne(UmkmProfile::class);
    }

    public function practitioner(): HasOne
    {
        return $this->hasOne(Practitioner::class);
    }

    public function orders(): HasMany
    {
        return $this->hasMany(Order::class);
    }

    public function verifications(): HasMany
    {
        return $this->hasMany(Verification::class);
    }

    public function consultations(): HasMany
    {
        return $this->hasMany(Consultation::class);
    }

    public function isAdmin(): bool
    {
        return $this->role === 'admin';
    }

    /** @return list<string> */
    public function conditionCodes(): array
    {
        return array_values(array_filter((array) ($this->conditions ?? []), 'is_string'));
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'phone' => $this->phone,
            'role' => $this->role,
            'conditions' => $this->conditionCodes(),
            'umkm' => $this->role === 'umkm' ? $this->umkmProfile?->toApiArray() : null,
            'practitioner' => $this->role === 'practitioner' ? $this->practitioner?->toApiArray() : null,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
