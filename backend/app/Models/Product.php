<?php

namespace App\Models;

use App\Support\Media;
use App\Verification\CekDuluEngine;
use App\Verification\LegalityChecker;
use App\Verification\NieParser;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Str;

class Product extends Model
{
    public const STATUSES = ['draft', 'pending_review', 'published', 'rejected', 'suspended'];

    public const TYPES = ['jamu', 'oht', 'fitofarmaka'];

    /** Kolom label yang mempengaruhi hasil Cek Dulu. */
    public const LABEL_FIELDS = [
        'name', 'nie', 'product_type', 'composition', 'claims', 'usage_instructions', 'warnings', 'netto',
        'manufacturer_address', 'expiry', 'batch', 'route', 'evidence_level',
    ];

    protected $fillable = [
        'umkm_profile_id', 'category_id', 'name', 'slug', 'description', 'price', 'stock', 'images',
        'nie', 'product_type', 'composition', 'claims', 'usage_instructions', 'warnings', 'netto',
        'manufacturer_address', 'expiry', 'batch', 'route', 'evidence_level',
        'local_ingredient_pct', 'local_impact_note',
        'status', 'admin_note', 'trust_score', 'verdict', 'latest_verification_id', 'published_at', 'sold_count',
    ];

    protected $casts = [
        'images' => 'array',
        'composition' => 'array',
        'price' => 'integer',
        'stock' => 'integer',
        'trust_score' => 'float',
        'local_ingredient_pct' => 'integer',
        'sold_count' => 'integer',
        'published_at' => 'datetime',
    ];

    protected static function booted(): void
    {
        static::creating(function (Product $p) {
            if (empty($p->slug)) {
                $p->slug = static::uniqueSlug($p->name);
            }
        });
    }

    public static function uniqueSlug(string $name): string
    {
        $base = Str::slug($name) ?: 'produk';
        $slug = $base;
        $i = 2;
        while (static::where('slug', $slug)->exists()) {
            $slug = $base.'-'.$i++;
        }

        return $slug;
    }

    public function umkm(): BelongsTo
    {
        return $this->belongsTo(UmkmProfile::class, 'umkm_profile_id');
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function herbs(): BelongsToMany
    {
        return $this->belongsToMany(Herb::class);
    }

    public function verifications(): HasMany
    {
        return $this->hasMany(Verification::class);
    }

    public function latestVerification(): BelongsTo
    {
        return $this->belongsTo(Verification::class, 'latest_verification_id');
    }

    public function scopePublished(Builder $query): Builder
    {
        return $query->where('status', 'published');
    }

    /** Data label dalam format masukan mesin Cek Dulu. */
    public function labelFields(): array
    {
        return [
            'name' => $this->name,
            'nie' => $this->nie,
            'product_type' => $this->product_type,
            'composition' => $this->composition ?? [],
            'manufacturer' => $this->umkm?->business_name,
            'manufacturer_address' => $this->manufacturer_address,
            'netto' => $this->netto,
            'claims' => $this->claims,
            'usage_instructions' => $this->usage_instructions,
            'warnings' => $this->warnings,
            'expiry' => $this->expiry,
            'batch' => $this->batch,
            'route' => $this->route,
            'evidence_level' => $this->evidence_level,
        ];
    }

    public function imageUrls(): array
    {
        return array_values(array_filter(array_map(fn ($p) => Media::url($p), $this->images ?? [])));
    }

    public function toCardArray(): array
    {
        return [
            'id' => $this->id,
            'slug' => $this->slug,
            'name' => $this->name,
            'price' => $this->price,
            'stock' => $this->stock,
            'image_url' => $this->imageUrls()[0] ?? null,
            'product_type' => $this->product_type,
            'product_type_label' => $this->product_type ? LegalityChecker::typeLabel($this->product_type) : null,
            'trust_score' => $this->trust_score,
            'verdict' => $this->verdict,
            'verdict_label' => $this->verdict ? (CekDuluEngine::VERDICT_LABELS[$this->verdict] ?? null) : null,
            'status' => $this->status,
            'category' => $this->category ? ['id' => $this->category->id, 'name' => $this->category->name, 'slug' => $this->category->slug] : null,
            'umkm' => $this->umkm ? ['id' => $this->umkm->id, 'business_name' => $this->umkm->business_name, 'city' => $this->umkm->city] : null,
            'local_ingredient_pct' => $this->local_ingredient_pct,
            'sold_count' => $this->sold_count,
        ];
    }

    public function toDetailArray(): array
    {
        return $this->toCardArray() + [
            'description' => $this->description,
            'images' => $this->imageUrls(),
            'nie' => $this->nie,
            'nie_display' => NieParser::display(NieParser::parse($this->nie)['normalized']),
            'composition' => $this->composition ?? [],
            'claims' => $this->claims,
            'usage_instructions' => $this->usage_instructions,
            'warnings' => $this->warnings,
            'netto' => $this->netto,
            'manufacturer_address' => $this->manufacturer_address,
            'expiry' => $this->expiry,
            'batch' => $this->batch,
            'route' => $this->route,
            'evidence_level' => $this->evidence_level,
            'evidence_label' => $this->evidence_level ? (CekDuluEngine::EVIDENCE_LABELS[$this->evidence_level] ?? null) : null,
            'local_impact_note' => $this->local_impact_note,
            'category_id' => $this->category_id,
            'admin_note' => $this->admin_note,
            'published_at' => $this->published_at?->toIso8601String(),
            'herbs' => $this->relationLoaded('herbs') ? $this->herbs->map->toApiArray()->values() : [],
        ];
    }
}
