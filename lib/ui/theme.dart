import 'package:flutter/material.dart';

/// Shifa palette: warm bone paper, deep green ink, lime highlight.
class C {
  static const bg = Color(0xFFF6F3EC);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFF1EDE3);
  static const ink = Color(0xFF0F211B);
  static const inkSoft = Color(0xFF5F6D65);
  static const inkFaint = Color(0xFF9AA49D);
  static const primary = Color(0xFF0B6B4F);
  static const primaryDark = Color(0xFF074B38);
  static const primarySoft = Color(0xFFE3F0E9);
  static const accent = Color(0xFFCDEB6B);
  static const accentSoft = Color(0xFFF0F7D8);
  static const line = Color(0xFFE4DFD3);
  static const danger = Color(0xFFB4442F);
  static const dangerSoft = Color(0xFFF7E6E1);
  static const amber = Color(0xFFB57A16);
  static const amberSoft = Color(0xFFF8EEDA);
  static const blue = Color(0xFF2B6CB0);
  static const blueSoft = Color(0xFFE4EDF7);
}

class Txt {
  static const display = TextStyle(
    fontFamily: 'ElMessiri',
    fontSize: 30,
    height: 1.2,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
    color: C.ink,
  );

  static const h1 = TextStyle(
    fontFamily: 'ElMessiri',
    fontSize: 23,
    height: 1.25,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
    color: C.ink,
  );

  static const h2 = TextStyle(
    fontFamily: 'ElMessiri',
    fontSize: 18,
    height: 1.3,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    color: C.ink,
  );

  static const h3 = TextStyle(
    fontFamily: 'ElMessiri',
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    color: C.ink,
  );

  static const body = TextStyle(
    fontFamily: 'PlexArabic',
    fontSize: 14,
    height: 1.55,
    color: C.ink,
  );

  static const bodySoft = TextStyle(
    fontFamily: 'PlexArabic',
    fontSize: 14,
    height: 1.55,
    color: C.inkSoft,
  );

  static const small = TextStyle(
    fontFamily: 'PlexArabic',
    fontSize: 12.5,
    height: 1.45,
    color: C.inkSoft,
  );

  static const label = TextStyle(
    fontFamily: 'PlexArabic',
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: C.inkSoft,
    letterSpacing: 0.2,
  );

  static const money = TextStyle(
    fontFamily: 'ElMessiri',
    fontSize: 20,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
    color: C.ink,
  );
}

class AppTheme {
  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'PlexArabic',
      scaffoldBackgroundColor: C.bg,
      colorScheme: const ColorScheme.light(
        primary: C.primary,
        onPrimary: Colors.white,
        secondary: C.accent,
        onSecondary: C.ink,
        surface: C.surface,
        onSurface: C.ink,
        error: C.danger,
      ),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: 'PlexArabic',
        bodyColor: C.ink,
        displayColor: C.ink,
      ),
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: const DividerThemeData(color: C.line, thickness: 1, space: 1),
      appBarTheme: const AppBarTheme(
        backgroundColor: C.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: Txt.h1,
        iconTheme: IconThemeData(color: C.ink),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: C.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          textStyle: const TextStyle(
            fontFamily: 'PlexArabic',
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: C.ink,
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: C.line),
          textStyle: const TextStyle(
            fontFamily: 'PlexArabic',
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: C.primary,
          textStyle: const TextStyle(
            fontFamily: 'PlexArabic',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: C.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: Txt.bodySoft.copyWith(color: C.inkFaint),
        labelStyle: Txt.bodySoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: C.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: C.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: C.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: C.danger),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: C.ink,
        contentTextStyle: Txt.body.copyWith(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: C.bg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: C.bg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: Txt.h2,
        contentTextStyle: Txt.bodySoft,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.primary),
      chipTheme: ChipThemeData(
        backgroundColor: C.surfaceAlt,
        selectedColor: C.primary,
        labelStyle: Txt.small.copyWith(color: C.ink),
        side: const BorderSide(color: C.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
