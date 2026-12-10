import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'admin_shell.dart';

enum PartnerKind { umkm, practitioner }

/// Verifikasi UMKM dan praktisi.
class AdminPartnersScreen extends StatefulWidget {
  final PartnerKind kind;

  const AdminPartnersScreen({super.key, required this.kind});

  @override
  State<AdminPartnersScreen> createState() => _AdminPartnersScreenState();
}

class _AdminPartnersScreenState extends State<AdminPartnersScreen> {
  String? _status = 'pending';
  late Future<List<J>> _future = _load();

  bool get _isUmkm => widget.kind == PartnerKind.umkm;

  String get _base => _isUmkm ? '/admin/umkm' : '/admin/practitioners';

  Future<List<J>> _load() async => (await api.get(_base, query: {'status': _status, 'per_page': 100})).list;

  void _reload() => setState(() => _future = _load());

  Future<void> _decide(J item, String status) async {
    String? note;
    if (status == 'rejected') {
      note = await promptText(context, 'Alasan penolakan', required: true);
      if (note == null || note.isEmpty) return;
    }
    try {
      final res = await api.post('$_base/${item.integer('id')}/verify', {
        'status': status,
        if (note != null) 'note': note,
      });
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
      appBar: adminAppBar(_isUmkm ? 'Verifikasi UMKM' : 'Verifikasi praktisi'),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                ...partnerStatusLabels.entries.map(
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
                ),
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _status == null,
                  onSelected: (_) {
                    _status = null;
                    _reload();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureView<List<J>>(
              future: _future,
              onRetry: _reload,
              builder: (context, items) {
                if (items.isEmpty) return const EmptyView(message: 'Tidak ada data.', icon: Icons.task_alt);
                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final it = items[i];
                    final status = it.str('status');
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _isUmkm ? it.str('business_name') : it.str('name'),
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                StatusPill(
                                  partnerStatusLabels[status] ?? status,
                                  color: status == 'verified'
                                      ? AppColors.safe
                                      : (status == 'rejected' ? AppColors.danger : AppColors.caution),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (_isUmkm) ...[
                              KeyValue('Pemilik', it.str('owner_name')),
                              KeyValue('Email', it.str('email')),
                              KeyValue('Telepon', it.str('phone')),
                              KeyValue('Alamat', '${it.str('address')} ${it.str('city')}'.trim()),
                              KeyValue('Jumlah produk', '${it.integer('products_count')}'),
                              KeyValue('Deskripsi', it.str('description')),
                            ] else ...[
                              KeyValue('Jenis', practitionerTypeLabels[it.str('type')] ?? it.str('type')),
                              KeyValue('Kredensial', it.str('credential')),
                              KeyValue('Keahlian', it.str('specialization')),
                              KeyValue('Email', it.str('email')),
                              KeyValue('Kota', it.str('city')),
                              KeyValue('Tarif', rupiah(it.integer('fee'))),
                            ],
                            if (it.strOrNull('admin_note') != null) KeyValue('Catatan admin', it.str('admin_note')),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                if (status != 'rejected')
                                  Expanded(
                                    child: BusyButton(
                                      label: 'Tolak',
                                      outlined: true,
                                      onPressed: () => _decide(it, 'rejected'),
                                    ),
                                  ),
                                if (status != 'rejected' && status != 'verified') const SizedBox(width: 10),
                                if (status != 'verified')
                                  Expanded(
                                    child: BusyButton(label: 'Verifikasi', onPressed: () => _decide(it, 'verified')),
                                  ),
                              ],
                            ),
                          ],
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
