import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/goal.dart';
import '../../../domain/value_objects/money.dart';
import '../../state/spendly_cubit.dart';
import '../../state/spendly_state.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';

/// Bottom-tab screen: set savings goals and contribute money toward them.
class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SpendlyCubit, SpendlyState>(
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Goals',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold)),
                IconButton(
                  onPressed: () => _openEditor(context, null),
                  icon: Icon(Icons.add_circle_outline_rounded,
                      color: AppColors.primaryBright),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (state.goals.isEmpty)
              GlassCard(
                child: EmptyState(
                  icon: Icons.flag_rounded,
                  title: 'No goals yet',
                  message:
                      'Set a savings target and watch your progress grow.',
                  actionLabel: 'New goal',
                  onAction: () => _openEditor(context, null),
                ),
              )
            else
              ...state.goals.map((g) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _GoalCard(goal: g),
                  )),
          ],
        );
      },
    );
  }

  static void _openEditor(BuildContext context, Goal? existing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GoalEditor(existing: existing),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final Goal goal;
  const _GoalCard({required this.goal});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.fromHex(goal.colorHex);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.4)),
                ),
                child: Icon(_icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.title,
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600)),
                    Text(
                      goal.isCompleted
                          ? 'Completed 🎉'
                          : '${Formatters.money(goal.remaining)} to go',
                      style: TextStyle(
                          color: goal.isCompleted
                              ? AppColors.income
                              : AppColors.textMuted,
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
              _menu(context),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: goal.progress,
              minHeight: 10,
              backgroundColor: AppColors.glassFillStrong,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${Formatters.money(goal.savedAmount)} / ${Formatters.money(goal.targetAmount)}',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              Text('${(goal.progress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w600, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () => _addMoney(context),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.4)),
                ),
                child: Text('Add Money',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData get _icon {
    final point = int.tryParse(goal.iconCode, radix: 16);
    if (point == null) return Icons.flag_rounded;
    // ignore: non_const_argument_for_const_parameter
    return IconData(point, fontFamily: 'MaterialIcons');
  }

  Widget _menu(BuildContext context) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert_rounded, color: AppColors.textMuted),
      color: AppColors.backgroundElevated,
      onSelected: (v) {
        if (v == 'edit') GoalsScreen._openEditor(context, goal);
        if (v == 'delete') context.read<SpendlyCubit>().deleteGoal(goal.id);
      },
      itemBuilder: (_) => [
        PopupMenuItem(
            value: 'edit',
            child: Text('Edit',
                style: TextStyle(color: AppColors.textPrimary))),
        PopupMenuItem(
            value: 'delete',
            child: Text('Delete', style: TextStyle(color: AppColors.expense))),
      ],
    );
  }

  void _addMoney(BuildContext context) {
    final controller = TextEditingController();
    final cubit = context.read<SpendlyCubit>();
    showDialog(
      context: context,
      builder: (dc) => AlertDialog(
        backgroundColor: AppColors.backgroundElevated,
        title: Text('Add to ${goal.title}',
            style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          style: TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(prefixText: '₹ ', hintText: '0.00'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dc),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final amt = double.tryParse(controller.text.trim());
              if (amt != null && amt > 0) cubit.addToGoal(goal.id, amt);
              Navigator.pop(dc);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _GoalEditor extends StatefulWidget {
  final Goal? existing;
  const _GoalEditor({this.existing});

  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  late final TextEditingController _title;
  late final TextEditingController _target;
  late String _colorHex;
  late String _iconCode;

  static const List<IconData> _icons = [
    Icons.flag_rounded,
    Icons.laptop_mac_rounded,
    Icons.flight_rounded,
    Icons.directions_car_rounded,
    Icons.home_rounded,
    Icons.phone_iphone_rounded,
    Icons.school_rounded,
    Icons.celebration_rounded,
    Icons.health_and_safety_rounded,
    Icons.savings_rounded,
  ];

  static const List<String> _colors = [
    '#8B7CFF', '#4ADE80', '#38BDF8', '#FB923C',
    '#FB7185', '#FFC53D', '#26C6DA', '#EC407A',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _target = TextEditingController(
        text: e == null ? '' : e.targetAmount.amount.toStringAsFixed(0));
    _colorHex = e?.colorHex ?? _colors.first;
    _iconCode = e?.iconCode ?? Icons.flag_rounded.codePoint.toRadixString(16);
  }

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    final target = double.tryParse(_target.text.trim()) ?? 0;
    if (title.isEmpty || target <= 0) {
      showToast(context, 'Enter a title and target amount',
          type: ToastType.error);
      return;
    }
    final cubit = context.read<SpendlyCubit>();
    final currency = cubit.state.currency;
    final now = DateTime.now();
    final existing = widget.existing;
    if (existing == null) {
      cubit.upsertGoal(Goal(
        id: 'goal_${now.microsecondsSinceEpoch}',
        title: title,
        targetAmount: Money(target, currency),
        savedAmount: Money(0, currency),
        iconCode: _iconCode,
        colorHex: _colorHex,
        createdAt: now,
        lastUpdated: now,
      ));
    } else {
      cubit.upsertGoal(existing.copyWith(
        title: title,
        targetAmount: Money(target, currency),
        iconCode: _iconCode,
        colorHex: _colorHex,
        lastUpdated: now,
      ));
    }
    Navigator.pop(context);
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
              Text(widget.existing == null ? 'New Goal' : 'Edit Goal',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.words,
                style: TextStyle(color: AppColors.textPrimary),
                decoration: _dec('Goal name (e.g. New Laptop)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _target,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: TextStyle(color: AppColors.textPrimary),
                decoration: _dec('Target amount').copyWith(prefixText: '₹ '),
              ),
              const SizedBox(height: 18),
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
                            width: sel ? 2 : 1),
                      ),
                      child: Icon(ic,
                          color: sel ? color : AppColors.textSecondary,
                          size: 22),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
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
                            width: 2),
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
                    child: Text(
                        widget.existing == null ? 'Create Goal' : 'Save Goal',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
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

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.glassFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      );
}
