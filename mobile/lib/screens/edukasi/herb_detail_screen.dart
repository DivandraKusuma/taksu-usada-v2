import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/verification.dart';
import 'article_detail_screen.dart';

/// Tanaman + baris matriks keamanannya untuk semua kondisi.
class HerbDetailScreen extends StatefulWidget {
  final String slug;

  const HerbDetailScreen({super.key, required this.slug});

  @override
  State<HerbDetailScreen> createState() => _HerbDetailScreenState();
}

class _HerbDetailScreenState extends State<HerbDetailScreen> {
  late Future<J> _future = _load();

  Future<J> _load() async => (await api.get('/herbs/${widget.slug}')).obj;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tanaman')),
      body: FutureView<J>(
        future: _future,
        onRetry: () => setState(() => _future = _load()),
        builder: (context, h) {
          final safety = h.objList('safety');
          final hasDraft = safety.any((s) => s.boolean('is_draft'));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(T.rCard),
                child: Container(
                  height: 190,
                  color: AppColors.mint,
                  child: Image.asset(
                    Img.herb(h.str('slug')),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                h.str('name'),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primaryDark),
              ),
              Text(
                h.str('latin_name'),
                style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              KeyValue('Nama Bali', h.str('local_name')),
              KeyValue('Bagian dipakai', h.str('part_used')),
              const SectionTitle('Matriks keamanan', subtitle: 'Tanaman × kondisi, selalu dengan sumber'),
              ...safety.map((s) {
                final status = s.str('status');
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(safetyIcon(status), color: safetyColor(status)),
                    title: Text(s.str('condition_name'), style: const TextStyle(fontSize: 13.5)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.str('status_label')}${s.boolean('is_draft') ? ' (draf)' : ''}',
                          style: TextStyle(color: safetyColor(status), fontWeight: FontWeight.w600),
                        ),
                        if (s.strOrNull('note') != null) Text(s.str('note')),
                        Text(
                          s.strOrNull('source') != null ? 'Sumber: ${s.str('source')}' : 'Belum ada rujukan.',
                          style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (hasDraft)
                const InfoBox(
                  'Data berstatus draf hingga divalidasi tenaga farmasi.',
                  icon: Icons.edit_note,
                  color: AppColors.caution,
                ),
              if (h.objList('articles').isNotEmpty) ...[
                const SectionTitle('Artikel terkait'),
                ...h
                    .objList('articles')
                    .map(
                      (a) => Card(
                        child: ListTile(
                          title: Text(a.str('title')),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ArticleDetailScreen(slug: a.str('slug'))),
                          ),
                        ),
                      ),
                    ),
              ],
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}
