import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Façade over the currently-active [AppPalette]. Widgets reference
/// `AppColors.primary` etc. and never touch a specific palette directly, so
/// swapping the whole app's look is a single assignment:
///
/// ```dart
/// AppColors.palette = AppPalette.oceanGlass; // in main(), or from Settings
/// ```
///
/// Because these are getters (not const), a Settings toggle can switch the
/// theme live at runtime — just reassign [palette] and rebuild the tree.
abstract final class AppColors {
  /// The active palette. Change this in one place to retheme the entire app.
  static AppPalette palette = AppPalette.violetGlass;

  static Color get background => palette.background;
  static Color get backgroundElevated => palette.backgroundElevated;

  /// Solid opaque card/surface fill.
  static Color get surface => palette.backgroundElevated;

  /// Hairline border used to define solid cards.
  static Color get border => palette.glassStroke;

  static Color get glassFill => palette.glassFill;
  static Color get glassFillStrong => palette.glassFillStrong;
  static Color get glassStroke => palette.glassStroke;

  static Color get primary => palette.primary;
  static Color get primaryBright => palette.primaryBright;
  static Color get accentCyan => palette.accentCyan;
  static Color get glow => palette.glow;

  static Color get income => palette.income;
  static Color get expense => palette.expense;
  static Color get savings => palette.savings;
  static Color get warning => palette.warning;

  static Color get textPrimary => palette.textPrimary;
  static Color get textSecondary => palette.textSecondary;
  static Color get textMuted => palette.textMuted;

  static Color get backdropGlow => palette.backdropGlow;

  static LinearGradient get primaryGradient => palette.primaryGradient;
  static LinearGradient get heroGradient => palette.heroGradient;

  /// Parses an `#RRGGBB` (or `#AARRGGBB`) hex string into a [Color].
  static Color fromHex(String hex) {
    var value = hex.replaceFirst('#', '');
    if (value.length == 6) value = 'FF$value';
    return Color(int.parse(value, radix: 16));
  }
}
