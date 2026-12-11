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
import '../cekdulu/cek_aman_screen.dart';
import '../cekdulu/scan_kilat_screen.dart';
import '../edukasi/article_detail_screen.dart';
import '../konsultasi/practitioner_detail_screen.dart';
import '../konsultasi/practitioners_screen.dart';
import '../wellness/assistant_screen.dart';
import '../wellness/body_map_screen.dart';
import 'marketplace_screen.dart';
import 'product_detail_screen.dart';
import 'user_shell.dart';

class HomeScreen extends StatefulWidget {
  final void Function(int tab) onNavigate;

  const HomeScreen({super.key, required this.onNavigate});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeData {
  final List<J> top;
  final List<J> popular;
  final List<J> articles;
  final List<J> practitioners;
  final List<J> categories;

  _HomeData(this.top, this.popular, this.articles, this.practitioners, this.categories);
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<_HomeData> _future = _load();

  Future<_HomeData> _load() async {
    final r = await Future.wait<Object>([
      api.get('/products', query: {'per_page': 8, 'sort': 'trust'}),
      api.get('/products', query: {'per_page': 8, 'sort': 'popular'}),
      api.get('/articles', query: {'per_page': 6}),
      api.get('/practitioners'),
      RefData.categories(),
      RefData.conditions(),
    ]);
    return _HomeData(
      (r[0] as ApiResponse).list,
      (r[1] as ApiResponse).list,
      (r[2] as ApiResponse).list,
      (r[3] as ApiResponse).list,
      r[4] as List<J>,
    );
  }

  Future<void> _refresh() async {
    final f = _load();
    setState(() => _future = f);
    await f;
  }

  void _openProduct(J p) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: p.str('slug'))));

  void _openMarket({String? category, bool focusSearch = false, String? sort}) {
    MarketplaceRequest.send(category: category, focusSearch: focusSearch, sort: sort);
    widget.onNavigate(1);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        edgeOffset: 120,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _Header(name: auth.user?.str('name'), onSearch: () => _openMarket(focusSearch: true)),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: PromoCarousel(
                  slides: [
                    PhotoBanner(
                      image: Img.tekoHerbal,
                      title: 'Periksa dulu, baru minum',
                      subtitle: 'Foto kemasan, lihat Trust Score dan keamanannya untukmu.',
                      cta: 'Scan Kilat',
                      height: double.infinity,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanKilatScreen())),
                    ),
                    for (final b in Img.banners)
                      _ImageSlide(image: b, label: 'Edukasi Usada Bali', onTap: () => widget.onNavigate(3)),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(child: _QuickActions(onNavigate: widget.onNavigate)),
            SliverToBoxAdapter(child: _ConditionsStrip(auth: auth)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: PhotoBanner(
                        image: Img.apotekAlam,
                        title: 'Peta Tubuh',
                        subtitle: 'Sentuh area yang tidak nyaman',
                        height: 150,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BodyMapScreen())),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PhotoBanner(
                        image: Img.tekoHerbal,
                        title: 'Asisten Usada',
                        subtitle: 'Ceritakan keluhanmu',
                        height: 150,
                        onTap: () =>
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const AssistantScreen())),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: FutureBuilder<_HomeData>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Padding(padding: EdgeInsets.only(top: 24), child: ProductGridSkeleton());
                  }
                  if (snap.hasError) return ErrorView(error: snap.error!, onRetry: _refresh);
                  final d = snap.data!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (d.categories.isNotEmpty) ...[
                        SectionHeader('Belanja per kategori', onSeeAll: () => _openMarket()),
                        SizedBox(
                          height: 114,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            children: [
                              for (final c in d.categories)
                                CategoryBubble(
                                  image: Img.category(c.str('slug')),
                                  label: c.str('name').split(' (').first,
                                  onTap: () => _openMarket(category: c.str('slug')),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const _TrustStrip(),
                      SectionHeader(
                        'Trust Score tertinggi',
                        subtitle: 'Lolos Cek Dulu dan diverifikasi admin',
                        onSeeAll: () => _openMarket(sort: 'trust'),
                      ),
                      if (d.top.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: IllustratedEmpty(image: Img.illProduk, title: 'Belum ada produk tayang'),
                        )
                      else
                        ProductShelf(products: d.top, onTap: _openProduct),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                        child: PhotoBanner(
                          image: Img.apotekAlam,
                          title: 'Punya kondisi khusus?',
                          subtitle:
                              'Hamil, menyusui, atau minum obat rutin? Cek Aman mencocokkan bahan dengan kondisimu.',
                          cta: 'Cek Aman',
                          height: 190,
                          onTap: () =>
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const CekAmanScreen())),
                        ),
                      ),
                      if (d.popular.isNotEmpty) ...[
                        SectionHeader('Paling banyak dipilih', onSeeAll: () => _openMarket(sort: 'popular')),
                        ProductShelf(products: d.popular, onTap: _openProduct),
                      ],
                      if (d.articles.isNotEmpty) ...[
                        SectionHeader(
                          'Pahami ramuanmu',
                          subtitle: 'Lontar, sains, dan catatan keamanan',
                          onSeeAll: () => widget.onNavigate(3),
                        ),
                        SizedBox(
                          height: 214,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: d.articles.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, i) => SizedBox(
                              width: 240,
                              child: ArticleCard(article: d.articles[i], index: i),
                            ),
                          ),
                        ),
                      ],
                      if (d.practitioners.isNotEmpty) ...[
                        SectionHeader(
                          'Tanya praktisi terverifikasi',
                          onSeeAll: () =>
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const PractitionersScreen())),
                        ),
                        SizedBox(
                          height: 168,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: d.practitioners.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, i) => _PractitionerTile(p: d.practitioners[i]),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: PhotoBanner(
                  image: Img.terasering,
                  title: 'Dari kebun Bali',
                  subtitle: 'Setiap produk mencantumkan persentase bahan lokal dan UMKM pembuatnya.',
                  height: 170,
                  onTap: () => _openMarket(),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: _Footer()),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String? name;
  final VoidCallback onSearch;

  const _Header({required this.name, required this.onSearch});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return CurvedBatikHeader(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, top + 12, 8, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Image.asset(Img.logo, semanticLabel: 'Logo Taksu Usada'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.asset(Img.omSwastyastuPutih, height: 18, semanticLabel: 'Om Swastyastu dalam aksara Bali'),
                      const SizedBox(height: 2),
                      Text(
                        name == null ? 'Om Swastyastu' : 'Om Swastyastu, ${name!.split(' ').first}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                    ],
                  ),
                ),
                const CartAction(color: Colors.white),
              ],
            ),
            const SizedBox(height: 16),
            Semantics(
              button: true,
              label: 'Cari produk atau tanaman',
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(T.rControl),
                child: InkWell(
                  borderRadius: BorderRadius.circular(T.rControl),
                  onTap: onSearch,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    child: Row(
                      children: [
                        Icon(Icons.search, color: AppColors.primary),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text('Cari loloh, boreh, kunyit…', style: TextStyle(color: AppColors.muted)),
                        ),
                        Icon(Icons.tune, color: AppColors.muted, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageSlide extends StatelessWidget {
  final String image;
  final String label;
  final VoidCallback onTap;

  const _ImageSlide({required this.image, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(T.rCard), boxShadow: T.shadow()),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(image, fit: BoxFit.cover, width: double.infinity, semanticLabel: label),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final void Function(int) onNavigate;

  const _QuickActions({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: Reveal(
              index: 0,
              child: QuickAction(
                image: Img.illLumpang,
                label: 'Scan Kilat',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanKilatScreen())),
              ),
            ),
          ),
          Expanded(
            child: Reveal(
              index: 1,
              child: QuickAction(
                image: Img.illRacik,
                label: 'Asisten Usada',
                tint: const Color(0xFFFFF4E0),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssistantScreen())),
              ),
            ),
          ),
          Expanded(
            child: Reveal(
              index: 2,
              child: QuickAction(
                image: Img.illSakit,
                label: 'Peta Tubuh',
                tint: const Color(0xFFF3EFE6),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BodyMapScreen())),
              ),
            ),
          ),
          Expanded(
            child: Reveal(
              index: 3,
              child: QuickAction(
                image: Img.illKonsultasi,
                label: 'Konsultasi',
                tint: const Color(0xFFE6F2F0),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PractitionersScreen())),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConditionsStrip extends StatelessWidget {
  final AuthState auth;

  const _ConditionsStrip({required this.auth});

  @override
  Widget build(BuildContext context) {
    final codes = auth.conditions;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Pressable(
        onTap: () async {
          final picked = await pickConditions(context, codes);
          if (picked == null || !context.mounted) return;
          try {
            await context.read<AuthState>().setConditions(picked);
          } catch (e) {
            if (context.mounted) showSnack(context, errorText(e), error: true);
          }
        },
        semanticLabel: 'Atur profil Cek Aman',
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              const Icon(Icons.health_and_safety, color: AppColors.primaryDark),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Profil Cek Aman', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    ConditionNamesText(
                      codes,
                      empty: 'Atur kondisimu agar produk disaring otomatis',
                      style: T.caption.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.primaryDark),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tiga lapis pemeriksaan, digambarkan dengan ikon, bukan paragraf.
class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String letter, String label) => Expanded(
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white,
                child: Icon(icon, color: AppColors.primary),
              ),
              Positioned(
                right: -4,
                bottom: -2,
                child: CircleAvatar(
                  radius: 10,
                  backgroundColor: AppColors.gold,
                  child: Text(
                    letter,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: BatikBackground(
        borderRadius: BorderRadius.circular(T.rCard),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
          child: Column(
            children: [
              const Text(
                'Setiap produk tayang lolos 3 pemeriksaan',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  item(Icons.gavel, 'L', 'Izin edar\nBPOM'),
                  item(Icons.campaign_outlined, 'K', 'Klaim\nwajar'),
                  item(Icons.label_outline, 'P', 'Label\nlengkap'),
                  item(Icons.admin_panel_settings_outlined, '✓', 'Kurasi\nadmin'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu artikel bergambar (dipakai di beranda dan edukasi).
class ArticleCard extends StatelessWidget {
  final J article;
  final int index;
  final double imageHeight;

  const ArticleCard({super.key, required this.article, this.index = 0, this.imageHeight = 120});

  @override
  Widget build(BuildContext context) {
    final herb = article.obj('herb');
    final url = article.strOrNull('image_url');
    return Pressable(
      onTap: () =>
          Navigator.push(context, MaterialPageRoute(builder: (_) => ArticleDetailScreen(slug: article.str('slug')))),
      semanticLabel: article.str('title'),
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
            SizedBox(
              height: imageHeight,
              width: double.infinity,
              child: url != null
                  ? NetImage(url)
                  : Image.asset(
                      Img.article(herb.strOrNull('slug'), index),
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (article.strOrNull('category') != null)
                    Text(
                      article.str('category').toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    article.str('title'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, height: 1.25),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PractitionerTile extends StatelessWidget {
  final J p;

  const _PractitionerTile({required this.p});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: Pressable(
        onTap: () =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => PractitionerDetailScreen(practitioner: p))),
        semanticLabel: p.str('name'),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(T.rCard),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              PractitionerAvatar(p: p, radius: 32),
              const SizedBox(height: 8),
              Text(
                p.str('name'),
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, height: 1.2),
              ),
              const SizedBox(height: 2),
              Text(
                rupiah(p.integer('fee')),
                style: T.caption.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Avatar praktisi: foto bila ada, selain itu ilustrasi tim.
class PractitionerAvatar extends StatelessWidget {
  final J p;
  final double radius;

  const PractitionerAvatar({super.key, required this.p, this.radius = 28});

  @override
  Widget build(BuildContext context) {
    final url = p.strOrNull('photo_url');
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.mint,
          child: ClipOval(
            child: url != null
                ? NetImage(url, width: radius * 2, height: radius * 2)
                : Padding(
                    padding: EdgeInsets.all(radius * 0.18),
                    child: Image.asset(
                      Img.practitioner(p.str('type')),
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
          ),
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            padding: const EdgeInsets.all(2),
            child: Icon(Icons.verified, size: radius * 0.5, color: AppColors.safe),
          ),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: Column(
        children: [
          Image.asset(Img.omSwastyastu, height: 26, excludeFromSemantics: true),
          const SizedBox(height: 10),
          Text(
            'Taksu Usada tidak mendiagnosis, tidak memberi dosis, dan tidak menggantikan Cek BPOM.',
            textAlign: TextAlign.center,
            style: T.caption,
          ),
          TextButton.icon(
            onPressed: () => openUrl(context, 'https://cekbpom.pom.go.id/'),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Cek BPOM resmi'),
          ),
        ],
      ),
    );
  }
}
