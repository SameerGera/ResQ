import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';

@immutable
class ResQsenseColors extends ThemeExtension<ResQsenseColors> {
  const ResQsenseColors({
    required this.primaryNavy,
    required this.surface,
    required this.background,
    required this.secondaryBlue,
    required this.secondaryTint,
    required this.warningOrange,
    required this.warningTint,
    required this.alarmRed,
    required this.alarmTint,
    required this.inactiveGrey,
    required this.inactiveTint,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
  });

  final Color primaryNavy;
  final Color surface;
  final Color background;
  final Color secondaryBlue;
  final Color secondaryTint;
  final Color warningOrange;
  final Color warningTint;
  final Color alarmRed;
  final Color alarmTint;
  final Color inactiveGrey;
  final Color inactiveTint;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;

  static const ResQsenseColors light = ResQsenseColors(
    primaryNavy: Color(0xFF0B2545),
    surface: Color(0xFFFFFFFF),
    background: Color(0xFFF5F7FA),
    secondaryBlue: Color(0xFF5B7DB1),
    secondaryTint: Color(0xFFE6EDF7),
    warningOrange: Color(0xFFE07A1F),
    warningTint: Color(0xFFFDF2E8),
    alarmRed: Color(0xFFC62828),
    alarmTint: Color(0xFFFDECEC),
    inactiveGrey: Color(0xFF8A94A3),
    inactiveTint: Color(0xFFEDF0F4),
    textPrimary: Color(0xFF0B1220),
    textSecondary: Color(0xFF4A5568),
    border: Color(0xFFD5DCE6),
  );

  /// Night mode: dark navy surfaces (#0A1424), dimmed brightness, no pure white.
  static const ResQsenseColors dark = ResQsenseColors(
    primaryNavy: Color(0xFF17365D),
    surface: Color(0xFF112036),
    background: Color(0xFF0A1424),
    secondaryBlue: Color(0xFF7B9ECE),
    secondaryTint: Color(0xFF192D4A),
    warningOrange: Color(0xFFE68A38),
    warningTint: Color(0xFF332312),
    alarmRed: Color(0xFFD93B3B),
    alarmTint: Color(0xFF3A1519),
    inactiveGrey: Color(0xFF8A94A3),
    inactiveTint: Color(0xFF1A283D),
    textPrimary: Color(0xFFDCE4F0),
    textSecondary: Color(0xFF98A7BC),
    border: Color(0xFF233754),
  );

  @override
  ResQsenseColors copyWith({
    Color? primaryNavy,
    Color? surface,
    Color? background,
    Color? secondaryBlue,
    Color? secondaryTint,
    Color? warningOrange,
    Color? warningTint,
    Color? alarmRed,
    Color? alarmTint,
    Color? inactiveGrey,
    Color? inactiveTint,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
  }) {
    return ResQsenseColors(
      primaryNavy: primaryNavy ?? this.primaryNavy,
      surface: surface ?? this.surface,
      background: background ?? this.background,
      secondaryBlue: secondaryBlue ?? this.secondaryBlue,
      secondaryTint: secondaryTint ?? this.secondaryTint,
      warningOrange: warningOrange ?? this.warningOrange,
      warningTint: warningTint ?? this.warningTint,
      alarmRed: alarmRed ?? this.alarmRed,
      alarmTint: alarmTint ?? this.alarmTint,
      inactiveGrey: inactiveGrey ?? this.inactiveGrey,
      inactiveTint: inactiveTint ?? this.inactiveTint,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
    );
  }

  @override
  ResQsenseColors lerp(ThemeExtension<ResQsenseColors>? other, double t) {
    if (other is! ResQsenseColors) return this;
    return ResQsenseColors(
      primaryNavy: Color.lerp(primaryNavy, other.primaryNavy, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      background: Color.lerp(background, other.background, t)!,
      secondaryBlue: Color.lerp(secondaryBlue, other.secondaryBlue, t)!,
      secondaryTint: Color.lerp(secondaryTint, other.secondaryTint, t)!,
      warningOrange: Color.lerp(warningOrange, other.warningOrange, t)!,
      warningTint: Color.lerp(warningTint, other.warningTint, t)!,
      alarmRed: Color.lerp(alarmRed, other.alarmRed, t)!,
      alarmTint: Color.lerp(alarmTint, other.alarmTint, t)!,
      inactiveGrey: Color.lerp(inactiveGrey, other.inactiveGrey, t)!,
      inactiveTint: Color.lerp(inactiveTint, other.inactiveTint, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
    );
  }
}

extension ResQsenseThemeContext on BuildContext {
  ResQsenseColors get colors =>
      Theme.of(this).extension<ResQsenseColors>() ?? ResQsenseColors.light;
}

class ResQsenseTheme {
  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextStyle keyMeasurementStyle(Color color) {
    return TextStyle(
      fontSize: 52,
      fontWeight: FontWeight.w700,
      height: 1.05,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }

  static TextStyle tabularBodyStyle(
    Color color, {
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }

  static ThemeData light() => _build(Brightness.light, ResQsenseColors.light);

  static ThemeData dark() => _build(Brightness.dark, ResQsenseColors.dark);

  static ThemeData _build(Brightness brightness, ResQsenseColors c) {
    final bool isDark = brightness == Brightness.dark;
    final Color onPrimary = isDark ? const Color(0xFFE6EDF7) : const Color(0xFFFFFFFF);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: c.background,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.primaryNavy,
        onPrimary: onPrimary,
        secondary: c.secondaryBlue,
        onSecondary: onPrimary,
        error: c.alarmRed,
        onError: onPrimary,
        surface: c.surface,
        onSurface: c.textPrimary,
      ),
      extensions: <ThemeExtension<dynamic>>[c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.primaryNavy,
        foregroundColor: onPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: onPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: c.border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.border,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primaryNavy,
          foregroundColor: onPrimary,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          minimumSize: const Size(88, 48),
          side: BorderSide(color: c.border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        elevation: 0,
        height: 68,
        indicatorColor: c.secondaryTint,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
          (Set<WidgetState> states) {
            final bool selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? c.primaryNavy : c.textSecondary,
            );
          },
        ),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
          (Set<WidgetState> states) {
            final bool selected = states.contains(WidgetState.selected);
            return IconThemeData(
              size: 24,
              color: selected
                  ? (isDark ? c.secondaryBlue : c.primaryNavy)
                  : c.textSecondary,
            );
          },
        ),
      ),
      textTheme: TextTheme(
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: c.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: c.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: c.textPrimary,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: c.textPrimary,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: c.textSecondary,
        ),
      ),
    );
  }
}