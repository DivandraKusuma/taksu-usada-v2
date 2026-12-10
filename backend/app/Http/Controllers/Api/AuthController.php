<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Condition;
use App\Models\Practitioner;
use App\Models\UmkmProfile;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;

class AuthController extends Controller
{
    /**
     * Pendaftaran. Peran yang dapat dipilih: user (pembeli), umkm, practitioner.
     * Akun UMKM dan praktisi berstatus "pending" sampai diverifikasi admin.
     */
    public function register(Request $request)
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'phone' => ['nullable', 'string', 'max:30'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
            'role' => ['nullable', Rule::in(['user', 'umkm', 'practitioner'])],
            // UMKM
            'business_name' => ['required_if:role,umkm', 'nullable', 'string', 'max:255'],
            'city' => ['nullable', 'string', 'max:100'],
            'address' => ['nullable', 'string', 'max:255'],
            // Praktisi
            'practitioner_type' => ['required_if:role,practitioner', 'nullable', Rule::in(Practitioner::TYPES)],
            'credential' => ['required_if:role,practitioner', 'nullable', 'string', 'max:255'],
            'specialization' => ['nullable', 'string', 'max:255'],
        ], [
            'email.unique' => 'Email sudah terdaftar.',
            'password.confirmed' => 'Konfirmasi kata sandi tidak cocok.',
            'password.min' => 'Kata sandi minimal 8 karakter.',
            'business_name.required_if' => 'Nama usaha wajib diisi untuk akun UMKM.',
            'credential.required_if' => 'Nomor STR/SIP atau rekomendasi wajib diisi untuk akun praktisi.',
        ]);

        $role = $data['role'] ?? 'user';

        $user = DB::transaction(function () use ($data, $role) {
            $user = User::create([
                'name' => $data['name'],
                'email' => strtolower($data['email']),
                'phone' => $data['phone'] ?? null,
                'password' => $data['password'],
                'role' => $role,
            ]);

            if ($role === 'umkm') {
                UmkmProfile::create([
                    'user_id' => $user->id,
                    'business_name' => $data['business_name'],
                    'owner_name' => $data['name'],
                    'phone' => $data['phone'] ?? null,
                    'city' => $data['city'] ?? null,
                    'address' => $data['address'] ?? null,
                    'status' => 'pending',
                ]);
            }

            if ($role === 'practitioner') {
                Practitioner::create([
                    'user_id' => $user->id,
                    'name' => $data['name'],
                    'type' => $data['practitioner_type'],
                    'title' => ucfirst($data['practitioner_type']),
                    'credential' => $data['credential'],
                    'specialization' => $data['specialization'] ?? null,
                    'city' => $data['city'] ?? null,
                    'status' => 'pending',
                ]);
            }

            return $user;
        });

        $token = $user->createToken('mobile')->plainTextToken;

        return $this->ok(['token' => $token, 'user' => $user->fresh()->toApiArray()], 'Pendaftaran berhasil.', 201);
    }

    public function login(Request $request)
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $user = User::where('email', strtolower($data['email']))->first();

        if (! $user || ! Hash::check($data['password'], $user->password)) {
            return $this->fail('Email atau kata sandi salah.', 401);
        }

        $token = $user->createToken('mobile')->plainTextToken;

        return $this->ok(['token' => $token, 'user' => $user->toApiArray()], 'Berhasil masuk.');
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()?->delete();

        return $this->ok(null, 'Berhasil keluar.');
    }

    public function me(Request $request)
    {
        return $this->ok($request->user()->toApiArray());
    }

    public function updateMe(Request $request)
    {
        $user = $request->user();
        $codes = Condition::pluck('code')->all();

        $data = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'phone' => ['sometimes', 'nullable', 'string', 'max:30'],
            'email' => ['sometimes', 'required', 'email', 'max:255', Rule::unique('users', 'email')->ignore($user->id)],
            'conditions' => ['sometimes', 'array'],
            'conditions.*' => ['string', Rule::in($codes)],
        ]);

        if (isset($data['email'])) {
            $data['email'] = strtolower($data['email']);
        }
        if (array_key_exists('conditions', $data)) {
            $data['conditions'] = array_values(array_unique($data['conditions']));
        }

        $user->update($data);

        return $this->ok($user->fresh()->toApiArray(), 'Profil diperbarui.');
    }

    public function changePassword(Request $request)
    {
        $data = $request->validate([
            'current_password' => ['required', 'string'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        $user = $request->user();
        if (! Hash::check($data['current_password'], $user->password)) {
            return $this->fail('Kata sandi saat ini salah.', 422, ['current_password' => ['Kata sandi saat ini salah.']]);
        }

        $user->update(['password' => $data['password']]);

        return $this->ok(null, 'Kata sandi diperbarui.');
    }
}
