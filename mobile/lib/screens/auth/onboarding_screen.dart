import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/assets.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';

/// Pengenalan 3 layar, tampil sekali pada pembukaan pertama.
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;

  const OnboardingScreen({super.key, required this.onDone});

  static const prefKey = 'onboarding_done_v2';

  static Future<bool> shouldShow() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(prefKey) ?? false);
  }

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Slide {
  final String image;
  final String title;
  final String text;

  const _Slide(this.image, this.title, this.text);
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _page = 0;

  static const _slides = [
    _Slide(
      Img.illLumpang,
      'Periksa dulu',
      'Foto kemasan herbal dari mana saja. Lihat izin edar, klaim, dan kelengkapan labelnya.',
    ),
    _Slide(Img.illDemam, 'Aman untukmu', 'Hamil, menyusui, atau minum obat rutin? Cek Aman mencocokkan setiap bahan.'),
    _Slide(
      Img.illProduk,
      'Pilih yang terkurasi',
      'Belanja produk UMKM Bali yang lolos Cek Dulu, atau tanya praktisi terverifikasi.',
    ),
  ];

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(OnboardingScreen.prefKey, true);
    widget.onDone();
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _slides.length - 1;
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  Image.asset(Img.logo, height: 36, semanticLabel: 'Taksu Usada'),
                  const SizedBox(width: 8),
                  const Text(
                    'Taksu Usada',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: AppColors.primaryDark),
                  ),
                  const Spacer(),
                  TextButton(onPressed: _finish, child: const Text('Lewati')),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final s = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 270,
                                height: 270,
                                decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
                              ),
                              const Positioned(
                                top: 10,
                                right: 0,
                                child: LeafSprig(size: 110, color: Color(0x334F7942), angle: 0.5),
                              ),
                              Image.asset(s.image, height: 240, excludeFromSemantics: true),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Column(
                            children: [
                              Text(s.title, textAlign: TextAlign.center, style: T.display),
                              const SizedBox(height: 10),
                              Text(
                                s.text,
                                textAlign: TextAlign.center,
                                style: T.body.copyWith(color: AppColors.muted, fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Row(
                children: [
                  Row(
                    children: List.generate(_slides.length, (i) {
                      final active = i == _page;
                      return AnimatedContainer(
                        duration: T.fast,
                        margin: const EdgeInsets.only(right: 6),
                        width: active ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? AppColors.primary : AppColors.sage.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () {
                      if (last) {
                        _finish();
                      } else {
                        _pc.nextPage(duration: const Duration(milliseconds: 450), curve: T.ease);
                      }
                    },
                    style: FilledButton.styleFrom(minimumSize: const Size(140, 52)),
                    child: Text(last ? 'Mulai' : 'Lanjut'),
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
