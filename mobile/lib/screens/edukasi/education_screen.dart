import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';
import '../user/home_screen.dart' show ArticleCard;
import 'herb_detail_screen.dart';

/// Edukasi Usada Bali: artikel tiga lapis dan basis pengetahuan tanaman.
class EducationScreen extends StatelessWidget {
  const EducationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: CurvedBatikHeader(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 14, 16, 20),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Edukasi Usada Bali',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Lontar, bukti ilmiah, dan catatan keamanan untuk setiap tanaman.',
                              style: TextStyle(color: Colors.white, fontSize: 13, height: 1.35),
                            ),
                          ],
                        ),
                      ),
                      Image.asset(Img.illRamuan, height: 92, excludeFromSemantics: true),
                    ],
                  ),
                ),
              ),
            ),
            const SliverPersistentHeader(pinned: true, delegate: _TabsHeader()),
          ],
          body: const TabBarView(children: [_ArticlesTab(), _HerbsTab()]),
        ),
      ),
    );
  }
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  const _TabsHeader();

  @override
  double get minExtent => 52;

  @override
  double get maxExtent => 52;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox(
      height: maxExtent,
      child: Material(
        color: AppColors.cream,
        child: const Align(
          alignment: Alignment.bottomCenter,
          child: TabBar(
            labelColor: AppColors.primaryDark,
            unselectedLabelColor: AppColors.muted,
            indicatorColor: AppColors.primary,
            indicatorWeight: 3,
            labelStyle: TextStyle(fontFamily: 'Satoshi', fontWeight: FontWeight.w800, fontSize: 14),
            tabs: [
              Tab(text: 'Artikel'),
              Tab(text: 'Tanaman & keamanan'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TabsHeader oldDelegate) => false;
}

class _ArticlesTab extends StatefulWidget {
  const _ArticlesTab();

  @override
  State<_ArticlesTab> createState() => _ArticlesTabState();
}

class _ArticlesTabState extends State<_ArticlesTab> with AutomaticKeepAliveClientMixin {
  final _search = TextEditingController();
  Timer? _debounce;
  String? _category;
  List<String> _categories = [];
  late Future<List<J>> _future = _load();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final res = await api.get('/article-categories');
      final list = res.data is List ? (res.data as List).map((e) => e.toString()).toList() : <String>[];
      if (mounted) setState(() => _categories = list);
    } catch (_) {}
  }

  Future<List<J>> _load() async =>
      (await api.get('/articles', query: {'q': _search.text.trim(), 'category': _category, 'per_page': 50})).list;

  void _reload() => setState(() => _future = _load());

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            controller: _search,
            decoration: const InputDecoration(hintText: 'Cari artikel atau tanaman', prefixIcon: Icon(Icons.search)),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 450), _reload);
            },
          ),
        ),
        if (_categories.isNotEmpty)
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _category == null,
                  onSelected: (_) {
                    _category = null;
                    _reload();
                  },
                ),
                ..._categories.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: _category == c,
                      onSelected: (_) {
                        _category = c;
                        _reload();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: FutureView<List<J>>(
            future: _future,
            onRetry: _reload,
            builder: (context, items) {
              if (items.isEmpty) {
                return const IllustratedEmpty(image: Img.illRamuan, title: 'Artikel tidak ditemukan');
              }
              return LayoutBuilder(
                builder: (context, c) {
                  final cols = c.maxWidth > 700 ? 3 : 2;
                  return CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        sliver: SliverToBoxAdapter(
                          child: SizedBox(
                            height: 270,
                            child: Reveal(child: ArticleCard(article: items.first, imageHeight: 180)),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        sliver: SliverGrid(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.82,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => Reveal(
                              index: i,
                              child: ArticleCard(article: items[i + 1], index: i + 1, imageHeight: 110),
                            ),
                            childCount: items.length - 1,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HerbsTab extends StatefulWidget {
  const _HerbsTab();

  @override
  State<_HerbsTab> createState() => _HerbsTabState();
}

class _HerbsTabState extends State<_HerbsTab> with AutomaticKeepAliveClientMixin {
  late Future<List<J>> _future = _load();

  @override
  bool get wantKeepAlive => true;

  Future<List<J>> _load() async => (await api.get('/herbs')).list;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureView<List<J>>(
      future: _future,
      onRetry: () => setState(() => _future = _load()),
      builder: (context, herbs) {
        if (herbs.isEmpty) return const IllustratedEmpty(image: Img.illRamuan, title: 'Belum ada data tanaman');
        return LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth > 700 ? 4 : 2;
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.86,
              ),
              itemCount: herbs.length,
              itemBuilder: (context, i) {
                final h = herbs[i];
                return Reveal(
                  index: i % 8,
                  child: Pressable(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => HerbDetailScreen(slug: h.str('slug'))),
                    ),
                    semanticLabel: h.str('name'),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(T.rCard),
                        border: Border.all(color: AppColors.line),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              color: AppColors.mint,
                              child: Image.asset(
                                Img.herb(h.str('slug')),
                                fit: BoxFit.cover,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(h.str('name'), style: T.heading.copyWith(fontSize: 15)),
                                Text(
                                  h.str('latin_name'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: T.caption.copyWith(fontStyle: FontStyle.italic),
                                ),
                                if (h.str('local_name').isNotEmpty)
                                  Text(
                                    'Bali: ${h.str('local_name')}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
