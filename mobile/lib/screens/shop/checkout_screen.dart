import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../state/cart_state.dart';
import '../../widgets/common.dart';
import 'orders_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  final _address = TextEditingController();
  final _city = TextEditingController(text: 'Denpasar');
  final _postal = TextEditingController();
  final _notes = TextEditingController();
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthState>().user;
    _name = TextEditingController(text: user?.str('name') ?? '');
    _phone = TextEditingController(text: user?.str('phone') ?? '');
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _city, _postal, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final cart = context.read<CartState>();
    setState(() => _error = null);
    try {
      final res = await api.post('/orders', {
        'items': cart.items.map((i) => {'product_id': i.productId, 'quantity': i.quantity}).toList(),
        'recipient_name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'address': _address.text.trim(),
        'city': _city.text.trim(),
        'postal_code': _postal.text.trim(),
        'notes': _notes.text.trim(),
      });
      cart.clear();
      if (!mounted) return;
      showSnack(context, res.message);
      final nav = Navigator.of(context);
      nav.popUntil((r) => r.isFirst);
      nav.push(MaterialPageRoute(builder: (_) => const OrdersScreen()));
    } on ApiException catch (e) {
      setState(() => _error = e);
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>();
    final shops = cart.items.map((i) => i.umkmName).toSet();
    const shippingPerShop = 15000;
    final shipping = shops.length * shippingPerShop;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _Steps(),
            const SizedBox(height: 8),
            const SectionTitle('Alamat pengiriman'),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nama penerima'),
              validator: _required,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Nomor HP'),
              validator: _required,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _address,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Alamat lengkap'),
              validator: _required,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _city,
                    decoration: const InputDecoration(labelText: 'Kota'),
                    validator: _required,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _postal,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Kode pos'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _notes,
              decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
            ),
            const SectionTitle('Ringkasan'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    ...cart.items.map(
                      (i) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            NetImage(i.imageUrl, width: 44, height: 44, radius: 10),
                            const SizedBox(width: 10),
                            Expanded(child: Text('${i.name} × ${i.quantity}')),
                            Text(rupiah(i.subtotal), style: const TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                    const Divider(),
                    Row(
                      children: [
                        Expanded(child: Text('Ongkir (perkiraan, ${shops.length} UMKM)')),
                        Text(rupiah(shipping)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Total', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        Text(
                          rupiah(cart.subtotal + shipping),
                          style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primaryDark),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            const InfoBox(
              'Pesanan dipecah per UMKM. Pembayaran pada versi ini berupa simulasi (tanpa transaksi nyata).',
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              InfoBox(_error!.message, icon: Icons.error_outline, color: AppColors.danger),
            ],
            const SizedBox(height: 16),
            BusyButton(label: 'Buat pesanan', onPressed: cart.items.isEmpty ? null : _submit),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    Widget dot(IconData icon, String label, bool active) => Column(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: active ? AppColors.primary : AppColors.mint,
          child: Icon(icon, size: 18, color: active ? Colors.white : AppColors.primaryDark),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 11.5, fontWeight: active ? FontWeight.w800 : FontWeight.w600)),
      ],
    );
    Widget line() => Expanded(
      child: Container(height: 2, margin: const EdgeInsets.only(bottom: 18), color: AppColors.line),
    );
    return Row(
      children: [
        dot(Icons.local_shipping_outlined, 'Alamat', true),
        line(),
        dot(Icons.receipt_long_outlined, 'Ringkasan', true),
        line(),
        dot(Icons.payments_outlined, 'Bayar', false),
      ],
    );
  }
}
