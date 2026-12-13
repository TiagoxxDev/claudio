import 'package:flutter/material.dart';

/// Paleta quente inspirada no Claude: creme, areia e terracota.
@immutable
class Palette {
  final Color bg;
  final Color sidebar;
  final Color surface;
  final Color hover;
  final Color selected;
  final Color border;
  final Color text;
  final Color muted;
  final Color faint;
  final Color accent;
  final Color accentSoft;
  final Color bubble;
  final Color codeBg;
  final Color danger;
  final bool isDark;

  const Palette({
    required this.bg,
    required this.sidebar,
    required this.surface,
    required this.hover,
    required this.selected,
    required this.border,
    required this.text,
    required this.muted,
    required this.faint,
    required this.accent,
    required this.accentSoft,
    required this.bubble,
    required this.codeBg,
    required this.danger,
    required this.isDark,
  });

  static const Palette light = Palette(
    bg: Color(0xFFFAF9F5),
    sidebar: Color(0xFFF0EEE6),
    surface: Color(0xFFFFFFFF),
    hover: Color(0xFFEAE7DB),
    selected: Color(0xFFE6E2D5),
    border: Color(0xFFE3DFD2),
    text: Color(0xFF1F1E1D),
    muted: Color(0xFF6F6A60),
    faint: Color(0xFF9A9488),
    accent: Color(0xFFD97757),
    accentSoft: Color(0xFFF4E5DE),
    bubble: Color(0xFFF0EDE3),
    codeBg: Color(0xFFF4F1E8),
    danger: Color(0xFFC0453B),
    isDark: false,
  );

  static const Palette dark = Palette(
    bg: Color(0xFF262624),
    sidebar: Color(0xFF1F1E1D),
    surface: Color(0xFF2C2B28),
    hover: Color(0xFF343330),
    selected: Color(0xFF3A3833),
    border: Color(0xFF3B3A35),
    text: Color(0xFFF2F0E9),
    muted: Color(0xFFA5A198),
    faint: Color(0xFF7C786F),
    accent: Color(0xFFD97757),
    accentSoft: Color(0xFF3B2E28),
    bubble: Color(0xFF34332F),
    codeBg: Color(0xFF1C1B19),
    danger: Color(0xFFE88174),
    isDark: true,
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? Palette.dark : Palette.light;
}
