import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/theme.dart';

bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

// ============================================================================
// Gerak: "membuka seperti daun"
// ============================================================================

/// Naik 12 px + memudar masuk sekali saat pertama tampil. [index] memberi stagger 50 ms.
class Reveal extends StatefulWidget {
  final Widget child;
  final int index;

  const Reveal({super.key, required this.child, this.index = 0});

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: T.enter);
  Timer? _delay;

  @override
  void initState() {
    super.initState();
    _delay = Timer(Duration(milliseconds: 50 * math.min(widget.index, 8)), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    final a = CurvedAnimation(parent: _c, curve: T.ease);
    return AnimatedBuilder(
      animation: a,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: a.value,
        child: Transform.translate(offset: Offset(0, 12 * (1 - a.value)), child: child),
      ),
    );
  }
}

/// Umpan balik tekan: mengecil sedikit seperti daun yang ditekan, lalu kembali.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final String? semanticLabel;

  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(T.rCard)),
    this.semanticLabel,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 120),
        curve: T.ease,
        child: Material(
          color: Colors.transparent,
          borderRadius: widget.borderRadius,
          child: InkWell(
            borderRadius: widget.borderRadius,
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _down = v),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// Tekstur & motif
// ============================================================================

/// Latar batik hijau milik tim dengan gradasi daun di atasnya.
class BatikBackground extends StatelessWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  final double overlay;

  const BatikBackground({super.key, required this.child, this.borderRadius, this.overlay = 0.55});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              Img.batik,
              repeat: ImageRepeat.repeat,
              fit: BoxFit.none,
              scale: 1.6,
              excludeFromSemantics: true,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primaryDark.withValues(alpha: overlay + 0.25),
                    AppColors.primary.withValues(alpha: overlay),
                  ],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Ranting daun vektor (motif herbal dekoratif yang dibuat dengan kode).
class LeafSprig extends StatelessWidget {
  final double size;
  final Color color;
  final double angle;

  const LeafSprig({super.key, this.size = 120, this.color = Colors.white, this.angle = 0});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Transform.rotate(
        angle: angle,
        child: CustomPaint(size: Size(size, size), painter: _SprigPainter(color)),
      ),
    );
  }
}

class _SprigPainter extends CustomPainter {
  final Color color;

  _SprigPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final stem = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.018
      ..strokeCap = StrokeCap.round;
    final leaf = Paint()..color = color;

    final path = Path()
      ..moveTo(w * 0.1, w * 0.95)
      ..quadraticBezierTo(w * 0.45, w * 0.6, w * 0.9, w * 0.08);
    canvas.drawPath(path, stem);

    for (final m in path.computeMetrics()) {
      for (var i = 1; i <= 6; i++) {
        final t = m.length * (i / 7);
        final tan = m.getTangentForOffset(t);
        if (tan == null) continue;
        final dir = tan.angle;
        final side = i.isEven ? 1.0 : -1.0;
        final len = w * (0.2 - i * 0.012);
        canvas.save();
        canvas.translate(tan.position.dx, tan.position.dy);
        canvas.rotate(-dir + side * 0.9);
        final leafPath = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(len * 0.5, -len * 0.32, len, 0)
          ..quadraticBezierTo(len * 0.5, len * 0.32, 0, 0);
        canvas.drawPath(leafPath, leaf);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_SprigPainter old) => old.color != color;
}

// ============================================================================
// Komponen e-commerce
// ============================================================================

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;
  final EdgeInsetsGeometry padding;

  const SectionHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.onSeeAll,
    this.padding = const EdgeInsets.fromLTRB(16, 24, 8, 10),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text(title, style: T.title.copyWith(fontSize: 18))),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!, style: T.caption),
                  ),
              ],
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [Text('Lihat semua'), SizedBox(width: 2), Icon(Icons.chevron_right, size: 18)],
              ),
            ),
        ],
      ),
    );
  }
}

/// Karusel banner dengan indikator; berpindah otomatis tiap 5 detik, berhenti saat disentuh.
class PromoCarousel extends StatefulWidget {
  final List<Widget> slides;
  final double aspectRatio;

  const PromoCarousel({super.key, required this.slides, this.aspectRatio = 16 / 8.2});

  @override
  State<PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<PromoCarousel> {
  final _controller = PageController(viewportFraction: 0.92);
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients || reduceMotion(context)) return;
      final next = (_page + 1) % widget.slides.length;
      _controller.animateToPage(next, duration: const Duration(milliseconds: 600), curve: T.ease);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AspectRatio(
          aspectRatio: widget.aspectRatio,
          child: Listener(
            onPointerDown: (_) => _timer?.cancel(),
            onPointerUp: (_) => _start(),
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.slides.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) =>
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: widget.slides[i]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.slides.length, (i) {
            final active = i == _page;
            return AnimatedContainer(
              duration: T.fast,
              curve: T.ease,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.sage.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// Banner foto dengan scrim, judul, dan tombol.
class PhotoBanner extends StatelessWidget {
  final String image;
  final String title;
  final String? subtitle;
  final String? cta;
  final VoidCallback? onTap;
  final double height;
  final Alignment alignment;

  const PhotoBanner({
    super.key,
    required this.image,
    required this.title,
    this.subtitle,
    this.cta,
    this.onTap,
    this.height = 170,
    this.alignment = Alignment.bottomLeft,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: title,
      child: Container(
        height: height,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(T.rCard), boxShadow: T.shadow()),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(image, fit: BoxFit.cover, excludeFromSemantics: true),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, AppColors.primaryDark.withValues(alpha: 0.88)],
                  stops: const [0.15, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: alignment,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: T.title.copyWith(color: Colors.white, fontSize: 19)),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          subtitle!,
                          style: T.body.copyWith(color: Colors.white.withValues(alpha: 0.9), fontSize: 13),
                        ),
                      ),
                    if (cta != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              cta!,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDark,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward, size: 16, color: AppColors.primaryDark),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol aksi cepat bergambar (ilustrasi tim).
class QuickAction extends StatelessWidget {
  final String image;
  final String label;
  final VoidCallback onTap;
  final Color tint;

  const QuickAction({
    super.key,
    required this.image,
    required this.label,
    required this.onTap,
    this.tint = AppColors.mint,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(20)),
              child: Image.asset(image, fit: BoxFit.contain, excludeFromSemantics: true),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kategori bergambar bulat.
class CategoryBubble extends StatelessWidget {
  final String image;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const CategoryBubble({
    super.key,
    required this.image,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 78,
        child: Column(
          children: [
            AnimatedContainer(
              duration: T.fast,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? AppColors.primary : Colors.transparent, width: 2.5),
              ),
              child: ClipOval(
                child: Image.asset(image, width: 62, height: 62, fit: BoxFit.cover, excludeFromSemantics: true),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 1.2,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? AppColors.primaryDark : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kotak tunggu berkilau (skeleton) untuk daftar yang sedang dimuat.
class Skeleton extends StatefulWidget {
  final double? width;
  final double height;
  final double radius;

  const Skeleton({super.key, this.width, required this.height, this.radius = 12});

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box = (double t) => Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        gradient: LinearGradient(
          begin: Alignment(-1 + 2 * t - 0.6, 0),
          end: Alignment(-1 + 2 * t + 0.6, 0),
          colors: const [AppColors.mint, Color(0xFFF4FAF4), AppColors.mint],
        ),
      ),
    );
    if (reduceMotion(context)) return box(0.5);
    return AnimatedBuilder(animation: _c, builder: (_, __) => box(_c.value));
  }
}

/// Kerangka grid produk saat memuat.
class ProductGridSkeleton extends StatelessWidget {
  final int count;

  const ProductGridSkeleton({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.64,
      children: List.generate(
        count,
        (_) => const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Skeleton(height: double.infinity, radius: 18)),
            SizedBox(height: 10),
            Skeleton(height: 14, width: 120),
            SizedBox(height: 6),
            Skeleton(height: 14, width: 70),
          ],
        ),
      ),
    );
  }
}

/// Keadaan kosong berilustrasi.
class IllustratedEmpty extends StatelessWidget {
  final String image;
  final String title;
  final String? message;
  final Widget? action;

  const IllustratedEmpty({super.key, required this.image, required this.title, this.message, this.action});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(image, height: 150, excludeFromSemantics: true),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: T.heading),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(message!, textAlign: TextAlign.center, style: T.caption.copyWith(fontSize: 13)),
              ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Pengatur jumlah (−  n  +).
class QtyStepper extends StatelessWidget {
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  final int min;

  const QtyStepper({super.key, required this.value, required this.onChanged, this.max = 99, this.min = 1});

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, VoidCallback? onTap, String label) => Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 18, color: onTap == null ? AppColors.line : AppColors.primaryDark),
        ),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove, value > min ? () => onChanged(value - 1) : null, 'Kurangi'),
          SizedBox(
            width: 28,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          btn(Icons.add, value < max ? () => onChanged(value + 1) : null, 'Tambah'),
        ],
      ),
    );
  }
}

/// Header melengkung bermotif batik dengan ranting daun.
class CurvedBatikHeader extends StatelessWidget {
  final Widget child;
  final double bottomRadius;

  const CurvedBatikHeader({super.key, required this.child, this.bottomRadius = 28});

  @override
  Widget build(BuildContext context) {
    return BatikBackground(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(bottomRadius)),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -10,
            child: LeafSprig(size: 150, color: Colors.white.withValues(alpha: 0.12), angle: 0.4),
          ),
          child,
        ],
      ),
    );
  }
}
