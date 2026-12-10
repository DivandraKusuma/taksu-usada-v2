<?php

namespace App\Models;

use App\Verification\NieParser;
use App\Verification\Text;
use Illuminate\Database\Eloquent\Model;

class IllegalProduct extends Model
{
    protected $fillable = [
        'product_name', 'nie', 'manufacturer', 'reason', 'announcement_ref', 'announced_at', 'source_url',
    ];

    protected $casts = ['announced_at' => 'date'];

    protected static function booted(): void
    {
        static::saving(function (IllegalProduct $p) {
            $p->normalized_name = Text::normalize($p->product_name);
        });
    }

    public function setNieAttribute(?string $value): void
    {
        $value = trim((string) $value);
        if ($value === '') {
            $this->attributes['nie'] = null;

            return;
        }
        $parsed = NieParser::parse($value);
        $this->attributes['nie'] = $parsed['normalized'] ?? strtoupper($value);
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'product_name' => $this->product_name,
            'nie' => $this->nie,
            'manufacturer' => $this->manufacturer,
            'reason' => $this->reason,
            'announcement_ref' => $this->announcement_ref,
            'announced_at' => $this->announced_at?->toDateString(),
            'source_url' => $this->source_url,
        ];
    }
}
