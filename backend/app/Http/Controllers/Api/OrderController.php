<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Product;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Pemesanan oleh pengguna. Pembayaran berupa simulasi (tanpa gerbang pembayaran nyata).
 * Satu checkout dipecah menjadi satu pesanan per UMKM.
 */
class OrderController extends Controller
{
    public function index(Request $request)
    {
        $query = $request->user()->orders()->with(['items.product', 'umkm'])->latest();
        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        return $this->paginated($query->paginate($this->perPage($request)), fn (Order $o) => $o->toApiArray());
    }

    public function show(Request $request, int $id)
    {
        $order = $request->user()->orders()->with(['items.product', 'umkm'])->findOrFail($id);

        return $this->ok($order->toApiArray());
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'items' => ['required', 'array', 'min:1', 'max:50'],
            'items.*.product_id' => ['required', 'integer', 'distinct', 'exists:products,id'],
            'items.*.quantity' => ['required', 'integer', 'min:1', 'max:100'],
            'recipient_name' => ['required', 'string', 'max:255'],
            'phone' => ['required', 'string', 'max:30'],
            'address' => ['required', 'string', 'max:1000'],
            'city' => ['required', 'string', 'max:100'],
            'postal_code' => ['nullable', 'string', 'max:10'],
            'notes' => ['nullable', 'string', 'max:500'],
        ], [
            'items.required' => 'Keranjang masih kosong.',
            'items.*.product_id.distinct' => 'Produk yang sama tercantum lebih dari sekali.',
        ]);

        $user = $request->user();
        $quantities = collect($data['items'])->pluck('quantity', 'product_id');

        $orders = DB::transaction(function () use ($data, $user, $quantities) {
            $products = Product::whereIn('id', $quantities->keys())->lockForUpdate()->get()->keyBy('id');

            $errors = [];
            foreach ($quantities as $productId => $qty) {
                $p = $products->get($productId);
                if (! $p || $p->status !== 'published') {
                    $errors[] = 'Produk '.($p?->name ?? "#{$productId}").' tidak tersedia.';
                } elseif ($p->stock < $qty) {
                    $errors[] = "Stok {$p->name} tersisa {$p->stock}.";
                }
            }
            if ($errors !== []) {
                abort(response()->json(['success' => false, 'message' => $errors[0], 'errors' => ['items' => $errors]], 422));
            }

            $created = [];
            foreach ($products->groupBy('umkm_profile_id') as $umkmId => $group) {
                $subtotal = $group->sum(fn (Product $p) => $p->price * $quantities[$p->id]);
                $shipping = (int) config('taksu.shipping_fee', 15000);

                $order = Order::create([
                    'code' => 'TU'.now()->format('ymd').strtoupper(Str::random(6)),
                    'user_id' => $user->id,
                    'umkm_profile_id' => $umkmId,
                    'status' => 'pending_payment',
                    'subtotal' => $subtotal,
                    'shipping_fee' => $shipping,
                    'total' => $subtotal + $shipping,
                    'commission' => (int) round($subtotal * (float) config('taksu.commission_rate', 0.10)),
                    'recipient_name' => $data['recipient_name'],
                    'phone' => $data['phone'],
                    'address' => $data['address'],
                    'city' => $data['city'],
                    'postal_code' => $data['postal_code'] ?? null,
                    'notes' => $data['notes'] ?? null,
                    'payment_method' => 'simulasi',
                ]);

                foreach ($group as $p) {
                    $qty = (int) $quantities[$p->id];
                    $order->items()->create([
                        'product_id' => $p->id,
                        'product_name' => $p->name,
                        'price' => $p->price,
                        'quantity' => $qty,
                        'subtotal' => $p->price * $qty,
                    ]);
                    $p->decrement('stock', $qty);
                }

                $created[] = $order;
            }

            return $created;
        });

        $orders = collect($orders)->map(fn (Order $o) => $o->load(['items.product', 'umkm'])->toApiArray());

        return $this->ok([
            'orders' => $orders,
            'grand_total' => $orders->sum('total'),
        ], 'Pesanan dibuat. Silakan lakukan pembayaran.', 201);
    }

    /** Pembayaran simulasi. */
    public function pay(Request $request, int $id)
    {
        $order = $request->user()->orders()->findOrFail($id);
        if ($order->status !== 'pending_payment') {
            return $this->fail('Pesanan ini tidak menunggu pembayaran.');
        }

        $order->update(['status' => 'paid', 'paid_at' => now()]);

        return $this->ok($order->load(['items.product', 'umkm'])->toApiArray(), 'Pembayaran (simulasi) berhasil.');
    }

    public function cancel(Request $request, int $id)
    {
        $order = $request->user()->orders()->with('items')->findOrFail($id);
        if (! in_array($order->status, ['pending_payment', 'paid'], true)) {
            return $this->fail('Pesanan yang sudah diproses tidak dapat dibatalkan.');
        }

        DB::transaction(function () use ($order) {
            foreach ($order->items as $item) {
                if ($item->product_id) {
                    Product::whereKey($item->product_id)->increment('stock', $item->quantity);
                }
            }
            $order->update(['status' => 'cancelled', 'cancelled_at' => now()]);
        });

        return $this->ok($order->fresh(['items.product', 'umkm'])->toApiArray(), 'Pesanan dibatalkan.');
    }

    /** Pengguna mengonfirmasi pesanan diterima. */
    public function complete(Request $request, int $id)
    {
        $order = $request->user()->orders()->with('items')->findOrFail($id);
        if ($order->status !== 'shipped') {
            return $this->fail('Pesanan belum dikirim.');
        }

        DB::transaction(function () use ($order) {
            foreach ($order->items as $item) {
                if ($item->product_id) {
                    Product::whereKey($item->product_id)->increment('sold_count', $item->quantity);
                }
            }
            $order->update(['status' => 'completed', 'completed_at' => now()]);
        });

        return $this->ok($order->fresh(['items.product', 'umkm'])->toApiArray(), 'Terima kasih, pesanan selesai.');
    }
}
