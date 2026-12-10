import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'herb_detail_screen.dart';

/// Artikel tiga lapis: literatur tradisional, rujukan ilmiah, catatan keamanan.
class ArticleDetailScreen extends StatefulWidget {
  final String slug;

  const ArticleDetailScreen({super.key, required this.slug});

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  late Future<J> _future = _load();

  Future<J> _load() async => (await api.get('/articles/${widget.slug}')).obj;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back, size: 20, color: AppColors.ink),
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
        ),
      ),
      body: FutureView<J>(
        future: _future,
        onRetry: () => setState(() => _future = _load()),
        builder: (context, a) {
          final herb = a.obj('herb');
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
                child: SizedBox(
                  height: 230,
                  width: double.infinity,
                  child: a.strOrNull('image_url') != null
                      ? NetImage(a.str('image_url'))
                      : Image.asset(
                          Img.article(herb.strOrNull('slug'), a.integer('id')),
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (a.strOrNull('category') != null)
                      Text(
                        a.str('category'),
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                      ),
                    Text(
                      a.str('title'),
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppColors.primaryDark),
                    ),
                    const SizedBox(height: 6),
                    Text(a.str('summary'), style: const TextStyle(color: Colors.black54, height: 1.4)),
                    if (!herb.isEmpty) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ActionChip(
                          avatar: const Icon(Icons.eco, size: 16, color: AppColors.primary),
                          label: Text('${herb.str('name')} · matriks keamanan'),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => HerbDetailScreen(slug: herb.str('slug'))),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _Layer(
                      icon: Icons.auto_stories_outlined,
                      title: 'Lapis 1 · Literatur tradisional Usada Bali',
                      body: a.str('traditional_text'),
                      footer: a.strOrNull('traditional_source'),
                      color: AppColors.gold,
                    ),
                    _Layer(
                      icon: Icons.science_outlined,
                      title: 'Lapis 2 · Rujukan ilmiah',
                      body: a.str('scientific_text'),
                      refs: a.strList('scientific_refs'),
                      color: AppColors.primary,
                    ),
                    _Layer(
                      icon: Icons.health_and_safety_outlined,
                      title: 'Lapis 3 · Catatan keamanan',
                      body: a.str('safety_text'),
                      color: AppColors.caution,
                    ),
                    const SizedBox(height: 8),
                    const InfoBox(
                      'Konten edukasi bukan pengganti nasihat tenaga kesehatan. Usada Bali disajikan dengan hormat, '
                      'dengan persetujuan dan atribusi narasumber.',
                      icon: Icons.shield_outlined,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Layer extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? footer;
  final List<String> refs;
  final Color color;

  const _Layer({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
    this.footer,
    this.refs = const [],
  });

  @override
  Widget build(BuildContext context) {
    if (body.isEmpty && refs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (body.isNotEmpty) Text(body, style: const TextStyle(height: 1.5)),
            if (refs.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Rujukan:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
              ...refs.map((r) => Text('• $r', style: const TextStyle(fontSize: 12.5))),
            ],
            if (footer != null) ...[
              const SizedBox(height: 8),
              Text(
                footer!,
                style: const TextStyle(fontSize: 11.5, color: Colors.black54, fontStyle: FontStyle.italic),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
