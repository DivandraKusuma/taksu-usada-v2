<?php

namespace App\Http\Controllers\Api\Practitioner;

use App\Http\Controllers\Controller;
use App\Models\Consultation;
use App\Models\Practitioner;
use App\Support\Media;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** Panel praktisi: profil dan pengelolaan pengajuan konsultasi. */
class PractitionerController extends Controller
{
    private function practitioner(Request $request): Practitioner
    {
        $p = $request->user()->practitioner;
        abort_if(! $p, 404, 'Profil praktisi tidak ditemukan.');

        return $p;
    }

    public function show(Request $request)
    {
        return $this->ok($this->practitioner($request)->toApiArray());
    }

    public function update(Request $request)
    {
        $p = $this->practitioner($request);
        $data = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'title' => ['nullable', 'string', 'max:255'],
            'type' => ['sometimes', Rule::in(Practitioner::TYPES)],
            'credential' => ['sometimes', 'required', 'string', 'max:255'],
            'specialization' => ['nullable', 'string', 'max:255'],
            'bio' => ['nullable', 'string', 'max:2000'],
            'city' => ['nullable', 'string', 'max:100'],
            'fee' => ['sometimes', 'integer', 'min:0', 'max:10000000'],
            'available_days' => ['nullable'],
            'available_hours' => ['nullable', 'string', 'max:50'],
            'photo' => ['nullable', 'image', 'max:4096'],
        ]);

        if (array_key_exists('available_days', $data)) {
            $days = $data['available_days'];
            if (is_string($days)) {
                $decoded = json_decode($days, true);
                $days = is_array($decoded) ? $decoded : array_map('trim', explode(',', $days));
            }
            $data['available_days'] = array_values(array_filter((array) $days, fn ($d) => is_string($d) && $d !== ''));
        }

        if ($request->hasFile('photo')) {
            Media::delete($p->photo);
            $data['photo'] = Media::store($request->file('photo'), 'practitioners');
        } else {
            unset($data['photo']);
        }

        // Kredensial yang berubah wajib diverifikasi ulang admin.
        if (isset($data['credential']) && $data['credential'] !== $p->credential) {
            $data['status'] = 'pending';
        }

        $p->update($data);

        return $this->ok($p->fresh()->toApiArray(), 'Profil praktisi diperbarui.');
    }

    public function consultations(Request $request)
    {
        $query = $this->practitioner($request)->consultations()->with(['user', 'practitioner'])->orderBy('scheduled_at');
        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        return $this->paginated($query->paginate($this->perPage($request)), fn (Consultation $c) => $c->toApiArray());
    }

    public function respond(Request $request, int $id)
    {
        $c = $this->practitioner($request)->consultations()->findOrFail($id);
        $data = $request->validate([
            'action' => ['required', Rule::in(['accept', 'reject'])],
            'note' => ['nullable', 'string', 'max:2000'],
        ]);

        if ($c->status !== 'requested') {
            return $this->fail('Pengajuan ini sudah ditanggapi.');
        }

        $c->update([
            'status' => $data['action'] === 'accept' ? 'accepted' : 'rejected',
            'practitioner_note' => $data['note'] ?? $c->practitioner_note,
            'responded_at' => now(),
        ]);

        return $this->ok($c->fresh(['user', 'practitioner'])->toApiArray(), 'Tanggapan terkirim.');
    }

    public function complete(Request $request, int $id)
    {
        $c = $this->practitioner($request)->consultations()->findOrFail($id);
        $data = $request->validate([
            'note' => ['required', 'string', 'max:5000'],
        ], ['note.required' => 'Tuliskan catatan/rekomendasi untuk pengguna.']);

        if ($c->status !== 'accepted') {
            return $this->fail('Hanya konsultasi terjadwal yang dapat diselesaikan.');
        }

        $c->update(['status' => 'completed', 'practitioner_note' => $data['note'], 'completed_at' => now()]);

        return $this->ok($c->fresh(['user', 'practitioner'])->toApiArray(), 'Konsultasi selesai.');
    }
}
