import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';
import '../user/home_screen.dart' show PractitionerAvatar;
import 'my_consultations_screen.dart';

/// Profil praktisi + pengajuan jadwal konsultasi.
class PractitionerDetailScreen extends StatefulWidget {
  final J practitioner;
  final String? verificationUuid;

  const PractitionerDetailScreen({super.key, required this.practitioner, this.verificationUuid});

  @override
  State<PractitionerDetailScreen> createState() => _PractitionerDetailScreenState();
}

class _PractitionerDetailScreenState extends State<PractitionerDetailScreen> {
  final _complaint = TextEditingController();
  DateTime? _date;
  TimeOfDay? _time;
  String _mode = 'online';
  bool _attach = true;

  @override
  void dispose() {
    _complaint.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
      helpText: 'Pilih tanggal konsultasi',
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 10, minute: 0),
      helpText: 'Pilih jam konsultasi',
    );
    if (t != null) setState(() => _time = t);
  }

  Future<void> _submit() async {
    if (!await requireLogin(context, reason: 'Masuk untuk mengajukan jadwal konsultasi.')) return;
    if (!mounted) return;
    if (_date == null || _time == null) {
      showSnack(context, 'Pilih tanggal dan jam konsultasi.', error: true);
      return;
    }
    if (_complaint.text.trim().length < 10) {
      showSnack(context, 'Ceritakan keluhan atau pertanyaan minimal 10 karakter.', error: true);
      return;
    }
    final scheduled = DateTime(_date!.year, _date!.month, _date!.day, _time!.hour, _time!.minute);
    if (scheduled.isBefore(DateTime.now())) {
      showSnack(context, 'Jadwal harus setelah waktu sekarang.', error: true);
      return;
    }
    try {
      final res = await api.post('/consultations', {
        'practitioner_id': widget.practitioner.integer('id'),
        'scheduled_at': scheduled.toUtc().toIso8601String(),
        'mode': _mode,
        'complaint': _complaint.text.trim(),
        if (_attach && widget.verificationUuid != null) 'verification_uuid': widget.verificationUuid,
      });
      if (!mounted) return;
      showSnack(context, res.message);
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MyConsultationsScreen()));
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.practitioner;
    final days = p.strList('available_days');
    return Scaffold(
      appBar: AppBar(title: const Text('Praktisi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              PractitionerAvatar(p: p, radius: 36),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.str('name'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text(p.str('title', practitionerTypeLabels[p.str('type')] ?? '')),
                    const SizedBox(height: 4),
                    const StatusPill('Lolos verifikasi admin', color: AppColors.safe, icon: Icons.verified),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.strOrNull('bio') != null) ...[Text(p.str('bio')), const Divider(height: 20)],
                  KeyValue('Keahlian', p.str('specialization')),
                  KeyValue('Kredensial', p.str('credential')),
                  KeyValue('Lokasi', p.str('city')),
                  KeyValue(
                    'Jadwal praktik',
                    [days.join(', '), p.str('available_hours')].where((s) => s.isNotEmpty).join(' · '),
                  ),
                  KeyValue('Tarif', '${rupiah(p.integer('fee'))} / sesi'),
                  KeyValue('Konsultasi selesai', '${p.integer('completed_consultations')}'),
                ],
              ),
            ),
          ),
          const SectionTitle('Ajukan jadwal'),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(_date == null ? 'Tanggal' : tanggal(_date)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule, size: 18),
                  label: Text(
                    _time == null
                        ? 'Jam'
                        : '${_time!.hour.toString().padLeft(2, '0')}.${_time!.minute.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'online', label: Text('Daring'), icon: Icon(Icons.videocam_outlined)),
              ButtonSegment(value: 'offline', label: Text('Tatap muka'), icon: Icon(Icons.place_outlined)),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _complaint,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Keluhan atau pertanyaan',
              hintText: 'mis. Apakah jamu kunyit asam aman saya minum saat hamil 5 bulan?',
            ),
          ),
          if (widget.verificationUuid != null)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _attach,
              onChanged: (v) => setState(() => _attach = v ?? true),
              title: const Text('Teruskan ringkasan Cek Dulu & Cek Aman'),
              subtitle: const Text('Membantu praktisi meninjau produk dan kondisi Anda'),
            ),
          const SizedBox(height: 8),
          const InfoBox(
            'Konsultasi saat ini berupa pengajuan jadwal (simulasi). Pembayaran dilakukan sesuai kesepakatan dengan praktisi.',
          ),
          const SizedBox(height: 12),
          BusyButton(label: 'Ajukan jadwal', icon: Icons.send, onPressed: _submit),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
