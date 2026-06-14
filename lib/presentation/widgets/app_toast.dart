import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Visual intent of a toast — drives its accent color and leading icon.
enum ToastType { info, success, error }

/// Shows a themed toast near the top of the screen via the root overlay (so it
/// appears above modal bottom sheets). Animates in with a slide + fade, is
/// themed to the active accent, and can carry an optional action (e.g. UNDO).
///
/// This is the single, app-wide message surface — use it instead of SnackBar.
void showToast(
  BuildContext context,
  String message, {
  ToastType type = ToastType.info,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  showToastOnOverlay(
    Overlay.of(context, rootOverlay: true),
    message,
    type: type,
    actionLabel: actionLabel,
    onAction: onAction,
  );
}

/// Overlay-based variant for use after `await`s, where capturing the
/// [OverlayState] before the async gap avoids using a stale BuildContext.
void showToastOnOverlay(
  OverlayState overlay,
  String message, {
  ToastType type = ToastType.info,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ToastWidget(
      message: message,
      type: type,
      actionLabel: actionLabel,
      onAction: onAction,
      onDismissed: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _ToastWidget extends StatefulWidget {
  final String message;
  final ToastType type;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismissed;

  const _ToastWidget({
    required this.message,
    required this.type,
    required this.actionLabel,
    required this.onAction,
    required this.onDismissed,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    // Actions get a longer window so the user can react (e.g. tap UNDO).
    final visible =
        widget.actionLabel != null ? const Duration(seconds: 4) : const Duration(milliseconds: 2200);
    Future.delayed(visible + _c.duration!, _dismiss);
  }

  Future<void> _dismiss() async {
    if (_dismissed || !mounted) return;
    _dismissed = true;
    await _c.reverse();
    widget.onDismissed();
  }

  Color get _accent => switch (widget.type) {
        ToastType.success => AppColors.income,
        ToastType.error => AppColors.expense,
        ToastType.info => AppColors.primaryBright,
      };

  IconData get _icon => switch (widget.type) {
        ToastType.success => Icons.check_circle_rounded,
        ToastType.error => Icons.error_rounded,
        ToastType.info => Icons.info_rounded,
      };

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return Positioned(
      top: MediaQuery.of(context).padding.top + 12,
      left: 16,
      right: 16,
      child: FadeTransition(
        opacity: curve,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, -0.3), end: Offset.zero)
              .animate(curve),
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                    14, 12, widget.actionLabel != null ? 6 : 16, 12),
                decoration: BoxDecoration(
                  color: AppColors.backgroundElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _accent.withValues(alpha: 0.5)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_icon, color: _accent, size: 20),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        widget.message,
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                    if (widget.actionLabel != null) ...[
                      const SizedBox(width: 4),
                      TextButton(
                        onPressed: () {
                          widget.onAction?.call();
                          _dismiss();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: _accent,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(0, 36),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(widget.actionLabel!,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
