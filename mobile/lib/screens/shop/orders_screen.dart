import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

Color orderColor(String status) {
  switch (status) {
    case 'pending_payment':
      return AppColors.caution;
    case 'cancelled':
      return AppColors.danger;
    case 'completed':
      return AppColors.safe;
    default:
      return AppColors.primary;
  }
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<J>> _future = _load();

  Future<List<J>> _load() async => (await api.get('/orders', query: {'per_page': 50})).list;

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan saya')),
      body: FutureView<List<J>>(
        future: _future,
        onRetry: _reload,
        builder: (context, orders) {
          if (orders.isEmpty) {
            return const IllustratedEmpty(
              image: Img.illProduk,
              title: 'Belum ada pesanan',
              message: 'Pesanan yang kamu buat akan muncul di sini.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final o = orders[i];
                final items = o.objList('items');
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: NetImage(
                      items.isNotEmpty ? items.first.strOrNull('image_url') : null,
                      width: 56,
                      height: 56,
                      radius: 12,
                    ),
                    title: Text(
                      o.obj('umkm').str('business_name'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${o.str('code')} · ${tanggal(o.date('created_at'))}\n'
                      '${items.map((it) => '${it.str('product_name')} ×${it.integer('quantity')}').join(', ')}',
                    ),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(rupiah(o.integer('total')), style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        StatusPill(o.str('status_label'), color: orderColor(o.str('status'))),
                      ],
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.integer('id'))),
                      );
                      _reload();
                    },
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

class OrderDetailScreen extends StatefulWidget {
  final int orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<J> _future = _load();

  Future<J> _load() async => (await api.get('/orders/${widget.orderId}')).obj;

  void _reload() => setState(() => _future = _load());

  Future<void> _action(String path, {String? confirm}) async {
    if (confirm != null && !await confirmDialog(context, 'Konfirmasi', confirm)) return;
    try {
      final res = await api.post('/orders/${widget.orderId}/$path');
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
      appBar: AppBar(title: const Text('Detail pesanan')),
      body: FutureView<J>(
        future: _future,
        onRetry: _reload,
        builder: (context, o) {
          final status = o.str('status');
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(o.str('code'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  ),
                  StatusPill(o.str('status_label'), color: orderColor(status)),
                ],
              ),
              Text(o.obj('umkm').str('business_name'), style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      ...o
                          .objList('items')
                          .map(
                            (it) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  NetImage(it.strOrNull('image_url'), width: 44, height: 44, radius: 6),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text('${it.str('product_name')} × ${it.integer('quantity')}')),
                                  Text(rupiah(it.integer('subtotal'))),
                                ],
                              ),
                            ),
                          ),
                      const Divider(),
                      KeyValue('Subtotal', rupiah(o.integer('subtotal'))),
                      KeyValue('Ongkir', rupiah(o.integer('shipping_fee'))),
                      KeyValue('Total', rupiah(o.integer('total'))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      KeyValue('Penerima', '${o.str('recipient_name')} (${o.str('phone')})'),
                      KeyValue('Alamat', '${o.str('address')}, ${o.str('city')} ${o.str('postal_code')}'),
                      KeyValue('Catatan', o.str('notes')),
                      KeyValue(
                        'Pembayaran',
                        o.str('payment_method') == 'simulasi' ? 'Simulasi' : o.str('payment_method'),
                      ),
                      KeyValue('No. resi', o.str('tracking_number')),
                      KeyValue('Dibuat', tanggalJam(o.date('created_at'))),
                      if (o.date('paid_at') != null) KeyValue('Dibayar', tanggalJam(o.date('paid_at'))),
                      if (o.date('shipped_at') != null) KeyValue('Dikirim', tanggalJam(o.date('shipped_at'))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (status == 'pending_payment')
                BusyButton(label: 'Bayar (simulasi)', icon: Icons.payments_outlined, onPressed: () => _action('pay')),
              if (status == 'shipped')
                BusyButton(
                  label: 'Pesanan diterima',
                  icon: Icons.check_circle_outline,
                  onPressed: () => _action('complete', confirm: 'Konfirmasi pesanan sudah Anda terima?'),
                ),
              if (status == 'pending_payment' || status == 'paid') ...[
                const SizedBox(height: 8),
                BusyButton(
                  label: 'Batalkan pesanan',
                  outlined: true,
                  onPressed: () => _action('cancel', confirm: 'Batalkan pesanan ini? Stok akan dikembalikan.'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
