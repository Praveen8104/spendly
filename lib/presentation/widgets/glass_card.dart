import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// A clean, solid surface card. (Formerly a frosted-glass surface — the
/// translucent fill, sheen gradient, and live `BackdropFilter` blur were all
/// removed for a flat, fast look.)
///
/// Renders an opaque elevated surface with rounded corners and a hairline
/// border. Pass [gradient] for accent/hero cards that should keep a colored
/// gradient fill.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  /// Retained for API compatibility; no longer used.
  final double blur;
  final Color? fill;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final Color? glowColor;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.blur = 0,
    this.fill,
    this.gradient,
    this.onTap,
    this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);

    Widget card = DecoratedBox(
      decoration: BoxDecoration(
        color: gradient == null ? (fill ?? AppColors.surface) : null,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          type: MaterialType.transparency,
          child: onTap == null
              ? Padding(padding: padding, child: child)
              : InkWell(
                  onTap: onTap,
                  // Gentle, on-brand tap feedback instead of the harsh default
                  // accent splash ring.
                  splashColor: AppColors.primary.withValues(alpha: 0.07),
                  highlightColor: AppColors.primary.withValues(alpha: 0.04),
                  child: Padding(padding: padding, child: child),
                ),
        ),
      ),
    );

    if (glowColor != null) {
      card = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: glowColor!.withValues(alpha: 0.22),
              blurRadius: 18,
              spreadRadius: -8,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: card,
      );
    }

    return card;
  }
}
