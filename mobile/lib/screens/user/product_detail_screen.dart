import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../state/cart_state.dart';
import '../../widgets/common.dart';
import '../../widgets/conditions_picker.dart';
import '../../widgets/ui.dart';
import '../../widgets/verification.dart';
import '../auth/login_screen.dart';
import '../konsultasi/practitioners_screen.dart';
import '../shop/cart_screen.dart';
import 'user_shell.dart';

class ProductDetailScreen extends StatefulWidget {
  final String slug;

  const ProductDetailScreen({super.key, required this.slug});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Future<J> _future;
  List<String> _conditionsUsed = [];

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<J> _load() async {
    _conditionsUsed = List.of(context.read<AuthState>().conditions);
    final res = await api.get('/products/${widget.slug}', query: {'conditions': _conditionsUsed});
    return res.obj;
  }

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final conditions = context.watch<AuthState>().conditions;
    if (conditions.join(',') != _conditionsUsed.join(',')) {
      _conditionsUsed = List.of(conditions);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reload();
      });
    }

    return FutureBuilder<J>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done && !snap.hasData) {
          return Scaffold(
            appBar: AppBar(),
            body: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Skeleton(height: 300, radius: 24),
                  SizedBox(height: 16),
                  Skeleton(height: 22, width: 220),
                  SizedBox(height: 8),
                  Skeleton(height: 22, width: 120),
                ],
              ),
            ),
          );
        }
        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView(error: snap.error!, onRetry: _reload),
          );
        }
        return _ProductView(product: snap.data!);
      },
    );
  }
}

class _ProductView extends StatefulWidget {
  final J product;

  const _ProductView({required this.product});

  @override
  State<_ProductView> createState() => _ProductViewState();
}

class _ProductViewState extends State<_ProductView> {
  int _qty = 1;
  int _image = 0;
  int _tab = 0;

  J get p => widget.product;

  void _addToCart({bool goToCart = false}) {
    final msg = context.read<CartState>().add(p, quantity: _qty);
    if (goToCart) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()));
    } else {
      showSnack(context, msg);
    }
  }

  void _openReport() {
    final verification = p.obj('verification');
    final report = J({...verification.raw, 'evidence_label': p.strOrNull('evidence_label')});
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        maxChildSize: 0.95,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const Text('Detail pemeriksaan Cek Dulu', style: T.title),
            Text('Diperiksa ${tanggalJam(verification.date('checked_at'))}', style: T.caption),
            const SizedBox(height: 12),
            VerificationReport(result: report, showSafety: false),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = p.strList('images');
    final stock = p.integer('stock');
    final verification = p.obj('verification');
    final scores = verification.obj('scores');
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 360,
            pinned: true,
            stretch: true,
            backgroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: _CircleButton(icon: Icons.arrow_back, label: 'Kembali', onTap: () => Navigator.maybePop(context)),
            ),
            actions: const [Padding(padding: EdgeInsets.only(right: 8), child: _CircleCart())],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  images.isEmpty
                      ? Image.asset(Img.illProduk, fit: BoxFit.contain, excludeFromSemantics: true)
                      : PageView.builder(
                          itemCount: images.length,
                          onPageChanged: (i) => setState(() => _image = i),
                          itemBuilder: (_, i) => NetImage(images[i]),
                        ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: top + 70,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.black.withValues(alpha: 0.25), Colors.transparent],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (images.length > 1)
                    Positioned(
                      right: 16,
                      bottom: 28,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          '${_image + 1}/${images.length}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              transform: Matrix4.translationValues(0, -18, 0),
              decoration: const BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Reveal(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (p.strOrNull('product_type_label') != null)
                              StatusPill(
                                p.str('product_type_label'),
                                color: AppColors.primary,
                                icon: Icons.local_florist_outlined,
                              ),
                            if (!p.obj('category').isEmpty)
                              StatusPill(p.obj('category').str('name'), color: AppColors.unknown),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Semantics(header: true, child: Text(p.str('name'), style: T.display.copyWith(fontSize: 24))),
                        const SizedBox(height: 6),
                        Text(rupiah(p.integer('price')), style: T.price.copyWith(fontSize: 24)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 14,
                          children: [
                            _Meta(Icons.shopping_bag_outlined, 'Terjual ${p.integer('sold_count')}'),
                            _Meta(Icons.inventory_2_outlined, stock > 0 ? 'Stok $stock' : 'Stok habis'),
                            if (p.strOrNull('netto') != null) _Meta(Icons.scale_outlined, p.str('netto')),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Reveal(
                    index: 1,
                    child: _SealCard(verification: verification, scores: scores, onOpen: _openReport),
                  ),
                  const SizedBox(height: 12),
                  Reveal(index: 2, child: _UmkmCard(product: p)),
                  const SizedBox(height: 12),
                  Reveal(
                    index: 3,
                    child: SafetyPanel(
                      safety: p.obj('safety'),
                      onEditConditions: () async {
                        final auth = context.read<AuthState>();
                        final picked = await pickConditions(context, auth.conditions);
                        if (picked == null) return;
                        try {
                          await auth.setConditions(picked);
                        } catch (e) {
                          if (context.mounted) showSnack(context, errorText(e), error: true);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Tabs(
                    selected: _tab,
                    labels: const ['Deskripsi', 'Komposisi', 'Cara pakai'],
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: T.fast,
                    child: KeyedSubtree(key: ValueKey(_tab), child: _tabBody()),
                  ),
                  const SizedBox(height: 16),
                  Pressable(
                    onTap: () =>
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const PractitionersScreen())),
                    semanticLabel: 'Tanya praktisi',
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(T.rCard),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        children: [
                          Image.asset(Img.illKonsultasi, width: 56, height: 56, excludeFromSemantics: true),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Ragu cocok untukmu?', style: T.heading),
                                Text('Tanya balian, apoteker, atau dokter terverifikasi.', style: T.caption),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppColors.primary),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _report(context, p.integer('id')),
                      icon: const Icon(Icons.flag_outlined, size: 18),
                      label: const Text('Laporkan klaim atau efek tidak diinginkan'),
                    ),
                  ),
                  if (p.strOrNull('disclaimer') != null) InfoBox(p.str('disclaimer'), icon: Icons.shield_outlined),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            children: [
              QtyStepper(value: _qty, max: stock > 0 ? stock : 1, onChanged: (v) => setState(() => _qty = v)),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: stock <= 0 ? null : () => _addToCart(),
                  child: const Icon(Icons.add_shopping_cart, semanticLabel: 'Tambah ke keranjang'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: stock <= 0 ? null : () => _addToCart(goToCart: true),
                  child: Text(stock <= 0 ? 'Stok habis' : 'Beli sekarang'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabBody() {
    switch (_tab) {
      case 1:
        final comp = p.strList('composition');
        final herbs = p.objList('herbs');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (herbs.isNotEmpty)
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: herbs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => SizedBox(
                    width: 88,
                    child: Column(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(18)),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            Img.herb(herbs[i].str('slug')),
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          herbs[i].str('name'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            for (final c in comp)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    const Icon(Icons.eco, size: 16, color: AppColors.sage),
                    const SizedBox(width: 8),
                    Expanded(child: Text(c, style: T.body)),
                  ],
                ),
              ),
            if (comp.isEmpty) const Text('Komposisi belum dicantumkan.', style: T.caption),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _InfoRow(Icons.water_drop_outlined, 'Cara pakai', p.str('usage_instructions')),
            _InfoRow(
              p.str('route') == 'topikal' ? Icons.back_hand_outlined : Icons.local_drink_outlined,
              'Pemakaian',
              p.str('route') == 'topikal' ? 'Obat luar (dioles)' : 'Diminum',
            ),
            _InfoRow(Icons.warning_amber_rounded, 'Peringatan', p.str('warnings')),
            _InfoRow(Icons.event_outlined, 'Kedaluwarsa', p.str('expiry')),
            _InfoRow(Icons.qr_code_2, 'Nomor izin edar', p.str('nie_display', p.str('nie'))),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (p.strOrNull('description') != null) Text(p.str('description'), style: T.body),
            const SizedBox(height: 10),
            _InfoRow(Icons.campaign_outlined, 'Kegunaan pada label', p.str('claims')),
            if (p.strOrNull('evidence_label') != null)
              _InfoRow(Icons.science_outlined, 'Tingkat pembuktian', p.str('evidence_label')),
          ],
        );
    }
  }

  Future<void> _report(BuildContext context, int productId) async {
    if (!await requireLogin(context, reason: 'Masuk untuk mengirim laporan ke kurator.')) return;
    if (!context.mounted) return;
    final text = await promptText(
      context,
      'Laporan ke kurator',
      hint: 'Ceritakan klaim yang meragukan atau efek yang kamu alami',
      required: true,
    );
    if (text == null || text.isEmpty) return;
    try {
      final res = await api.post('/feedback', {'type': 'claim_report', 'message': text, 'product_id': productId});
      if (context.mounted) showSnack(context, res.message);
    } catch (e) {
      if (context.mounted) showSnack(context, errorText(e), error: true);
    }
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 1,
      child: IconButton(
        tooltip: label,
        icon: Icon(icon, color: AppColors.ink, size: 20),
        onPressed: onTap,
      ),
    );
  }
}

class _CircleCart extends StatelessWidget {
  const _CircleCart();

  @override
  Widget build(BuildContext context) {
    return const Material(
      color: Colors.white,
      shape: CircleBorder(),
      elevation: 1,
      child: CartAction(color: AppColors.ink),
    );
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Meta(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.muted),
        const SizedBox(width: 4),
        Text(text, style: T.caption.copyWith(fontSize: 12.5)),
      ],
    );
  }
}

class _SealCard extends StatelessWidget {
  final J verification;
  final J scores;
  final VoidCallback onOpen;

  const _SealCard({required this.verification, required this.scores, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    if (verification.isEmpty) return const InfoBox('Produk ini belum memiliki hasil pemeriksaan.');
    final verdict = verification.str('verdict', 'belum_terverifikasi');
    final color = verdictColor(verdict);
    return Pressable(
      onTap: onOpen,
      semanticLabel: 'Lihat detail pemeriksaan Cek Dulu',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(T.rCard),
          border: Border.all(color: color.withValues(alpha: 0.35)),
          boxShadow: T.shadow(0.6),
        ),
        child: Row(
          children: [
            TrustSeal(
              score: verification.dbl('trust_score'),
              l: scores.dbl('L'),
              k: scores.dbl('K'),
              p: scores.dbl('P'),
              size: 96,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(verdictIcon(verdict), color: color, size: 18),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          verification.str('verdict_label', verdictLabels[verdict] ?? ''),
                          style: TextStyle(fontWeight: FontWeight.w900, color: color, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _MiniBar('Legalitas', scores.dbl('L')),
                  _MiniBar('Klaim', scores.dbl('K')),
                  _MiniBar('Label', scores.dbl('P')),
                  const SizedBox(height: 4),
                  const Text(
                    'Lihat detail pemeriksaan ›',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 12.5),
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

class _MiniBar extends StatelessWidget {
  final String label;
  final double? value;

  const _MiniBar(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(width: 62, child: Text(label, style: T.caption.copyWith(fontSize: 11.5))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value ?? 0,
                minHeight: 5,
                backgroundColor: AppColors.line,
                valueColor: AlwaysStoppedAnimation(trustColor(value)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UmkmCard extends StatelessWidget {
  final J product;

  const _UmkmCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final umkm = product.obj('umkm');
    final local = product.intOrNull('local_ingredient_pct');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(T.rCard),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.mint,
                child: Icon(Icons.storefront, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(umkm.str('business_name'), style: T.heading.copyWith(fontSize: 14.5)),
                    Row(
                      children: [
                        const Icon(Icons.verified, size: 14, color: AppColors.safe),
                        const SizedBox(width: 3),
                        Text(
                          ['UMKM terkurasi', if (umkm.str('city').isNotEmpty) umkm.str('city')].join(' · '),
                          style: T.caption,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (local != null || product.strOrNull('local_impact_note') != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  Positioned.fill(child: Image.asset(Img.sawah, fit: BoxFit.cover, excludeFromSemantics: true)),
                  Positioned.fill(child: ColoredBox(color: AppColors.primaryDark.withValues(alpha: 0.72))),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        if (local != null)
                          SizedBox(
                            width: 52,
                            height: 52,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CircularProgressIndicator(
                                  value: local / 100,
                                  strokeWidth: 5,
                                  backgroundColor: Colors.white24,
                                  valueColor: const AlwaysStoppedAnimation(AppColors.gold),
                                ),
                                Text(
                                  '$local%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            [
                              if (local != null) 'Bahan dari Bali.',
                              if (product.strOrNull('local_impact_note') != null) product.str('local_impact_note'),
                            ].join(' '),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final int selected;
  final List<String> labels;
  final ValueChanged<int> onChanged;

  const _Tabs({required this.selected, required this.labels, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(T.rControl)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: T.fast,
                    curve: T.ease,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: i == selected ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: i == selected ? T.shadow(0.5) : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontWeight: i == selected ? FontWeight.w800 : FontWeight.w600,
                        color: i == selected ? AppColors.primaryDark : AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: T.caption),
                const SizedBox(height: 2),
                Text(value, style: T.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
