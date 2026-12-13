import 'package:flutter/material.dart';

import 'palette.dart';

class AppFonts {
  static const inter = 'Inter';
  static const serif = 'SourceSerif';
  static const mono = 'JetBrainsMono';
}

TextStyle _var(
  String family,
  double size,
  FontWeight weight, {
  double? height,
  double? letterSpacing,
  Color? color,
}) {
  return TextStyle(
    fontFamily: family,
    fontSize: size,
    height: height,
    letterSpacing: letterSpacing,
    color: color,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
  );
}

/// Estilos com a fonte variável ajustada no eixo de peso.
class Type {
  static TextStyle serif(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? height,
    double? letterSpacing,
  }) => _var(AppFonts.serif, size, weight, height: height, color: color, letterSpacing: letterSpacing);

  static TextStyle sans(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
  }) => _var(AppFonts.inter, size, weight, height: height, color: color, letterSpacing: letterSpacing);

  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
  }) => _var(AppFonts.mono, size, weight, height: height, color: color);
}

ThemeData buildTheme(Palette p, double fontScale) {
  final body = Type.sans(15.5 * fontScale, height: 1.62, color: p.text);

  final base = Typography.blackMountainView;

  return ThemeData(
    useMaterial3: true,
    brightness: p.isDark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    fontFamily: AppFonts.inter,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: p.isDark ? Brightness.dark : Brightness.light,
      surface: p.bg,
      onSurface: p.text,
      primary: p.accent,
      onPrimary: Colors.white,
      error: p.danger,
    ).copyWith(surface: p.bg, onSurface: p.text),
    textTheme: base.copyWith(
      bodyLarge: body,
      bodyMedium: body,
      bodySmall: Type.sans(13 * fontScale, color: p.muted, height: 1.5),
      titleMedium: Type.sans(16 * fontScale, weight: FontWeight.w600, color: p.text),
      titleLarge: Type.sans(18 * fontScale, weight: FontWeight.w600, color: p.text),
      headlineMedium: Type.serif(28 * fontScale, color: p.text, height: 1.2),
      displaySmall: Type.serif(34 * fontScale, color: p.text, height: 1.15),
      labelLarge: Type.sans(13.5 * fontScale, weight: FontWeight.w500, color: p.text),
    ),
    dividerColor: p.border,
    dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: p.muted, size: 20),
    splashFactory: InkSparkle.splashFactory,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.isDark ? const Color(0xFF3B3A35) : const Color(0xFF2B2A27),
      contentTextStyle: Type.sans(13.5, color: const Color(0xFFF7F5EF)),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      insetPadding: const EdgeInsets.all(16),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 500),
      decoration: BoxDecoration(
        color: p.isDark ? const Color(0xFF45443E) : const Color(0xFF2B2A27),
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: Type.sans(12, color: const Color(0xFFF7F5EF)),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(p.isDark ? const Color(0xFF4A4842) : const Color(0xFFD6D1C2)),
      radius: const Radius.circular(8),
      thickness: WidgetStateProperty.all(5),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.accent,
      selectionColor: p.accent.withValues(alpha: 0.22),
      selectionHandleColor: p.accent,
    ),
  );
}
