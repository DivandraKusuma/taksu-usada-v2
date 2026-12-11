import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../state/ref_data.dart';
import '../../widgets/common.dart';
import '../../widgets/conditions_picker.dart';
import '../../widgets/ui.dart';
import '../auth/login_screen.dart';
import 'cek_aman_screen.dart';
import 'cek_dulu_result_screen.dart';
import 'history_screen.dart';
import 'scan_kilat_screen.dart';

/// Cek Dulu: Pindai Kemasan → koreksi data label → Trust Score & Cek Aman.
class CekDuluScreen extends StatefulWidget {
  const CekDuluScreen({super.key});

  @override
  State<CekDuluScreen> createState() => _CekDuluScreenState();
}

class _CekDuluScreenState extends State<CekDuluScreen> {
  static const _fieldKeys = [
    'name',
    'nie',
    'composition',
    'claims',
    'manufacturer',
    'manufacturer_address',
    'netto',
    'usage_instructions',
    'warnings',
    'expiry',
    'batch',
  ];

  final _form = GlobalKey<FormState>();
  final Map<String, TextEditingController> _c = {for (final k in _fieldKeys) k: TextEditingController()};
  String? _productType;
  String _route = 'oral';

  bool _aiEnabled = false;
  bool _showForm = false;
  bool _extracting = false;
  Uint8List? _photoBytes;
  String? _imagePath;
  String _method = 'manual';
  double? _confidence;
  Set<String> _lowConfidence = {};
  int? _elapsedMs;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final res = await api.get('/cek-dulu/status');
      if (mounted) setState(() => _aiEnabled = res.obj.boolean('ai_enabled'));
    } catch (_) {
      // Bila gagal, mode isi manual tetap tersedia.
    }
    try {
      await RefData.conditions();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _reset() {
    for (final c in _c.values) {
      c.clear();
    }
    setState(() {
      _productType = null;
      _route = 'oral';
      _showForm = false;
      _photoBytes = null;
      _imagePath = null;
      _method = 'manual';
      _confidence = null;
      _lowConfidence = {};
      _elapsedMs = null;
    });
  }

  Future<void> _pick(ImageSource source) async {
    XFile? file;
    try {
      file = await ImagePicker().pickImage(source: source, maxWidth: 1800, imageQuality: 85);
    } catch (e) {
      if (mounted) showSnack(context, 'Kamera/galeri tidak dapat dibuka.', error: true);
      return;
    }
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photoBytes = bytes;
      _extracting = true;
    });

    try {
      final res = await api.multipart('/cek-dulu/extract', {}, files: [UploadFile('image', file)]);
      final data = res.obj;
      final fields = data.obj('fields');
      for (final k in _fieldKeys) {
        if (k == 'composition') {
          _c[k]!.text = fields.strList('composition').join('\n');
        } else {
          _c[k]!.text = fields.str(k);
        }
      }
      setState(() {
        _productType = productTypeLabels.containsKey(fields.str('product_type')) ? fields.str('product_type') : null;
        _imagePath = data.strOrNull('image_path');
        _method = 'ai';
        _confidence = data.dbl('overall_confidence');
        _lowConfidence = data.strList('low_confidence').toSet();
        _elapsedMs = data.intOrNull('elapsed_ms');
        _showForm = true;
      });
      if (mounted) showSnack(context, res.message);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _showForm = true);
      showSnack(context, '${e.message} Silakan isi data label secara manual.', error: true);
    } finally {
      if (mounted) setState(() => _extracting = false);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthState>();
    final body = <String, dynamic>{
      for (final k in _fieldKeys)
        if (k != 'composition') k: _c[k]!.text.trim(),
      'composition': _c['composition']!.text
          .split(RegExp(r'[\n;]+'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      'product_type': _productType,
      'route': _route,
      'conditions': auth.conditions,
      'extraction_method': _method,
      if (_confidence != null) 'extraction_confidence': _confidence,
      if (_imagePath != null) 'image_path': _imagePath,
    };
    body.removeWhere((k, v) => v is String && v.isEmpty && k != 'name');

    try {
      final res = await api.post('/cek-dulu/verify', body);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => CekDuluResultScreen(initial: res.obj)));
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cek Dulu'),
        actions: [
          IconButton(
            tooltip: 'Riwayat',
            icon: const Icon(Icons.history),
            onPressed: () async {
              if (!await requireLogin(context, reason: 'Masuk untuk melihat riwayat Cek Dulu.')) return;
              if (context.mounted) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()));
              }
            },
          ),
          if (_showForm) IconButton(tooltip: 'Mulai ulang', icon: const Icon(Icons.restart_alt), onPressed: _reset),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [if (!_showForm) ..._intro(auth) else ..._formView(auth)],
      ),
    );
  }

  List<Widget> _intro(AuthState auth) {
    return [
      Reveal(
        child: ScanHero(busy: _extracting, photo: _photoBytes),
      ),
      const SizedBox(height: 16),
      const Reveal(index: 1, child: _StepsRow()),
      const SizedBox(height: 16),
      if (_extracting)
        const Center(
          child: Padding(
            padding: EdgeInsets.all(8),
            child: Text('Membaca label kemasan…', style: T.heading),
          ),
        )
      else
        Reveal(
          index: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanKilatScreen())),
                icon: const Icon(Icons.bolt),
                label: const Text('Scan Kilat — langsung dapat skor'),
              ),
              const SizedBox(height: 8),
              if (_aiEnabled) ...[
                OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Foto kemasan lalu cocokkan data'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pick(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galeri'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() => _showForm = true),
                        icon: const Icon(Icons.edit_note),
                        label: const Text('Isi manual'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                FilledButton.icon(
                  onPressed: () => setState(() => _showForm = true),
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Isi data label'),
                ),
                const SizedBox(height: 8),
                const InfoBox('Pindai foto otomatis belum aktif di server ini, jadi data label diisi manual.'),
              ],
            ],
          ),
        ),
      const SizedBox(height: 16),
      _ConditionsRow(auth: auth),
      const SizedBox(height: 12),
      PhotoBanner(
        image: Img.rempah,
        title: 'Cek Aman cepat',
        subtitle: 'Pilih tanaman, lihat keamanannya untuk kondisimu.',
        cta: 'Coba',
        height: 150,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CekAmanScreen())),
      ),
      const SizedBox(height: 12),
      const InfoBox(
        'Cek Dulu tidak mendiagnosis, tidak memberi dosis, dan tidak menggantikan Cek BPOM. '
        'Produk yang belum ada di basis data ditandai belum terverifikasi.',
        icon: Icons.shield_outlined,
      ),
    ];
  }

  List<Widget> _formView(AuthState auth) {
    return [
      if (_method == 'ai')
        InfoBox(
          'Label terbaca otomatis${_confidence != null ? ' (keyakinan ${(_confidence! * 100).round()}%)' : ''}'
          '${_elapsedMs != null ? ' dalam ${(_elapsedMs! / 1000).toStringAsFixed(1)} detik' : ''}. '
          'Periksa dan koreksi bila ada yang keliru. Kolom bertanda oranye perlu verifikasi.',
          icon: Icons.auto_awesome,
          color: AppColors.primary,
        )
      else
        const InfoBox('Salin data dari label kemasan. Semakin lengkap, semakin akurat hasilnya.'),
      const SizedBox(height: 12),
      Form(
        key: _form,
        child: Column(
          children: [
            _field(
              'name',
              'Nama produk *',
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama produk wajib diisi' : null,
            ),
            _field('nie', 'Nomor izin edar (mis. POM TR 123456789)'),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String?>(
                initialValue: _productType,
                decoration: _decoration('product_type', 'Kategori pada kemasan'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Tidak tercantum / tidak tahu')),
                  ...productTypeLabels.entries.map(
                    (e) => DropdownMenuItem<String?>(value: e.key, child: Text(e.value)),
                  ),
                ],
                onChanged: (v) => setState(() => _productType = v),
              ),
            ),
            _field('composition', 'Komposisi (satu bahan per baris)', maxLines: 4),
            _field('claims', 'Kegunaan/khasiat yang tertulis', maxLines: 3),
            _field('manufacturer', 'Nama produsen'),
            _field('manufacturer_address', 'Alamat produsen'),
            _field('netto', 'Netto/isi bersih'),
            _field('usage_instructions', 'Cara pakai', maxLines: 2),
            _field('warnings', 'Peringatan/perhatian', maxLines: 2),
            Row(
              children: [
                Expanded(child: _field('expiry', 'Kedaluwarsa')),
                const SizedBox(width: 10),
                Expanded(child: _field('batch', 'No. bets')),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'oral', label: Text('Diminum')),
                  ButtonSegment(value: 'topikal', label: Text('Obat luar')),
                ],
                selected: {_route},
                onSelectionChanged: (s) => setState(() => _route = s.first),
              ),
            ),
          ],
        ),
      ),
      _ConditionsRow(auth: auth),
      const SizedBox(height: 16),
      BusyButton(label: 'Periksa sekarang', icon: Icons.verified_user_outlined, onPressed: _submit),
      const SizedBox(height: 24),
    ];
  }

  InputDecoration _decoration(String key, String label) {
    final low = _lowConfidence.contains(key);
    return InputDecoration(
      labelText: label,
      helperText: low ? 'Perlu verifikasi — cocokkan dengan kemasan' : null,
      helperStyle: const TextStyle(color: AppColors.caution),
      enabledBorder: low
          ? OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.caution, width: 1.5),
            )
          : null,
    );
  }

  Widget _field(String key, String label, {int maxLines = 1, String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: _c[key],
        maxLines: maxLines,
        minLines: 1,
        decoration: _decoration(key, label),
        validator: validator,
      ),
    );
  }
}

class _ConditionsRow extends StatelessWidget {
  final AuthState auth;

  const _ConditionsRow({required this.auth});

  @override
  Widget build(BuildContext context) {
    final codes = auth.conditions;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.person_search_outlined, color: AppColors.primary),
        title: const Text('Kondisi untuk Cek Aman'),
        subtitle: ConditionNamesText(codes, empty: 'Tidak ada (opsional)'),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () async {
          final picked = await pickConditions(context, codes);
          if (picked == null || !context.mounted) return;
          try {
            await context.read<AuthState>().setConditions(picked);
          } catch (e) {
            if (context.mounted) showSnack(context, errorText(e), error: true);
          }
        },
      ),
    );
  }
}

/// Ilustrasi pindai: bingkai bidik yang "bernapas" pelan di atas latar batik.
class ScanHero extends StatefulWidget {
  final bool busy;
  final Uint8List? photo;

  const ScanHero({super.key, this.busy = false, this.photo});

  @override
  State<ScanHero> createState() => _ScanHeroState();
}

class _ScanHeroState extends State<ScanHero> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BatikBackground(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 250,
        child: Stack(
          children: [
            Positioned(
              left: -20,
              bottom: -20,
              child: LeafSprig(size: 130, color: Colors.white.withValues(alpha: 0.12)),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Cek Dulu',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.8,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Foto labelnya. Kami baca izin edar, klaim, dan kelengkapannya.',
                          style: TextStyle(color: Colors.white, height: 1.4, fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 140,
                    height: 170,
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, child) {
                        final t = T.ease.transform(_c.value);
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 128,
                              height: 150,
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.all(12),
                              child: widget.photo != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.memory(
                                        widget.photo!,
                                        fit: BoxFit.cover,
                                        semanticLabel: 'Foto kemasan yang dipindai',
                                      ),
                                    )
                                  : Image.asset(Img.illProduk, fit: BoxFit.contain, excludeFromSemantics: true),
                            ),
                            Transform.scale(
                              scale: 1.02 + 0.05 * t,
                              child: const _Corners(size: Size(140, 166)),
                            ),
                            Positioned(
                              top: 14 + 128 * (widget.busy ? _c.value : t),
                              left: 12,
                              right: 12,
                              child: Container(
                                height: 2,
                                decoration: BoxDecoration(
                                  color: AppColors.gold,
                                  boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.6), blurRadius: 8)],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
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

class _Corners extends StatelessWidget {
  final Size size;

  const _Corners({required this.size});

  @override
  Widget build(BuildContext context) => CustomPaint(size: size, painter: _CornerPainter());
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 24.0;
    for (final c in [Offset.zero, Offset(s.width, 0), Offset(0, s.height), Offset(s.width, s.height)]) {
      final dx = c.dx == 0 ? l : -l;
      final dy = c.dy == 0 ? l : -l;
      canvas.drawLine(c, c.translate(dx, 0), p);
      canvas.drawLine(c, c.translate(0, dy), p);
    }
  }

  @override
  bool shouldRepaint(_CornerPainter oldDelegate) => false;
}

class _StepsRow extends StatelessWidget {
  const _StepsRow();

  @override
  Widget build(BuildContext context) {
    Widget step(IconData icon, String label) => Expanded(
      child: Column(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.mint,
            child: Icon(icon, color: AppColors.primaryDark),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.2),
          ),
        ],
      ),
    );
    const arrow = Padding(
      padding: EdgeInsets.only(bottom: 22),
      child: Icon(Icons.arrow_forward, size: 16, color: AppColors.sage),
    );
    return Row(
      children: [
        step(Icons.photo_camera_outlined, 'Foto\nlabel'),
        arrow,
        step(Icons.edit_note, 'Cocokkan\ndata'),
        arrow,
        step(Icons.verified_user_outlined, 'Trust Score\n& Cek Aman'),
      ],
    );
  }
}
