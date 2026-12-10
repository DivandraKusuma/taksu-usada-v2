import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/verification.dart';
import '../umkm/umkm_products_screen.dart' show productStatusColor;
import 'admin_shell.dart';

/// Antrean kurasi produk: produk hanya tayang setelah lolos Cek Dulu dan diverifikasi admin.
class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  String? _status = 'pending_review';
  late Future<List<J>> _future = _load();

  Future<List<J>> _load() async => (await api.get('/admin/products', query: {'status': _status, 'per_page': 100})).list;

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: adminAppBar(
        'Antrean produk',
        actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                ...productStatusLabels.entries.map(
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
                if (items.isEmpty) return const EmptyView(message: 'Antrean kosong.', icon: Icons.task_alt);
                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final p = items[i];
                    final status = p.str('status');
                    return Card(
                      child: ListTile(
                        leading: NetImage(p.strOrNull('image_url'), width: 52, height: 52, radius: 8),
                        title: Text(p.str('name')),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Text(p.obj('umkm').str('business_name'), style: const TextStyle(fontSize: 12)),
                              StatusPill(productStatusLabels[status] ?? status, color: productStatusColor(status)),
                              if (p.strOrNull('verdict') != null)
                                TrustBadge(score: p.dbl('trust_score'), verdict: p.str('verdict'), compact: true),
                            ],
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => AdminProductReviewScreen(productId: p.integer('id'))),
                          );
                          _reload();
                        },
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

/// Tinjauan produk: laporan Cek Dulu, data label, pencatatan NIE ke registri, dan keputusan.
class AdminProductReviewScreen extends StatefulWidget {
  final int productId;

  const AdminProductReviewScreen({super.key, required this.productId});

  @override
  State<AdminProductReviewScreen> createState() => _AdminProductReviewScreenState();
}

class _AdminProductReviewScreenState extends State<AdminProductReviewScreen> {
  late Future<J> _future = _load();

  Future<J> _load() async => (await api.get('/admin/products/${widget.productId}')).obj;

  void _reload() => setState(() => _future = _load());

  Future<void> _reverify() async {
    try {
      final res = await api.post('/admin/products/${widget.productId}/reverify');
      if (!mounted) return;
      showSnack(context, res.message);
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  Future<void> _decide(String action) async {
    final note = await promptText(
      context,
      action == 'reject' ? 'Alasan penolakan untuk UMKM' : 'Alasan penangguhan',
      required: true,
    );
    if (note == null || note.isEmpty) return;
    await _send({'action': action, 'note': note});
  }

  Future<void> _send(Map<String, dynamic> body) async {
    try {
      final res = await api.post('/admin/products/${widget.productId}/decision', body);
      if (!mounted) return;
      showSnack(context, res.message);
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  Future<void> _approve(J p) async {
    final verification = p.obj('verification');
    final verdict = verification.str('verdict');
    final body = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ApproveSheet(product: p, verdict: verdict),
    );
    if (body == null) return;
    await _send(body);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tinjau produk'),
        actions: [IconButton(tooltip: 'Periksa ulang', onPressed: _reverify, icon: const Icon(Icons.sync))],
      ),
      body: FutureView<J>(
        future: _future,
        onRetry: _reload,
        builder: (context, p) {
          final status = p.str('status');
          final verification = p.obj('verification');
          final registry = p.obj('registry_entry');
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  NetImage(
                    p.strList('images').isNotEmpty ? p.strList('images').first : null,
                    width: 84,
                    height: 84,
                    radius: 10,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.str('name'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        Text('${p.obj('umkm').str('business_name')} · ${rupiah(p.integer('price'))}'),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          children: [
                            StatusPill(productStatusLabels[status] ?? status, color: productStatusColor(status)),
                            StatusPill(
                              'UMKM: ${partnerStatusLabels[p.str('umkm_status')] ?? p.str('umkm_status')}',
                              color: p.str('umkm_status') == 'verified' ? AppColors.safe : AppColors.caution,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Langkah verifikasi izin edar', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      KeyValue('NIE pada label', p.str('nie_display', p.str('nie'))),
                      KeyValue(
                        'Di registri',
                        registry.isEmpty
                            ? 'Belum tercatat'
                            : '${registry.str('product_name')} (${registry.str('manufacturer')})',
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '1) Buka Cek BPOM dan cari NIE. 2) Cocokkan nama, pendaftar, dan kategori. '
                        '3) Setujui dengan mencatat NIE ke registri bila sesuai.',
                        style: TextStyle(fontSize: 12.5),
                      ),
                      TextButton.icon(
                        onPressed: () => openUrl(context, p.str('cek_bpom_url', 'https://cekbpom.pom.go.id/')),
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: const Text('Buka Cek BPOM'),
                      ),
                    ],
                  ),
                ),
              ),
              if (p.strOrNull('admin_note') != null) ...[
                const SizedBox(height: 8),
                InfoBox('Catatan admin: ${p.str('admin_note')}'),
              ],
              const SectionTitle('Laporan Cek Dulu'),
              if (verification.isEmpty)
                const InfoBox('Belum ada hasil pemeriksaan. Tekan ikon periksa ulang.')
              else
                VerificationReport(result: verification.obj('result'), showSafety: false, showFields: true),
              const SizedBox(height: 16),
              if (status != 'published')
                BusyButton(
                  label: 'Setujui & tayangkan',
                  icon: Icons.check_circle_outline,
                  onPressed: () => _approve(p),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (status != 'rejected')
                    Expanded(
                      child: BusyButton(label: 'Tolak', outlined: true, onPressed: () => _decide('reject')),
                    ),
                  if (status == 'published') ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: BusyButton(label: 'Tangguhkan', outlined: true, onPressed: () => _decide('suspend')),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

class _ApproveSheet extends StatefulWidget {
  final J product;
  final String verdict;

  const _ApproveSheet({required this.product, required this.verdict});

  @override
  State<_ApproveSheet> createState() => _ApproveSheetState();
}

class _ApproveSheetState extends State<_ApproveSheet> {
  late bool _register;
  late final TextEditingController _name;
  final _validUntil = TextEditingController();
  final _note = TextEditingController();
  bool _override = false;

  @override
  void initState() {
    super.initState();
    _register = widget.product.obj('registry_entry').isEmpty;
    _name = TextEditingController(text: widget.product.str('name'));
  }

  @override
  void dispose() {
    _name.dispose();
    _validUntil.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final needsOverride = widget.verdict == 'perlu_ditinjau';
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Setujui produk', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _register,
              onChanged: (v) => setState(() => _register = v),
              title: const Text('Catat NIE ke registri terverifikasi'),
              subtitle: const Text('Aktifkan setelah Anda mencocokkan NIE di laman resmi Cek BPOM'),
            ),
            if (_register) ...[
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nama produk sesuai Cek BPOM'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _validUntil,
                decoration: const InputDecoration(labelText: 'Berlaku sampai (YYYY-MM-DD, opsional)'),
              ),
              const SizedBox(height: 10),
            ],
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _override,
              onChanged: (v) => setState(() => _override = v ?? false),
              title: const Text('Temuan Cek Dulu (bila ada) sudah saya tinjau — tetap tayangkan'),
              subtitle: needsOverride ? const Text('Wajib: Cek Dulu menandai temuan yang perlu ditinjau') : null,
            ),
            TextField(
              controller: _note,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: needsOverride || _override ? 'Catatan peninjauan *' : 'Catatan (opsional)',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                if ((needsOverride && !_override) || (_override && _note.text.trim().isEmpty)) {
                  showSnack(context, 'Centang peninjauan dan tulis catatan.', error: true);
                  return;
                }
                final body = <String, dynamic>{'action': 'approve'};
                if (_note.text.trim().isNotEmpty) body['note'] = _note.text.trim();
                if (_override) body['override_review'] = true;
                if (_register) {
                  body['register'] = {
                    'product_name': _name.text.trim(),
                    if (_validUntil.text.trim().isNotEmpty) 'valid_until': _validUntil.text.trim(),
                  };
                }
                Navigator.pop(context, body);
              },
              child: const Text('Setujui'),
            ),
          ],
        ),
      ),
    );
  }
}
