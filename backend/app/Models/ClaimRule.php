<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ClaimRule extends Model
{
    protected $fillable = ['phrase', 'match_type', 'applies_to', 'severity', 'message', 'reference', 'is_active'];

    protected $casts = ['applies_to' => 'array', 'is_active' => 'boolean'];

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'phrase' => $this->phrase,
            'match_type' => $this->match_type,
            'applies_to' => $this->applies_to,
            'severity' => $this->severity,
            'message' => $this->message,
            'reference' => $this->reference,
            'is_active' => $this->is_active,
        ];
    }
}
