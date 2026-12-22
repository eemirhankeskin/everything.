import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import 'tokens.dart';

class AppText {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle greeting(AppPalette p) => TextStyle(
    fontFamily: 'InterDisplay',
    fontSize: 38,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.4,
    height: 1.05,
    color: p.text,
  );

  static TextStyle pageTitle(AppPalette p) => TextStyle(
    fontFamily: 'InterDisplay',
    fontSize: 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.1,
    height: 1.05,
    color: p.text,
  );

  static TextStyle section(AppPalette p) => TextStyle(
    fontFamily: 'Inter',
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: p.text,
  );

  static TextStyle cardTitle(AppPalette p) => TextStyle(
    fontFamily: 'Inter',
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: p.text,
  );

  static TextStyle label(AppPalette p) => TextStyle(
    fontFamily: 'Inter',
    fontSize: 13.5,
    fontWeight: FontWeight.w500,
    color: p.textDim,
  );

  static TextStyle caption(AppPalette p) => TextStyle(
    fontFamily: 'Inter',
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    color: p.textDim,
  );

  static TextStyle body(AppPalette p) => TextStyle(
    fontFamily: 'Inter',
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: p.text,
  );

  static TextStyle time(AppPalette p) => TextStyle(
    fontFamily: 'Inter',
    fontSize: 13.5,
    fontWeight: FontWeight.w500,
    color: p.textDim,
    fontFeatures: _tabular,
  );

  static TextStyle value(AppPalette p, {Color? color, double size = 28}) =>
      TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        height: 1.1,
        color: color ?? p.text,
        fontFeatures: _tabular,
      );

  static TextStyle eyebrow(AppPalette p) => TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: p.textDim,
    letterSpacing: -0.1,
  );
}

ThemeData buildTheme(AppPalette pal, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: pal.accent,
    onPrimary: pal.onAccent,
    secondary: pal.accent,
    onSecondary: pal.onAccent,
    error: pal.danger,
    onError: Colors.white,
    surface: pal.card,
    onSurface: pal.text,
    surfaceContainerHighest: pal.accentSoft,
    outline: pal.textDim,
    shadow: pal.shadow,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    dividerTheme: DividerThemeData(color: pal.track, thickness: 1, space: 1),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: pal.accent,
      selectionColor: pal.accent.withValues(alpha: 0.25),
      selectionHandleColor: pal.accent,
    ),
    extensions: [pal],
    snackBarTheme: SnackBarThemeData(
      backgroundColor: isDark ? const Color(0xFF2A2F3A) : const Color(0xFF14191F),
      contentTextStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: Colors.white,
      ),
      behavior: SnackBarBehavior.floating,
      // Yüzen alt navigasyon çubuğunun üzerinde kalsın.
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 92),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      modalBarrierColor: Color(0x40141F33),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: pal.sheet,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
  );
}
