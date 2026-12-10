import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/json.dart';
import '../core/theme.dart';
import 'common.dart';
import 'ui.dart';

// ===================== Warna & label status =====================

Color verdictColor(String verdict) {
  switch (verdict) {
    case 'terverifikasi':
      return AppColors.safe;
    case 'perlu_ditinjau':
      return AppColors.caution;
    case 'berisiko':
      return AppColors.danger;
    default:
      return AppColors.unknown;
  }
}

IconData verdictIcon(String verdict) {
  switch (verdict) {
    case 'terverifikasi':
      return Icons.verified;
    case 'perlu_ditinjau':
      return Icons.rate_review_outlined;
    case 'berisiko':
      return Icons.dangerous_outlined;
    default:
      return Icons.help_outline;
  }
}

const verdictLabels = {
  'terverifikasi': 'Terverifikasi',
  'perlu_ditinjau': 'Perlu ditinjau',
  'belum_terverifikasi': 'Belum terverifikasi',
  'berisiko': 'Berisiko',
};

Color safetyColor(String? status) {
  switch (status) {
    case 'hindari':
      return AppColors.danger;
    case 'hati_hati':
      return AppColors.caution;
    case 'umumnya_aman':
      return AppColors.safe;
    default:
      return AppColors.unknown;
  }
}

IconData safetyIcon(String? status) {
  switch (status) {
    case 'hindari':
      return Icons.block;
    case 'hati_hati':
      return Icons.warning_amber_rounded;
    case 'umumnya_aman':
      return Icons.check_circle_outline;
    default:
      return Icons.help_outline;
  }
}

const safetyLabels = {
  'hindari': 'Hindari',
  'hati_hati': 'Hati-hati',
  'umumnya_aman': 'Umumnya aman',
  'belum_ada_data': 'Belum ada data',
};

Color trustColor(double? score) {
  if (score == null) return AppColors.unknown;
  if (score >= 0.8) return AppColors.safe;
  if (score >= 0.6) return AppColors.caution;
  return AppColors.danger;
}

// ===================== Komponen kecil =====================

/// Lencana Trust Score untuk kartu produk.
class TrustBadge extends StatelessWidget {
  final double? score;
  final String verdict;
  final bool compact;

  const TrustBadge({super.key, required this.score, required this.verdict, this.compact = false});

  @override
  Widget build(BuildContext context) {
    if (score == null) {
      return StatusPill(
        verdictLabels[verdict] ?? 'Belum terverifikasi',
        color: verdictColor(verdict),
        icon: verdictIcon(verdict),
      );
    }
    final color = trustColor(score);
    return StatusPill(
      compact ? 'TS ${skor100(score)}' : 'Trust Score ${skor100(score)}',
      color: color,
      icon: Icons.verified_user_outlined,
    );
  }
}

/// SIGNATURE — Segel Taksu: cincin L, K, P terisi berurutan lalu angka Trust Score menetap,
/// seperti cap yang ditekan ke daun lontar.
class TrustSeal extends StatefulWidget {
  final double? score;
  final double? l;
  final double? k;
  final double? p;
  final double size;
  final bool animate;

  const TrustSeal({super.key, required this.score, this.l, this.k, this.p, this.size = 132, this.animate = true});

  @override
  State<TrustSeal> createState() => _TrustSealState();
}

class _TrustSealState extends State<TrustSeal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: T.seal);

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _c.forward();
    } else {
      _c.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context) && _c.value < 1) _c.value = 1;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = trustColor(widget.score);
    return Semantics(
      label: widget.score == null
          ? 'Trust Score tidak diberikan, izin edar belum terverifikasi'
          : 'Trust Score ${skor100(widget.score)} dari 100',
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          double seg(double start) => T.ease.transform(((t - start) / 0.45).clamp(0.0, 1.0));
          final settle = T.ease.transform(((t - 0.55) / 0.45).clamp(0.0, 1.0));
          final shown = widget.score == null ? null : (widget.score! * 100 * settle).round();
          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _SealPainter(
                values: [widget.l, widget.k, widget.p],
                progress: [seg(0), seg(0.15), seg(0.3)],
                color: color,
                unverified: widget.score == null,
              ),
              child: Center(
                child: Transform.scale(
                  scale: 0.9 + 0.1 * settle,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.score == null ? Icons.help_outline : Icons.eco,
                        size: widget.size * 0.13,
                        color: color,
                      ),
                      Text(
                        shown == null ? '?' : '$shown',
                        style: TextStyle(
                          fontSize: widget.size * 0.27,
                          fontWeight: FontWeight.w900,
                          height: 1,
                          letterSpacing: -1,
                          color: color,
                        ),
                      ),
                      Text(
                        'TRUST SCORE',
                        style: TextStyle(
                          fontSize: widget.size * 0.07,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: AppColors.muted,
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
    );
  }
}

class _SealPainter extends CustomPainter {
  final List<double?> values;
  final List<double> progress;
  final Color color;
  final bool unverified;

  _SealPainter({required this.values, required this.progress, required this.color, required this.unverified});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final stroke = size.width * 0.055;
    // Gerigi segel
    final teeth = Paint()..color = color.withValues(alpha: 0.08);
    final r0 = size.width / 2;
    final path = Path();
    const n = 36;
    for (var i = 0; i <= n * 2; i++) {
      final a = i * math.pi / n;
      final r = i.isEven ? r0 : r0 * 0.94;
      final pt = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path..close(), teeth);

    for (var i = 0; i < 3; i++) {
      final radius = r0 * (0.8 - i * 0.12);
      final rect = Rect.fromCircle(center: c, radius: radius);
      final track = Paint()
        ..color = AppColors.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke;
      canvas.drawArc(rect, 0, math.pi * 2, false, track);
      final v = unverified && i == 0 ? 0.0 : (values[i] ?? 0);
      final arc = Paint()
        ..color = i == 0 ? color : color.withValues(alpha: 0.75 - i * 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      final sweep = math.pi * 2 * v * progress[i];
      if (sweep > 0.001) canvas.drawArc(rect, -math.pi / 2, sweep, false, arc);
    }
  }

  @override
  bool shouldRepaint(_SealPainter old) => true;
}

class _ScoreBar extends StatelessWidget {
  final String code;
  final String label;
  final double? value;
  final double? weight;

  const _ScoreBar(this.code, this.label, this.value, this.weight);

  @override
  Widget build(BuildContext context) {
    final color = value == null ? AppColors.unknown : trustColor(value);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Text(
              code,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5))),
                    Text(
                      value == null ? 'tidak dinilai' : '${skor100(value)}/100',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: value ?? 0,
                    minHeight: 6,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
                if (weight != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'bobot ${(weight! * 100).round()}%',
                      style: const TextStyle(fontSize: 10.5, color: Colors.black45),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== Laporan verifikasi Cek Dulu =====================

/// Laporan lengkap hasil verifikator Cek Dulu. Dipakai di semua titik ekosistem:
/// hasil pindai pengguna, halaman produk, panel UMKM, dan antrean kurasi admin.
class VerificationReport extends StatelessWidget {
  final J result;
  final bool showSafety;
  final bool showFields;

  /// false bila layar sudah menampilkan segel & vonis sendiri (mis. hasil Cek Dulu).
  final bool showHeader;

  const VerificationReport({
    super.key,
    required this.result,
    this.showSafety = true,
    this.showFields = false,
    this.showHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    final verdict = result.str('verdict', 'belum_terverifikasi');
    final scores = result.obj('scores');
    final weights = result.obj('weights');
    final legality = result.obj('legality');
    final claims = result.obj('claims');
    final labeling = result.obj('labeling');
    final herbs = result.obj('herbs');
    final ts = result.dbl('trust_score');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader) ...[
          VerdictBanner(result: result),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TrustSeal(score: ts, l: scores.dbl('L'), k: scores.dbl('K'), p: scores.dbl('P'), size: 120),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        _ScoreBar('L', 'Legalitas izin edar', scores.dbl('L'), weights.dbl('legality')),
                        _ScoreBar('K', 'Kesesuaian klaim', scores.dbl('K'), weights.dbl('claims')),
                        _ScoreBar('P', 'Kelengkapan penandaan', scores.dbl('P'), weights.dbl('labeling')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (ts == null && verdict == 'belum_terverifikasi')
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: InfoBox(
              'Trust Score tidak diberikan karena izin edar belum dapat diverifikasi. Analisis klaim dan Cek Aman tetap ditampilkan.',
              icon: Icons.info_outline,
            ),
          ),
        const SizedBox(height: 12),
        _Section(
          icon: Icons.gavel_outlined,
          title: 'L · Legalitas',
          children: [
            if (legality.obj('nie').strOrNull('normalized') != null)
              KeyValue('Nomor izin edar', legality.obj('nie').str('normalized')),
            if (!legality.obj('registry').isEmpty) ...[
              KeyValue('Nama terdaftar', legality.obj('registry').str('product_name')),
              KeyValue('Pendaftar', legality.obj('registry').str('manufacturer')),
            ],
            ...legality.strList('reasons').map((r) => _Bullet(r)),
            if (verdict == 'belum_terverifikasi' || verdict == 'berisiko')
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => openUrl(context, result.str('cek_bpom_url', 'https://cekbpom.pom.go.id/')),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Periksa di Cek BPOM (resmi)'),
                ),
              ),
          ],
        ),
        _Section(
          icon: Icons.campaign_outlined,
          title: 'K · Klaim khasiat',
          children: [
            ...claims.strList('reasons').map((r) => _Bullet(r)),
            ...claims.objList('flags').map((f) => _ClaimFlag(f)),
          ],
        ),
        _Section(
          icon: Icons.label_outline,
          title: 'P · Penandaan',
          children: [
            ...labeling.strList('reasons').map((r) => _Bullet(r)),
            if (labeling.objList('missing').isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: labeling
                    .objList('missing')
                    .map((m) => StatusPill(m.str('label'), color: AppColors.caution, icon: Icons.close))
                    .toList(),
              ),
          ],
        ),
        if (herbs.objList('matched').isNotEmpty || herbs.strList('unmatched').isNotEmpty)
          _Section(
            icon: Icons.eco_outlined,
            title: 'Komposisi dikenali',
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ...herbs.objList('matched').map((h) => StatusPill(h.str('name'), color: AppColors.primary)),
                  ...herbs
                      .strList('unmatched')
                      .map((u) => StatusPill(u, color: AppColors.unknown, icon: Icons.help_outline)),
                ],
              ),
              if (herbs.strList('unmatched').isNotEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Abu-abu: bahan belum ada di basis pengetahuan.',
                    style: TextStyle(fontSize: 11.5, color: Colors.black54),
                  ),
                ),
            ],
          ),
        if (result.strOrNull('evidence_label') != null)
          _Section(
            icon: Icons.science_outlined,
            title: 'Tingkat pembuktian',
            children: [
              _Bullet(result.str('evidence_label')),
              const _Bullet('Ditampilkan sebagai informasi, tidak mengurangi skor.'),
            ],
          ),
        if (showSafety && !result.obj('safety').isEmpty) ...[
          const SizedBox(height: 4),
          SafetyPanel(safety: result.obj('safety')),
        ],
        if (showFields) _FieldsSection(fields: result.obj('fields')),
        if (result.strOrNull('disclaimer') != null) ...[
          const SizedBox(height: 12),
          InfoBox(result.str('disclaimer'), icon: Icons.shield_outlined),
        ],
      ],
    );
  }
}

class VerdictBanner extends StatelessWidget {
  final J result;

  const VerdictBanner({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final verdict = result.str('verdict', 'belum_terverifikasi');
    final color = verdictColor(verdict);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(verdictIcon(verdict), color: color, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.str('verdict_label', verdictLabels[verdict] ?? verdict),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color),
                ),
                if (result.strOrNull('summary') != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(result.str('summary'), style: const TextStyle(fontSize: 12.5, height: 1.35)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Hasil Cek Aman per kondisi.
class SafetyPanel extends StatelessWidget {
  final J safety;
  final VoidCallback? onEditConditions;

  const SafetyPanel({super.key, required this.safety, this.onEditConditions});

  @override
  Widget build(BuildContext context) {
    final conditions = safety.objList('conditions');
    final overall = safety.strOrNull('overall');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.health_and_safety_outlined, color: AppColors.primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Cek Aman', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                if (overall != null)
                  StatusPill(safetyLabels[overall] ?? overall, color: safetyColor(overall), icon: safetyIcon(overall)),
              ],
            ),
            const SizedBox(height: 8),
            if (conditions.isEmpty)
              Text(
                'Pilih kondisi Anda (mis. hamil, minum obat pengencer darah) untuk melihat keamanan komposisi.',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
              ),
            ...conditions.map((c) => _ConditionTile(c)),
            if (safety.strOrNull('route_note') != null)
              Padding(padding: const EdgeInsets.only(top: 8), child: InfoBox(safety.str('route_note'))),
            if (safety.boolean('has_draft'))
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: InfoBox(
                  'Sebagian data keamanan berstatus DRAF dan menunggu validasi tenaga farmasi.',
                  icon: Icons.edit_note,
                  color: AppColors.caution,
                ),
              ),
            if (safety.boolean('needs_practitioner'))
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: InfoBox(
                  'Untuk status Hindari, Hati-hati, atau Belum ada data, keputusan sebaiknya diambil bersama praktisi atau apoteker.',
                  icon: Icons.support_agent,
                  color: AppColors.primary,
                ),
              ),
            if (onEditConditions != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onEditConditions,
                  icon: const Icon(Icons.tune, size: 16),
                  label: const Text('Ubah kondisi'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ConditionTile extends StatelessWidget {
  final J c;

  const _ConditionTile(this.c);

  @override
  Widget build(BuildContext context) {
    final status = c.str('status');
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(left: 8, bottom: 8),
        leading: Icon(safetyIcon(status), color: safetyColor(status)),
        title: Text(c.str('condition_name'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        subtitle: Text(
          c.str('status_label', safetyLabels[status] ?? status),
          style: TextStyle(color: safetyColor(status), fontSize: 12),
        ),
        children: c.objList('items').map((i) {
          final s = i.str('status');
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(safetyIcon(s), size: 16, color: safetyColor(s)),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i.str('herb_name')} — ${i.str('status_label', safetyLabels[s] ?? s)}'
                        '${i.boolean('is_draft') ? ' (draf)' : ''}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      if (i.strOrNull('note') != null) Text(i.str('note'), style: const TextStyle(fontSize: 12)),
                      Text(
                        i.strOrNull('source') != null
                            ? 'Sumber: ${i.str('source')}'
                            : 'Belum ada rujukan di basis pengetahuan.',
                        style: const TextStyle(fontSize: 11, color: Colors.black54, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;

  const _Section({required this.icon, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;

  const _Bullet(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  ', style: TextStyle(color: AppColors.primary)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, height: 1.35))),
        ],
      ),
    );
  }
}

class _ClaimFlag extends StatelessWidget {
  final J flag;

  const _ClaimFlag(this.flag);

  @override
  Widget build(BuildContext context) {
    final sev = flag.str('severity');
    final color = sev == 'tinggi' ? AppColors.danger : (sev == 'sedang' ? AppColors.caution : AppColors.unknown);
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Klaim perlu ditinjau: "${flag.str('phrase')}" · $sev',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: color),
          ),
          const SizedBox(height: 2),
          Text(flag.str('message'), style: const TextStyle(fontSize: 12)),
          if (flag.strOrNull('reference') != null)
            Text(flag.str('reference'), style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
      ),
    );
  }
}

class _FieldsSection extends StatelessWidget {
  final J fields;

  const _FieldsSection({required this.fields});

  @override
  Widget build(BuildContext context) {
    if (fields.isEmpty) return const SizedBox.shrink();
    final comp = fields['composition'];
    return _Section(
      icon: Icons.description_outlined,
      title: 'Data label yang diperiksa',
      children: [
        KeyValue('Nama', fields.str('name')),
        KeyValue('NIE', fields.str('nie')),
        KeyValue('Kategori', productTypeLabels[fields.str('product_type')] ?? '-'),
        KeyValue('Komposisi', comp is List ? comp.join(', ') : fields.str('composition')),
        KeyValue('Klaim', fields.str('claims')),
        KeyValue('Produsen', fields.str('manufacturer')),
        KeyValue('Netto', fields.str('netto')),
        KeyValue('Kedaluwarsa', fields.str('expiry')),
        KeyValue('No. bets', fields.str('batch')),
      ],
    );
  }
}
