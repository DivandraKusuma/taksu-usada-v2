import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';
import '../../widgets/conditions_picker.dart';
import '../../widgets/verification.dart';

/// Cek Aman mandiri: pilih tanaman/bahan → status per kondisi, selalu dengan sumber.
class CekAmanScreen extends StatefulWidget {
  const CekAmanScreen({super.key});

  @override
  State<CekAmanScreen> createState() => _CekAmanScreenState();
}

class _CekAmanScreenState extends State<CekAmanScreen> {
  late Future<List<J>> _herbsFuture = _loadHerbs();
  final Set<int> _selected = {};
  final _ingredients = TextEditingController();
  J? _result;

  Future<List<J>> _loadHerbs() async => (await api.get('/herbs')).list;

  @override
  void dispose() {
    _ingredients.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final auth = context.read<AuthState>();
    var conditions = auth.conditions;
    if (conditions.isEmpty) {
      final picked = await pickConditions(context, const []);
      if (picked == null || picked.isEmpty || !mounted) return;
      await auth.setConditions(picked);
      conditions = picked;
    }
    final extra = _ingredients.text.split(RegExp(r'[\n,;]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (!mounted) return;
    if (_selected.isEmpty && extra.isEmpty) {
      showSnack(context, 'Pilih tanaman atau tulis bahan terlebih dahulu.', error: true);
      return;
    }
    try {
      final res = await api.post('/cek-dulu/cek-aman', {
        'herb_ids': _selected.toList(),
        'ingredients': extra,
        'conditions': conditions,
      });
      if (mounted) setState(() => _result = res.obj);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Cek Aman cepat')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Pilih tanaman yang ingin diperiksa',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryDark),
          ),
          const SizedBox(height: 8),
          FutureView<List<J>>(
            future: _herbsFuture,
            onRetry: () => setState(() => _herbsFuture = _loadHerbs()),
            builder: (context, herbs) => Wrap(
              spacing: 6,
              runSpacing: 6,
              children: herbs
                  .map(
                    (h) => FilterChip(
                      label: Text(h.str('name')),
                      tooltip: h.str('latin_name'),
                      selected: _selected.contains(h.integer('id')),
                      onSelected: (v) => setState(() {
                        if (v) {
                          _selected.add(h.integer('id'));
                        } else {
                          _selected.remove(h.integer('id'));
                        }
                      }),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ingredients,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Bahan lain (opsional, pisahkan dengan koma)',
              hintText: 'mis. daun sirih, cengkeh',
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_search_outlined, color: AppColors.primary),
              title: const Text('Kondisi saya'),
              subtitle: ConditionNamesText(auth.conditions, empty: 'Belum dipilih'),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () async {
                final picked = await pickConditions(context, auth.conditions);
                if (picked == null || !context.mounted) return;
                await context.read<AuthState>().setConditions(picked);
              },
            ),
          ),
          const SizedBox(height: 12),
          BusyButton(label: 'Periksa keamanan', icon: Icons.health_and_safety_outlined, onPressed: _check),
          if (_result != null) ...[
            const SizedBox(height: 16),
            if (_result!.obj('herbs').strList('unmatched').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InfoBox(
                  'Belum ada di basis pengetahuan: ${_result!.obj('herbs').strList('unmatched').join(', ')}',
                ),
              ),
            SafetyPanel(safety: _result!.obj('safety')),
            const SizedBox(height: 8),
            InfoBox(_result!.str('disclaimer'), icon: Icons.shield_outlined),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
