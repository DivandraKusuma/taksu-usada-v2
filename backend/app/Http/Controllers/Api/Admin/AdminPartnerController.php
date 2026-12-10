<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\Practitioner;
use App\Models\UmkmProfile;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** Verifikasi UMKM dan praktisi. */
class AdminPartnerController extends Controller
{
    public function umkm(Request $request)
    {
        $query = UmkmProfile::with('user')->withCount('products')->latest();
        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        return $this->paginated($query->paginate($this->perPage($request)), fn (UmkmProfile $u) => $u->toApiArray() + [
            'email' => $u->user?->email,
            'products_count' => $u->products_count,
            'created_at' => $u->created_at?->toIso8601String(),
        ]);
    }

    public function verifyUmkm(Request $request, int $id)
    {
        $umkm = UmkmProfile::findOrFail($id);
        $data = $this->decision($request);

        $umkm->update([
            'status' => $data['status'],
            'admin_note' => $data['note'] ?? null,
            'verified_at' => $data['status'] === 'verified' ? now() : null,
        ]);

        return $this->ok($umkm->fresh()->toApiArray(), 'Status UMKM diperbarui.');
    }

    public function practitioners(Request $request)
    {
        $query = Practitioner::with('user')->latest();
        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        return $this->paginated($query->paginate($this->perPage($request)), fn (Practitioner $p) => $p->toApiArray(true));
    }

    public function verifyPractitioner(Request $request, int $id)
    {
        $p = Practitioner::findOrFail($id);
        $data = $this->decision($request);

        $p->update([
            'status' => $data['status'],
            'admin_note' => $data['note'] ?? null,
            'verified_at' => $data['status'] === 'verified' ? now() : null,
        ]);

        return $this->ok($p->fresh('user')->toApiArray(true), 'Status praktisi diperbarui.');
    }

    private function decision(Request $request): array
    {
        return $request->validate([
            'status' => ['required', Rule::in(['verified', 'rejected', 'pending'])],
            'note' => ['required_if:status,rejected', 'nullable', 'string', 'max:1000'],
        ], ['note.required_if' => 'Tuliskan alasan penolakan.']);
    }
}
