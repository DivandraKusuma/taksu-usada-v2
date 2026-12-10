import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';

/// Ubah nama, email, HP, dan kata sandi. Dipakai semua peran.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _profileForm = GlobalKey<FormState>();
  final _passwordForm = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthState>().user;
    _name = TextEditingController(text: u?.str('name') ?? '');
    _email = TextEditingController(text: u?.str('email') ?? '');
    _phone = TextEditingController(text: u?.str('phone') ?? '');
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _current, _new, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_profileForm.currentState!.validate()) return;
    try {
      await context.read<AuthState>().updateProfile({
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim(),
      });
      if (mounted) showSnack(context, 'Profil diperbarui.');
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  Future<void> _savePassword() async {
    if (!_passwordForm.currentState!.validate()) return;
    try {
      final res = await api.put('/me/password', {
        'current_password': _current.text,
        'password': _new.text,
        'password_confirmation': _confirm.text,
      });
      _current.clear();
      _new.clear();
      _confirm.clear();
      if (mounted) showSnack(context, res.message);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil akun')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Form(
            key: _profileForm,
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Nama'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Nomor HP'),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: BusyButton(label: 'Simpan profil', onPressed: _saveProfile),
                ),
              ],
            ),
          ),
          const SectionTitle('Ubah kata sandi'),
          Form(
            key: _passwordForm,
            child: Column(
              children: [
                TextFormField(
                  controller: _current,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Kata sandi saat ini'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _new,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Kata sandi baru (min. 8 karakter)'),
                  validator: (v) => (v == null || v.length < 8) ? 'Minimal 8 karakter' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _confirm,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Ulangi kata sandi baru'),
                  validator: (v) => v != _new.text ? 'Tidak sama' : null,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: BusyButton(label: 'Ubah kata sandi', outlined: true, onPressed: _savePassword),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
