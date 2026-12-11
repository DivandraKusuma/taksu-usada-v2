import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';
import '../../widgets/conditions_picker.dart';
import '../../widgets/ui.dart';
import '../../widgets/wellness.dart';
import '../konsultasi/practitioners_screen.dart';
import 'assistant_screen.dart';

/// Titik sentuh pada siluet (koordinat relatif 0..1 terhadap kanvas 260×500).
const Map<String, List<Offset>> _frontSpots = {
  'kepala': [Offset(0.5, 0.085)],
  'tenggorokan': [Offset(0.5, 0.178)],
  'dada': [Offset(0.5, 0.27)],
  'perut': [Offset(0.5, 0.385)],
  'perut_bawah': [Offset(0.5, 0.48)],
  'tangan': [Offset(0.155, 0.47), Offset(0.845, 0.47)],
  'kaki': [Offset(0.41, 0.76), Offset(0.59, 0.76)],
};

const Map<String, List<Offset>> _backSpots = {
  'tengkuk': [Offset(0.5, 0.18)],
  'punggung': [Offset(0.5, 0.3)],
  'pinggang': [Offset(0.5, 0.44)],
  'betis': [Offset(0.41, 0.82), Offset(0.59, 0.82)],
};

/// Peta Tubuh Usada: sentuh area tubuh → keluhan → ramuan tradisional, keamanan
/// untuk kondisimu, dan produk katalog yang lolos saringan Cek Aman.
class BodyMapScreen extends StatefulWidget {
  const BodyMapScreen({super.key});

  @override
  State<BodyMapScreen> createState() => _BodyMapScreenState();
}

class _BodyMapScreenState extends State<BodyMapScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late Future<J> _future = _load();
  bool _back = false;
  String? _selected;

  Future<J> _load() async => (await api.get('/wellness/body-map')).obj;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _editConditions() async {
    final auth = context.read<AuthState>();
    final picked = await pickConditions(context, auth.conditions);
    if (picked == null || !mounted) return;
    try {
      await auth.setConditions(picked);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  Future<void> _openZone(J data, String zoneId) async {
    HapticFeedback.selectionClick();
    setState(() => _selected = zoneId);
    final zone = data.objList('zones').firstWhere((z) => z.str('id') == zoneId, orElse: () => J(null));
    final topicsById = {for (final t in data.objList('topics')) t.str('id'): t};
    final topics = zone.strList('topics').map((id) => topicsById[id]).whereType<J>().toList();

    if (topics.length == 1) {
      await _openTopic(topics.first);
    } else if (topics.isNotEmpty) {
      final picked = await showModalBottomSheet<J>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(zone.str('label'), style: T.title),
                const SizedBox(height: 4),
                const Text('Apa yang kamu rasakan?', style: T.caption),
                const SizedBox(height: 12),
                for (final t in topics)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Pressable(
                      semanticLabel: t.str('label'),
                      onTap: () => Navigator.pop(ctx, t),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.mint,
                              child: Icon(topicIcon(t.str('icon')), color: AppColors.primaryDark),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t.str('label'), style: T.heading),
                                  Text(t.str('summary'), style: T.caption),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      if (picked != null) await _openTopic(picked);
    }
    if (mounted) setState(() => _selected = null);
  }

  Future<void> _openTopic(J topic) async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.cream,
      builder: (_) => _TopicSheet(topic: topic),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: FutureView<J>(
        future: _future,
        onRetry: () => setState(() => _future = _load()),
        builder: (context, data) {
          final zones = {for (final z in data.objList('zones')) z.str('id'): z};
          final spots = _back ? _backSpots : _frontSpots;
          return Column(
            children: [
              CurvedBatikHeader(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(8, top + 4, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Kembali',
                            color: Colors.white,
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => Navigator.maybePop(context),
                          ),
                          const Expanded(
                            child: Text(
                              'Peta Tubuh Usada',
                              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sentuh bagian yang terasa kurang nyaman.',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13.5),
                            ),
                            const SizedBox(height: 10),
                            ConditionsChip(codes: auth.conditions, onDark: true, onTap: _editConditions),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: _SideToggle(
                  back: _back,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _back = v);
                  },
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final h = math.min(c.maxHeight - 16, (c.maxWidth - 32) / 0.52);
                    final w = h * 0.52;
                    return Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 420),
                        transitionBuilder: (child, anim) => AnimatedBuilder(
                          animation: anim,
                          child: child,
                          builder: (_, ch) => Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.diagonal3Values(anim.value, 1, 1),
                            child: ch,
                          ),
                        ),
                        child: SizedBox(
                          key: ValueKey(_back),
                          width: w,
                          height: h,
                          child: AnimatedBuilder(
                            animation: _pulse,
                            builder: (_, __) => Stack(
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(painter: _AuraPainter(breath: _pulse.value)),
                                ),
                                Positioned.fill(
                                  child: CustomPaint(painter: _BodyPainter(back: _back)),
                                ),
                                for (final e in spots.entries)
                                  for (final o in e.value)
                                    Positioned(
                                      left: o.dx * w - 26,
                                      top: o.dy * h - 26,
                                      child: _Hotspot(
                                        label: zones[e.key]?.str('label') ?? e.key,
                                        pulse: _pulse.value,
                                        selected: _selected == e.key,
                                        showLabel: o == e.value.first,
                                        onTap: () => _openZone(data, e.key),
                                      ),
                                    ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              _ZoneDock(
                zones: [
                  for (final id in spots.keys)
                    if (zones[id] != null) zones[id]!,
                ],
                selected: _selected,
                onZone: (id) => _openZone(data, id),
                onAssistant: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssistantScreen())),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SideToggle extends StatelessWidget {
  final bool back;
  final ValueChanged<bool> onChanged;

  const _SideToggle({required this.back, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget option(bool value, IconData icon, String label) {
      final on = back == value;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: 'Tampak $label',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(value),
            child: AnimatedContainer(
              duration: T.fast,
              curve: T.ease,
              height: 40,
              decoration: BoxDecoration(
                color: on ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(30),
                boxShadow: on ? T.shadow(1.2) : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18, color: on ? Colors.white : AppColors.muted),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(fontWeight: FontWeight.w800, color: on ? Colors.white : AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          option(false, Icons.accessibility_new, 'Depan'),
          option(true, Icons.flip_camera_android_outlined, 'Belakang'),
        ],
      ),
    );
  }
}

/// Lingkaran mint bertingkat di belakang siluet, "bernapas" pelan saat diam.
class _AuraPainter extends CustomPainter {
  final double breath;

  _AuraPainter({required this.breath});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.42);
    final r = size.width * 0.82;
    final glow = Paint()
      ..shader = RadialGradient(colors: [AppColors.mint, AppColors.mint.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, glow);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.sage.withValues(alpha: 0.22);
    final wave = math.sin(breath * math.pi * 2) * 0.02;
    for (final f in [0.48, 0.66, 0.84]) {
      canvas.drawCircle(c, size.width * (f + wave), ring);
    }
  }

  @override
  bool shouldRepaint(_AuraPainter old) => old.breath != breath;
}

/// Dok bawah: jalur alternatif lewat daftar zona (tanpa harus menyentuh siluet) + tombol asisten.
class _ZoneDock extends StatelessWidget {
  final List<J> zones;
  final String? selected;
  final void Function(String id) onZone;
  final VoidCallback onAssistant;

  const _ZoneDock({required this.zones, required this.selected, required this.onZone, required this.onAssistant});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(0, 14, 0, 12 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, -6))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: zones.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final z = zones[i];
                final on = z.str('id') == selected;
                return Pressable(
                  semanticLabel: z.str('label'),
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => onZone(z.str('id')),
                  child: AnimatedContainer(
                    duration: T.fast,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? AppColors.gold.withValues(alpha: 0.16) : AppColors.cream,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: on ? AppColors.gold : AppColors.line),
                    ),
                    child: Text(z.str('label'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              onPressed: onAssistant,
              icon: const Icon(Icons.forum_outlined),
              label: const Text('Ceritakan ke Asisten Usada'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hotspot extends StatelessWidget {
  final String label;
  final double pulse;
  final bool selected;
  final bool showLabel;
  final VoidCallback onTap;

  const _Hotspot({
    required this.label,
    required this.pulse,
    required this.selected,
    required this.showLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.gold : AppColors.primary;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 52,
          height: 52,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 20 + 30 * pulse,
                height: 20 + 30 * pulse,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.35 * (1 - pulse)),
                ),
              ),
              AnimatedContainer(
                duration: T.fast,
                width: selected ? 26 : 18,
                height: selected ? 26 : 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 10)],
                ),
              ),
              if (showLabel && selected)
                Positioned(
                  left: 44,
                  top: 13,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      label,
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Siluet tubuh bergaya sederhana (kanvas acuan 260×500).
class _BodyPainter extends CustomPainter {
  final bool back;

  _BodyPainter({required this.back});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 260, size.height / 500);

    final fill = Paint()..color = Colors.white;
    final edge = Paint()
      ..color = AppColors.sage
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final shade = Paint()..color = AppColors.sage.withValues(alpha: 0.25);

    void capsule(Offset a, Offset b, double width) {
      final p = Paint()
        ..color = Colors.white
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round;
      final e = Paint()
        ..color = AppColors.sage
        ..strokeWidth = width + 4.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(a, b, e);
      canvas.drawLine(a, b, p);
    }

    // Lengan & kaki (digambar dulu agar badan menutup sambungan)
    capsule(const Offset(70, 112), const Offset(44, 236), 28);
    capsule(const Offset(44, 236), const Offset(36, 300), 24);
    capsule(const Offset(190, 112), const Offset(216, 236), 28);
    capsule(const Offset(216, 236), const Offset(224, 300), 24);
    capsule(const Offset(110, 280), const Offset(106, 470), 40);
    capsule(const Offset(150, 280), const Offset(154, 470), 40);

    // Leher
    final neck = RRect.fromRectAndRadius(const Rect.fromLTWH(115, 70, 30, 30), const Radius.circular(10));
    canvas.drawRRect(neck, fill);
    canvas.drawRRect(neck, edge);

    // Badan
    final torso = Path()
      ..moveTo(78, 100)
      ..quadraticBezierTo(130, 88, 182, 100)
      ..quadraticBezierTo(200, 106, 196, 130)
      ..quadraticBezierTo(178, 190, 174, 250)
      ..quadraticBezierTo(184, 282, 176, 300)
      ..lineTo(84, 300)
      ..quadraticBezierTo(76, 282, 86, 250)
      ..quadraticBezierTo(82, 190, 64, 130)
      ..quadraticBezierTo(60, 106, 78, 100)
      ..close();
    canvas.drawPath(torso, fill);
    canvas.drawPath(torso, edge);

    // Kepala
    canvas.drawCircle(const Offset(130, 42), 32, fill);
    canvas.drawCircle(const Offset(130, 42), 32, edge);

    if (back) {
      // Tulang belakang & tulang belikat
      final spine = Paint()
        ..color = AppColors.sage.withValues(alpha: 0.7)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (var y = 108.0; y < 288; y += 12) {
        canvas.drawLine(Offset(130, y), Offset(130, y + 6), spine);
      }
      canvas.drawOval(const Rect.fromLTWH(88, 128, 30, 40), shade);
      canvas.drawOval(const Rect.fromLTWH(142, 128, 30, 40), shade);
      // Rambut
      canvas.drawArc(const Rect.fromLTWH(98, 10, 64, 64), math.pi, math.pi * 1.05, true, shade);
    } else {
      // Wajah sederhana
      final face = Paint()
        ..color = AppColors.sage
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawCircle(const Offset(119, 38), 2.4, Paint()..color = AppColors.sage);
      canvas.drawCircle(const Offset(141, 38), 2.4, Paint()..color = AppColors.sage);
      canvas.drawArc(const Rect.fromLTWH(120, 44, 20, 12), 0.2, math.pi - 0.4, false, face);
      // Kain/kamen motif sederhana di pinggang
      final sash = Paint()..color = AppColors.gold.withValues(alpha: 0.35);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(86, 252, 88, 14), const Radius.circular(6)), sash);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BodyPainter old) => old.back != back;
}

/// Lembar detail topik: ramuan tradisional, keamanan untuk kondisi, dan produk tersaring.
class _TopicSheet extends StatefulWidget {
  final J topic;

  const _TopicSheet({required this.topic});

  @override
  State<_TopicSheet> createState() => _TopicSheetState();
}

class _TopicSheetState extends State<_TopicSheet> {
  late Future<J> _future = _load();

  Future<J> _load() async {
    final conditions = context.read<AuthState>().conditions;
    final res = await api.get('/wellness/topics/${widget.topic.str('id')}', query: {'conditions': conditions});
    return res.obj;
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (context, scroll) => FutureView<J>(
        future: _future,
        onRetry: () => setState(() => _future = _load()),
        builder: (context, d) {
          final herbs = d.objList('herbs');
          final products = d.objList('products');
          final hidden = d.objList('hidden_products');
          final hasConditions = d.strList('conditions').isNotEmpty;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.mint,
                          child: Icon(topicIcon(d.str('icon')), color: AppColors.primaryDark),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.str('label'), style: T.title),
                              Text(d.str('summary'), style: T.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text('Ramuan dalam tradisi usada', style: T.heading),
                    const SizedBox(height: 8),
                    for (final h in herbs)
                      Reveal(
                        index: herbs.indexOf(h),
                        child: _HerbRow(herb: h, showSafety: hasConditions),
                      ),
                    if (!hasConditions)
                      const InfoBox(
                        'Atur kondisi kesehatanmu (misal hamil atau minum obat rutin) supaya keamanan tiap ramuan ikut dicek.',
                        icon: Icons.health_and_safety_outlined,
                        color: AppColors.primary,
                      ),
                    const SizedBox(height: 16),
                    const Text('Produk terverifikasi untukmu', style: T.heading),
                    const SizedBox(height: 8),
                    if (products.isEmpty)
                      const InfoBox('Belum ada produk katalog untuk keluhan ini. Praktisi mitra bisa membantu.')
                    else
                      for (final p in products)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: WellnessProductTile(product: p, width: double.infinity),
                        ),
                    if (hidden.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDECEA),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.visibility_off_outlined, color: AppColors.danger, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${hidden.map((e) => e.str('name')).join(', ')} disembunyikan: '
                                '${hidden.first.str('reason')}',
                                style: const TextStyle(fontSize: 13, height: 1.35),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    const Text('Perawatan sederhana', style: T.heading),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final s in d.strList('self_care'))
                          Chip(
                            label: Text(s),
                            avatar: const Icon(Icons.eco_outlined, size: 16, color: AppColors.primary),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.line),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InfoBox(d.str('see_doctor'), icon: Icons.local_hospital_outlined, color: AppColors.caution),
                    const SizedBox(height: 10),
                    const Text(
                      'Isi berstatus draf hingga ditinjau praktisi usada & apoteker. Bukan diagnosis dan tidak memberi dosis.',
                      textAlign: TextAlign.center,
                      style: T.caption,
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.line)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        onPressed: () =>
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const PractitionersScreen())),
                        icon: const Icon(Icons.support_agent),
                        label: const Text('Konsultasi'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => AssistantScreen(initialTopic: d.str('id'))),
                        ),
                        icon: const Icon(Icons.forum_outlined),
                        label: const Text('Tanya Asisten'),
                      ),
                    ),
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

class _HerbRow extends StatelessWidget {
  final J herb;
  final bool showSafety;

  const _HerbRow({required this.herb, required this.showSafety});

  @override
  Widget build(BuildContext context) {
    final safety = herb.obj('safety');
    final status = safety.strOrNull('status');
    final notes = safety.objList('notes').where((n) => n.str('status') != 'umumnya_aman').toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: status == 'hindari' ? AppColors.danger : AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(12)),
                child: Image.asset(Img.herb(herb.str('slug')), excludeFromSemantics: true),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      herb.str('local_name').isNotEmpty && herb.str('local_name') != herb.str('name')
                          ? '${herb.str('name')} (${herb.str('local_name')})'
                          : herb.str('name'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(herb.str('use'), style: const TextStyle(fontSize: 12.5, height: 1.3, color: AppColors.muted)),
                  ],
                ),
              ),
              if (showSafety && status != null) ...[
                const SizedBox(width: 6),
                SafetyBadge(status: status, label: safety.strOrNull('label'), dense: true),
              ],
            ],
          ),
          if (showSafety)
            for (final n in notes)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 56),
                child: Text(
                  '${n.str('condition')}: ${n.str('note')}',
                  style: TextStyle(fontSize: 12, height: 1.3, color: _noteColor(n.str('status'))),
                ),
              ),
        ],
      ),
    );
  }

  static Color _noteColor(String status) => status == 'hindari' ? AppColors.danger : AppColors.caution;
}
