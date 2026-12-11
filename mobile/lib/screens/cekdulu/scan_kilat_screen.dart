import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';
import '../../widgets/conditions_picker.dart';
import '../../widgets/ui.dart';
import '../../widgets/verification.dart';
import '../../widgets/wellness.dart';
import '../wellness/assistant_screen.dart';
import 'cek_dulu_result_screen.dart';
import 'cek_dulu_screen.dart';

enum _Phase { idle, scanning, reveal }

/// Scan Kilat: satu ketukan dari foto kemasan sampai Trust Score.
/// Foto → AI membaca label → diperiksa otomatis → hasil "tertulis" baris demi baris, lalu dicap.
/// Contoh produk booth tersedia bila kamera/AI sedang tidak dapat dipakai.
class ScanKilatScreen extends StatefulWidget {
  const ScanKilatScreen({super.key});

  @override
  State<ScanKilatScreen> createState() => _ScanKilatScreenState();
}

class _ScanKilatScreenState extends State<ScanKilatScreen> with TickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  _Phase _phase = _Phase.idle;
  Uint8List? _photo;
  String? _sampleTitle;
  int _statusIndex = 0;
  Timer? _statusTimer;
  bool _aiEnabled = true;
  List<J> _samples = [];

  J? _verification;
  int _revealed = 0;
  Timer? _revealTimer;

  static const _statusLines = [
    'Membaca label kemasan',
    'Mengenali nomor izin edar',
    'Mencocokkan data registrasi',
    'Memeriksa klaim khasiat',
    'Menghitung Trust Score',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _sweep.stop();
    } else if (!_sweep.isAnimating) {
      _sweep.repeat(reverse: true);
    }
  }

  Future<void> _load() async {
    try {
      final res = await api.get('/cek-dulu/status');
      if (mounted) setState(() => _aiEnabled = res.obj.boolean('ai_enabled'));
    } catch (_) {}
    try {
      final res = await api.get('/cek-dulu/samples');
      if (mounted) setState(() => _samples = res.list);
    } catch (_) {}
  }

  @override
  void dispose() {
    _sweep.dispose();
    _statusTimer?.cancel();
    _revealTimer?.cancel();
    super.dispose();
  }

  void _startStatus() {
    _statusIndex = 0;
    _statusTimer?.cancel();
    _statusTimer = Timer.periodic(const Duration(milliseconds: 1300), (_) {
      if (!mounted) return;
      setState(() => _statusIndex = (_statusIndex + 1) % _statusLines.length);
    });
  }

  Future<void> _capture(ImageSource source) async {
    XFile? file;
    try {
      file = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 85);
    } catch (_) {
      if (mounted) showSnack(context, 'Kamera/galeri tidak dapat dibuka.', error: true);
      return;
    }
    if (file == null || !mounted) return;
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);

    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photo = bytes;
      _sampleTitle = null;
      _phase = _Phase.scanning;
    });
    _startStatus();

    try {
      final ext = await api.multipart('/cek-dulu/extract', {}, files: [UploadFile('image', file)]);
      final data = ext.obj;
      final fields = data.obj('fields');
      if (fields.str('name').trim().isEmpty) {
        throw ApiException('Nama produk tidak terbaca dari foto.');
      }
      await _verify({
        ...fields.raw,
        'composition': fields.strList('composition'),
        'image_path': data.strOrNull('image_path'),
        'extraction_method': 'ai',
        'extraction_confidence': data.dbl('overall_confidence'),
      });
    } on ApiException catch (e) {
      _fail('${e.message} Coba foto lebih dekat, isi manual, atau pakai contoh produk.');
    }
  }

  Future<void> _useSample(J sample) async {
    HapticFeedback.selectionClick();
    setState(() {
      _photo = null;
      _sampleTitle = sample.str('title');
      _phase = _Phase.scanning;
    });
    _startStatus();
    // Jeda singkat agar animasi baca terlihat saat demo.
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted || _phase != _Phase.scanning) return;
    await _verify({...sample.obj('fields').raw, 'extraction_method': 'manual'});
  }

  Future<void> _verify(Map<String, dynamic> fields) async {
    final auth = context.read<AuthState>();
    final body = Map<String, dynamic>.from(fields)
      ..['conditions'] = auth.conditions
      ..removeWhere((k, v) => v == null || (v is String && v.trim().isEmpty));
    if (body['product_type'] != null && !['jamu', 'oht', 'fitofarmaka'].contains(body['product_type'])) {
      body.remove('product_type');
    }
    try {
      final res = await api.post('/cek-dulu/verify', body);
      if (!mounted) return;
      _statusTimer?.cancel();
      setState(() {
        _verification = res.obj;
        _phase = _Phase.reveal;
        _revealed = 0;
      });
      _runReveal();
    } on ApiException catch (e) {
      _fail(e.message);
    }
  }

  void _fail(String message) {
    _statusTimer?.cancel();
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    setState(() => _phase = _Phase.idle);
    showSnack(context, message, error: true);
  }

  void _runReveal() {
    _revealTimer?.cancel();
    final total = _steps().length + 1; // + segel
    final fast = reduceMotion(context);
    _revealTimer = Timer.periodic(Duration(milliseconds: fast ? 60 : 620), (t) {
      if (!mounted) return t.cancel();
      setState(() => _revealed++);
      if (_revealed >= total) {
        t.cancel();
        final verdict = _verification!.obj('result').str('verdict');
        verdict == 'berisiko' ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact();
        SystemSound.play(SystemSoundType.click);
      } else {
        HapticFeedback.selectionClick();
      }
    });
  }

  void _reset() {
    _revealTimer?.cancel();
    _statusTimer?.cancel();
    setState(() {
      _phase = _Phase.idle;
      _photo = null;
      _sampleTitle = null;
      _verification = null;
      _revealed = 0;
    });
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

  /// Baris lontar yang ditampilkan satu per satu.
  List<_Step> _steps() {
    final r = _verification?.obj('result') ?? J(null);
    final legality = r.obj('legality');
    final claims = r.obj('claims');
    final labeling = r.obj('labeling');
    final safety = r.obj('safety');

    final legal = switch (legality.str('status')) {
      'verified' => const _Step('Izin edar', 'Cocok dengan data registrasi', _Tone.good),
      'illegal' => const _Step('Izin edar', 'Masuk daftar peringatan BPOM', _Tone.bad),
      'not_found' => const _Step('Izin edar', 'Belum ada di data terverifikasi', _Tone.warn),
      'expired' => const _Step('Izin edar', 'Masa berlaku sudah lewat', _Tone.bad),
      'mismatch' => const _Step('Izin edar', 'Tidak cocok dengan nama/produsen', _Tone.warn),
      _ => const _Step('Izin edar', 'Tidak terbaca atau tidak valid', _Tone.warn),
    };

    final flags = claims.objList('flags').length;
    final kScore = r.obj('scores').dbl('K');
    final claim = flags == 0
        ? const _Step('Klaim khasiat', 'Wajar, sesuai kategori', _Tone.good)
        : _Step('Klaim khasiat', '$flags klaim berlebihan', (kScore ?? 1) < 0.6 ? _Tone.bad : _Tone.warn);

    final present = labeling.strList('present').length;
    final missing = labeling.strList('missing').length;
    final label = _Step(
      'Kelengkapan label',
      present + missing == 0 ? 'Diperiksa' : '$present dari ${present + missing} unsur tercantum',
      missing == 0 ? _Tone.good : (missing > 4 ? _Tone.bad : _Tone.warn),
    );

    final steps = [legal, claim, label];
    final overall = safety.strOrNull('overall');
    if (overall != null) {
      steps.add(
        _Step('Cek Aman untukmu', safety.str('overall_label', safetyLabels[overall] ?? ''), switch (overall) {
          'hindari' => _Tone.bad,
          'umumnya_aman' => _Tone.good,
          _ => _Tone.warn,
        }),
      );
    }
    return steps;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: Stack(
          children: [
            const Positioned.fill(child: BatikBackground(overlay: 0.78, child: SizedBox.expand())),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _TopBar(
                    onClose: () => Navigator.maybePop(context),
                    onRestart: _phase == _Phase.reveal ? _reset : null,
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: T.enter,
                      switchInCurve: T.ease,
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(a),
                          child: child,
                        ),
                      ),
                      child: switch (_phase) {
                        _Phase.idle => _idleStage(auth),
                        _Phase.scanning => _scanningStage(),
                        _Phase.reveal => _revealStage(),
                      },
                    ),
                  ),
                  _dock(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Panggung ----------

  Widget _idleStage(AuthState auth) {
    return LayoutBuilder(
      key: const ValueKey('idle'),
      builder: (context, c) {
        final h = (c.maxHeight - 120).clamp(220.0, 380.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 4),
              ConditionsChip(codes: auth.conditions, onDark: true, onTap: _editConditions),
              const SizedBox(height: 16),
              _Viewfinder(sweep: _sweep, height: h, hint: 'Posisikan label di dalam bingkai'),
              const SizedBox(height: 16),
              const _Tips(),
            ],
          ),
        );
      },
    );
  }

  Widget _scanningStage() {
    return LayoutBuilder(
      key: const ValueKey('scan'),
      builder: (context, c) {
        final h = (c.maxHeight - 110).clamp(220.0, 380.0);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 20),
              _Viewfinder(sweep: _sweep, height: h, photo: _photo, busy: true, title: _sampleTitle),
              const SizedBox(height: 22),
              AnimatedSwitcher(
                duration: T.fast,
                child: Text(
                  _statusLines[_statusIndex],
                  key: ValueKey(_statusIndex),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _StepDots(count: _statusLines.length, active: _statusIndex),
            ],
          ),
        );
      },
    );
  }

  Widget _revealStage() {
    final v = _verification!;
    final r = v.obj('result');
    final verdict = r.str('verdict', 'belum_terverifikasi');
    final color = verdictColor(verdict);
    final steps = _steps();
    final showSeal = _revealed > steps.length;
    final alternatives = v.objList('alternatives');
    final imageUrl = v.strOrNull('image_url');

    return ListView(
      key: const ValueKey('reveal'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              clipBehavior: Clip.antiAlias,
              child: _photo != null
                  ? Image.memory(_photo!, fit: BoxFit.cover, excludeFromSemantics: true)
                  : (imageUrl != null
                        ? NetImage(imageUrl, width: 48, height: 48)
                        : Padding(
                            padding: const EdgeInsets.all(6),
                            child: Image.asset(Img.illProduk, excludeFromSemantics: true),
                          )),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'HASIL CEK DULU',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    v.str('product_name', 'Produk'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _LontarCard(steps: steps, revealed: _revealed),
        const SizedBox(height: 22),
        _SealStamp(
          visible: showSeal,
          color: color,
          verdict: verdict,
          verdictLabel: r.str('verdict_label', verdictLabels[verdict] ?? ''),
          summary: r.str('summary'),
          seal: TrustSeal(
            score: r.dbl('trust_score'),
            l: r.obj('scores').dbl('L'),
            k: r.obj('scores').dbl('K'),
            p: r.obj('scores').dbl('P'),
            size: 148,
          ),
        ),
        if (showSeal && alternatives.isNotEmpty) ...[
          const SizedBox(height: 22),
          Row(
            children: [
              const Icon(Icons.verified, color: Colors.white, size: 18),
              const SizedBox(width: 6),
              Text(
                verdict == 'terverifikasi' ? 'Produk serupa di katalog' : 'Pilihan terverifikasi yang lebih aman',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: alternatives.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => WellnessProductTile(product: alternatives[i], width: 250),
            ),
          ),
        ],
      ],
    );
  }

  // ---------- Dok bawah ----------

  Widget _dock() {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final Widget content = switch (_phase) {
      _Phase.idle => _idleDock(),
      _Phase.scanning => _scanningDock(),
      _Phase.reveal => _revealDock(),
    };
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, 14, 16, 14 + bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, -4))],
      ),
      child: AnimatedSize(duration: T.enter, curve: T.ease, child: content),
    );
  }

  Widget _idleDock() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_samples.isNotEmpty) ...[
          const Row(
            children: [
              Text('Coba produk contoh', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
              Spacer(),
              Text('tanpa kamera', style: T.caption),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _samples.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => _SampleChip(sample: _samples[i], onTap: () => _useSample(_samples[i])),
            ),
          ),
          const SizedBox(height: 14),
        ],
        Row(
          children: [
            Expanded(
              child: _DockSideButton(
                icon: Icons.photo_library_outlined,
                label: 'Galeri',
                onTap: _aiEnabled ? () => _capture(ImageSource.gallery) : null,
              ),
            ),
            _Shutter(onTap: _aiEnabled ? () => _capture(ImageSource.camera) : null),
            Expanded(
              child: _DockSideButton(
                icon: Icons.edit_note,
                label: 'Manual',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CekDuluScreen())),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          _aiEnabled
              ? 'Gratis, tanpa daftar. Bukan diagnosis.'
              : 'Pembaca label AI belum aktif di server. Pakai contoh produk atau isi manual.',
          textAlign: TextAlign.center,
          style: T.caption,
        ),
      ],
    );
  }

  Widget _scanningDock() {
    return Row(
      children: [
        const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.6, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text('Mohon tunggu, biasanya kurang dari 10 detik', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        TextButton(onPressed: _reset, child: const Text('Batal')),
      ],
    );
  }

  Widget _revealDock() {
    final v = _verification!;
    final done = _revealed > _steps().length;
    return AnimatedOpacity(
      duration: T.enter,
      opacity: done ? 1 : 0.4,
      child: IgnorePointer(
        ignoring: !done,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => CekDuluResultScreen(initial: v))),
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Lihat laporan lengkap'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AssistantScreen(
                          initialMessage: 'Saya baru scan ${v.str('product_name')}. Apakah cocok untuk saya?',
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.forum_outlined, size: 20),
                    label: const Text('Tanya Asisten'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    onPressed: _reset,
                    icon: const Icon(Icons.document_scanner_outlined, size: 20),
                    label: const Text('Scan lagi'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ======================= Komponen =======================

class _TopBar extends StatelessWidget {
  final VoidCallback onClose;
  final VoidCallback? onRestart;

  const _TopBar({required this.onClose, this.onRestart});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Row(
        children: [
          IconButton(tooltip: 'Tutup', onPressed: onClose, color: Colors.white, icon: const Icon(Icons.close)),
          const Expanded(
            child: Column(
              children: [
                Text(
                  'Scan Produk',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                ),
                Text(
                  'Cek Dulu dalam satu foto',
                  style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Scan lagi',
            onPressed: onRestart,
            color: Colors.white,
            disabledColor: Colors.transparent,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
    );
  }
}

class _Tips extends StatelessWidget {
  const _Tips();

  @override
  Widget build(BuildContext context) {
    Widget tip(IconData icon, String text) => Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.gold, size: 20),
          const SizedBox(height: 4),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.25),
          ),
        ],
      ),
    );
    return Row(
      children: [
        tip(Icons.wb_sunny_outlined, 'Cahaya\nterang'),
        tip(Icons.crop_free, 'Label terlihat\npenuh'),
        tip(Icons.pan_tool_alt_outlined, 'Tahan HP\ntetap diam'),
      ],
    );
  }
}

class _StepDots extends StatelessWidget {
  final int count;
  final int active;

  const _StepDots({required this.count, required this.active});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: T.fast,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == active ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i <= active ? AppColors.gold : Colors.white24,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}

enum _Tone { good, warn, bad }

class _Step {
  final String title;
  final String text;
  final _Tone tone;

  const _Step(this.title, this.text, this.tone);
}

Color _toneColor(_Tone t) => switch (t) {
  _Tone.good => AppColors.safe,
  _Tone.warn => AppColors.caution,
  _Tone.bad => AppColors.danger,
};

/// Kartu "lontar": baris pemeriksaan bergaris tipis, tersambung satu garis vertikal.
class _LontarCard extends StatelessWidget {
  final List<_Step> steps;
  final int revealed;

  const _LontarCard({required this.steps, required this.revealed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            _LontarRow(step: steps[i], done: i < revealed, active: i == revealed, last: i == steps.length - 1),
        ],
      ),
    );
  }
}

class _LontarRow extends StatelessWidget {
  final _Step step;
  final bool done;
  final bool active;
  final bool last;

  const _LontarRow({required this.step, required this.done, required this.active, required this.last});

  @override
  Widget build(BuildContext context) {
    final color = _toneColor(step.tone);
    final mark = switch (step.tone) {
      _Tone.good => Icons.check_rounded,
      _Tone.warn => Icons.priority_high_rounded,
      _Tone.bad => Icons.close_rounded,
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: T.enter,
                  curve: T.ease,
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? color : Colors.white,
                    border: Border.all(color: done ? color : AppColors.line, width: 2),
                  ),
                  child: done
                      ? Icon(mark, size: 16, color: Colors.white)
                      : active
                      ? const Padding(
                          padding: EdgeInsets.all(4),
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                        )
                      : null,
                ),
                if (!last)
                  Expanded(
                    child: AnimatedContainer(
                      duration: T.enter,
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: done ? color.withValues(alpha: 0.5) : AppColors.line,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedOpacity(
              duration: T.enter,
              opacity: done ? 1 : (active ? 0.7 : 0.35),
              child: AnimatedSlide(
                duration: T.enter,
                curve: T.ease,
                offset: done ? Offset.zero : const Offset(0, 0.15),
                child: Container(
                  padding: const EdgeInsets.only(top: 2, bottom: 14),
                  decoration: BoxDecoration(
                    border: last ? null : const Border(bottom: BorderSide(color: Color(0xFFEFF5EF))),
                  ),
                  margin: EdgeInsets.only(bottom: last ? 0 : 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10.5,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w800,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        done ? step.text : 'Memeriksa…',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: done && step.tone != _Tone.good ? color : AppColors.ink,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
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

/// Segel Taksu yang turun dan mengendap seperti cap, dengan cahaya warna putusan.
class _SealStamp extends StatelessWidget {
  final bool visible;
  final Color color;
  final String verdict;
  final String verdictLabel;
  final String summary;
  final Widget seal;

  const _SealStamp({
    required this.visible,
    required this.color,
    required this.verdict,
    required this.verdictLabel,
    required this.summary,
    required this.seal,
  });

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: visible ? 1 : 0),
      duration: still ? Duration.zero : const Duration(milliseconds: 560),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: (1 - t) * -0.07,
          child: Transform.scale(scale: 1.12 - 0.12 * t, child: child),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 40, spreadRadius: 6)],
            ),
            child: visible ? seal : const SizedBox(width: 148, height: 148),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(30)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(verdictIcon(verdict), color: Colors.white, size: 18),
                const SizedBox(width: 6),
                Text(
                  verdictLabel,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              summary,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.92), height: 1.45, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  final VoidCallback? onTap;

  const _Shutter({this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Foto kemasan dan periksa',
      child: Pressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(44),
        child: Container(
          width: 80,
          height: 80,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: enabled ? AppColors.primary : AppColors.line, width: 3),
          ),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: enabled ? AppColors.primary : AppColors.line,
              boxShadow: enabled ? T.shadow(2) : null,
            ),
            child: const Icon(Icons.photo_camera, color: Colors.white, size: 30),
          ),
        ),
      ),
    );
  }
}

class _DockSideButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _DockSideButton({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = onTap == null ? AppColors.line : AppColors.primaryDark;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: onTap == null ? const Color(0xFFF2F4F2) : AppColors.mint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _SampleChip extends StatelessWidget {
  final J sample;
  final VoidCallback onTap;

  const _SampleChip({required this.sample, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = switch (sample.str('tone')) {
      'safe' => AppColors.safe,
      'danger' => AppColors.danger,
      _ => AppColors.caution,
    };
    return Pressable(
      semanticLabel: 'Coba contoh ${sample.str('title')}: ${sample.str('hint')}',
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(sample.str('title'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

/// Bingkai bidik bersudut emas dengan garis baca yang menyapu pelan.
class _Viewfinder extends StatelessWidget {
  final AnimationController sweep;
  final double height;
  final Uint8List? photo;
  final bool busy;
  final String? hint;
  final String? title;

  const _Viewfinder({required this.sweep, required this.height, this.photo, this.busy = false, this.hint, this.title});

  @override
  Widget build(BuildContext context) {
    final width = height * 0.78;
    return SizedBox(
      width: width,
      height: height,
      child: AnimatedBuilder(
        animation: sweep,
        builder: (context, _) {
          final t = busy ? sweep.value : T.ease.transform(sweep.value);
          return Stack(
            children: [
              Positioned.fill(
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: photo == null ? Colors.white.withValues(alpha: 0.07) : Colors.black,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: photo != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(photo!, fit: BoxFit.cover, semanticLabel: 'Foto kemasan yang dipindai'),
                            // Bagian yang sudah "terbaca" diberi rona hijau.
                            Align(
                              alignment: Alignment.topCenter,
                              child: FractionallySizedBox(
                                heightFactor: t.clamp(0.0, 1.0),
                                widthFactor: 1,
                                child: Container(color: AppColors.primary.withValues(alpha: 0.18)),
                              ),
                            ),
                          ],
                        )
                      : Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                height: height * 0.34,
                                child: Opacity(
                                  opacity: 0.9,
                                  child: Image.asset(Img.illProduk, excludeFromSemantics: true),
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (title != null)
                                Text(
                                  title!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                )
                              else if (hint != null)
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Text(
                                    hint!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xE6FFFFFF),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(painter: _CornerPainter(pulse: busy ? 0 : t)),
              ),
              Positioned(
                top: 14 + (height - 32) * t,
                left: 20,
                right: 20,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: [
                      BoxShadow(color: AppColors.gold.withValues(alpha: 0.85), blurRadius: 16, spreadRadius: 2),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final double pulse;

  _CornerPainter({required this.pulse});

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = AppColors.gold
      ..strokeWidth = 4.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final inset = 2.0 + 3 * pulse;
    const l = 30.0, r = 14.0;
    final rect = Rect.fromLTRB(inset, inset, s.width - inset, s.height - inset);
    final path = Path()
      // kiri atas
      ..moveTo(rect.left, rect.top + l)
      ..lineTo(rect.left, rect.top + r)
      ..arcToPoint(Offset(rect.left + r, rect.top), radius: const Radius.circular(r))
      ..lineTo(rect.left + l, rect.top)
      // kanan atas
      ..moveTo(rect.right - l, rect.top)
      ..lineTo(rect.right - r, rect.top)
      ..arcToPoint(Offset(rect.right, rect.top + r), radius: const Radius.circular(r))
      ..lineTo(rect.right, rect.top + l)
      // kanan bawah
      ..moveTo(rect.right, rect.bottom - l)
      ..lineTo(rect.right, rect.bottom - r)
      ..arcToPoint(Offset(rect.right - r, rect.bottom), radius: const Radius.circular(r))
      ..lineTo(rect.right - l, rect.bottom)
      // kiri bawah
      ..moveTo(rect.left + l, rect.bottom)
      ..lineTo(rect.left + r, rect.bottom)
      ..arcToPoint(Offset(rect.left, rect.bottom - r), radius: const Radius.circular(r))
      ..lineTo(rect.left, rect.bottom - l);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_CornerPainter old) => old.pulse != pulse;
}
