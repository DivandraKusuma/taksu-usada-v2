import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/json.dart';
import '../core/theme.dart';
import '../screens/konsultasi/practitioner_detail_screen.dart';
import '../screens/user/product_detail_screen.dart';
import 'common.dart';
import 'ui.dart';
import 'verification.dart';

/// Ikon untuk topik keluhan (kunci "icon" dari API wellness).
IconData topicIcon(String key) {
  switch (key) {
    case 'pegal':
      return Icons.accessibility_new;
    case 'angin':
      return Icons.air;
    case 'perut':
      return Icons.blur_circular;
    case 'makan':
      return Icons.restaurant;
    case 'haid':
      return Icons.water_drop_outlined;
    case 'kepala':
      return Icons.psychology_alt_outlined;
    case 'tidur':
      return Icons.bedtime_outlined;
    case 'tenggorokan':
      return Icons.record_voice_over_outlined;
    case 'lelah':
      return Icons.battery_charging_full;
    case 'kulit':
      return Icons.spa_outlined;
    default:
      return Icons.healing_outlined;
  }
}

/// Lencana status keamanan Cek Aman (hindari / hati-hati / umumnya aman / belum ada data).
class SafetyBadge extends StatelessWidget {
  final String? status;
  final String? label;
  final bool dense;

  const SafetyBadge({super.key, required this.status, this.label, this.dense = false});

  @override
  Widget build(BuildContext context) {
    final color = status == null ? AppColors.primary : safetyColor(status);
    final text = status == null ? 'Terverifikasi' : (label ?? safetyLabels[status] ?? status!);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 7 : 9, vertical: dense ? 3 : 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status == null ? Icons.verified : safetyIcon(status), size: dense ? 12 : 14, color: color),
          const SizedBox(width: 4),
          Text(
            status == null ? text : (status == 'umumnya_aman' ? 'Aman untukmu' : text),
            style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: dense ? 11 : 12),
          ),
        ],
      ),
    );
  }
}

/// Kartu produk ringkas dengan status keamanan untuk kondisi pengguna.
class WellnessProductTile extends StatelessWidget {
  final J product;
  final double width;

  const WellnessProductTile({super.key, required this.product, this.width = 210});

  @override
  Widget build(BuildContext context) {
    final safety = product.obj('safety');
    final status = safety.strOrNull('overall');
    return SizedBox(
      width: width,
      child: Pressable(
        semanticLabel: product.str('name'),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: product.str('slug', product.str('id')))),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              NetImage(product.strOrNull('image_url'), width: 58, height: 58, radius: 12),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      product.str('name'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, height: 1.2),
                    ),
                    const SizedBox(height: 3),
                    Text(rupiah(product.integer('price')), style: T.price.copyWith(fontSize: 13)),
                    const SizedBox(height: 4),
                    SafetyBadge(status: status, label: safety.strOrNull('overall_label'), dense: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu praktisi mitra singkat; ketuk untuk menjadwalkan konsultasi.
class PractitionerMiniCard extends StatelessWidget {
  final J practitioner;
  final String? verificationUuid;

  const PractitionerMiniCard({super.key, required this.practitioner, this.verificationUuid});

  @override
  Widget build(BuildContext context) {
    final p = practitioner;
    return Pressable(
      semanticLabel: 'Konsultasi dengan ${p.str('name')}',
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PractitionerDetailScreen(practitioner: p, verificationUuid: verificationUuid),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.mint,
              child: Text(
                p.str('name').isEmpty ? '?' : p.str('name').replaceAll(RegExp(r'^(apt\.|dr\.)\s*'), '')[0],
                style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primaryDark),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.str('name'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  Text(
                    '${practitionerTypeLabels[p.str('type')] ?? p.str('title')} · ${p.str('city')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.caption,
                  ),
                ],
              ),
            ),
            Text(rupiah(p.integer('fee')), style: T.price.copyWith(fontSize: 13)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

/// Baris pilihan kondisi kesehatan (Cek Aman) yang dapat diketuk untuk diubah.
class ConditionsChip extends StatelessWidget {
  final List<String> codes;
  final VoidCallback onTap;
  final bool onDark;

  const ConditionsChip({super.key, required this.codes, required this.onTap, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final fg = onDark ? Colors.white : AppColors.primaryDark;
    return Pressable(
      semanticLabel: 'Ubah kondisi kesehatan',
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: onDark ? Colors.white.withValues(alpha: 0.18) : AppColors.mint,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.health_and_safety_outlined, size: 16, color: fg),
            const SizedBox(width: 6),
            Flexible(
              child: codes.isEmpty
                  ? Text(
                      'Atur kondisi kesehatan',
                      style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 12.5),
                    )
                  : DefaultTextStyle(
                      style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 12.5),
                      child: _ConditionLabel(codes: codes),
                    ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.edit_outlined, size: 14, color: fg),
          ],
        ),
      ),
    );
  }
}

class _ConditionLabel extends StatelessWidget {
  final List<String> codes;

  const _ConditionLabel({required this.codes});

  @override
  Widget build(BuildContext context) {
    const short = {
      'antikoagulan': 'Obat pengencer darah',
      'antidiabetes': 'Obat diabetes',
      'antihipertensi': 'Obat darah tinggi',
      'kehamilan': 'Hamil',
      'menyusui': 'Menyusui',
      'gangguan_ginjal': 'Gangguan ginjal',
      'gangguan_hati': 'Gangguan hati',
    };
    return Text(codes.map((c) => short[c] ?? c).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis);
  }
}
