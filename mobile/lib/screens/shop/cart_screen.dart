import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/cart_state.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';
import '../auth/login_screen.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>();
    final groups = <String, List<CartItem>>{};
    for (final i in cart.items) {
      groups.putIfAbsent(i.umkmName.isEmpty ? 'UMKM' : i.umkmName, () => []).add(i);
    }

    return Scaffold(
      appBar: AppBar(title: Text(cart.items.isEmpty ? 'Keranjang' : 'Keranjang (${cart.count})')),
      body: cart.items.isEmpty
          ? IllustratedEmpty(
              image: Img.illProduk,
              title: 'Keranjangmu masih kosong',
              message: 'Produk terkurasi dengan Trust Score menunggumu di marketplace.',
              action: FilledButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Mulai belanja'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                for (final g in groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                    child: Row(
                      children: [
                        const Icon(Icons.storefront, size: 18, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Expanded(child: Text(g.key, style: T.heading.copyWith(fontSize: 14.5))),
                        const Icon(Icons.verified, size: 16, color: AppColors.safe),
                      ],
                    ),
                  ),
                  for (final item in g.value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Dismissible(
                        key: ValueKey('cart-${item.productId}'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => cart.remove(item.productId),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(T.rCard),
                          ),
                          child: const Icon(Icons.delete_outline, color: Colors.white),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(T.rCard),
                            border: Border.all(color: AppColors.line),
                          ),
                          child: Row(
                            children: [
                              NetImage(item.imageUrl, width: 76, height: 76, radius: 14),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(rupiah(item.price), style: T.price),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        QtyStepper(
                                          value: item.quantity,
                                          max: item.stock,
                                          onChanged: (v) => cart.setQuantity(item.productId, v),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          tooltip: 'Hapus',
                                          onPressed: () => cart.remove(item.productId),
                                          icon: const Icon(Icons.delete_outline, color: AppColors.muted),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 4),
                const InfoBox('Geser item ke kiri untuk menghapus. Ongkir dihitung per UMKM saat checkout.'),
              ],
            ),
      bottomNavigationBar: cart.items.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDark.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Subtotal', style: T.caption),
                          Text(rupiah(cart.subtotal), style: T.price.copyWith(fontSize: 20)),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () async {
                        if (!await requireLogin(context, reason: 'Masuk untuk melanjutkan pemesanan.')) return;
                        if (context.mounted) {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen()));
                        }
                      },
                      icon: const Icon(Icons.lock_outline, size: 18),
                      label: const Text('Checkout'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
