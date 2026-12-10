import 'package:flutter/material.dart';

import '../core/json.dart';
import '../core/theme.dart';
import '../state/ref_data.dart';
import 'common.dart';

/// Lembar pemilih kondisi Cek Aman. Mengembalikan daftar kode atau null bila dibatalkan.
Future<List<String>?> pickConditions(BuildContext context, List<String> selected) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ConditionsSheet(initial: selected),
  );
}

class _ConditionsSheet extends StatefulWidget {
  final List<String> initial;

  const _ConditionsSheet({required this.initial});

  @override
  State<_ConditionsSheet> createState() => _ConditionsSheetState();
}

class _ConditionsSheetState extends State<_ConditionsSheet> {
  late final Set<String> _selected = widget.initial.toSet();
  late Future<List<J>> _future = RefData.conditions();

  static const _groups = {
    'obat_rutin': 'Obat rutin',
    'kehamilan': 'Kehamilan & menyusui',
    'organ': 'Gangguan organ',
    'lainnya': 'Lainnya',
  };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: FutureView<List<J>>(
          future: _future,
          onRetry: () => setState(() => _future = RefData.conditions(refresh: true)),
          builder: (context, conditions) {
            final grouped = <String, List<J>>{};
            for (final c in conditions) {
              grouped.putIfAbsent(c.str('group', 'lainnya'), () => []).add(c);
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Kondisi saya',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Dipakai Cek Aman untuk mencocokkan komposisi dengan matriks keamanan. Data disimpan di akun/perangkat Anda.',
                  style: TextStyle(fontSize: 12.5, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: grouped.entries.expand((g) {
                      return [
                        Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 4),
                          child: Text(
                            _groups[g.key] ?? g.key,
                            style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary),
                          ),
                        ),
                        ...g.value.map(
                          (c) => CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            value: _selected.contains(c.str('code')),
                            title: Text(c.str('name')),
                            onChanged: (v) => setState(() {
                              if (v == true) {
                                _selected.add(c.str('code'));
                              } else {
                                _selected.remove(c.str('code'));
                              }
                            }),
                          ),
                        ),
                      ];
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(onPressed: () => setState(_selected.clear), child: const Text('Kosongkan')),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context, _selected.toList()),
                        child: const Text('Simpan'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Teks nama kondisi (memuat daftar kondisi bila belum ada di memori).
class ConditionNamesText extends StatelessWidget {
  final List<String> codes;
  final String empty;
  final String prefix;
  final TextStyle? style;

  const ConditionNamesText(this.codes, {super.key, this.empty = '', this.prefix = '', this.style});

  @override
  Widget build(BuildContext context) {
    if (codes.isEmpty) return Text(empty, style: style);
    return FutureBuilder<List<J>>(
      future: RefData.conditions(),
      builder: (context, _) => Text('$prefix${codes.map(RefData.conditionName).join(', ')}', style: style),
    );
  }
}
