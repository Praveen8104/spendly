import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_palette.dart';

/// Builds a [ThemeData] from any [AppPalette] so the Material baseline (text,
/// surfaces, icons) matches the active palette in both light and dark mode.
abstract final class AppTheme {
  /// Status-/navigation-bar styling that flips with the palette brightness, so
  /// status bar icons stay visible in light mode (dark icons) and dark mode
  /// (light icons).
  static SystemUiOverlayStyle overlayStyleFor(AppPalette p) {
    final iconBrightness = p.isDark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconBrightness, // Android
      statusBarBrightness: p.brightness, // iOS
      systemNavigationBarColor: p.background,
      systemNavigationBarIconBrightness: iconBrightness,
    );
  }

  static ThemeData themeFor(AppPalette p) {
    final base = ThemeData(brightness: p.brightness, useMaterial3: true);
    final textTheme = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: p.textPrimary,
      displayColor: p.textPrimary,
    );

    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      colorScheme: ColorScheme(
        brightness: p.brightness,
        primary: p.primary,
        onPrimary: p.isDark ? Colors.white : Colors.white,
        secondary: p.accentCyan,
        onSecondary: p.isDark ? Colors.white : Colors.white,
        surface: p.backgroundElevated,
        onSurface: p.textPrimary,
        error: p.expense,
        onError: Colors.white,
      ),
      textTheme: textTheme,
      iconTheme: IconThemeData(color: p.textPrimary),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: p.textPrimary,
        centerTitle: false,
        systemOverlayStyle: overlayStyleFor(p),
      ),
      dividerColor: p.glassStroke,
      splashColor: p.primary.withValues(alpha: 0.1),
    );
  }
}
