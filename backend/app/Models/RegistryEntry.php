<?php

namespace App\Models;

use App\Verification\NieParser;
use Illuminate\Database\Eloquent\Model;

class RegistryEntry extends Model
{
    protected $fillable = [
        'nie', 'product_name', 'manufacturer', 'product_type', 'valid_until', 'source_url', 'notes', 'verified_by', 'verified_at',
    ];

    protected $casts = ['valid_until' => 'date', 'verified_at' => 'datetime'];

    /** NIE selalu disimpan dalam bentuk ternormalisasi. */
    public function setNieAttribute(?string $value): void
    {
        $parsed = NieParser::parse($value);
        $this->attributes['nie'] = $parsed['normalized'] ?? strtoupper(trim((string) $value));
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'nie' => $this->nie,
            'nie_display' => NieParser::display($this->nie),
            'product_name' => $this->product_name,
            'manufacturer' => $this->manufacturer,
            'product_type' => $this->product_type,
            'valid_until' => $this->valid_until?->toDateString(),
            'source_url' => $this->source_url,
            'notes' => $this->notes,
            'verified_at' => $this->verified_at?->toIso8601String(),
        ];
    }
}
