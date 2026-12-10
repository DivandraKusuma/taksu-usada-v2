import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/verification.dart';
import 'admin_shell.dart';

/// Editor matriks keamanan tanaman × kondisi (basis Cek Aman).
class SafetyMatrixScreen extends StatefulWidget {
  const SafetyMatrixScreen({super.key});

  @override
  State<SafetyMatrixScreen> createState() => _SafetyMatrixScreenState();
}

class _SafetyMatrixScreenState extends State<SafetyMatrixScreen> {
  late Future<J> _future = _load();

  Future<J> _load() async => (await api.get('/admin/safety-matrix')).obj;

  void _reload() => setState(() => _future = _load());

  String _abbr(String status) {
    switch (status) {
      case 'hindari':
        return 'H';
      case 'hati_hati':
        return 'HH';
      case 'umumnya_aman':
        return 'A';
      default:
        return '–';
    }
  }

  Future<void> _edit(J herb, J condition, J cell) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CellEditor(herb: herb, condition: condition, cell: cell),
    );
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: adminAppBar(
        'Matriks keamanan',
        actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))],
      ),
      body: FutureView<J>(
        future: _future,
        onRetry: _reload,
        builder: (context, d) {
          final conditions = d.objList('conditions');
          final rows = d.objList('rows');
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              const InfoBox(
                'Ketuk sel untuk mengubah. H = Hindari, HH = Hati-hati, A = Umumnya aman, – = Belum ada data. '
                'Tanda * = draf (belum divalidasi tenaga farmasi). Setiap status wajib disertai sumber.',
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 10,
                  headingRowHeight: 72,
                  dataRowMinHeight: 44,
                  dataRowMaxHeight: 48,
                  columns: [
                    const DataColumn(
                      label: Text('Tanaman', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    ...conditions.map(
                      (c) => DataColumn(
                        label: SizedBox(
                          width: 84,
                          child: Text(
                            c.str('name'),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ),
                  ],
                  rows: rows.map((r) {
                    final herb = r.obj('herb');
                    final cells = r.objList('cells');
                    return DataRow(
                      cells: [
                        DataCell(Text(herb.str('name'))),
                        for (var i = 0; i < conditions.length && i < cells.length; i++)
                          DataCell(
                            _CellChip(
                              label: _abbr(cells[i].str('status')),
                              color: safetyColor(cells[i].str('status')),
                              draft: cells[i].boolean('is_draft'),
                            ),
                            onTap: () => _edit(herb, conditions[i], cells[i]),
                          ),
                        // Lengkapi sel bila jumlah tidak cocok (mis. kondisi baru belum termuat).
                        for (var i = cells.length; i < conditions.length; i++) const DataCell(Text('–')),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CellChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool draft;

  const _CellChip({required this.label, required this.color, required this.draft});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color, width: draft ? 1 : 2, style: BorderStyle.solid),
      ),
      child: Text(
        draft && label != '–' ? '$label*' : label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

class _CellEditor extends StatefulWidget {
  final J herb;
  final J condition;
  final J cell;

  const _CellEditor({required this.herb, required this.condition, required this.cell});

  @override
  State<_CellEditor> createState() => _CellEditorState();
}

class _CellEditorState extends State<_CellEditor> {
  late String _status = widget.cell.str('status', 'belum_ada_data');
  late final _note = TextEditingController(text: widget.cell.str('note'));
  late final _source = TextEditingController(text: widget.cell.str('source'));
  late final _sourceUrl = TextEditingController(text: widget.cell.str('source_url'));
  late final _validatedBy = TextEditingController(text: widget.cell.str('validated_by'));
  late bool _draft = widget.cell.has('is_draft') ? widget.cell.boolean('is_draft') : true;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    _source.dispose();
    _sourceUrl.dispose();
    _validatedBy.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_status != 'belum_ada_data' && _source.text.trim().isEmpty) {
      setState(() => _error = 'Setiap status keamanan wajib disertai sumber rujukan.');
      return;
    }
    try {
      await api.post('/admin/safety-matrix', {
        'herb_id': widget.herb.integer('id'),
        'condition_id': widget.condition.integer('id'),
        'status': _status,
        'note': _note.text.trim(),
        'source': _source.text.trim(),
        if (_sourceUrl.text.trim().isNotEmpty) 'source_url': _sourceUrl.text.trim(),
        'is_draft': _draft,
        if (!_draft && _validatedBy.text.trim().isNotEmpty) 'validated_by': _validatedBy.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.herb.str('name')} × ${widget.condition.str('name')}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: safetyLabels.entries
                  .map(
                    (e) => ChoiceChip(
                      label: Text(e.value),
                      selected: _status == e.key,
                      selectedColor: safetyColor(e.key).withValues(alpha: 0.2),
                      onSelected: (_) => setState(() => _status = e.key),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            if (_status != 'belum_ada_data') ...[
              TextField(
                controller: _note,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Catatan untuk pengguna'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _source,
                decoration: const InputDecoration(labelText: 'Sumber rujukan *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _sourceUrl,
                decoration: const InputDecoration(labelText: 'Tautan sumber (opsional)'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: !_draft,
                onChanged: (v) => setState(() => _draft = !v),
                title: const Text('Sudah divalidasi tenaga farmasi'),
              ),
              if (!_draft)
                TextField(
                  controller: _validatedBy,
                  decoration: const InputDecoration(labelText: 'Divalidasi oleh'),
                ),
            ] else
              const InfoBox(
                '"Belum ada data" menghapus entri; Cek Aman akan menampilkan status ini dan menyarankan konsultasi.',
              ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              InfoBox(_error!, icon: Icons.error_outline, color: AppColors.danger),
            ],
            const SizedBox(height: 12),
            BusyButton(label: 'Simpan', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
