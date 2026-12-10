import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';
import '../account/edit_profile_screen.dart';
import '../konsultasi/my_consultations_screen.dart';
import '../umkm/umkm_shell.dart' show LogoutTile;

/// Panel praktisi: pengajuan konsultasi (dengan ringkasan Cek Dulu) dan profil.
class PractitionerShell extends StatefulWidget {
  const PractitionerShell({super.key});

  @override
  State<PractitionerShell> createState() => _PractitionerShellState();
}

class _PractitionerShellState extends State<PractitionerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LazyIndexedStack(index: _index, children: const [_ConsultationsTab(), _ProfileTab()]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        indicatorColor: AppColors.mint,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.event_note_outlined), label: 'Konsultasi'),
          NavigationDestination(icon: Icon(Icons.badge_outlined), label: 'Profil'),
        ],
      ),
    );
  }
}

class _ConsultationsTab extends StatefulWidget {
  const _ConsultationsTab();

  @override
  State<_ConsultationsTab> createState() => _ConsultationsTabState();
}

class _ConsultationsTabState extends State<_ConsultationsTab> {
  String? _status = 'requested';
  late Future<List<J>> _future = _load();

  static const _filters = {
    'requested': 'Pengajuan baru',
    'accepted': 'Terjadwal',
    'completed': 'Selesai',
    'rejected': 'Ditolak',
    'cancelled': 'Dibatalkan',
  };

  Future<List<J>> _load() async =>
      (await api.get('/practitioner/consultations', query: {'status': _status, 'per_page': 100})).list;

  void _reload() => setState(() => _future = _load());

  Future<void> _respond(J c, String action) async {
    final note = await promptText(
      context,
      action == 'accept' ? 'Terima pengajuan' : 'Tolak pengajuan',
      hint: action == 'accept' ? 'Catatan untuk pengguna (opsional), mis. tautan pertemuan' : 'Alasan (opsional)',
    );
    if (note == null) return;
    try {
      final res = await api.post('/practitioner/consultations/${c.integer('id')}/respond', {
        'action': action,
        if (note.isNotEmpty) 'note': note,
      });
      if (!mounted) return;
      showSnack(context, res.message);
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  Future<void> _complete(J c) async {
    final note = await promptText(
      context,
      'Selesaikan konsultasi',
      hint: 'Catatan/rekomendasi untuk pengguna',
      required: true,
    );
    if (note == null || note.isEmpty) return;
    try {
      final res = await api.post('/practitioner/consultations/${c.integer('id')}/complete', {'note': note});
      if (!mounted) return;
      showSnack(context, res.message);
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    final status = user?.obj('practitioner').str('status') ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Panel praktisi')),
      body: Column(
        children: [
          if (status != 'verified')
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: InfoBox(
                status == 'rejected'
                    ? 'Verifikasi praktisi ditolak. Perbarui kredensial di tab Profil.'
                    : 'Profil Anda menunggu verifikasi admin sebelum tampil di direktori.',
                color: status == 'rejected' ? AppColors.danger : AppColors.caution,
                icon: Icons.hourglass_top,
              ),
            ),
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: _filters.entries
                  .map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: _status == e.key,
                        onSelected: (_) {
                          _status = e.key;
                          _reload();
                        },
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: FutureView<List<J>>(
              future: _future,
              onRetry: _reload,
              builder: (context, items) {
                if (items.isEmpty) {
                  return const EmptyView(message: 'Tidak ada konsultasi.', icon: Icons.event_available);
                }
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) => _ConsultationCard(
                      c: items[i],
                      onAccept: () => _respond(items[i], 'accept'),
                      onReject: () => _respond(items[i], 'reject'),
                      onComplete: () => _complete(items[i]),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsultationCard extends StatelessWidget {
  final J c;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onComplete;

  const _ConsultationCard({required this.c, required this.onAccept, required this.onReject, required this.onComplete});

  @override
  Widget build(BuildContext context) {
    final status = c.str('status');
    final user = c.obj('user');
    final summary = c.obj('summary');
    final cekDulu = summary.obj('cek_dulu');
    final conditions = summary.strList('conditions');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(user.str('name'), style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                StatusPill(c.str('status_label'), color: consultationColor(status)),
              ],
            ),
            KeyValue('Jadwal', tanggalJam(c.date('scheduled_at'))),
            KeyValue('Cara', c.str('mode') == 'online' ? 'Daring' : 'Tatap muka'),
            KeyValue('Kontak', user.str('phone')),
            KeyValue('Keluhan', c.str('complaint')),
            if (conditions.isNotEmpty) KeyValue('Kondisi pengguna', conditions.join(', ')),
            if (!cekDulu.isEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Ringkasan Cek Dulu dari pengguna', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      '${cekDulu.str('product_name')} — ${cekDulu.str('verdict_label')}'
                      '${cekDulu.dbl('trust_score') != null ? ' · Trust Score ${skor100(cekDulu.dbl('trust_score'))}' : ''}',
                    ),
                    if (cekDulu.strOrNull('summary') != null)
                      Text(cekDulu.str('summary'), style: const TextStyle(fontSize: 12)),
                    if (cekDulu.strList('matched_herbs').isNotEmpty)
                      Text(
                        'Bahan dikenali: ${cekDulu.strList('matched_herbs').join(', ')}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ...cekDulu
                        .objList('safety')
                        .map(
                          (s) => Text(
                            'Cek Aman · ${s.str('condition')}: ${s.str('status_label')} (${s.strList('items').join('; ')})',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ...cekDulu
                        .strList('claim_flags')
                        .map((f) => Text('Klaim: $f', style: const TextStyle(fontSize: 12))),
                  ],
                ),
              ),
            ],
            if (c.strOrNull('practitioner_note') != null) ...[
              const SizedBox(height: 6),
              KeyValue('Catatan Anda', c.str('practitioner_note')),
            ],
            const SizedBox(height: 8),
            if (status == 'requested')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(onPressed: onReject, child: const Text('Tolak')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(onPressed: onAccept, child: const Text('Terima')),
                  ),
                ],
              ),
            if (status == 'accepted')
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onComplete,
                  icon: const Icon(Icons.task_alt),
                  label: const Text('Selesaikan & kirim catatan'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTab extends StatefulWidget {
  const _ProfileTab();

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  final _form = GlobalKey<FormState>();
  final _c = {
    for (final k in [
      'name',
      'title',
      'credential',
      'specialization',
      'bio',
      'city',
      'fee',
      'available_days',
      'available_hours',
    ])
      k: TextEditingController(),
  };
  String _type = 'balian';
  late Future<J> _future = _load();

  Future<J> _load() async {
    final p = (await api.get('/practitioner/profile')).obj;
    for (final e in _c.entries) {
      e.value.text = e.key == 'available_days' ? p.strList('available_days').join(', ') : p.str(e.key);
    }
    _type = practitionerTypeLabels.containsKey(p.str('type')) ? p.str('type') : 'balian';
    return p;
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    try {
      final data = <String, dynamic>{for (final e in _c.entries) e.key: e.value.text.trim(), 'type': _type};
      data['available_days'] = _c['available_days']!.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if ((data['fee'] as String).isEmpty) data['fee'] = '0';
      final res = await api.multipart('/practitioner/profile', data);
      if (!mounted) return;
      showSnack(context, res.message);
      setState(() => _future = _load());
      await context.read<AuthState>().refreshProfile();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil praktisi')),
      body: FutureView<J>(
        future: _future,
        onRetry: () => setState(() => _future = _load()),
        builder: (context, p) => Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              StatusPill(
                partnerStatusLabels[p.str('status')] ?? p.str('status'),
                color: p.str('status') == 'verified' ? AppColors.safe : AppColors.caution,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _c['name'],
                decoration: const InputDecoration(labelText: 'Nama & gelar *'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Jenis praktisi'),
                items: practitionerTypeLabels.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => _type = v ?? 'balian'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['title'],
                decoration: const InputDecoration(labelText: 'Sebutan (mis. Apoteker)'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['credential'],
                decoration: const InputDecoration(
                  labelText: 'Kredensial (STR/SIP/SIPA/rekomendasi) *',
                  helperText: 'Perubahan kredensial memerlukan verifikasi ulang admin',
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['specialization'],
                decoration: const InputDecoration(labelText: 'Keahlian'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['bio'],
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Bio singkat'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['city'],
                decoration: const InputDecoration(labelText: 'Kota'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['fee'],
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Tarif per sesi (Rp)'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['available_days'],
                decoration: const InputDecoration(
                  labelText: 'Hari praktik (pisahkan koma)',
                  hintText: 'Senin, Rabu, Jumat',
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['available_hours'],
                decoration: const InputDecoration(labelText: 'Jam praktik'),
              ),
              const SizedBox(height: 12),
              BusyButton(label: 'Simpan profil', onPressed: _save),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.manage_accounts_outlined),
                title: const Text('Akun & kata sandi'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
              ),
              const LogoutTile(),
            ],
          ),
        ),
      ),
    );
  }
}
