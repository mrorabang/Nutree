import 'package:flutter/material.dart';

class NutreeColors {
  static const background = Color(0xFFF6F5F0);
  static const card = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFEFECE5);
  static const surfaceSoft = Color(0xFFF2EFE8);
  static const border = Color(0xFFE7E3DA);

  static const ink = Color(0xFF2D2926);
  static const inkSecondary = Color(0xFF5C5652);
  static const inkMuted = Color(0xFF8C857E);

  static const forest = Color(0xFF1F4E3D);
  static const forestDark = Color(0xFF173D2F);
  static const teal = Color(0xFF168372);
  static const tealSoft = Color(0xFFE5F3F0);

  static const protein = Color(0xFFE85A24);
  static const carbs = Color(0xFF168372);
  static const fat = Color(0xFFF0A000);
  static const over = Color(0xFFD97706);

  static const water = Color(0xFFA96776);
  static const waterSoft = Color(0xFFF5ECEE);
  static const waterLight = Color(0xFFEAD7DC);

  static const danger = Color(0xFFDC2626);
}

class NutreeTheme {
  static ThemeData build() {
    const scheme = ColorScheme.light(
      primary: NutreeColors.forest,
      onPrimary: Colors.white,
      primaryContainer: NutreeColors.tealSoft,
      onPrimaryContainer: NutreeColors.forestDark,
      secondary: NutreeColors.teal,
      onSecondary: Colors.white,
      secondaryContainer: NutreeColors.surfaceMuted,
      onSecondaryContainer: NutreeColors.ink,
      surface: NutreeColors.card,
      onSurface: NutreeColors.ink,
      surfaceContainerHighest: NutreeColors.surfaceMuted,
      outline: NutreeColors.border,
      outlineVariant: NutreeColors.border,
      error: NutreeColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: NutreeColors.background,
      fontFamily: 'BeVietnamPro',
      appBarTheme: const AppBarTheme(
        backgroundColor: NutreeColors.background,
        foregroundColor: NutreeColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: NutreeColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: NutreeColors.border, width: 0.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: NutreeColors.forest,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          textStyle: const TextStyle(
            fontFamily: 'BeVietnamPro',
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: NutreeColors.ink,
          side: const BorderSide(color: NutreeColors.border),
          backgroundColor: NutreeColors.card,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: NutreeColors.surfaceSoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: NutreeColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: NutreeColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: NutreeColors.teal, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

BoxDecoration nutreeCardDecoration({Color color = NutreeColors.card, double radius = 24}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: NutreeColors.border, width: 0.8),
    boxShadow: const [
      BoxShadow(
        color: Color(0x0A2D2926),
        blurRadius: 16,
        offset: Offset(0, 4),
      ),
    ],
  );
}
