import 'package:flutter/material.dart';

/// A complete color scheme for the glassmorphic UI. Every visual token the app
/// uses lives here, so a whole new look is just a new [AppPalette] instance.
///
/// Add a preset below, point `AppColors.palette` at it (one line in main.dart,
/// or a Settings toggle at runtime), and the entire app retones.
@immutable
class AppPalette {
  final String name;

  /// Stable key used to persist the choice ('violet' | 'ocean' | 'emerald').
  final String key;

  /// Light or dark variant.
  final Brightness brightness;

  bool get isDark => brightness == Brightness.dark;

  // Backgrounds
  final Color background;
  final Color backgroundElevated;

  // Glass surfaces
  final Color glassFill;
  final Color glassFillStrong;
  final Color glassStroke;

  // Accents
  final Color primary;
  final Color primaryBright;
  final Color accentCyan;
  final Color glow;

  // Semantic
  final Color income;
  final Color expense;
  final Color savings;
  final Color warning;

  // Foreground
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  // Gradients
  final List<Color> primaryGradientColors;
  final List<Color> heroGradientColors;

  // Backdrop radial glow behind the whole app
  final Color backdropGlow;

  const AppPalette({
    required this.name,
    required this.key,
    required this.brightness,
    required this.background,
    required this.backgroundElevated,
    required this.glassFill,
    required this.glassFillStrong,
    required this.glassStroke,
    required this.primary,
    required this.primaryBright,
    required this.accentCyan,
    required this.glow,
    required this.income,
    required this.expense,
    required this.savings,
    required this.warning,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primaryGradientColors,
    required this.heroGradientColors,
    required this.backdropGlow,
  });

  LinearGradient get primaryGradient => LinearGradient(
        colors: primaryGradientColors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  LinearGradient get heroGradient => LinearGradient(
        colors: heroGradientColors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  // ── Dark presets ───────────────────────────────────────────────────────────

  /// Default: deep near-black with a violet glow.
  static const AppPalette violetGlass = AppPalette(
    name: 'Violet',
    key: 'violet',
    brightness: Brightness.dark,
    background: Color(0xFF0B0B12),
    backgroundElevated: Color(0xFF14141F),
    glassFill: Color(0x1AFFFFFF),
    glassFillStrong: Color(0x26FFFFFF),
    glassStroke: Color(0x33FFFFFF),
    primary: Color(0xFF8B7CFF),
    primaryBright: Color(0xFFB3A7FF),
    accentCyan: Color(0xFF4FD1E0),
    glow: Color(0xFF8B7CFF),
    income: Color(0xFF4ADE80),
    expense: Color(0xFFFF6B6B),
    savings: Color(0xFF38BDF8),
    warning: Color(0xFFFFB020),
    textPrimary: Color(0xFFF5F5FA),
    textSecondary: Color(0xFFB8B8C8),
    textMuted: Color(0xFF7A7A8C),
    primaryGradientColors: [Color(0xFF8B7CFF), Color(0xFF5B8DEF)],
    heroGradientColors: [Color(0xFF2A2150), Color(0xFF161427)],
    backdropGlow: Color(0xFF1A1730),
  );

  /// Cool teal/ocean variant.
  static const AppPalette oceanGlass = AppPalette(
    name: 'Ocean',
    key: 'ocean',
    brightness: Brightness.dark,
    background: Color(0xFF07101A),
    backgroundElevated: Color(0xFF0E1B26),
    glassFill: Color(0x1AFFFFFF),
    glassFillStrong: Color(0x26FFFFFF),
    glassStroke: Color(0x33FFFFFF),
    primary: Color(0xFF35C7C0),
    primaryBright: Color(0xFF6FE3DC),
    accentCyan: Color(0xFF4FD1E0),
    glow: Color(0xFF22D3B7),
    income: Color(0xFF4ADE80),
    expense: Color(0xFFFF7A7A),
    savings: Color(0xFF38BDF8),
    warning: Color(0xFFFFC04D),
    textPrimary: Color(0xFFF0F7F7),
    textSecondary: Color(0xFFAEC4C6),
    textMuted: Color(0xFF6E8488),
    primaryGradientColors: [Color(0xFF2DD4BF), Color(0xFF2D8FD4)],
    heroGradientColors: [Color(0xFF12384A), Color(0xFF0B1E2A)],
    backdropGlow: Color(0xFF0E2A33),
  );

  /// Warm emerald/forest variant.
  static const AppPalette emeraldGlass = AppPalette(
    name: 'Emerald',
    key: 'emerald',
    brightness: Brightness.dark,
    background: Color(0xFF081410),
    backgroundElevated: Color(0xFF0F2018),
    glassFill: Color(0x1AFFFFFF),
    glassFillStrong: Color(0x26FFFFFF),
    glassStroke: Color(0x33FFFFFF),
    primary: Color(0xFF4ADE80),
    primaryBright: Color(0xFF86EFAC),
    accentCyan: Color(0xFF4FD1E0),
    glow: Color(0xFF34D399),
    income: Color(0xFF6EE7A8),
    expense: Color(0xFFFF7A7A),
    savings: Color(0xFF38BDF8),
    warning: Color(0xFFFFC04D),
    textPrimary: Color(0xFFF0F7F2),
    textSecondary: Color(0xFFB4C6BB),
    textMuted: Color(0xFF6F857A),
    primaryGradientColors: [Color(0xFF34D399), Color(0xFF10B981)],
    heroGradientColors: [Color(0xFF13402C), Color(0xFF0B241A)],
    backdropGlow: Color(0xFF103024),
  );

  // ── Light presets ──────────────────────────────────────────────────────────
  // Glass fills flip to translucent dark on light surfaces; text goes dark.

  static const AppPalette violetLight = AppPalette(
    name: 'Violet',
    key: 'violet',
    brightness: Brightness.light,
    background: Color(0xFFF4F3FB),
    backgroundElevated: Color(0xFFFFFFFF),
    glassFill: Color(0x0F000000),
    glassFillStrong: Color(0x14000000),
    glassStroke: Color(0x1A000000),
    primary: Color(0xFF6D5DF0),
    primaryBright: Color(0xFF5B49E0),
    accentCyan: Color(0xFF1AA9BC),
    glow: Color(0xFF8B7CFF),
    income: Color(0xFF18A957),
    expense: Color(0xFFE5484D),
    savings: Color(0xFF0E92D6),
    warning: Color(0xFFD98300),
    textPrimary: Color(0xFF1A1726),
    textSecondary: Color(0xFF55516A),
    textMuted: Color(0xFF8C889C),
    primaryGradientColors: [Color(0xFF8B7CFF), Color(0xFF5B8DEF)],
    heroGradientColors: [Color(0xFFEDE9FF), Color(0xFFDCE5FF)],
    backdropGlow: Color(0xFFE9E5FB),
  );

  static const AppPalette oceanLight = AppPalette(
    name: 'Ocean',
    key: 'ocean',
    brightness: Brightness.light,
    background: Color(0xFFEFF6F7),
    backgroundElevated: Color(0xFFFFFFFF),
    glassFill: Color(0x0F000000),
    glassFillStrong: Color(0x14000000),
    glassStroke: Color(0x1A000000),
    primary: Color(0xFF0E9C95),
    primaryBright: Color(0xFF0B847E),
    accentCyan: Color(0xFF1AA9BC),
    glow: Color(0xFF22D3B7),
    income: Color(0xFF18A957),
    expense: Color(0xFFE5484D),
    savings: Color(0xFF0E92D6),
    warning: Color(0xFFD98300),
    textPrimary: Color(0xFF0E2125),
    textSecondary: Color(0xFF4C6266),
    textMuted: Color(0xFF85999C),
    primaryGradientColors: [Color(0xFF2DD4BF), Color(0xFF2D8FD4)],
    heroGradientColors: [Color(0xFFDFF3F1), Color(0xFFDCEBF6)],
    backdropGlow: Color(0xFFE2F1EF),
  );

  static const AppPalette emeraldLight = AppPalette(
    name: 'Emerald',
    key: 'emerald',
    brightness: Brightness.light,
    background: Color(0xFFEFF6F1),
    backgroundElevated: Color(0xFFFFFFFF),
    glassFill: Color(0x0F000000),
    glassFillStrong: Color(0x14000000),
    glassStroke: Color(0x1A000000),
    primary: Color(0xFF12A05E),
    primaryBright: Color(0xFF0E8A4F),
    accentCyan: Color(0xFF1AA9BC),
    glow: Color(0xFF34D399),
    income: Color(0xFF18A957),
    expense: Color(0xFFE5484D),
    savings: Color(0xFF0E92D6),
    warning: Color(0xFFD98300),
    textPrimary: Color(0xFF11241A),
    textSecondary: Color(0xFF4E6357),
    textMuted: Color(0xFF879A8E),
    primaryGradientColors: [Color(0xFF34D399), Color(0xFF10B981)],
    heroGradientColors: [Color(0xFFE0F3E9), Color(0xFFDCEFE3)],
    backdropGlow: Color(0xFFE3F1E9),
  );

  // ── Orange ─────────────────────────────────────────────────────────────────
  static const AppPalette orangeGlass = AppPalette(
    name: 'Orange',
    key: 'orange',
    brightness: Brightness.dark,
    background: Color(0xFF130C07),
    backgroundElevated: Color(0xFF1F140C),
    glassFill: Color(0x1AFFFFFF),
    glassFillStrong: Color(0x26FFFFFF),
    glassStroke: Color(0x33FFFFFF),
    primary: Color(0xFFFB923C),
    primaryBright: Color(0xFFFFB366),
    accentCyan: Color(0xFF4FD1E0),
    glow: Color(0xFFFB923C),
    income: Color(0xFF4ADE80),
    expense: Color(0xFFFF6B6B),
    savings: Color(0xFF38BDF8),
    warning: Color(0xFFFFC04D),
    textPrimary: Color(0xFFFAF4EF),
    textSecondary: Color(0xFFCBBCAF),
    textMuted: Color(0xFF8C7C6E),
    primaryGradientColors: [Color(0xFFFB923C), Color(0xFFF9603C)],
    heroGradientColors: [Color(0xFF44260F), Color(0xFF26160B)],
    backdropGlow: Color(0xFF2A1A0E),
  );

  static const AppPalette orangeLight = AppPalette(
    name: 'Orange',
    key: 'orange',
    brightness: Brightness.light,
    background: Color(0xFFFBF4EE),
    backgroundElevated: Color(0xFFFFFFFF),
    glassFill: Color(0x0F000000),
    glassFillStrong: Color(0x14000000),
    glassStroke: Color(0x1A000000),
    primary: Color(0xFFE8722A),
    primaryBright: Color(0xFFCC5F1E),
    accentCyan: Color(0xFF1AA9BC),
    glow: Color(0xFFFB923C),
    income: Color(0xFF18A957),
    expense: Color(0xFFE5484D),
    savings: Color(0xFF0E92D6),
    warning: Color(0xFFD98300),
    textPrimary: Color(0xFF241809),
    textSecondary: Color(0xFF665646),
    textMuted: Color(0xFF9A8979),
    primaryGradientColors: [Color(0xFFFB923C), Color(0xFFF9603C)],
    heroGradientColors: [Color(0xFFFCEADB), Color(0xFFFBDFC8)],
    backdropGlow: Color(0xFFF6E6D6),
  );

  // ── Rose ─────────────────────────────────────────────────────────────────
  static const AppPalette roseGlass = AppPalette(
    name: 'Rose',
    key: 'rose',
    brightness: Brightness.dark,
    background: Color(0xFF130910),
    backgroundElevated: Color(0xFF1F0F18),
    glassFill: Color(0x1AFFFFFF),
    glassFillStrong: Color(0x26FFFFFF),
    glassStroke: Color(0x33FFFFFF),
    primary: Color(0xFFFB7185),
    primaryBright: Color(0xFFFF9AAB),
    accentCyan: Color(0xFF4FD1E0),
    glow: Color(0xFFFB7185),
    income: Color(0xFF4ADE80),
    expense: Color(0xFFFF6B6B),
    savings: Color(0xFF38BDF8),
    warning: Color(0xFFFFB020),
    textPrimary: Color(0xFFFAF0F3),
    textSecondary: Color(0xFFCDB6BE),
    textMuted: Color(0xFF8C7480),
    primaryGradientColors: [Color(0xFFFB7185), Color(0xFFE0529B)],
    heroGradientColors: [Color(0xFF45172B), Color(0xFF260F1A)],
    backdropGlow: Color(0xFF2A1320),
  );

  static const AppPalette roseLight = AppPalette(
    name: 'Rose',
    key: 'rose',
    brightness: Brightness.light,
    background: Color(0xFFFBF1F4),
    backgroundElevated: Color(0xFFFFFFFF),
    glassFill: Color(0x0F000000),
    glassFillStrong: Color(0x14000000),
    glassStroke: Color(0x1A000000),
    primary: Color(0xFFE5396B),
    primaryBright: Color(0xFFCC2E5C),
    accentCyan: Color(0xFF1AA9BC),
    glow: Color(0xFFFB7185),
    income: Color(0xFF18A957),
    expense: Color(0xFFE5484D),
    savings: Color(0xFF0E92D6),
    warning: Color(0xFFD98300),
    textPrimary: Color(0xFF24121A),
    textSecondary: Color(0xFF66505A),
    textMuted: Color(0xFF9A8089),
    primaryGradientColors: [Color(0xFFFB7185), Color(0xFFE0529B)],
    heroGradientColors: [Color(0xFFFCE0E8), Color(0xFFFBD3E2)],
    backdropGlow: Color(0xFFF6D9E2),
  );

  // ── Amber ──────────────────────────────────────────────────────────────────
  static const AppPalette amberGlass = AppPalette(
    name: 'Amber',
    key: 'amber',
    brightness: Brightness.dark,
    background: Color(0xFF12100A),
    backgroundElevated: Color(0xFF1E1A0F),
    glassFill: Color(0x1AFFFFFF),
    glassFillStrong: Color(0x26FFFFFF),
    glassStroke: Color(0x33FFFFFF),
    primary: Color(0xFFFFC53D),
    primaryBright: Color(0xFFFFD970),
    accentCyan: Color(0xFF4FD1E0),
    glow: Color(0xFFFFC53D),
    income: Color(0xFF4ADE80),
    expense: Color(0xFFFF6B6B),
    savings: Color(0xFF38BDF8),
    warning: Color(0xFFFF8A3D),
    textPrimary: Color(0xFFFAF6EC),
    textSecondary: Color(0xFFCAC0A9),
    textMuted: Color(0xFF8B8169),
    primaryGradientColors: [Color(0xFFFFC53D), Color(0xFFF59E0B)],
    heroGradientColors: [Color(0xFF3F3310), Color(0xFF221C0B)],
    backdropGlow: Color(0xFF29220E),
  );

  static const AppPalette amberLight = AppPalette(
    name: 'Amber',
    key: 'amber',
    brightness: Brightness.light,
    background: Color(0xFFFBF6EC),
    backgroundElevated: Color(0xFFFFFFFF),
    glassFill: Color(0x0F000000),
    glassFillStrong: Color(0x14000000),
    glassStroke: Color(0x1A000000),
    primary: Color(0xFFCE8E12),
    primaryBright: Color(0xFFB37A0C),
    accentCyan: Color(0xFF1AA9BC),
    glow: Color(0xFFFFC53D),
    income: Color(0xFF18A957),
    expense: Color(0xFFE5484D),
    savings: Color(0xFF0E92D6),
    warning: Color(0xFFD98300),
    textPrimary: Color(0xFF221E0C),
    textSecondary: Color(0xFF635B41),
    textMuted: Color(0xFF978D72),
    primaryGradientColors: [Color(0xFFFFC53D), Color(0xFFF59E0B)],
    heroGradientColors: [Color(0xFFFAEFD2), Color(0xFFF7E6BC)],
    backdropGlow: Color(0xFFF4E8CE),
  );

  // ── Lookup ───────────────────────────────────────────────────────────────

  static const List<AppPalette> darkPresets = [
    violetGlass,
    oceanGlass,
    emeraldGlass,
    orangeGlass,
    roseGlass,
    amberGlass,
  ];

  static const List<AppPalette> lightPresets = [
    violetLight,
    oceanLight,
    emeraldLight,
    orangeLight,
    roseLight,
    amberLight,
  ];

  /// The keys offered in the Settings accent picker, in display order.
  static const List<String> keys = [
    'violet',
    'ocean',
    'emerald',
    'orange',
    'rose',
    'amber',
  ];

  /// Resolves a stored ([key], [isDark]) pair to a concrete palette,
  /// falling back to the violet default.
  static AppPalette resolve(String key, bool isDark) {
    final pool = isDark ? darkPresets : lightPresets;
    return pool.firstWhere(
      (p) => p.key == key,
      orElse: () => isDark ? violetGlass : violetLight,
    );
  }
}
