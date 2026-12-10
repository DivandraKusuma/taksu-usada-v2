<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Herb extends Model
{
    protected $fillable = ['name', 'slug', 'latin_name', 'local_name', 'aliases', 'part_used'];

    protected $casts = ['aliases' => 'array'];

    public function safetyEntries(): HasMany
    {
        return $this->hasMany(SafetyEntry::class);
    }

    public function articles(): HasMany
    {
        return $this->hasMany(Article::class);
    }

    public function products(): BelongsToMany
    {
        return $this->belongsToMany(Product::class);
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'slug' => $this->slug,
            'latin_name' => $this->latin_name,
            'local_name' => $this->local_name,
            'aliases' => $this->aliases ?? [],
            'part_used' => $this->part_used,
        ];
    }
}
