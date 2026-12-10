<?php

namespace App\Models;

use App\Support\Media;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Article extends Model
{
    protected $fillable = [
        'herb_id', 'title', 'slug', 'category', 'image', 'summary', 'traditional_text', 'traditional_source',
        'scientific_text', 'scientific_refs', 'safety_text', 'is_published', 'published_at',
    ];

    protected $casts = [
        'scientific_refs' => 'array',
        'is_published' => 'boolean',
        'published_at' => 'datetime',
        'views_count' => 'integer',
    ];

    public function herb(): BelongsTo
    {
        return $this->belongsTo(Herb::class);
    }

    public function scopePublished($query)
    {
        return $query->where('is_published', true);
    }

    public function toApiArray(bool $full = false): array
    {
        $data = [
            'id' => $this->id,
            'title' => $this->title,
            'slug' => $this->slug,
            'category' => $this->category,
            'image_url' => Media::url($this->image),
            'summary' => $this->summary,
            'herb' => $this->herb?->toApiArray(),
            'is_published' => $this->is_published,
            'views_count' => $this->views_count,
            'published_at' => $this->published_at?->toIso8601String(),
        ];

        if ($full) {
            $data += [
                'herb_id' => $this->herb_id,
                'traditional_text' => $this->traditional_text,
                'traditional_source' => $this->traditional_source,
                'scientific_text' => $this->scientific_text,
                'scientific_refs' => $this->scientific_refs ?? [],
                'safety_text' => $this->safety_text,
            ];
        }

        return $data;
    }
}
