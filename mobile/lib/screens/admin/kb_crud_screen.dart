import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'admin_shell.dart';

enum FieldType { text, multiline, number, date, select, multiSelect, boolean, list }

class KbField {
  final String key;
  final String label;
  final FieldType type;
  final bool required;
  final Map<String, String> options;
  final String? helper;

  const KbField(
    this.key,
    this.label, {
    this.type = FieldType.text,
    this.required = false,
    this.options = const {},
    this.helper,
  });
}

class KbConfig {
  final String resource;
  final String title;
  final String itemName;
  final String Function(J) titleOf;
  final String Function(J) subtitleOf;
  final List<KbField> fields;
  final String? info;
  final bool remoteHerbSelect;

  const KbConfig({
    required this.resource,
    required this.title,
    required this.itemName,
    required this.titleOf,
    required this.subtitleOf,
    required this.fields,
    this.info,
    this.remoteHerbSelect = false,
  });
}

const _types = {'jamu': 'Jamu', 'oht': 'OHT', 'fitofarmaka': 'Fitofarmaka'};

/// Konfigurasi sumber data basis pengetahuan untuk layar CRUD generik.
class KbConfigs {
  static final registry = KbConfig(
    resource: 'registry',
    title: 'Registri NIE (Cek BPOM)',
    itemName: 'entri registri',
    titleOf: (j) => j.str('product_name'),
    subtitleOf: (j) => '${j.str('nie_display', j.str('nie'))} · ${j.str('manufacturer')}',
    info:
        'Basis data produk yang telah diverifikasi admin secara manual melalui laman resmi Cek BPOM. '
        'Indikator L (legalitas) mencocokkan NIE dengan daftar ini.',
    fields: const [
      KbField('nie', 'Nomor izin edar', required: true, helper: 'Contoh: POM TR 123456789'),
      KbField('product_name', 'Nama produk terdaftar', required: true),
      KbField('manufacturer', 'Pendaftar/produsen'),
      KbField('product_type', 'Kategori', type: FieldType.select, options: _types),
      KbField('valid_until', 'Berlaku sampai', type: FieldType.date, helper: 'YYYY-MM-DD'),
      KbField('source_url', 'Tautan sumber'),
      KbField('notes', 'Catatan', type: FieldType.multiline),
    ],
  );

  static final illegal = KbConfig(
    resource: 'illegal-products',
    title: 'Daftar produk ilegal BPOM',
    itemName: 'produk ilegal',
    titleOf: (j) => j.str('product_name'),
    subtitleOf: (j) => '${j.str('nie')} · ${j.str('reason')}',
    info:
        'Produk yang diumumkan BPOM (public warning). Kecocokan NIE atau nama membuat hasil Cek Dulu "Berisiko" '
        'dan produk tayang ditangguhkan saat pemeriksaan ulang.',
    fields: const [
      KbField('product_name', 'Nama produk', required: true),
      KbField('nie', 'NIE yang tercantum (bila ada)'),
      KbField('manufacturer', 'Produsen'),
      KbField('reason', 'Alasan (mis. mengandung BKO)', type: FieldType.multiline, required: true),
      KbField('announcement_ref', 'Nomor/judul pengumuman'),
      KbField('announced_at', 'Tanggal pengumuman', type: FieldType.date, helper: 'YYYY-MM-DD'),
      KbField('source_url', 'Tautan pengumuman'),
    ],
  );

  static final claimRules = KbConfig(
    resource: 'claim-rules',
    title: 'Aturan klaim',
    itemName: 'aturan klaim',
    titleOf: (j) => '"${j.str('phrase')}"',
    subtitleOf: (j) =>
        '${j.str('severity')} · ${(j['applies_to'] is List) ? (j['applies_to'] as List).join(', ') : 'semua kategori'}'
        '${j.boolean('is_active', true) ? '' : ' · nonaktif'}',
    info:
        'Diturunkan dari Pedoman Klaim Khasiat Obat Bahan Alam (Peraturan BPOM No. 30/2023). '
        'Frasa yang cocok menurunkan skor K dan ditandai "klaim perlu ditinjau".',
    fields: const [
      KbField('phrase', 'Frasa/pola', required: true),
      KbField(
        'match_type',
        'Jenis pencocokan',
        type: FieldType.select,
        required: true,
        options: {'contains': 'Mengandung frasa', 'regex': 'Ekspresi reguler'},
      ),
      KbField('applies_to', 'Berlaku untuk kategori (kosong = semua)', type: FieldType.multiSelect, options: _types),
      KbField(
        'severity',
        'Tingkat',
        type: FieldType.select,
        required: true,
        options: {'tinggi': 'Tinggi (−0,50)', 'sedang': 'Sedang (−0,25)', 'rendah': 'Rendah (−0,10)'},
      ),
      KbField('message', 'Penjelasan untuk pengguna/UMKM', type: FieldType.multiline, required: true),
      KbField('reference', 'Rujukan'),
      KbField('is_active', 'Aktif', type: FieldType.boolean),
    ],
  );

  static final herbs = KbConfig(
    resource: 'herbs',
    title: 'Tanaman',
    itemName: 'tanaman',
    titleOf: (j) => j.str('name'),
    subtitleOf: (j) => '${j.str('latin_name')} · ${j.str('local_name')}',
    info: 'Nama, nama Latin, nama Bali, dan alias dipakai untuk mencocokkan komposisi pada label.',
    fields: const [
      KbField('name', 'Nama', required: true),
      KbField('latin_name', 'Nama Latin'),
      KbField('local_name', 'Nama Bali'),
      KbField('aliases', 'Alias (satu per baris)', type: FieldType.list),
      KbField('part_used', 'Bagian yang dipakai'),
    ],
  );

  static final conditions = KbConfig(
    resource: 'conditions',
    title: 'Kondisi Cek Aman',
    itemName: 'kondisi',
    titleOf: (j) => j.str('name'),
    subtitleOf: (j) => '${j.str('code')} · ${j.str('group')}',
    fields: const [
      KbField('code', 'Kode (huruf kecil_garis_bawah)', required: true),
      KbField('name', 'Nama', required: true),
      KbField(
        'group',
        'Kelompok',
        type: FieldType.select,
        required: true,
        options: {
          'obat_rutin': 'Obat rutin',
          'kehamilan': 'Kehamilan & menyusui',
          'organ': 'Gangguan organ',
          'lainnya': 'Lainnya',
        },
      ),
      KbField('description', 'Deskripsi', type: FieldType.multiline),
    ],
  );

  static final categories = KbConfig(
    resource: 'categories',
    title: 'Kategori produk',
    itemName: 'kategori',
    titleOf: (j) => j.str('name'),
    subtitleOf: (j) => j.str('slug'),
    fields: const [
      KbField('name', 'Nama', required: true),
      KbField('icon', 'Ikon (nama Material, opsional)'),
      KbField('description', 'Deskripsi', type: FieldType.multiline),
    ],
  );

  static final articles = KbConfig(
    resource: 'articles',
    title: 'Artikel edukasi',
    itemName: 'artikel',
    titleOf: (j) => j.str('title'),
    subtitleOf: (j) => '${j.obj('herb').str('name')} · ${j.boolean('is_published', true) ? 'terbit' : 'draf'}',
    info: 'Artikel tiga lapis: literatur tradisional (dengan persetujuan & atribusi narasumber), rujukan ilmiah, dan catatan keamanan.',
    remoteHerbSelect: true,
    fields: const [
      KbField('title', 'Judul', required: true),
      KbField('herb_id', 'Tanaman terkait', type: FieldType.select),
      KbField('category', 'Kategori (mis. Rimpang)'),
      KbField('summary', 'Ringkasan', type: FieldType.multiline),
      KbField('traditional_text', 'Lapis 1 · Literatur tradisional', type: FieldType.multiline),
      KbField('traditional_source', 'Sumber tradisional (lontar/narasumber)'),
      KbField('scientific_text', 'Lapis 2 · Rujukan ilmiah', type: FieldType.multiline),
      KbField('scientific_refs', 'Daftar rujukan (satu per baris)', type: FieldType.list),
      KbField('safety_text', 'Lapis 3 · Catatan keamanan', type: FieldType.multiline),
      KbField('is_published', 'Terbitkan', type: FieldType.boolean),
    ],
  );
}

/// Layar daftar + formulir generik untuk sumber data basis pengetahuan.
class KbCrudScreen extends StatefulWidget {
  final KbConfig config;

  const KbCrudScreen({super.key, required this.config});

  @override
  State<KbCrudScreen> createState() => _KbCrudScreenState();
}

class _KbCrudScreenState extends State<KbCrudScreen> {
  final _search = TextEditingController();
  late Future<List<J>> _future = _load();

  Future<List<J>> _load() async =>
      (await api.get('/admin/kb/${widget.config.resource}', query: {'q': _search.text.trim(), 'per_page': 100})).list;

  void _reload() => setState(() => _future = _load());

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open([J? item]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => KbFormScreen(config: widget.config, item: item),
      ),
    );
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    return Scaffold(
      appBar: adminAppBar(cfg.title),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'kb-${cfg.resource}',
        onPressed: () => _open(),
        icon: const Icon(Icons.add),
        label: Text('Tambah ${cfg.itemName}'),
      ),
      body: Column(
        children: [
          if (cfg.info != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: InfoBox(cfg.info!, color: AppColors.primary),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _reload(),
              decoration: InputDecoration(
                hintText: 'Cari ${cfg.itemName}',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: _reload),
              ),
            ),
          ),
          Expanded(
            child: FutureView<List<J>>(
              future: _future,
              onRetry: _reload,
              builder: (context, items) {
                if (items.isEmpty) return EmptyView(message: 'Belum ada ${cfg.itemName}.');
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (context, i) => Card(
                    child: ListTile(
                      title: Text(cfg.titleOf(items[i])),
                      subtitle: Text(cfg.subtitleOf(items[i]), maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => _open(items[i]),
                    ),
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

class KbFormScreen extends StatefulWidget {
  final KbConfig config;

  /// Data yang diubah (null = tambah baru).
  final J? item;

  /// Nilai awal untuk data baru (mis. dari hasil pindai di antrean kurasi).
  final J? prefill;

  const KbFormScreen({super.key, required this.config, this.item, this.prefill});

  @override
  State<KbFormScreen> createState() => _KbFormScreenState();
}

class _KbFormScreenState extends State<KbFormScreen> {
  final _form = GlobalKey<FormState>();
  final Map<String, TextEditingController> _text = {};
  final Map<String, dynamic> _values = {};
  Map<String, String> _herbOptions = {};
  ApiException? _error;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item ?? widget.prefill;
    for (final f in widget.config.fields) {
      switch (f.type) {
        case FieldType.text:
        case FieldType.multiline:
        case FieldType.number:
        case FieldType.date:
          _text[f.key] = TextEditingController(text: item?.str(f.key) ?? '');
          break;
        case FieldType.list:
          _text[f.key] = TextEditingController(text: item?.strList(f.key).join('\n') ?? '');
          break;
        case FieldType.select:
          final v = item?[f.key];
          _values[f.key] = v?.toString() ?? (f.required && f.options.isNotEmpty ? f.options.keys.first : null);
          break;
        case FieldType.multiSelect:
          _values[f.key] = item?.strList(f.key).toSet() ?? <String>{};
          break;
        case FieldType.boolean:
          _values[f.key] = item == null ? true : item.boolean(f.key, true);
          break;
      }
    }
    if (widget.config.remoteHerbSelect) _loadHerbs();
  }

  Future<void> _loadHerbs() async {
    try {
      final res = await api.get('/herbs');
      if (mounted) {
        setState(() => _herbOptions = {for (final h in res.list) h.integer('id').toString(): h.str('name')});
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _payload() {
    final data = <String, dynamic>{};
    for (final f in widget.config.fields) {
      switch (f.type) {
        case FieldType.text:
        case FieldType.multiline:
        case FieldType.date:
          final t = _text[f.key]!.text.trim();
          data[f.key] = t.isEmpty ? null : t;
          break;
        case FieldType.number:
          data[f.key] = int.tryParse(_text[f.key]!.text.trim());
          break;
        case FieldType.list:
          data[f.key] = _text[f.key]!.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          break;
        case FieldType.select:
          final v = _values[f.key] as String?;
          data[f.key] = f.key == 'herb_id' ? (v == null ? null : int.tryParse(v)) : v;
          break;
        case FieldType.multiSelect:
          data[f.key] = (_values[f.key] as Set<String>).toList();
          break;
        case FieldType.boolean:
          data[f.key] = _values[f.key] as bool;
          break;
      }
    }
    return data;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _error = null);
    final path = '/admin/kb/${widget.config.resource}${_editing ? '/${widget.item!.integer('id')}' : ''}';
    try {
      final res = await api.post(path, _payload());
      if (!mounted) return;
      showSnack(context, res.message);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _error = e);
    }
  }

  Future<void> _delete() async {
    if (!await confirmDialog(context, 'Hapus ${widget.config.itemName}?', 'Data akan dihapus permanen.', ok: 'Hapus')) {
      return;
    }
    try {
      final res = await api.delete('/admin/kb/${widget.config.resource}/${widget.item!.integer('id')}');
      if (!mounted) return;
      showSnack(context, res.message);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  static String? _requiredValidator(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  static String? _requiredSelect(String? v) => v == null ? 'Wajib dipilih' : null;

  Widget _buildField(KbField f) {
    final err = _error?.fieldError(f.key);
    final label = f.required ? '${f.label} *' : f.label;
    switch (f.type) {
      case FieldType.text:
      case FieldType.multiline:
      case FieldType.number:
      case FieldType.date:
      case FieldType.list:
        final multi = f.type == FieldType.multiline || f.type == FieldType.list;
        return TextFormField(
          controller: _text[f.key],
          maxLines: multi ? 6 : 1,
          minLines: multi ? 2 : 1,
          keyboardType: f.type == FieldType.number ? TextInputType.number : null,
          decoration: InputDecoration(labelText: label, helperText: f.helper, errorText: err),
          validator: f.required ? _requiredValidator : null,
        );
      case FieldType.select:
        final options = f.key == 'herb_id' ? _herbOptions : f.options;
        final current = _values[f.key] as String?;
        return DropdownButtonFormField<String?>(
          initialValue: options.containsKey(current) ? current : null,
          decoration: InputDecoration(labelText: label, errorText: err),
          items: [
            if (!f.required) const DropdownMenuItem<String?>(value: null, child: Text('—')),
            ...options.entries.map((e) => DropdownMenuItem<String?>(value: e.key, child: Text(e.value))),
          ],
          validator: f.required ? _requiredSelect : null,
          onChanged: (v) => setState(() => _values[f.key] = v),
        );
      case FieldType.multiSelect:
        final selected = _values[f.key] as Set<String>;
        return InputDecorator(
          decoration: InputDecoration(labelText: label, errorText: err),
          child: Wrap(
            spacing: 6,
            children: f.options.entries
                .map(
                  (e) => FilterChip(
                    label: Text(e.value),
                    selected: selected.contains(e.key),
                    onSelected: (v) => setState(() {
                      if (v) {
                        selected.add(e.key);
                      } else {
                        selected.remove(e.key);
                      }
                    }),
                  ),
                )
                .toList(),
          ),
        );
      case FieldType.boolean:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(f.label),
          value: _values[f.key] as bool,
          onChanged: (v) => setState(() => _values[f.key] = v),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${_editing ? 'Ubah' : 'Tambah'} ${widget.config.itemName}'),
        actions: [
          if (_editing) IconButton(tooltip: 'Hapus', onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final f in widget.config.fields)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: _buildField(f)),
            if (_error != null) ...[
              InfoBox(_error!.message, icon: Icons.error_outline, color: AppColors.danger),
              const SizedBox(height: 12),
            ],
            BusyButton(label: 'Simpan', onPressed: _save),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
