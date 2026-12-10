import 'package:flutter/material.dart';

/// Palet Taksu Usada (dipertahankan dari desain tim).
class AppColors {
  static const primary = Color(0xFF4F7942);
  static const primaryDark = Color(0xFF2E5233);
  static const sage = Color(0xFF86A789);
  static const cream = Color(0xFFF8FDF8);
  static const mint = Color(0xFFE8F5E9);
  static const gold = Color(0xFFC9A227);
  static const ink = Color(0xFF1F2A20);
  static const muted = Color(0xFF5F6B60);
  static const line = Color(0xFFDCE8DC);

  // Status verifikasi & keamanan
  static const safe = Color(0xFF2E7D32);
  static const caution = Color(0xFFEF8F00);
  static const danger = Color(0xFFC62828);
  static const unknown = Color(0xFF607D8B);
}

/// Token ruang, radius, bayangan, dan gerak.
class T {
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double rCard = 20, rControl = 14;

  static const Duration fast = Duration(milliseconds: 220);
  static const Duration enter = Duration(milliseconds: 380);
  static const Duration seal = Duration(milliseconds: 1200);
  static const Curve ease = Curves.easeOutCubic;

  static List<BoxShadow> shadow([double strength = 1]) => [
    BoxShadow(
      color: AppColors.primaryDark.withValues(alpha: 0.08 * strength),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  static const display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w900,
    letterSpacing: -0.6,
    height: 1.1,
    color: AppColors.ink,
  );
  static const title = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.3,
    height: 1.2,
    color: AppColors.ink,
  );
  static const heading = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
    color: AppColors.ink,
  );
  static const body = TextStyle(fontSize: 14.5, height: 1.45, color: AppColors.ink);
  static const caption = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.muted);
  static const price = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w900,
    color: AppColors.primaryDark,
    letterSpacing: -0.2,
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    secondary: AppColors.sage,
    surface: Colors.white,
  );

  final controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(T.rControl));

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Satoshi',
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.cream,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.primaryDark,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Satoshi',
        color: AppColors.ink,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(T.rCard),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(T.rControl)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(T.rControl),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(T.rControl),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      labelStyle: const TextStyle(color: AppColors.muted),
      hintStyle: const TextStyle(color: AppColors.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 50),
        shape: controlShape,
        textStyle: const TextStyle(fontFamily: 'Satoshi', fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 50),
        shape: controlShape,
        foregroundColor: AppColors.primaryDark,
        side: const BorderSide(color: AppColors.sage),
        textStyle: const TextStyle(fontFamily: 'Satoshi', fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontFamily: 'Satoshi', fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: AppColors.mint,
      labelStyle: TextStyle(fontFamily: 'Satoshi', fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.ink),
      checkmarkColor: AppColors.primaryDark,
      side: BorderSide(color: AppColors.line),
      shape: StadiumBorder(),
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.mint,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 66,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Satoshi',
          fontSize: 11.5,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? AppColors.primaryDark : AppColors.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? AppColors.primaryDark : AppColors.muted),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(T.rControl)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.primary),
  );
}
