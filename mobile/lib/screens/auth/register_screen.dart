import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _c = {
    for (final k in [
      'name',
      'email',
      'phone',
      'password',
      'password_confirmation',
      'business_name',
      'city',
      'address',
      'credential',
      'specialization',
    ])
      k: TextEditingController(),
  };
  String _role = 'user';
  String _practitionerType = 'balian';
  ApiException? _error;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _error = null);
    final data = <String, dynamic>{
      'name': _c['name']!.text.trim(),
      'email': _c['email']!.text.trim(),
      'phone': _c['phone']!.text.trim(),
      'password': _c['password']!.text,
      'password_confirmation': _c['password_confirmation']!.text,
      'role': _role,
      'city': _c['city']!.text.trim(),
    };
    if (_role == 'umkm') {
      data['business_name'] = _c['business_name']!.text.trim();
      data['address'] = _c['address']!.text.trim();
    }
    if (_role == 'practitioner') {
      data['practitioner_type'] = _practitionerType;
      data['credential'] = _c['credential']!.text.trim();
      data['specialization'] = _c['specialization']!.text.trim();
    }
    try {
      final msg = await context.read<AuthState>().register(data);
      if (!mounted) return;
      showSnack(context, _role == 'user' ? msg : '$msg Akun Anda menunggu verifikasi admin.');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e);
    }
  }

  String? Function(String?) _requiredValidator(String label) {
    return (String? v) {
      if (v == null || v.trim().isEmpty) return '$label wajib diisi';
      return null;
    };
  }

  Widget _field(
    String key,
    String label, {
    bool required = false,
    TextInputType? type,
    bool obscure = false,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: _c[key],
        keyboardType: type,
        obscureText: obscure,
        maxLines: obscure ? 1 : maxLines,
        decoration: InputDecoration(labelText: required ? '$label *' : label, errorText: _error?.fieldError(key)),
        validator: validator ?? (required ? _requiredValidator(label) : null),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar akun')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(T.rCard),
                  child: SizedBox(
                    height: 130,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(Img.rempah, fit: BoxFit.cover, excludeFromSemantics: true),
                        ColoredBox(color: AppColors.primaryDark.withValues(alpha: 0.55)),
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: Text(
                              'Bergabung dengan ekosistem herbal Bali yang terverifikasi',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Daftar sebagai', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'user', label: Text('Pengguna'), icon: Icon(Icons.person_outline)),
                    ButtonSegment(value: 'umkm', label: Text('UMKM'), icon: Icon(Icons.storefront_outlined)),
                    ButtonSegment(
                      value: 'practitioner',
                      label: Text('Praktisi'),
                      icon: Icon(Icons.medical_services_outlined),
                    ),
                  ],
                  selected: {_role},
                  onSelectionChanged: (s) => setState(() => _role = s.first),
                ),
                const SizedBox(height: 8),
                if (_role != 'user')
                  const InfoBox(
                    'Akun UMKM dan praktisi diverifikasi admin kurasi sebelum produk/profil tampil di Taksu Usada.',
                    color: AppColors.primary,
                  ),
                const SizedBox(height: 16),
                _field('name', 'Nama lengkap', required: true),
                _field(
                  'email',
                  'Email',
                  required: true,
                  type: TextInputType.emailAddress,
                  validator: (v) => (v == null || !v.contains('@')) ? 'Masukkan email yang valid' : null,
                ),
                _field('phone', 'Nomor HP', type: TextInputType.phone),
                if (_role == 'umkm') ...[
                  _field('business_name', 'Nama usaha', required: true),
                  _field('address', 'Alamat usaha'),
                ],
                if (_role == 'practitioner') ...[
                  DropdownButtonFormField<String>(
                    initialValue: _practitionerType,
                    decoration: const InputDecoration(labelText: 'Jenis praktisi *'),
                    items: practitionerTypeLabels.entries
                        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                        .toList(),
                    onChanged: (v) => setState(() => _practitionerType = v ?? 'balian'),
                  ),
                  const SizedBox(height: 12),
                  _field('credential', 'STR/SIP/SIPA atau rekomendasi desa adat', required: true),
                  _field('specialization', 'Bidang keahlian'),
                ],
                _field('city', 'Kota/Kabupaten'),
                _field(
                  'password',
                  'Kata sandi (min. 8 karakter)',
                  required: true,
                  obscure: true,
                  validator: (v) => (v == null || v.length < 8) ? 'Minimal 8 karakter' : null,
                ),
                _field(
                  'password_confirmation',
                  'Ulangi kata sandi',
                  required: true,
                  obscure: true,
                  validator: (v) => v != _c['password']!.text ? 'Kata sandi tidak sama' : null,
                ),
                if (_error != null) ...[
                  InfoBox(_error!.message, icon: Icons.error_outline, color: AppColors.danger),
                  const SizedBox(height: 12),
                ],
                BusyButton(label: 'Daftar', onPressed: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
