import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

/// Screen-export Tailwind tokens translated to native Flutter.
class StitchColors {
  const StitchColors({
    required this.surface,
    required this.low,
    required this.panel,
    required this.high,
    required this.highest,
    required this.text,
    required this.muted,
    required this.outline,
    required this.line,
    required this.primary,
    required this.onPrimary,
    required this.selection,
    required this.onSelection,
    required this.caution,
    required this.cautionPanel,
    required this.onCaution,
    required this.error,
    required this.errorPanel,
    required this.onErrorPanel,
    required this.onError,
  });

  final Color surface, low, panel, high, highest, text, muted, outline, line;
  final Color primary, onPrimary, selection, onSelection;
  final Color caution, cautionPanel, onCaution;
  final Color error, errorPanel, onErrorPanel, onError;

  static const dark = StitchColors(
    surface: Color(0xFF0F1414),
    low: Color(0xFF151A1A),
    panel: Color(0xFF1B2120),
    high: Color(0xFF232929),
    highest: Color(0xFF2C3333),
    text: Color(0xFFDEE3E3),
    muted: Color(0xFFA7ACAC),
    outline: Color(0xFF727B7B),
    line: Color(0xFF2C3535),
    primary: Color(0xFF69D7D7),
    onPrimary: Color(0xFF003737),
    selection: Color(0xFF184E4E),
    onSelection: Color(0xFFB2F0F0),
    caution: Color(0xFFE5A93B),
    cautionPanel: Color(0xFF3B2906),
    onCaution: Color(0xFFF7D186),
    error: Color(0xFFE5484D),
    errorPanel: Color(0xFF4A1416),
    onErrorPanel: Color(0xFFFFD6D7),
    onError: Color(0xFF181818),
  );

  // The supplied designs are dark. Retain the existing Light and Auto settings.
  static const light = StitchColors(
    surface: Color(0xFFF4F8F8),
    low: Color(0xFFF9FBFB),
    panel: Color(0xFFEAF0F0),
    high: Color(0xFFDFE8E8),
    highest: Color(0xFFD2DEDE),
    text: Color(0xFF172525),
    muted: Color(0xFF455757),
    outline: Color(0xFF5F7474),
    line: Color(0xFFBDCCCC),
    primary: Color(0xFF006666),
    onPrimary: Colors.white,
    selection: Color(0xFFC7EAEA),
    onSelection: Color(0xFF003737),
    caution: Color(0xFF7D5208),
    cautionPanel: Color(0xFFFFE9BC),
    onCaution: Color(0xFF5B3A00),
    error: Color(0xFFA32631),
    errorPanel: Color(0xFFFCE3E5),
    onErrorPanel: Color(0xFF781C26),
    onError: Colors.white,
  );

  static StitchColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

abstract final class StitchSpace {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0;
  static const page = 20.0, touch = 48.0, width = 390.0;
  static const smallRadius = 8.0,
      radius = 12.0,
      largeRadius = 16.0,
      panel = 20.0;
}

abstract final class StitchType {
  static const headline = TextStyle(
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );
  static const title = TextStyle(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );
  static const titleMd = TextStyle(
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(fontSize: 14, height: 20 / 14);
  static const label = TextStyle(
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );
  static const labelMd = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
  );
  static const labelSm = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.4,
  );
  static const _mono = TextStyle(
    fontFamily: 'monospace',
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static final monoSm = _mono.copyWith(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
  );
  static final monoMd = _mono.copyWith(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
  );
  static final monoLg = _mono.copyWith(
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );
  static final monoDisplay = _mono.copyWith(
    fontSize: 32,
    height: 36 / 32,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.5,
  );
}

ThemeData stitchTheme(Brightness brightness) {
  final c = brightness == Brightness.dark
      ? StitchColors.dark
      : StitchColors.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: c.primary,
        brightness: brightness,
      ).copyWith(
        primary: c.primary,
        onPrimary: c.onPrimary,
        primaryContainer: c.selection,
        onPrimaryContainer: c.onSelection,
        surface: c.surface,
        onSurface: c.text,
        onSurfaceVariant: c.muted,
        surfaceContainerLow: c.low,
        surfaceContainer: c.panel,
        surfaceContainerHigh: c.high,
        surfaceContainerHighest: c.highest,
        outline: c.outline,
        outlineVariant: c.line,
        error: c.error,
        onError: c.onError,
        errorContainer: c.errorPanel,
        onErrorContainer: c.onErrorPanel,
      );
  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.surface,
    dividerColor: c.line,
    cardTheme: CardThemeData(
      color: c.panel,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StitchSpace.largeRadius),
        side: BorderSide(color: c.line),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.surface,
      foregroundColor: c.text,
      elevation: 0,
    ),
    textTheme: const TextTheme(
      headlineSmall: StitchType.headline,
      titleLarge: StitchType.title,
      titleMedium: StitchType.titleMd,
      bodyMedium: StitchType.body,
      labelLarge: StitchType.label,
      labelMedium: StitchType.labelMd,
      labelSmall: StitchType.labelSm,
    ).apply(bodyColor: c.text, displayColor: c.text),
  );
}
