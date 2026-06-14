import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../state/spendly_cubit.dart';
import '../../state/spendly_state.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';

/// Add, edit, disable, and reorder spending/income categories.
class CategoryManagerScreen extends StatelessWidget {
  const CategoryManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Manage Categories')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => _openEditor(context, null),
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: BlocBuilder<SpendlyCubit, SpendlyState>(
        builder: (context, state) {
          final cats = [...state.categories]
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          if (cats.isEmpty) {
            return const Center(
              child: EmptyState(
                icon: Icons.category_rounded,
                title: 'No categories',
                message: 'Add a category with the + button to start '
                    'organising your spending.',
              ),
            );
          }
          return ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: cats.length,
            // ignore: deprecated_member_use
            onReorder: (oldIndex, newIndex) {
              if (newIndex > oldIndex) newIndex -= 1;
              final reordered = [...cats];
              final moved = reordered.removeAt(oldIndex);
              reordered.insert(newIndex, moved);
              context
                  .read<SpendlyCubit>()
                  .reorderCategories(reordered.map((c) => c.id).toList());
            },
            itemBuilder: (context, i) {
              final c = cats[i];
              return Padding(
                key: ValueKey(c.id),
                padding: const EdgeInsets.only(bottom: 10),
                child: _CategoryTile(category: c),
              );
            },
          );
        },
      ),
    );
  }

  static void _openEditor(BuildContext context, Category? existing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategoryEditor(existing: existing),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final Category category;
  const _CategoryTile({required this.category});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SpendlyCubit>();
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: () => CategoryManagerScreen._openEditor(context, category),
      child: Row(
        children: [
          CategoryAvatar(category: category, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category.name,
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500)),
                Text(category.applicableType.name,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
              ],
            ),
          ),
          Switch(
            value: category.isActive,
            activeThumbColor: AppColors.primaryBright,
            onChanged: (v) =>
                cubit.upsertCategory(category.copyWith(isActive: v)),
          ),
          Icon(Icons.drag_handle_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _CategoryEditor extends StatefulWidget {
  final Category? existing;
  const _CategoryEditor({this.existing});

  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<_CategoryEditor> {
  late final TextEditingController _name;
  late String _iconCode;
  late String _colorHex;
  late TransactionType _type;

  // Curated icon + color choices for the pickers.
  static const List<IconData> _icons = [
    Icons.restaurant_rounded,
    Icons.local_cafe_rounded,
    Icons.home_rounded,
    Icons.movie_rounded,
    Icons.shopping_bag_rounded,
    Icons.shopping_cart_rounded,
    Icons.directions_bus_rounded,
    Icons.medical_services_rounded,
    Icons.savings_rounded,
    Icons.group_rounded,
    Icons.payments_rounded,
    Icons.flight_rounded,
    Icons.fitness_center_rounded,
    Icons.school_rounded,
    Icons.pets_rounded,
    Icons.category_rounded,
  ];

  static const List<String> _colors = [
    '#FF5252', '#FF8A65', '#FFB020', '#66BB6A',
    '#4ADE80', '#38BDF8', '#448AFF', '#7C4DFF',
    '#EC407A', '#FF4081', '#26C6DA', '#9E9E9E',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _iconCode = e?.iconCode ?? Icons.category_rounded.codePoint.toRadixString(16);
    _colorHex = e?.colorHex ?? _colors.first;
    _type = e?.applicableType ?? TransactionType.expense;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showToast(context, 'Enter a name', type: ToastType.error);
      return;
    }
    final cubit = context.read<SpendlyCubit>();
    final existing = widget.existing;
    if (existing == null) {
      final now = DateTime.now();
      final order = cubit.state.categories.length;
      cubit.upsertCategory(Category(
        id: 'cat_${now.microsecondsSinceEpoch}',
        name: name,
        iconCode: _iconCode,
        colorHex: _colorHex,
        applicableType: _type,
        sortOrder: order,
      ));
    } else {
      cubit.upsertCategory(existing.copyWith(
        name: name,
        iconCode: _iconCode,
        colorHex: _colorHex,
        applicableType: _type,
      ));
    }
    Navigator.of(context).pop();
  }

  void _delete() {
    if (widget.existing == null) return;
    context.read<SpendlyCubit>().deleteCategory(widget.existing!.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final color = AppColors.fromHex(_colorHex);
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.backgroundElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(widget.existing == null ? 'New Category' : 'Edit Category',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  if (widget.existing != null)
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded,
                          color: AppColors.expense),
                      onPressed: _delete,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: color.withValues(alpha: 0.5)),
                    ),
                    child: Icon(
                      // ignore: non_const_argument_for_const_parameter
                      IconData(int.parse(_iconCode, radix: 16),
                          fontFamily: 'MaterialIcons'),
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      style: TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Category name',
                        hintStyle: TextStyle(color: AppColors.textMuted),
                        filled: true,
                        fillColor: AppColors.glassFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _TypeRow(selected: _type, onChanged: (t) => setState(() => _type = t)),
              const SizedBox(height: 20),
              Text('Icon', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _icons.map((ic) {
                  final code = ic.codePoint.toRadixString(16);
                  final sel = code == _iconCode;
                  return GestureDetector(
                    onTap: () => setState(() => _iconCode = code),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.glassFill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: sel ? color : AppColors.glassStroke,
                          width: sel ? 2 : 1,
                        ),
                      ),
                      child: Icon(ic,
                          color: sel ? color : AppColors.textSecondary, size: 22),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Text('Color', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _colors.map((hex) {
                  final c = AppColors.fromHex(hex);
                  final sel = hex == _colorHex;
                  return GestureDetector(
                    onTap: () => setState(() => _colorHex = hex),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: sel ? Colors.white : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: sel
                          ? const Icon(Icons.check_rounded,
                              color: Colors.white, size: 18)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: _save,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text('Save Category',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeRow extends StatelessWidget {
  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;
  const _TypeRow({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: TransactionType.values.map((t) {
          final sel = t == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(t),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: sel
                      ? AppColors.primary.withValues(alpha: 0.2)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  t.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: sel ? AppColors.primaryBright : AppColors.textSecondary,
                    fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
