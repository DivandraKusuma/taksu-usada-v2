import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/verification.dart';
import 'umkm_product_form_screen.dart';
import 'umkm_products_screen.dart';

/// Detail produk UMKM + laporan Cek Dulu terbaru + aksi (ubah, ajukan, tarik/hapus).
class UmkmProductDetailScreen extends StatefulWidget {
  final int productId;

  const UmkmProductDetailScreen({super.key, required this.productId});

  @override
  State<UmkmProductDetailScreen> createState() => _UmkmProductDetailScreenState();
}

class _UmkmProductDetailScreenState extends State<UmkmProductDetailScreen> {
  late Future<J> _future = _load();

  Future<J> _load() async => (await api.get('/umkm/products/${widget.productId}')).obj;

  void _reload() => setState(() => _future = _load());

  Future<void> _submit() async {
    try {
      final res = await api.post('/umkm/products/${widget.productId}/submit');
      if (!mounted) return;
      showSnack(context, res.message);
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  Future<void> _delete(J p) async {
    final published = p.str('status') == 'published';
    final ok = await confirmDialog(
      context,
      published ? 'Tarik produk?' : 'Hapus produk?',
      published ? 'Produk akan ditarik dari marketplace dan menjadi draf.' : 'Produk akan dihapus permanen.',
    );
    if (!ok) return;
    try {
      final res = await api.delete('/umkm/products/${widget.productId}');
      if (!mounted) return;
      showSnack(context, res.message);
      if (published) {
        _reload();
      } else {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail produk')),
      body: FutureView<J>(
        future: _future,
        onRetry: _reload,
        builder: (context, p) {
          final status = p.str('status');
          final verification = p.obj('verification');
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  NetImage(
                    p.strList('images').isNotEmpty ? p.strList('images').first : null,
                    width: 80,
                    height: 80,
                    radius: 10,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.str('name'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        Text('${rupiah(p.integer('price'))} · stok ${p.integer('stock')}'),
                        const SizedBox(height: 4),
                        StatusPill(productStatusLabels[status] ?? status, color: productStatusColor(status)),
                      ],
                    ),
                  ),
                ],
              ),
              if (p.strOrNull('admin_note') != null) ...[
                const SizedBox(height: 12),
                InfoBox(
                  'Catatan admin: ${p.str('admin_note')}',
                  icon: Icons.admin_panel_settings_outlined,
                  color: status == 'published' ? AppColors.primary : AppColors.danger,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => UmkmProductFormScreen(existing: p)),
                        );
                        _reload();
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Ubah'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (status == 'draft' || status == 'rejected')
                    Expanded(
                      child: BusyButton(label: 'Ajukan', icon: Icons.send, onPressed: _submit),
                    ),
                ],
              ),
              if (status == 'draft' || status == 'rejected')
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: InfoBox(
                    'Saat diajukan, produk otomatis diperiksa Cek Dulu lalu masuk antrean kurasi admin.',
                    icon: Icons.verified_user_outlined,
                    color: AppColors.primary,
                  ),
                ),
              const SectionTitle('Laporan Cek Dulu terbaru'),
              if (verification.isEmpty)
                const InfoBox('Belum diperiksa. Ajukan produk atau gunakan "Pra-periksa" di formulir.')
              else ...[
                Text(
                  'Diperiksa ${tanggalJam(verification.date('created_at'))}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                VerificationReport(result: verification.obj('result'), showSafety: false),
              ],
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () => _delete(p),
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                label: Text(
                  status == 'published' ? 'Tarik dari marketplace' : 'Hapus produk',
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
