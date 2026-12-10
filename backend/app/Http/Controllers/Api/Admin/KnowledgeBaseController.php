<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\Article;
use App\Models\Category;
use App\Models\ClaimRule;
use App\Models\Condition;
use App\Models\Herb;
use App\Models\IllegalProduct;
use App\Models\RegistryEntry;
use App\Models\SafetyEntry;
use App\Support\Media;
use App\Verification\NieParser;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

/**
 * Pengelolaan basis pengetahuan terkurasi: registri NIE, daftar ilegal, aturan klaim,
 * tanaman, kondisi, kategori, artikel, dan matriks keamanan.
 *
 * Rute: /api/admin/kb/{resource}  (GET, POST)  dan  /api/admin/kb/{resource}/{id}  (GET, POST=update, DELETE)
 */
class KnowledgeBaseController extends Controller
{
    private const RESOURCES = [
        'registry' => RegistryEntry::class,
        'illegal-products' => IllegalProduct::class,
        'claim-rules' => ClaimRule::class,
        'herbs' => Herb::class,
        'conditions' => Condition::class,
        'categories' => Category::class,
        'articles' => Article::class,
    ];

    public function index(Request $request, string $resource)
    {
        $class = $this->resolve($resource);
        $query = $class::query()->latest('id');

        if ($q = trim((string) $request->query('q', ''))) {
            $column = match ($resource) {
                'registry', 'illegal-products' => 'product_name',
                'claim-rules' => 'phrase',
                'articles' => 'title',
                default => 'name',
            };
            $query->where(function ($w) use ($column, $q, $resource) {
                $w->where($column, 'like', "%{$q}%");
                if (in_array($resource, ['registry', 'illegal-products'], true)) {
                    $w->orWhere('nie', 'like', '%'.strtoupper(preg_replace('/[^A-Za-z0-9]/', '', $q)).'%');
                }
            });
        }
        if ($resource === 'articles') {
            $query->with('herb');
        }

        return $this->paginated($query->paginate($this->perPage($request, 50)), fn (Model $m) => $this->present($resource, $m));
    }

    public function show(string $resource, int $id)
    {
        $class = $this->resolve($resource);

        return $this->ok($this->present($resource, $class::findOrFail($id), true));
    }

    public function store(Request $request, string $resource)
    {
        $class = $this->resolve($resource);
        $data = $this->validated($request, $resource, null);
        $model = $class::create($data);

        return $this->ok($this->present($resource, $model->fresh(), true), 'Data ditambahkan.', 201);
    }

    public function update(Request $request, string $resource, int $id)
    {
        $class = $this->resolve($resource);
        $model = $class::findOrFail($id);
        $data = $this->validated($request, $resource, $model);
        $model->update($data);

        return $this->ok($this->present($resource, $model->fresh(), true), 'Data diperbarui.');
    }

    public function destroy(string $resource, int $id)
    {
        $class = $this->resolve($resource);
        $model = $class::findOrFail($id);

        if ($resource === 'categories' && $model->products()->exists()) {
            return $this->fail('Kategori masih dipakai produk.');
        }
        if ($resource === 'articles') {
            Media::delete($model->image);
        }
        $model->delete();

        return $this->ok(null, 'Data dihapus.');
    }

    // ===== Matriks keamanan =====

    /** Grid tanaman × kondisi untuk editor matriks. */
    public function safetyMatrix()
    {
        $herbs = Herb::orderBy('name')->get();
        $conditions = Condition::orderBy('id')->get();
        $entries = SafetyEntry::all()->groupBy('herb_id');

        return $this->ok([
            'conditions' => $conditions->map->toApiArray()->values(),
            'rows' => $herbs->map(fn (Herb $h) => [
                'herb' => $h->toApiArray(),
                'cells' => $conditions->map(function (Condition $c) use ($entries, $h) {
                    $e = ($entries->get($h->id) ?? collect())->firstWhere('condition_id', $c->id);

                    return $e ? [
                        'id' => $e->id,
                        'condition_id' => $c->id,
                        'status' => $e->status,
                        'note' => $e->note,
                        'source' => $e->source,
                        'source_url' => $e->source_url,
                        'is_draft' => $e->is_draft,
                        'validated_by' => $e->validated_by,
                    ] : ['id' => null, 'condition_id' => $c->id, 'status' => 'belum_ada_data'];
                })->values(),
            ])->values(),
        ]);
    }

    public function upsertSafety(Request $request)
    {
        $data = $request->validate([
            'herb_id' => ['required', 'integer', 'exists:herbs,id'],
            'condition_id' => ['required', 'integer', 'exists:conditions,id'],
            'status' => ['required', Rule::in(array_merge(SafetyEntry::STATUSES, ['belum_ada_data']))],
            'note' => ['nullable', 'string', 'max:2000'],
            'source' => ['required_unless:status,belum_ada_data', 'nullable', 'string', 'max:1000'],
            'source_url' => ['nullable', 'url', 'max:255'],
            'is_draft' => ['nullable', 'boolean'],
            'validated_by' => ['nullable', 'string', 'max:255'],
        ], ['source.required_unless' => 'Setiap status keamanan wajib disertai sumber rujukan.']);

        $key = ['herb_id' => $data['herb_id'], 'condition_id' => $data['condition_id']];

        // "Belum ada data" = tidak ada entri.
        if ($data['status'] === 'belum_ada_data') {
            SafetyEntry::where($key)->delete();

            return $this->ok(null, 'Entri dihapus; status menjadi "Belum ada data".');
        }

        $isDraft = $data['is_draft'] ?? true;
        $entry = SafetyEntry::updateOrCreate($key, [
            'status' => $data['status'],
            'note' => $data['note'] ?? null,
            'source' => $data['source'],
            'source_url' => $data['source_url'] ?? null,
            'is_draft' => $isDraft,
            'validated_by' => $isDraft ? null : ($data['validated_by'] ?? $request->user()->name),
            'validated_at' => $isDraft ? null : now(),
        ]);

        return $this->ok($entry->load(['herb', 'condition'])->toApiArray(), 'Matriks keamanan diperbarui.');
    }

    // ===== Helper =====

    private function resolve(string $resource): string
    {
        abort_unless(isset(self::RESOURCES[$resource]), 404, 'Sumber data tidak dikenal.');

        return self::RESOURCES[$resource];
    }

    private function present(string $resource, Model $m, bool $full = false): array
    {
        return match ($resource) {
            'articles' => $m->toApiArray(true),
            'categories' => ['id' => $m->id, 'name' => $m->name, 'slug' => $m->slug, 'icon' => $m->icon, 'description' => $m->description],
            default => $m->toApiArray(),
        };
    }

    private function validated(Request $request, string $resource, ?Model $model): array
    {
        $id = $model?->id;
        $types = ['jamu', 'oht', 'fitofarmaka'];

        $data = match ($resource) {
            'registry' => $request->validate([
                'nie' => ['required', 'string', 'max:40', function ($attr, $value, $fail) use ($id) {
                    $p = NieParser::parse($value);
                    if (! $p['valid']) {
                        $fail($p['message']);

                        return;
                    }
                    if (RegistryEntry::where('nie', $p['normalized'])->when($id, fn ($q) => $q->where('id', '!=', $id))->exists()) {
                        $fail('NIE sudah tercatat di registri.');
                    }
                }],
                'product_name' => ['required', 'string', 'max:255'],
                'manufacturer' => ['nullable', 'string', 'max:255'],
                'product_type' => ['nullable', Rule::in($types)],
                'valid_until' => ['nullable', 'date'],
                'source_url' => ['nullable', 'url', 'max:255'],
                'notes' => ['nullable', 'string', 'max:2000'],
            ]),
            'illegal-products' => $request->validate([
                'product_name' => ['required', 'string', 'max:255'],
                'nie' => ['nullable', 'string', 'max:40'],
                'manufacturer' => ['nullable', 'string', 'max:255'],
                'reason' => ['required', 'string', 'max:2000'],
                'announcement_ref' => ['nullable', 'string', 'max:255'],
                'announced_at' => ['nullable', 'date'],
                'source_url' => ['nullable', 'url', 'max:255'],
            ]),
            'claim-rules' => $request->validate([
                'phrase' => ['required', 'string', 'max:255', function ($attr, $value, $fail) use ($request) {
                    if ($request->input('match_type') === 'regex' && @preg_match('/'.str_replace('/', '\/', $value).'/iu', '') === false) {
                        $fail('Pola regex tidak valid.');
                    }
                }],
                'match_type' => ['required', Rule::in(['contains', 'regex'])],
                'applies_to' => ['nullable', 'array'],
                'applies_to.*' => [Rule::in($types)],
                'severity' => ['required', Rule::in(['tinggi', 'sedang', 'rendah'])],
                'message' => ['required', 'string', 'max:1000'],
                'reference' => ['nullable', 'string', 'max:255'],
                'is_active' => ['nullable', 'boolean'],
            ]),
            'herbs' => $request->validate([
                'name' => ['required', 'string', 'max:255'],
                'slug' => ['nullable', 'string', 'max:255', Rule::unique('herbs', 'slug')->ignore($id)],
                'latin_name' => ['nullable', 'string', 'max:255'],
                'local_name' => ['nullable', 'string', 'max:255'],
                'aliases' => ['nullable'],
                'part_used' => ['nullable', 'string', 'max:255'],
            ]),
            'conditions' => $request->validate([
                'code' => ['required', 'string', 'max:50', 'regex:/^[a-z0-9_]+$/', Rule::unique('conditions', 'code')->ignore($id)],
                'name' => ['required', 'string', 'max:255'],
                'group' => ['required', Rule::in(['obat_rutin', 'kehamilan', 'organ', 'lainnya'])],
                'description' => ['nullable', 'string', 'max:1000'],
            ]),
            'categories' => $request->validate([
                'name' => ['required', 'string', 'max:255'],
                'slug' => ['nullable', 'string', 'max:255', Rule::unique('categories', 'slug')->ignore($id)],
                'icon' => ['nullable', 'string', 'max:50'],
                'description' => ['nullable', 'string', 'max:1000'],
            ]),
            'articles' => $request->validate([
                'title' => ['required', 'string', 'max:255'],
                'slug' => ['nullable', 'string', 'max:255', Rule::unique('articles', 'slug')->ignore($id)],
                'herb_id' => ['nullable', 'integer', 'exists:herbs,id'],
                'category' => ['nullable', 'string', 'max:100'],
                'summary' => ['nullable', 'string', 'max:1000'],
                'traditional_text' => ['nullable', 'string'],
                'traditional_source' => ['nullable', 'string', 'max:255'],
                'scientific_text' => ['nullable', 'string'],
                'scientific_refs' => ['nullable'],
                'safety_text' => ['nullable', 'string'],
                'is_published' => ['nullable', 'boolean'],
                'image' => ['nullable', 'image', 'max:4096'],
            ]),
        };

        // Normalisasi
        if (in_array($resource, ['herbs', 'categories', 'articles'], true)) {
            $source = $resource === 'articles' ? $data['title'] : $data['name'];
            if (empty($data['slug'])) {
                $data['slug'] = $model?->slug ?: $this->uniqueSlug(self::RESOURCES[$resource], $source);
            } else {
                $data['slug'] = Str::slug($data['slug']);
            }
        }
        if ($resource === 'herbs' && array_key_exists('aliases', $data)) {
            $data['aliases'] = $this->list($data['aliases']);
        }
        if ($resource === 'articles') {
            if (array_key_exists('scientific_refs', $data)) {
                $data['scientific_refs'] = $this->list($data['scientific_refs']);
            }
            if ($request->hasFile('image')) {
                Media::delete($model?->image);
                $data['image'] = Media::store($request->file('image'), 'articles');
            } else {
                unset($data['image']);
            }
            $published = $data['is_published'] ?? $model?->is_published ?? true;
            if ($published && ! $model?->published_at) {
                $data['published_at'] = now();
            }
        }
        if ($resource === 'claim-rules' && empty($data['applies_to'])) {
            $data['applies_to'] = null;
        }

        return $data;
    }

    private function uniqueSlug(string $class, string $name): string
    {
        $base = Str::slug($name) ?: 'item';
        $slug = $base;
        $i = 2;
        while ($class::where('slug', $slug)->exists()) {
            $slug = $base.'-'.$i++;
        }

        return $slug;
    }

    private function list(mixed $value): array
    {
        if (is_string($value)) {
            $decoded = json_decode($value, true);
            $value = is_array($decoded) ? $decoded : preg_split('/[\n,;]+/', $value);
        }

        return array_values(array_filter(array_map(fn ($v) => trim((string) $v), (array) $value), fn ($v) => $v !== ''));
    }
}
