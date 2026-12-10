<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Condition;
use App\Models\Consultation;
use App\Models\Practitioner;
use App\Models\Verification;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Validation\Rule;

/**
 * Pengajuan konsultasi oleh pengguna. Ringkasan hasil Cek Dulu dan Cek Aman
 * diteruskan kepada praktisi sebagai lapisan verifikasi manusia.
 */
class ConsultationController extends Controller
{
    public function index(Request $request)
    {
        $page = $request->user()->consultations()->with('practitioner')->latest()->paginate($this->perPage($request));

        return $this->paginated($page, fn (Consultation $c) => $c->toApiArray());
    }

    public function show(Request $request, int $id)
    {
        $c = $request->user()->consultations()->with('practitioner')->findOrFail($id);

        return $this->ok($c->toApiArray());
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'practitioner_id' => ['required', 'integer', 'exists:practitioners,id'],
            'scheduled_at' => ['required', 'date', 'after:now'],
            'mode' => ['required', Rule::in(['online', 'offline'])],
            'complaint' => ['required', 'string', 'min:10', 'max:2000'],
            'verification_uuid' => ['nullable', 'string', 'exists:verifications,uuid'],
        ], [
            'scheduled_at.after' => 'Jadwal harus setelah waktu sekarang.',
            'complaint.min' => 'Ceritakan keluhan atau pertanyaan minimal 10 karakter.',
        ]);

        $user = $request->user();
        $practitioner = Practitioner::verified()->find($data['practitioner_id']);
        if (! $practitioner) {
            return $this->fail('Praktisi belum terverifikasi atau tidak tersedia.');
        }

        $summary = [
            'conditions' => Condition::whereIn('code', $user->conditionCodes())->pluck('name')->values(),
            'cek_dulu' => null,
        ];

        $verificationId = null;
        if (! empty($data['verification_uuid'])) {
            $v = Verification::where('uuid', $data['verification_uuid'])->first();
            // Hanya hasil milik pengguna sendiri (atau hasil anonim) yang boleh diteruskan.
            if ($v && ($v->user_id === null || $v->user_id === $user->id)) {
                $verificationId = $v->id;
                $summary['cek_dulu'] = $v->practitionerSummary();
            }
        }

        $consultation = Consultation::create([
            'user_id' => $user->id,
            'practitioner_id' => $practitioner->id,
            'verification_id' => $verificationId,
            // Simpan dalam zona waktu aplikasi agar tidak bergeser bila klien mengirim UTC.
            'scheduled_at' => Carbon::parse($data['scheduled_at'])->setTimezone(config('app.timezone')),
            'mode' => $data['mode'],
            'complaint' => $data['complaint'],
            'status' => 'requested',
            'fee' => $practitioner->fee,
            'summary' => $summary,
        ]);

        return $this->ok($consultation->load('practitioner')->toApiArray(), 'Pengajuan jadwal terkirim ke praktisi.', 201);
    }

    public function cancel(Request $request, int $id)
    {
        $c = $request->user()->consultations()->findOrFail($id);
        if (! in_array($c->status, ['requested', 'accepted'], true)) {
            return $this->fail('Konsultasi ini tidak dapat dibatalkan.');
        }
        $c->update(['status' => 'cancelled']);

        return $this->ok($c->load('practitioner')->toApiArray(), 'Konsultasi dibatalkan.');
    }
}
