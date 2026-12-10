import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/assets.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';
import '../../widgets/ui.dart';
import '../../widgets/verification.dart';
import '../auth/login_screen.dart';
import '../konsultasi/practitioners_screen.dart';
import '../user/product_detail_screen.dart';

/// Hasil Cek Dulu: Trust Score + alasan, Cek Aman, alternatif terkurasi, dan jalur ke praktisi.
class CekDuluResultScreen extends StatelessWidget {
  final J initial;

  const CekDuluResultScreen({super.key, required this.initial});

  /// Membuka hasil berdasarkan UUID (dari riwayat).
  static Future<void> openByUuid(BuildContext context, String uuid) async {
    try {
      final res = await api.get('/cek-dulu/result/$uuid');
      if (context.mounted) {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => CekDuluResultScreen(initial: res.obj)));
      }
    } catch (e) {
      if (context.mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = initial.obj('result');
    final alternatives = initial.objList('alternatives');
    final uuid = initial.str('uuid');
    final safety = result.obj('safety');
    final scores = result.obj('scores');
    final verdict = result.str('verdict', 'belum_terverifikasi');
    final color = verdictColor(verdict);
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: CurvedBatikHeader(
              bottomRadius: 32,
              child: Padding(
                padding: EdgeInsets.fromLTRB(8, top + 4, 16, 24),
                child: Column(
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
                            'Hasil Cek Dulu',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: TrustSeal(
                        score: result.dbl('trust_score'),
                        l: scores.dbl('L'),
                        k: scores.dbl('K'),
                        p: scores.dbl('P'),
                        size: 168,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(verdictIcon(verdict), color: color, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            result.str('verdict_label', verdictLabels[verdict] ?? ''),
                            style: TextStyle(color: color, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      header: true,
                      child: Text(
                        initial.str('product_name', 'Produk'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        result.str('summary'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.92), height: 1.4, fontSize: 13.5),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${tanggalJam(initial.date('created_at'))} · ${initial.str('extraction_method') == 'ai' ? 'dari foto kemasan' : 'isian manual'}',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                if (!safety.isEmpty && safety.objList('conditions').isNotEmpty) ...[
                  Reveal(child: SafetyPanel(safety: safety)),
                  const SizedBox(height: 12),
                ],
                if (safety.boolean('needs_practitioner') || verdict != 'terverifikasi')
                  Reveal(
                    index: 1,
                    child: Pressable(
                      onTap: () async {
                        if (!await requireLogin(context, reason: 'Masuk untuk mengajukan jadwal konsultasi.')) return;
                        if (context.mounted) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => PractitionersScreen(verificationUuid: uuid)),
                          );
                        }
                      },
                      semanticLabel: 'Tanyakan ke praktisi',
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(T.rCard)),
                        child: Row(
                          children: [
                            Image.asset(Img.illKonsultasi, width: 64, height: 64, excludeFromSemantics: true),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Tanyakan ke praktisi', style: T.heading),
                                  SizedBox(height: 2),
                                  Text(
                                    'Ringkasan hasil ini ikut terkirim, jadi kamu tidak perlu mengulang cerita.',
                                    style: T.caption,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right, color: AppColors.primaryDark),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (alternatives.isNotEmpty) ...[
                  const SectionHeader(
                    'Alternatif terkurasi yang lebih aman',
                    subtitle: 'Terverifikasi dan tanpa bahan berstatus Hindari/Hati-hati untukmu',
                    padding: EdgeInsets.fromLTRB(0, 20, 0, 10),
                  ),
                  SizedBox(
                    height: 282,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: alternatives.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, i) => SizedBox(
                        width: 168,
                        child: ProductCard(
                          product: alternatives[i],
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: alternatives[i].str('slug'))),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const SectionHeader('Rincian pemeriksaan', padding: EdgeInsets.fromLTRB(0, 20, 0, 10)),
                VerificationReport(result: result, showFields: true, showSafety: false, showHeader: false),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _report(context, uuid),
                        icon: const Icon(Icons.flag_outlined),
                        label: const Text('Laporkan'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.document_scanner_outlined),
                        label: const Text('Cek lagi'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _report(BuildContext context, String uuid) async {
    if (!await requireLogin(context, reason: 'Masuk untuk mengirim laporan ke kurator.')) return;
    if (!context.mounted) return;
    final text = await promptText(
      context,
      'Laporkan ke kurator',
      hint: 'Mis. NIE salah terbaca, komposisi kurang, atau data keamanan keliru',
      required: true,
    );
    if (text == null || text.isEmpty) return;
    try {
      final res = await api.post('/feedback', {'type': 'feedback', 'message': text, 'verification_uuid': uuid});
      if (context.mounted) showSnack(context, res.message);
    } catch (e) {
      if (context.mounted) showSnack(context, errorText(e), error: true);
    }
  }
}
