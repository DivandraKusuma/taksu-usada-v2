import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/verification.dart';
import '../shop/orders_screen.dart' show orderColor;
import 'admin_shell.dart';
import 'kb_crud_screen.dart';

const _typeLabels = {
  'unknown_product': 'Produk belum terverifikasi',
  'feedback': 'Umpan balik',
  'safety_report': 'Laporan keamanan',
  'claim_report': 'Laporan klaim',
};

/// Antrean kurasi berkelanjutan: produk baru hasil pindai dan umpan balik pengguna.
class AdminCurationScreen extends StatefulWidget {
  const AdminCurationScreen({super.key});

  @override
  State<AdminCurationScreen> createState() => _AdminCurationScreenState();
}

class _AdminCurationScreenState extends State<AdminCurationScreen> {
  String _status = 'open';
  String? _type;
  late Future<List<J>> _future = _load();

  Future<List<J>> _load() async =>
      (await api.get('/admin/curation', query: {'status': _status, 'type': _type, 'per_page': 100})).list;

  void _reload() => setState(() => _future = _load());

  Future<void> _resolve(J item, String status) async {
    final note = await promptText(context, status == 'resolved' ? 'Catatan penyelesaian' : 'Alasan diabaikan');
    if (note == null) return;
    try {
      final res = await api.post('/admin/curation/${item.integer('id')}', {'status': status, 'note': note});
      if (!mounted) return;
      showSnack(context, res.message);
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  /// Tambahkan produk hasil pindai ke registri (setelah dicek di Cek BPOM).
  Future<void> _addToRegistry(J item) async {
    final fields = item.obj('verification_fields');
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => KbFormScreen(
          config: KbConfigs.registry,
          prefill: J({
            'nie': fields.str('nie'),
            'product_name': fields.str('name'),
            'manufacturer': fields.str('manufacturer'),
            'product_type': fields.strOrNull('product_type'),
          }),
        ),
      ),
    );
    if (saved == true && mounted) await _resolveSilently(item, 'Ditambahkan ke registri setelah dicek di Cek BPOM.');
  }

  Future<void> _resolveSilently(J item, String note) async {
    try {
      await api.post('/admin/curation/${item.integer('id')}', {'status': 'resolved', 'note': note});
    } catch (_) {}
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: adminAppBar('Antrean kurasi'),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final s in const {'open': 'Terbuka', 'resolved': 'Selesai', 'dismissed': 'Diabaikan'}.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(s.value),
                      selected: _status == s.key,
                      onSelected: (_) {
                        _status = s.key;
                        _reload();
                      },
                    ),
                  ),
                const VerticalDivider(),
                ChoiceChip(
                  label: const Text('Semua jenis'),
                  selected: _type == null,
                  onSelected: (_) {
                    _type = null;
                    _reload();
                  },
                ),
                for (final t in _typeLabels.entries)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text(t.value),
                      selected: _type == t.key,
                      onSelected: (_) {
                        _type = t.key;
                        _reload();
                      },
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
                if (items.isEmpty) return const EmptyView(message: 'Antrean kosong.', icon: Icons.inbox_outlined);
                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final it = items[i];
                    final v = it.obj('verification');
                    final fields = it.obj('verification_fields');
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusPill(_typeLabels[it.str('type')] ?? it.str('type'), color: AppColors.primary),
                            const SizedBox(height: 6),
                            Text(it.str('title'), style: const TextStyle(fontWeight: FontWeight.w700)),
                            if (it.strOrNull('message') != null) Text(it.str('message')),
                            Text(
                              '${it.obj('user').str('name', 'Tamu')} · ${tanggalJam(it.date('created_at'))}',
                              style: const TextStyle(fontSize: 12, color: Colors.black54),
                            ),
                            if (!v.isEmpty) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(verdictIcon(v.str('verdict')), size: 16, color: verdictColor(v.str('verdict'))),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '${v.str('verdict_label')} · NIE ${fields.str('nie', '-')}',
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (it.strOrNull('resolution_note') != null)
                              KeyValue('Penyelesaian', it.str('resolution_note')),
                            if (it.str('status') == 'open') ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (it.str('type') == 'unknown_product')
                                    FilledButton.icon(
                                      onPressed: () => _addToRegistry(it),
                                      icon: const Icon(Icons.playlist_add_check, size: 18),
                                      label: const Text('Tambah ke registri'),
                                    ),
                                  if (!v.isEmpty)
                                    OutlinedButton(
                                      onPressed: () => openUrl(context, 'https://cekbpom.pom.go.id/'),
                                      child: const Text('Cek BPOM'),
                                    ),
                                  OutlinedButton(
                                    onPressed: () => _resolve(it, 'resolved'),
                                    child: const Text('Selesai'),
                                  ),
                                  TextButton(onPressed: () => _resolve(it, 'dismissed'), child: const Text('Abaikan')),
                                ],
                              ),
                            ],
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

/// Pemantauan seluruh pesanan (baca saja).
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  late Future<List<J>> _future = _load();

  Future<List<J>> _load() async => (await api.get('/admin/orders', query: {'per_page': 100})).list;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: adminAppBar(
        'Pesanan',
        actions: [IconButton(onPressed: () => setState(() => _future = _load()), icon: const Icon(Icons.refresh))],
      ),
      body: FutureView<List<J>>(
        future: _future,
        onRetry: () => setState(() => _future = _load()),
        builder: (context, orders) {
          if (orders.isEmpty) return const EmptyView(message: 'Belum ada pesanan.');
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, i) {
              final o = orders[i];
              return Card(
                child: ListTile(
                  title: Text('${o.str('code')} · ${o.obj('umkm').str('business_name')}'),
                  subtitle: Text('${o.obj('customer').str('name')} · ${tanggalJam(o.date('created_at'))}'),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(rupiah(o.integer('total')), style: const TextStyle(fontWeight: FontWeight.w700)),
                      StatusPill(o.str('status_label'), color: orderColor(o.str('status'))),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
