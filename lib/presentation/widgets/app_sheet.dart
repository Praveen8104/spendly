import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Standard full-width bottom-sheet scaffold for add/edit forms: rounded top,
/// grab handle, title, scrollable body, and a gradient primary button.
///
/// Open with [showAppSheet] so the sheet is scroll-controlled and stays below
/// the status bar.
class AppSheet extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final String primaryLabel;
  final VoidCallback onPrimary;

  const AppSheet({
    super.key,
    required this.title,
    required this.children,
    required this.primaryLabel,
    required this.onPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.backgroundElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.glassStroke,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(title,
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ...children,
              const SizedBox(height: 24),
              GestureDetector(
                onTap: onPrimary,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(primaryLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens an [AppSheet]-style modal.
Future<void> showAppSheet(
  BuildContext context, {
  required String title,
  required List<Widget> children,
  required String primaryLabel,
  required VoidCallback onPrimary,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AppSheet(
      title: title,
      primaryLabel: primaryLabel,
      onPrimary: onPrimary,
      children: children,
    ),
  );
}

/// A labelled text field styled for [AppSheet].
class AppField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? prefix;
  final TextInputType? keyboardType;
  final bool autofocus;

  /// Auto-capitalization. Defaults to first-letter-of-each-word (good for
  /// names/labels). Pass `.none` for case-sensitive values like a UPI ID.
  final TextCapitalization textCapitalization;

  const AppField({
    super.key,
    required this.controller,
    required this.label,
    this.prefix,
    this.keyboardType,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.words,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            autofocus: autofocus,
            keyboardType: keyboardType,
            textCapitalization: textCapitalization,
            style: TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              prefixText: prefix,
              prefixStyle: TextStyle(color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.glassFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ],
      ),
    );
  }
}
