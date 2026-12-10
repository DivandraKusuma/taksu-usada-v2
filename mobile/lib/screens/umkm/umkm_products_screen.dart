import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/verification.dart';
import 'umkm_product_detail_screen.dart';
import 'umkm_product_form_screen.dart';

Color productStatusColor(String status) {
  switch (status) {
    case 'published':
      return AppColors.safe;
    case 'pending_review':
      return AppColors.caution;
    case 'rejected':
    case 'suspended':
      return AppColors.danger;
    default:
      return AppColors.unknown;
  }
}

class UmkmProductsScreen extends StatefulWidget {
  const UmkmProductsScreen({super.key});

  @override
  State<UmkmProductsScreen> createState() => _UmkmProductsScreenState();
}

class _UmkmProductsScreenState extends State<UmkmProductsScreen> {
  String? _status;
  late Future<List<J>> _future = _load();

  Future<List<J>> _load() async => (await api.get('/umkm/products', query: {'status': _status, 'per_page': 100})).list;

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Produk saya')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'umkm-products-add',
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const UmkmProductFormScreen()));
          _reload();
        },
        child: const Icon(Icons.add),
      ),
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
                ...productStatusLabels.entries.map(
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
              builder: (context, items) {
                if (items.isEmpty) {
                  return const EmptyView(
                    message: 'Belum ada produk. Tambahkan produk pertama Anda.',
                    icon: Icons.inventory_2_outlined,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final p = items[i];
                      final status = p.str('status');
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(10),
                          leading: NetImage(p.strOrNull('image_url'), width: 56, height: 56, radius: 8),
                          title: Text(p.str('name'), style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                StatusPill(productStatusLabels[status] ?? status, color: productStatusColor(status)),
                                if (p.strOrNull('verdict') != null)
                                  TrustBadge(score: p.dbl('trust_score'), verdict: p.str('verdict'), compact: true),
                                Text(
                                  '${rupiah(p.integer('price'))} · stok ${p.integer('stock')}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => UmkmProductDetailScreen(productId: p.integer('id'))),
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
          ),
        ],
      ),
    );
  }
}
