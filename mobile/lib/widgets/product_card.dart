import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/json.dart';
import '../core/theme.dart';
import '../state/cart_state.dart';
import 'common.dart';
import 'ui.dart';
import 'verification.dart';

/// Kartu produk standar e-commerce: foto besar, segel Trust Score, harga, asal UMKM, tombol tambah.
class ProductCard extends StatelessWidget {
  final J product;
  final VoidCallback onTap;
  final bool showAdd;

  const ProductCard({super.key, required this.product, required this.onTap, this.showAdd = true});

  @override
  Widget build(BuildContext context) {
    final umkm = product.obj('umkm');
    final stock = product.integer('stock');
    final local = product.intOrNull('local_ingredient_pct');

    return Pressable(
      onTap: onTap,
      semanticLabel: product.str('name'),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(T.rCard),
          border: Border.all(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NetImage(product.strOrNull('image_url')),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: _SealChip(
                      score: product.dbl('trust_score'),
                      verdict: product.str('verdict', 'belum_terverifikasi'),
                    ),
                  ),
                  if (stock <= 0)
                    Container(
                      color: Colors.white.withValues(alpha: 0.6),
                      alignment: Alignment.center,
                      child: const StatusPill('Stok habis', color: AppColors.danger),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.str('name'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.25),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(rupiah(product.integer('price')), style: T.price),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(Icons.storefront_outlined, size: 12, color: AppColors.muted),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    umkm.str('city').isNotEmpty ? umkm.str('city') : umkm.str('business_name'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: T.caption.copyWith(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            if (local != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '$local% bahan Bali',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (showAdd && stock > 0) _AddButton(product: product),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SealChip extends StatelessWidget {
  final double? score;
  final String verdict;

  const _SealChip({required this.score, required this.verdict});

  @override
  Widget build(BuildContext context) {
    final color = score == null ? verdictColor(verdict) : trustColor(score);
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 9, 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(30),
        boxShadow: T.shadow(0.6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(score == null ? verdictIcon(verdict) : Icons.verified, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            score == null ? (verdictLabels[verdict] ?? 'Belum terverifikasi') : skor100(score),
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final J product;

  const _AddButton({required this.product});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tambah ${product.str('name')} ke keranjang',
      child: Material(
        color: AppColors.primary,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            final msg = context.read<CartState>().add(product);
            showSnack(context, msg);
          },
          child: const SizedBox(width: 34, height: 34, child: Icon(Icons.add, color: Colors.white, size: 20)),
        ),
      ),
    );
  }
}

/// Grid produk responsif (2 kolom di ponsel).
class ProductGrid extends StatelessWidget {
  final List<J> products;
  final void Function(J product) onTap;
  final bool shrinkWrap;

  const ProductGrid({super.key, required this.products, required this.onTap, this.shrinkWrap = false});

  static int columnsFor(double width) => width > 900 ? 4 : (width > 600 ? 3 : 2);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.builder(
          shrinkWrap: shrinkWrap,
          physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
          padding: shrinkWrap ? const EdgeInsets.symmetric(horizontal: 16) : const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columnsFor(constraints.maxWidth),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.60,
          ),
          itemCount: products.length,
          itemBuilder: (_, i) => Reveal(
            index: i,
            child: ProductCard(product: products[i], onTap: () => onTap(products[i])),
          ),
        );
      },
    );
  }
}

/// Rak produk horizontal.
class ProductShelf extends StatelessWidget {
  final List<J> products;
  final void Function(J product) onTap;

  const ProductShelf({super.key, required this.products, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 282,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => SizedBox(
          width: 168,
          child: Reveal(
            index: i,
            child: ProductCard(product: products[i], onTap: () => onTap(products[i])),
          ),
        ),
      ),
    );
  }
}
