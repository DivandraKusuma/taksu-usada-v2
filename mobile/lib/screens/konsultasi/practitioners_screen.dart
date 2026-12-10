import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../user/home_screen.dart' show PractitionerAvatar;
import 'practitioner_detail_screen.dart';

/// Direktori praktisi terverifikasi.
class PractitionersScreen extends StatefulWidget {
  /// Hasil Cek Dulu yang akan diteruskan saat mengajukan jadwal (opsional).
  final String? verificationUuid;

  const PractitionersScreen({super.key, this.verificationUuid});

  @override
  State<PractitionersScreen> createState() => _PractitionersScreenState();
}

class _PractitionersScreenState extends State<PractitionersScreen> {
  String? _type;
  late Future<List<J>> _future = _load();

  Future<List<J>> _load() async => (await api.get('/practitioners', query: {'type': _type})).list;

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konsultasi praktisi')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(T.rCard)),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pendamping keputusanmu', style: T.heading),
                        SizedBox(height: 4),
                        Text('Balian usada, apoteker, dan dokter yang lolos verifikasi admin.', style: T.caption),
                      ],
                    ),
                  ),
                  Image.asset(Img.illKonsultasi, height: 84, excludeFromSemantics: true),
                ],
              ),
            ),
          ),
          if (widget.verificationUuid != null)
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: InfoBox(
                'Ringkasan hasil Cek Dulu Anda akan diteruskan ke praktisi yang dipilih.',
                icon: Icons.forward_to_inbox_outlined,
                color: AppColors.primary,
              ),
            ),
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _type == null,
                  onSelected: (_) {
                    _type = null;
                    _reload();
                  },
                ),
                ...practitionerTypeLabels.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: _type == e.key,
                      onSelected: (_) {
                        _type = e.key;
                        _reload();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureView<List<J>>(
              future: _future,
              onRetry: _reload,
              builder: (context, items) {
                if (items.isEmpty) return const EmptyView(message: 'Belum ada praktisi terverifikasi.');
                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final p = items[i];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: PractitionerAvatar(p: p, radius: 28),
                        title: Text(p.str('name'), style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${p.str('title', practitionerTypeLabels[p.str('type')] ?? '')} · ${p.str('city')}'),
                            Text(p.str('specialization'), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const StatusPill('Terverifikasi', color: AppColors.safe, icon: Icons.verified),
                                const SizedBox(width: 6),
                                Text(
                                  rupiah(p.integer('fee')),
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                                ),
                              ],
                            ),
                          ],
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PractitionerDetailScreen(practitioner: p, verificationUuid: widget.verificationUuid),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
