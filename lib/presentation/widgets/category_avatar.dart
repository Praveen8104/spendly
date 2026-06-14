import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/category.dart';

/// Renders a category's Material icon (stored as a hex codepoint) inside a
/// tinted rounded square.
class CategoryAvatar extends StatelessWidget {
  final Category? category;
  final double size;

  const CategoryAvatar({super.key, required this.category, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final color = category == null
        ? AppColors.textMuted
        : AppColors.fromHex(category!.colorHex);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Icon(_iconData, color: color, size: size * 0.5),
    );
  }

  IconData get _iconData {
    final code = category?.iconCode;
    if (code == null) return Icons.category_rounded;
    final point = int.tryParse(code, radix: 16);
    if (point == null) return Icons.category_rounded;
    // Dynamic codepoint from stored data; built with --no-tree-shake-icons.
    // ignore: non_const_argument_for_const_parameter
    return IconData(point, fontFamily: 'MaterialIcons');
  }
}
