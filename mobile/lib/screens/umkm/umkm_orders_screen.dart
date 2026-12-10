import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/common.dart';
import '../shop/orders_screen.dart';

/// Pesanan masuk untuk UMKM: dibayar → diproses → dikirim.
class UmkmOrdersScreen extends StatefulWidget {
  const UmkmOrdersScreen({super.key});

  @override
  State<UmkmOrdersScreen> createState() => _UmkmOrdersScreenState();
}

class _UmkmOrdersScreenState extends State<UmkmOrdersScreen> {
  String? _status = 'paid';
  late Future<List<J>> _future = _load();

  static const _filters = {
    'paid': 'Perlu diproses',
    'processing': 'Diproses',
    'shipped': 'Dikirim',
    'completed': 'Selesai',
    'pending_payment': 'Belum dibayar',
    'cancelled': 'Dibatalkan',
  };

  Future<List<J>> _load() async => (await api.get('/umkm/orders', query: {'status': _status, 'per_page': 100})).list;

  void _reload() => setState(() => _future = _load());

  Future<void> _update(J order, String status) async {
    String? tracking;
    if (status == 'shipped') {
      tracking = await promptText(context, 'Nomor resi (opsional)', hint: 'mis. JNE1234567');
      if (tracking == null) return;
    }
    try {
      final res = await api.post('/umkm/orders/${order.integer('id')}/status', {
        'status': status,
        if (tracking != null && tracking.isNotEmpty) 'tracking_number': tracking,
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
      appBar: AppBar(title: const Text('Pesanan masuk')),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _status == null,
                  onSelected: (_) {
                    _status = null;
                    _reload();
                  },
                ),
                ..._filters.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(left: 6),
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
              ],
            ),
          ),
          Expanded(
            child: FutureView<List<J>>(
              future: _future,
              onRetry: _reload,
              builder: (context, orders) {
                if (orders.isEmpty) {
                  return const EmptyView(message: 'Tidak ada pesanan.', icon: Icons.local_shipping_outlined);
                }
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final o = orders[i];
                      final status = o.str('status');
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(o.str('code'), style: const TextStyle(fontWeight: FontWeight.w700)),
                                  ),
                                  StatusPill(o.str('status_label'), color: orderColor(status)),
                                ],
                              ),
                              Text(
                                tanggalJam(o.date('created_at')),
                                style: const TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                              const Divider(),
                              ...o
                                  .objList('items')
                                  .map((it) => Text('• ${it.str('product_name')} × ${it.integer('quantity')}')),
                              const SizedBox(height: 6),
                              KeyValue('Penerima', '${o.str('recipient_name')} · ${o.str('phone')}'),
                              KeyValue('Alamat', '${o.str('address')}, ${o.str('city')}'),
                              KeyValue('Subtotal', rupiah(o.integer('subtotal'))),
                              if (o.strOrNull('notes') != null) KeyValue('Catatan', o.str('notes')),
                              if (status == 'paid')
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: BusyButton(label: 'Proses pesanan', onPressed: () => _update(o, 'processing')),
                                ),
                              if (status == 'processing')
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: BusyButton(
                                    label: 'Tandai dikirim',
                                    icon: Icons.local_shipping,
                                    onPressed: () => _update(o, 'shipped'),
                                  ),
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
          ),
        ],
      ),
    );
  }
}
