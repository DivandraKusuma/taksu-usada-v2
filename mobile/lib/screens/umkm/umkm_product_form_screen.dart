import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../state/ref_data.dart';
import '../../widgets/common.dart';
import 'umkm_shell.dart';

/// Formulir produk UMKM, termasuk data label yang diperiksa Cek Dulu.
class UmkmProductFormScreen extends StatefulWidget {
  final J? existing;

  const UmkmProductFormScreen({super.key, this.existing});

  @override
  State<UmkmProductFormScreen> createState() => _UmkmProductFormScreenState();
}

class _UmkmProductFormScreenState extends State<UmkmProductFormScreen> {
  static const _keys = [
    'name',
    'description',
    'price',
    'stock',
    'nie',
    'composition',
    'claims',
    'usage_instructions',
    'warnings',
    'netto',
    'manufacturer_address',
    'expiry',
    'batch',
    'local_ingredient_pct',
    'local_impact_note',
  ];

  final _form = GlobalKey<FormState>();
  final Map<String, TextEditingController> _c = {for (final k in _keys) k: TextEditingController()};
  int? _categoryId;
  String? _productType;
  String? _evidence;
  String _route = 'oral';
  List<String> _keepImages = [];
  final List<XFile> _newImages = [];
  List<J> _categories = [];
  ApiException? _error;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    if (p != null) {
      for (final k in _keys) {
        _c[k]!.text = k == 'composition' ? p.strList('composition').join('\n') : p.str(k);
      }
      _categoryId = p.intOrNull('category_id');
      _productType = p.strOrNull('product_type');
      _evidence = p.strOrNull('evidence_level');
      _route = p.str('route', 'oral');
      _keepImages = p.strList('images');
    }
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final c = await RefData.categories();
      if (mounted) setState(() => _categories = c);
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _payload() {
    final data = <String, dynamic>{};
    for (final k in _keys) {
      if (k == 'composition') continue;
      data[k] = _c[k]!.text.trim();
    }
    data['composition'] = _c['composition']!.text
        .split(RegExp(r'[\n;]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    data['category_id'] = _categoryId;
    data['product_type'] = _productType;
    data['evidence_level'] = _evidence;
    data['route'] = _route;
    return data;
  }

  Future<void> _pickImages() async {
    try {
      final files = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 85);
      if (files.isEmpty) return;
      setState(() {
        final room = 5 - _keepImages.length - _newImages.length;
        _newImages.addAll(files.take(room < 0 ? 0 : room));
      });
    } catch (_) {
      if (mounted) showSnack(context, 'Galeri tidak dapat dibuka.', error: true);
    }
  }

  Future<void> _precheck() async {
    if (_c['name']!.text.trim().isEmpty) {
      showSnack(context, 'Isi nama produk terlebih dahulu.', error: true);
      return;
    }
    try {
      final data = _payload()..removeWhere((k, v) => v == null || (v is String && v.isEmpty));
      final res = await api.post('/umkm/products/precheck', data);
      if (mounted) await showVerificationSheet(context, res.obj, title: 'Pra-pemeriksaan Cek Dulu');
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _error = null);
    final data = _payload();
    if (_editing) data['keep_images'] = _keepImages;
    final files = _newImages.map((f) => UploadFile('images[]', f)).toList();

    try {
      final path = _editing ? '/umkm/products/${widget.existing!.integer('id')}' : '/umkm/products';
      final res = await api.multipart(path, data, files: files);
      if (!mounted) return;
      showSnack(context, res.message);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _error = e);
    }
  }

  static String? _requiredValidator(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  Widget _field(
    String key,
    String label, {
    int maxLines = 1,
    TextInputType? type,
    bool required = false,
    String? helper,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: _c[key],
        maxLines: maxLines,
        minLines: 1,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
          helperText: helper,
          errorText: _error?.fieldError(key),
        ),
        validator: required ? _requiredValidator : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageCount = _keepImages.length + _newImages.length;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Ubah produk' : 'Produk baru')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SectionTitle('Foto produk', subtitle: 'Maksimal 5 foto'),
            SizedBox(
              height: 92,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ..._keepImages.map(
                    (url) => _Thumb(
                      child: NetImage(url, width: 84, height: 84, radius: 8),
                      onRemove: () => setState(() => _keepImages.remove(url)),
                    ),
                  ),
                  ..._newImages.map(
                    (f) => _Thumb(
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(8)),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(4),
                        child: Text(
                          f.name,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                      onRemove: () => setState(() => _newImages.remove(f)),
                    ),
                  ),
                  if (imageCount < 5)
                    InkWell(
                      onTap: _pickImages,
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.sage),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
                      ),
                    ),
                ],
              ),
            ),
            if (_error?.fieldError('images') != null || _error?.fieldError('images.0') != null)
              Text(
                _error!.fieldError('images') ?? _error!.fieldError('images.0')!,
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            const SectionTitle('Informasi jual'),
            _field('name', 'Nama produk (sesuai label)', required: true),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<int?>(
                initialValue: _categories.any((c) => c.integer('id') == _categoryId) ? _categoryId : null,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('Tanpa kategori')),
                  ..._categories.map((c) => DropdownMenuItem<int?>(value: c.integer('id'), child: Text(c.str('name')))),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            ),
            _field('description', 'Deskripsi', maxLines: 3),
            Row(
              children: [
                Expanded(child: _field('price', 'Harga (Rp)', type: TextInputType.number, required: true)),
                const SizedBox(width: 10),
                Expanded(child: _field('stock', 'Stok', type: TextInputType.number, required: true)),
              ],
            ),
            const SectionTitle(
              'Data label (diperiksa Cek Dulu)',
              subtitle: 'Salin persis seperti pada kemasan agar penilaian akurat',
            ),
            _field('nie', 'Nomor izin edar', helper: 'Contoh: POM TR 123456789'),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String?>(
                initialValue: _productType,
                decoration: const InputDecoration(labelText: 'Kategori obat bahan alam'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Belum ditentukan')),
                  ...productTypeLabels.entries.map(
                    (e) => DropdownMenuItem<String?>(value: e.key, child: Text(e.value)),
                  ),
                ],
                onChanged: (v) => setState(() => _productType = v),
              ),
            ),
            _field('composition', 'Komposisi (satu bahan per baris)', maxLines: 4),
            _field('claims', 'Kegunaan/khasiat pada label', maxLines: 3),
            _field('usage_instructions', 'Cara pakai', maxLines: 2),
            _field('warnings', 'Peringatan/perhatian', maxLines: 2),
            _field('netto', 'Netto'),
            _field('manufacturer_address', 'Alamat produsen'),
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
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String?>(
                initialValue: _evidence,
                decoration: const InputDecoration(
                  labelText: 'Tingkat pembuktian',
                  helperText: 'Ditampilkan sebagai informasi, tidak mengurangi skor',
                ),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Tidak diketahui')),
                  ...evidenceLabels.entries.map((e) => DropdownMenuItem<String?>(value: e.key, child: Text(e.value))),
                ],
                onChanged: (v) => setState(() => _evidence = v),
              ),
            ),
            const SectionTitle('Indikator dampak lokal'),
            _field('local_ingredient_pct', 'Persentase bahan lokal Bali (0–100)', type: TextInputType.number),
            _field('local_impact_note', 'Catatan dampak lokal (mis. petani mitra)'),
            if (_error != null) ...[
              InfoBox(_error!.message, icon: Icons.error_outline, color: AppColors.danger),
              const SizedBox(height: 12),
            ],
            BusyButton(
              label: 'Pra-periksa dengan Cek Dulu',
              icon: Icons.fact_check_outlined,
              outlined: true,
              onPressed: _precheck,
            ),
            const SizedBox(height: 10),
            BusyButton(
              label: _editing ? 'Simpan perubahan' : 'Simpan sebagai draf',
              icon: Icons.save_outlined,
              onPressed: _save,
            ),
            if (_editing && widget.existing!.str('status') == 'published')
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: InfoBox(
                  'Perubahan data label pada produk tayang akan memicu pemeriksaan ulang Cek Dulu dan kurasi admin.',
                  icon: Icons.info_outline,
                  color: AppColors.caution,
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final Widget child;
  final VoidCallback onRemove;

  const _Thumb({required this.child, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          child,
          Positioned(
            right: 0,
            top: 0,
            child: InkWell(
              onTap: onRemove,
              child: const CircleAvatar(
                radius: 11,
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
