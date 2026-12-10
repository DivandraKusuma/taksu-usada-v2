<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\CurationItem;
use App\Models\Order;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** Antrean kurasi berkelanjutan dan pemantauan pesanan. */
class AdminCurationController extends Controller
{
    public function index(Request $request)
    {
        $query = CurationItem::with(['user', 'verification'])->latest();
        $query->where('status', $request->query('status', 'open'));
        if ($type = $request->query('type')) {
            $query->where('type', $type);
        }

        return $this->paginated($query->paginate($this->perPage($request)), fn (CurationItem $c) => $c->toApiArray());
    }

    public function resolve(Request $request, int $id)
    {
        $item = CurationItem::findOrFail($id);
        $data = $request->validate([
            'status' => ['required', Rule::in(['resolved', 'dismissed', 'open'])],
            'note' => ['nullable', 'string', 'max:2000'],
        ]);

        $item->update([
            'status' => $data['status'],
            'resolution_note' => $data['note'] ?? null,
            'resolved_by' => $data['status'] === 'open' ? null : $request->user()->id,
            'resolved_at' => $data['status'] === 'open' ? null : now(),
        ]);

        return $this->ok($item->fresh(['user', 'verification'])->toApiArray(), 'Antrean kurasi diperbarui.');
    }

    public function orders(Request $request)
    {
        $query = Order::with(['items.product', 'umkm', 'user'])->latest();
        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        return $this->paginated($query->paginate($this->perPage($request)), fn (Order $o) => $o->toApiArray());
    }
}
