<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Article;
use App\Models\Category;
use App\Models\Condition;
use App\Models\Herb;
use App\Models\Practitioner;
use App\Models\Product;
use App\Models\SafetyEntry;
use App\Services\VerificationService;
use App\Verification\SafetyChecker;
use Illuminate\Http\Request;

/** Endpoint publik: marketplace, edukasi, basis pengetahuan, direktori praktisi. */
class CatalogController extends Controller
{
    public function __construct(private VerificationService $verifier) {}

    public function categories()
    {
        return $this->ok(Category::withCount(['products' => fn ($q) => $q->published()])->orderBy('name')->get()
            ->map(fn (Category $c) => [
                'id' => $c->id, 'name' => $c->name, 'slug' => $c->slug, 'icon' => $c->icon,
                'description' => $c->description, 'products_count' => $c->products_count,
            ]));
    }

    public function conditions()
    {
        return $this->ok(Condition::orderBy('id')->get()->map->toApiArray());
    }

    /**
     * Daftar produk tayang.
     * Query: q, category (slug/id), type, min_trust (0..1), safe_for (kode kondisi, dipisah koma), sort (trust|price_asc|price_desc|newest|popular)
     */
    public function products(Request $request)
    {
        $query = Product::published()->with(['umkm', 'category']);

        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(function ($w) use ($q) {
                $w->where('name', 'like', "%{$q}%")
                    ->orWhere('description', 'like', "%{$q}%")
                    ->orWhereHas('herbs', fn ($h) => $h->where(
                        fn ($hw) => $hw->where('name', 'like', "%{$q}%")->orWhere('latin_name', 'like', "%{$q}%")
                    ));
            });
        }

        if ($cat = $request->query('category')) {
            $query->whereHas('category', fn ($c) => is_numeric($cat) ? $c->where('id', $cat) : $c->where('slug', $cat));
        }

        if ($type = $request->query('type')) {
            $query->where('product_type', $type);
        }

        if (is_numeric($request->query('min_trust'))) {
            $query->where('trust_score', '>=', (float) $request->query('min_trust'));
        }

        // Cek Aman: saring produk yang tidak memuat bahan berstatus Hindari/Hati-hati untuk kondisi pengguna.
        $safeFor = $this->conditionsFrom($request->query('safe_for', ''));
        if ($safeFor !== []) {
            $risky = SafetyEntry::whereIn('status', ['hindari', 'hati_hati'])
                ->whereHas('condition', fn ($c) => $c->whereIn('code', $safeFor))
                ->pluck('herb_id')->unique()->all();
            if ($risky !== []) {
                $query->whereDoesntHave('herbs', fn ($h) => $h->whereIn('herbs.id', $risky));
            }
        }

        match ($request->query('sort', 'trust')) {
            'price_asc' => $query->orderBy('price'),
            'price_desc' => $query->orderByDesc('price'),
            'newest' => $query->orderByDesc('published_at'),
            'popular' => $query->orderByDesc('sold_count'),
            default => $query->orderByDesc('trust_score')->orderByDesc('published_at'),
        };

        return $this->paginated($query->paginate($this->perPage($request)), fn (Product $p) => $p->toCardArray());
    }

    /** Detail produk + hasil Cek Dulu terbaru + Cek Aman untuk kondisi (query "conditions"). */
    public function product(Request $request, string $idOrSlug)
    {
        $product = Product::published()
            ->with(['umkm', 'category', 'herbs', 'latestVerification'])
            ->where(fn ($q) => is_numeric($idOrSlug) ? $q->where('id', $idOrSlug) : $q->where('slug', $idOrSlug))
            ->firstOrFail();

        $conditions = $this->conditionsFrom($request->query('conditions', ''));
        if ($conditions === [] && ($user = auth('sanctum')->user())) {
            $conditions = $user->conditionCodes();
        }

        $verification = $product->latestVerification;
        $result = $verification?->result ?? [];

        return $this->ok($product->toDetailArray() + [
            'verification' => $verification ? [
                'uuid' => $verification->uuid,
                'checked_at' => $verification->created_at?->toIso8601String(),
                'verdict' => $result['verdict'] ?? null,
                'verdict_label' => $result['verdict_label'] ?? null,
                'summary' => $result['summary'] ?? null,
                'trust_score' => $result['trust_score'] ?? null,
                'trust_level' => $result['trust_level'] ?? null,
                'scores' => $result['scores'] ?? null,
                'weights' => $result['weights'] ?? null,
                'legality' => [
                    'status' => $result['legality']['status'] ?? null,
                    'reasons' => $result['legality']['reasons'] ?? [],
                    'registry' => $result['legality']['registry'] ?? null,
                ],
                'claims' => $result['claims'] ?? null,
                'labeling' => $result['labeling'] ?? null,
                'reasons' => $result['reasons'] ?? [],
                'cek_bpom_url' => $result['cek_bpom_url'] ?? config('taksu.cek_bpom_url'),
            ] : null,
            'safety' => $this->verifier->productSafety($product, $conditions),
            'conditions' => $conditions,
            'disclaimer' => config('taksu.disclaimer'),
        ]);
    }

    public function herbs(Request $request)
    {
        $query = Herb::query()->orderBy('name');
        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(fn ($w) => $w->where('name', 'like', "%{$q}%")
                ->orWhere('latin_name', 'like', "%{$q}%")
                ->orWhere('local_name', 'like', "%{$q}%"));
        }

        return $this->ok($query->get()->map->toApiArray());
    }

    /** Detail tanaman + seluruh baris matriks keamanannya + artikel terkait. */
    public function herb(string $slug)
    {
        $herb = Herb::where('slug', $slug)->orWhere('id', is_numeric($slug) ? (int) $slug : 0)->firstOrFail();
        $conditions = Condition::orderBy('id')->get();
        $entries = SafetyEntry::with('condition')->where('herb_id', $herb->id)->get()->keyBy('condition_id');

        $matrix = $conditions->map(function (Condition $c) use ($entries) {
            $e = $entries->get($c->id);
            $status = $e?->status ?? 'belum_ada_data';

            return [
                'condition_code' => $c->code,
                'condition_name' => $c->name,
                'status' => $status,
                'status_label' => SafetyChecker::LABELS[$status] ?? $status,
                'note' => $e?->note,
                'source' => $e?->source,
                'source_url' => $e?->source_url,
                'is_draft' => (bool) ($e?->is_draft ?? false),
            ];
        })->values();

        return $this->ok($herb->toApiArray() + [
            'safety' => $matrix,
            'articles' => $herb->articles()->published()->get()->map(fn (Article $a) => $a->toApiArray()),
        ]);
    }

    public function articles(Request $request)
    {
        $query = Article::published()->with('herb')->orderByDesc('published_at');

        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(fn ($w) => $w->where('title', 'like', "%{$q}%")
                ->orWhere('summary', 'like', "%{$q}%")
                ->orWhereHas('herb', fn ($h) => $h->where('name', 'like', "%{$q}%")));
        }
        if ($cat = $request->query('category')) {
            $query->where('category', $cat);
        }

        return $this->paginated($query->paginate($this->perPage($request)), fn (Article $a) => $a->toApiArray());
    }

    public function articleCategories()
    {
        return $this->ok(Article::published()->whereNotNull('category')->distinct()->orderBy('category')->pluck('category'));
    }

    public function article(string $slug)
    {
        $article = Article::published()->with('herb')->where('slug', $slug)->firstOrFail();
        $article->increment('views_count');

        return $this->ok($article->toApiArray(true));
    }

    public function practitioners(Request $request)
    {
        $query = Practitioner::verified()
            ->withCount(['consultations as completed_count' => fn ($q) => $q->where('status', 'completed')])
            ->orderBy('name');

        if ($type = $request->query('type')) {
            $query->where('type', $type);
        }
        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(fn ($w) => $w->where('name', 'like', "%{$q}%")->orWhere('specialization', 'like', "%{$q}%"));
        }

        return $this->ok($query->get()->map(fn (Practitioner $p) => $p->toApiArray()));
    }

    public function practitioner(int $id)
    {
        $p = Practitioner::verified()
            ->withCount(['consultations as completed_count' => fn ($q) => $q->where('status', 'completed')])
            ->findOrFail($id);

        return $this->ok($p->toApiArray());
    }
}
