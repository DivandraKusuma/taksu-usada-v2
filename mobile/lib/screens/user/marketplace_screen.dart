import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../state/ref_data.dart';
import '../../widgets/common.dart';
import '../../widgets/conditions_picker.dart';
import '../../widgets/product_card.dart';
import '../../widgets/ui.dart';
import 'product_detail_screen.dart';
import 'user_shell.dart';

/// Permintaan dari layar lain (mis. beranda) untuk membuka marketplace dengan filter tertentu.
class MarketplaceRequest {
  final String? category;
  final bool focusSearch;
  final String? sort;

  const MarketplaceRequest({this.category, this.focusSearch = false, this.sort});

  static final notifier = ValueNotifier<MarketplaceRequest?>(null);

  static void send({String? category, bool focusSearch = false, String? sort}) {
    notifier.value = MarketplaceRequest(category: category, focusSearch: focusSearch, sort: sort);
  }
}

const _sortLabels = {
  'trust': 'Trust Score tertinggi',
  'popular': 'Terlaris',
  'newest': 'Terbaru',
  'price_asc': 'Harga terendah',
  'price_desc': 'Harga tertinggi',
};

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _scroll = ScrollController();
  Timer? _debounce;

  List<J> _categories = [];
  String? _category;
  String? _type;
  String _sort = 'trust';
  bool _safeOnly = false;

  final List<J> _items = [];
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) _load();
    });
    MarketplaceRequest.notifier.addListener(_applyRequest);
    _loadCategories();
    _applyRequest();
    if (MarketplaceRequest.notifier.value == null) _load(reset: true);
  }

  void _applyRequest() {
    final r = MarketplaceRequest.notifier.value;
    if (r == null) return;
    MarketplaceRequest.notifier.value = null;
    setState(() {
      _category = r.category;
      if (r.sort != null) _sort = r.sort!;
    });
    _load(reset: true);
    if (r.focusSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  Future<void> _loadCategories() async {
    try {
      final c = await RefData.categories();
      if (mounted) setState(() => _categories = c);
    } catch (_) {
      // Kategori opsional; daftar produk tetap tampil.
    }
  }

  @override
  void dispose() {
    MarketplaceRequest.notifier.removeListener(_applyRequest);
    _debounce?.cancel();
    _search.dispose();
    _searchFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading && !reset) return;
    if (!reset && !_hasMore) return;
    if (reset) {
      _page = 1;
      _hasMore = true;
    }
    final requestedPage = _page;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) _items.clear();
    });

    final conditions = context.read<AuthState>().conditions;
    try {
      final res = await api.get(
        '/products',
        query: {
          'page': requestedPage,
          'per_page': 20,
          'q': _search.text.trim(),
          'category': _category,
          'type': _type,
          'sort': _sort,
          'safe_for': _safeOnly ? conditions : null,
        },
      );
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(res.list);
        _hasMore = res.hasMore;
        _total = res.meta.integer('total', _items.length);
        _page = requestedPage + 1;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _load(reset: true));
  }

  Future<void> _toggleSafe() async {
    final auth = context.read<AuthState>();
    final v = !_safeOnly;
    if (v && auth.conditions.isEmpty) {
      final picked = await pickConditions(context, const []);
      if (picked == null || picked.isEmpty || !mounted) return;
      await auth.setConditions(picked);
    }
    setState(() => _safeOnly = v);
    await _load(reset: true);
  }

  Future<void> _openSort() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Urutkan', style: T.title),
            ),
            for (final e in _sortLabels.entries)
              ListTile(
                title: Text(e.value, style: TextStyle(fontWeight: e.key == _sort ? FontWeight.w800 : FontWeight.w500)),
                trailing: e.key == _sort ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
                onTap: () => Navigator.pop(ctx, e.key),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null && picked != _sort) {
      setState(() => _sort = picked);
      await _load(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final conditions = context.watch<AuthState>().conditions;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              floating: true,
              backgroundColor: AppColors.cream,
              titleSpacing: 16,
              toolbarHeight: 64,
              title: TextField(
                controller: _search,
                focusNode: _searchFocus,
                onChanged: _onSearch,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(reset: true),
                decoration: InputDecoration(
                  hintText: 'Cari produk atau tanaman',
                  prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            _load(reset: true);
                          },
                        ),
                ),
              ),
              actions: const [CartAction(), SizedBox(width: 4)],
            ),
            if (_categories.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 116,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                    children: [
                      CategoryBubble(
                        image: Img.rempah,
                        label: 'Semua',
                        selected: _category == null,
                        onTap: () {
                          setState(() => _category = null);
                          _load(reset: true);
                        },
                      ),
                      for (final c in _categories)
                        CategoryBubble(
                          image: Img.category(c.str('slug')),
                          label: c.str('name').split(' (').first,
                          selected: _category == c.str('slug'),
                          onTap: () {
                            setState(() => _category = c.str('slug'));
                            _load(reset: true);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  children: [
                    FilterChip(
                      avatar: Icon(
                        Icons.health_and_safety,
                        size: 16,
                        color: _safeOnly ? AppColors.primaryDark : AppColors.muted,
                      ),
                      label: const Text('Aman untukku'),
                      selected: _safeOnly,
                      showCheckmark: false,
                      onSelected: (_) => _toggleSafe(),
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      avatar: const Icon(Icons.swap_vert, size: 16),
                      label: Text(_sortLabels[_sort] ?? 'Urutkan'),
                      onPressed: _openSort,
                    ),
                    for (final e in productTypeLabels.entries) ...[
                      const SizedBox(width: 6),
                      FilterChip(
                        label: Text(e.key == 'oht' ? 'OHT' : e.value),
                        selected: _type == e.key,
                        showCheckmark: false,
                        onSelected: (v) {
                          setState(() => _type = v ? e.key : null);
                          _load(reset: true);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: _safeOnly
                    ? ConditionNamesText(
                        conditions,
                        prefix: 'Disaring untuk: ',
                        style: T.caption.copyWith(color: AppColors.primary),
                      )
                    : Text(_loading && _items.isEmpty ? 'Memuat…' : '$_total produk terkurasi', style: T.caption),
              ),
            ),
            ..._results(),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  List<Widget> _results() {
    if (_items.isEmpty && _loading) {
      return const [
        SliverToBoxAdapter(
          child: Padding(padding: EdgeInsets.only(top: 8), child: ProductGridSkeleton(count: 6)),
        ),
      ];
    }
    if (_items.isEmpty && _error != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorView(error: _error!, onRetry: () => _load(reset: true)),
        ),
      ];
    }
    if (_items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: IllustratedEmpty(
            image: Img.illProduk,
            title: 'Produk tidak ditemukan',
            message: 'Coba kata lain atau lepaskan filter.',
            action: OutlinedButton(
              onPressed: () {
                _search.clear();
                setState(() {
                  _category = null;
                  _type = null;
                  _safeOnly = false;
                });
                _load(reset: true);
              },
              child: const Text('Reset filter'),
            ),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        sliver: SliverLayoutBuilder(
          builder: (context, constraints) {
            return SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: ProductGrid.columnsFor(constraints.crossAxisExtent),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.60,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => Reveal(
                  index: i % 6,
                  child: ProductCard(
                    product: _items[i],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: _items[i].str('slug'))),
                    ),
                  ),
                ),
                childCount: _items.length,
              ),
            );
          },
        ),
      ),
      SliverToBoxAdapter(
        child: _loading
            ? const LoadingView()
            : (_error != null ? ErrorView(error: _error!, onRetry: _load) : const SizedBox.shrink()),
      ),
    ];
  }
}
