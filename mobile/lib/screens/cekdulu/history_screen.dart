import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';
import '../../widgets/verification.dart';
import 'cek_dulu_result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<J>> _future = _load();

  Future<List<J>> _load() async => (await api.get('/cek-dulu/history', query: {'per_page': 50})).list;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Cek Dulu')),
      body: FutureView<List<J>>(
        future: _future,
        onRetry: () => setState(() => _future = _load()),
        builder: (context, items) {
          if (items.isEmpty) {
            return const IllustratedEmpty(
              image: Img.illLumpang,
              title: 'Belum ada riwayat',
              message: 'Hasil Cek Dulu yang kamu lakukan tersimpan di sini.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              final f = _load();
              setState(() => _future = f);
              await f;
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final v = items[i];
                final verdict = v.str('verdict');
                return Card(
                  child: ListTile(
                    leading: Icon(verdictIcon(verdict), color: verdictColor(verdict)),
                    title: Text(v.str('product_name', 'Tanpa nama')),
                    subtitle: Text(
                      '${v.str('verdict_label', verdictLabels[verdict] ?? verdict)} · '
                      '${tanggalJam(v.date('created_at'))}',
                    ),
                    trailing: TrustBadge(score: v.dbl('trust_score'), verdict: verdict, compact: true),
                    onTap: () => CekDuluResultScreen.openByUuid(context, v.str('uuid')),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
