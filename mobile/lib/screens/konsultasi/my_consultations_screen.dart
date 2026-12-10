import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

Color consultationColor(String status) {
  switch (status) {
    case 'accepted':
      return AppColors.primary;
    case 'completed':
      return AppColors.safe;
    case 'rejected':
    case 'cancelled':
      return AppColors.danger;
    default:
      return AppColors.caution;
  }
}

class MyConsultationsScreen extends StatefulWidget {
  const MyConsultationsScreen({super.key});

  @override
  State<MyConsultationsScreen> createState() => _MyConsultationsScreenState();
}

class _MyConsultationsScreenState extends State<MyConsultationsScreen> {
  late Future<List<J>> _future = _load();

  Future<List<J>> _load() async => (await api.get('/consultations', query: {'per_page': 50})).list;

  void _reload() => setState(() => _future = _load());

  Future<void> _cancel(J c) async {
    if (!await confirmDialog(context, 'Batalkan konsultasi?', 'Pengajuan jadwal ini akan dibatalkan.')) return;
    try {
      final res = await api.post('/consultations/${c.integer('id')}/cancel');
      if (!mounted) return;
      showSnack(context, res.message);
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konsultasi saya')),
      body: FutureView<List<J>>(
        future: _future,
        onRetry: _reload,
        builder: (context, items) {
          if (items.isEmpty) {
            return const IllustratedEmpty(
              image: Img.illKonsultasi,
              title: 'Belum ada konsultasi',
              message: 'Ajukan jadwal dengan praktisi terverifikasi.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final c = items[i];
                final p = c.obj('practitioner');
                final status = c.str('status');
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(p.str('name'), style: const TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            StatusPill(c.str('status_label'), color: consultationColor(status)),
                          ],
                        ),
                        Text(p.str('title'), style: const TextStyle(color: Colors.black54, fontSize: 12.5)),
                        const SizedBox(height: 6),
                        KeyValue('Jadwal', tanggalJam(c.date('scheduled_at'))),
                        KeyValue('Cara', c.str('mode') == 'online' ? 'Daring' : 'Tatap muka'),
                        KeyValue('Tarif', rupiah(c.integer('fee'))),
                        KeyValue('Keluhan', c.str('complaint')),
                        if (!c.obj('summary').obj('cek_dulu').isEmpty)
                          KeyValue('Cek Dulu diteruskan', c.obj('summary').obj('cek_dulu').str('product_name')),
                        if (c.strOrNull('practitioner_note') != null) ...[
                          const SizedBox(height: 6),
                          InfoBox(
                            'Catatan praktisi: ${c.str('practitioner_note')}',
                            icon: Icons.medical_information_outlined,
                            color: AppColors.primary,
                          ),
                        ],
                        if (status == 'requested' || status == 'accepted')
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(onPressed: () => _cancel(c), child: const Text('Batalkan')),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
