import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/split_math.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/friend.dart';
import '../../../domain/entities/transaction.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/value_objects/money.dart';
import '../../../domain/value_objects/split_details.dart';
import '../../state/spendly_cubit.dart';
import '../../state/spendly_state.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/glass_card.dart';
import '../contacts/contact_picker_screen.dart';

/// Bottom sheet for creating or editing a transaction. When a Friends-Split
/// category is selected it reveals a split drawer (pick friends, equal/custom
/// shares, live preview). Writes through [SpendlyCubit].
class AddTransactionSheet extends StatefulWidget {
  /// When non-null the sheet edits this transaction instead of creating one.
  final Transaction? existing;

  const AddTransactionSheet({super.key, this.existing});

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  TransactionType _type = TransactionType.expense;
  String? _categoryId;
  late DateTime _date;

  // Split state
  bool _splitEnabled = false; // split is its own toggle, not a category
  final Set<String> _selectedFriendIds = {};
  bool _splitEqual = true;
  bool _iOweThem = false; // false ⇒ they owe me; true ⇒ I owe them
  final Map<String, TextEditingController> _customShares = {};

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _date = e?.date ?? DateTime.now();
    if (e != null) {
      _amountController.text = e.amount.amount.toStringAsFixed(2);
      _titleController.text = e.title;
      _type = e.type;
      _categoryId = e.categoryId;
      for (final s in e.splitDetails) {
        _selectedFriendIds.add(s.friendId);
        _customShares[s.friendId] = TextEditingController(
            text: s.friendShareAmount.amount.toStringAsFixed(2));
      }
      if (e.splitDetails.isNotEmpty) {
        _splitEqual = false;
        _splitEnabled = true;
      }
      _iOweThem = e.splitDetails.any((s) => s.owedByUser);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    for (final c in _customShares.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<Category> _categoriesFor(SpendlyState state) =>
      state.activeCategories.where((c) => c.applicableType == _type).toList();

  double get _enteredAmount =>
      double.tryParse(_amountController.text.trim()) ?? 0;

  /// Each friend's share under the current split mode.
  ///
  /// "They owe me": the total is divided across the friends **and you** (you
  /// keep your own share). "I owe them": the total is divided across only the
  /// selected friends — your share is not part of it. Shares are computed with
  /// [SplitMath] so they sum exactly to the entered amount (no paise drift).
  Money _shareFor(String friendId, String currency) {
    if (_splitEqual) {
      if (_selectedFriendIds.isEmpty || _enteredAmount <= 0) {
        return Money.zero(currency);
      }
      final ids = _selectedFriendIds.toList();
      final participants = _iOweThem ? ids.length : ids.length + 1;
      final shares = SplitMath.equalShares(_enteredAmount, participants);
      final idx = ids.indexOf(friendId);
      if (idx < 0) return Money.zero(currency);
      return Money(shares[idx], currency);
    }
    final raw = double.tryParse(_customShares[friendId]?.text.trim() ?? '') ?? 0;
    return Money.amount(raw, currency);
  }

  void _toggleFriend(String id) {
    setState(() {
      if (_selectedFriendIds.contains(id)) {
        _selectedFriendIds.remove(id);
      } else {
        _selectedFriendIds.add(id);
        _customShares.putIfAbsent(id, () => TextEditingController());
      }
    });
  }

  /// Picks one or more device contacts and adds them all to this split. They
  /// become one-time participants unless "Save to Friends" is on in the picker.
  Future<void> _addFromContacts() async {
    final navigator = Navigator.of(context);
    final cubit = context.read<SpendlyCubit>();
    final picks = await navigator.push<List<ContactPick>>(
      MaterialPageRoute(
        builder: (_) => const ContactPickerScreen(multiSelect: true),
      ),
    );
    if (picks == null || picks.isEmpty) return;
    for (final pick in picks) {
      final friend = await cubit.addParticipantFromContact(
        name: pick.name,
        phone: pick.phone,
        save: pick.save,
      );
      _selectedFriendIds.add(friend.id);
      _customShares.putIfAbsent(friend.id, () => TextEditingController());
    }
    if (!mounted) return;
    setState(() {});
  }

  void _save(BuildContext context) {
    final amount = _enteredAmount;
    if (amount <= 0) {
      _toast(context, 'Enter a valid amount');
      return;
    }
    if (_categoryId == null) {
      _toast(context, 'Pick a category');
      return;
    }
    final cubit = context.read<SpendlyCubit>();
    final currency = cubit.state.currency;
    final now = DateTime.now();
    final date = _date;

    // Build splits when the user has turned on "Split with friends".
    final splits = <SplitDetails>[];
    if (_splitEnabled) {
      for (final fid in _selectedFriendIds) {
        final share = _shareFor(fid, currency);
        if (share.amount > 0) {
          // Preserve settled state when editing an existing split.
          final wasSettled = widget.existing?.splitDetails
                  .firstWhere(
                    (s) => s.friendId == fid,
                    orElse: () => const SplitDetails(
                        friendId: '', friendShareAmount: Money(0)),
                  )
                  .isSettled ??
              false;
          splits.add(SplitDetails(
            friendId: fid,
            friendShareAmount: share,
            isSettled: wasSettled,
            owedByUser: _iOweThem,
          ));
        }
      }
    }

    if (_isEditing) {
      final updated = widget.existing!.copyWith(
        title: _titleController.text.trim(),
        amount: Money.amount(amount, currency),
        date: date,
        categoryId: _categoryId!,
        type: _type,
        splitDetails: splits,
        lastUpdated: now,
      );
      cubit.updateTransaction(updated);
    } else {
      final txn = Transaction.create(
        title: _titleController.text.trim(),
        amount: Money.amount(amount, currency),
        date: date,
        categoryId: _categoryId!,
        type: _type,
        now: now,
        splitDetails: splits,
      );
      cubit.addTransaction(txn);
    }
    Navigator.of(context).pop();
  }

  void _toast(BuildContext context, String msg) =>
      showToast(context, msg, type: ToastType.error);

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null) return;
    setState(() {
      _date = DateTime(pickedDate.year, pickedDate.month, pickedDate.day,
          _date.hour, _date.minute);
    });
  }

  Future<void> _pickTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (pickedTime == null) return;
    setState(() {
      _date = DateTime(_date.year, _date.month, _date.day, pickedTime.hour,
          pickedTime.minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.92;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: BlocBuilder<SpendlyCubit, SpendlyState>(
        builder: (context, state) {
          final cats = _categoriesFor(state);

          return Container(
            constraints: BoxConstraints(maxHeight: maxHeight),
            decoration: BoxDecoration(
              color: AppColors.backgroundElevated,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Fixed draggable header (drag down to dismiss) ──────────
                const SizedBox(height: 12),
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
                const SizedBox(height: 14),
                Text(_isEditing ? 'Edit Transaction' : 'Add Transaction',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                // ── Scrollable form ────────────────────────────────────────
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _AmountField(
                            controller: _amountController,
                            type: _type,
                            onChanged: (_) => setState(() {})),
                        const SizedBox(height: 16),
                        _TypeSelector(
                          selected: _type,
                          onChanged: (t) => setState(() {
                            _type = t;
                            _categoryId = null;
                          }),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _titleController,
                          textCapitalization: TextCapitalization.sentences,
                          style: TextStyle(color: AppColors.textPrimary),
                          decoration:
                              _inputDecoration('Description (optional)'),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _PickerField(
                                icon: Icons.event_rounded,
                                label: Formatters.dateOnly(_date),
                                onTap: _pickDate,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _PickerField(
                                icon: Icons.schedule_rounded,
                                label: Formatters.time(_date),
                                onTap: _pickTime,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text('Category',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 13)),
                        const SizedBox(height: 12),
                        _CategoryGrid(
                          categories: cats,
                          selectedId: _categoryId,
                          onSelect: (id) => setState(() => _categoryId = id),
                        ),
                        const SizedBox(height: 18),
                        _SplitToggle(
                          value: _splitEnabled,
                          onChanged: (v) =>
                              setState(() => _splitEnabled = v),
                        ),
                        if (_splitEnabled) ...[
                          const SizedBox(height: 14),
                          _SplitDrawer(
                            state: state,
                            selectedFriendIds: _selectedFriendIds,
                            splitEqual: _splitEqual,
                            iOweThem: _iOweThem,
                            customShares: _customShares,
                            currency: state.currency,
                            shareFor: (id) => _shareFor(id, state.currency),
                            onToggleFriend: _toggleFriend,
                            onModeChanged: (equal) =>
                                setState(() => _splitEqual = equal),
                            onDirectionChanged: (v) =>
                                setState(() => _iOweThem = v),
                            onCustomChanged: () => setState(() {}),
                            onAddFromContacts: _addFromContacts,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                // ── Sticky save footer (always visible) ────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: _PrimaryButton(
                      label: _isEditing ? 'Save Changes' : 'Save Transaction',
                      onTap: () => _save(context),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.glassFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      );
}

class _PickerField extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _PickerField(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryBright, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  final TransactionType type;
  final ValueChanged<String> onChanged;
  const _AmountField(
      {required this.controller, required this.type, required this.onChanged});

  Color get _color => switch (type) {
        TransactionType.expense => AppColors.expense,
        TransactionType.income => AppColors.income,
        TransactionType.savings => AppColors.savings,
      };

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          Text('₹',
              style: TextStyle(
                  color: _color, fontSize: 32, fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              onChanged: onChanged,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: TextStyle(
                  color: _color, fontSize: 32, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: '0.00',
                hintStyle: TextStyle(color: AppColors.textMuted),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeSelector extends StatelessWidget {
  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;
  const _TypeSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _segment('Expense', TransactionType.expense, AppColors.expense),
          _segment('Income', TransactionType.income, AppColors.income),
          _segment('Savings', TransactionType.savings, AppColors.savings),
        ],
      ),
    );
  }

  Widget _segment(String label, TransactionType type, Color color) {
    final isSel = selected == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSel ? color.withValues(alpha: 0.2) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSel ? color : Colors.transparent),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSel ? color : AppColors.textSecondary,
              fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  const _CategoryGrid({
    required this.categories,
    required this.selectedId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return Text('No categories for this type',
          style: TextStyle(color: AppColors.textMuted));
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: categories.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 14,
        crossAxisSpacing: 10,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (_, i) {
        final c = categories[i];
        final isSel = c.id == selectedId;
        final color = AppColors.fromHex(c.colorHex);
        return GestureDetector(
          onTap: () => onSelect(c.id),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSel ? color : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: CategoryAvatar(category: c, size: 50),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Text(
                  c.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color:
                        isSel ? AppColors.textPrimary : AppColors.textSecondary,
                    fontSize: 11,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Standalone "Split with friends" switch — independent of the chosen category.
class _SplitToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SplitToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          Icon(Icons.group_rounded, color: AppColors.primaryBright, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Split with friends',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600)),
                Text('Track who owes who for this expense',
                    style:
                        TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: AppColors.primaryBright,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// The friends split section, shown when "Split with friends" is on.
class _SplitDrawer extends StatelessWidget {
  final SpendlyState state;
  final Set<String> selectedFriendIds;
  final bool splitEqual;
  final bool iOweThem;
  final Map<String, TextEditingController> customShares;
  final String currency;
  final Money Function(String friendId) shareFor;
  final ValueChanged<String> onToggleFriend;
  final ValueChanged<bool> onModeChanged;
  final ValueChanged<bool> onDirectionChanged;
  final VoidCallback onCustomChanged;
  final VoidCallback onAddFromContacts;

  const _SplitDrawer({
    required this.state,
    required this.selectedFriendIds,
    required this.splitEqual,
    required this.iOweThem,
    required this.customShares,
    required this.currency,
    required this.shareFor,
    required this.onToggleFriend,
    required this.onModeChanged,
    required this.onDirectionChanged,
    required this.onCustomChanged,
    required this.onAddFromContacts,
  });

  /// Saved friends plus any one-time participants currently selected (so a
  /// contact picked just for this split still shows a row here).
  List<Friend> get _participants {
    final saved = state.savedFriends;
    final extras = selectedFriendIds
        .where((id) => saved.every((f) => f.id != id))
        .map(state.friendById)
        .whereType<Friend>();
    return [...saved, ...extras];
  }

  @override
  Widget build(BuildContext context) {
    final participants = _participants;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.group_rounded, color: AppColors.primaryBright, size: 20),
              const SizedBox(width: 8),
              Text('Split with friends',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          // Direction: do friends owe me, or do I owe them?
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _modeChip(
                    'They owe me', !iOweThem, () => onDirectionChanged(false)),
                _modeChip(
                    'I owe them', iOweThem, () => onDirectionChanged(true)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Equal / Custom mode toggle
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _modeChip('Equal', splitEqual, () => onModeChanged(true)),
                _modeChip('Custom', !splitEqual, () => onModeChanged(false)),
              ],
            ),
          ),
          Text(
              participants.isEmpty
                  ? 'Add a friend or pick someone from your contacts'
                  : 'Tap friends to split with',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 10),
          ...[
            ...participants.map((f) {
              final selected = selectedFriendIds.contains(f.id);
              final share = shareFor(f.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary.withValues(alpha: 0.14)
                        : AppColors.glassFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? AppColors.primaryBright
                          : AppColors.glassStroke,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Large tap target for selection.
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => onToggleFriend(f.id),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: AppColors.primary
                                        .withValues(alpha: 0.25),
                                    child: Text(
                                      f.name.isNotEmpty
                                          ? f.name[0].toUpperCase()
                                          : '?',
                                      style: TextStyle(
                                          color: AppColors.primaryBright,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(f.name,
                                        style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w500)),
                                  ),
                                  Icon(
                                    selected
                                        ? Icons.check_circle_rounded
                                        : Icons.add_circle_outline_rounded,
                                    color: selected
                                        ? AppColors.primaryBright
                                        : AppColors.textMuted,
                                    size: 22,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Share amount (separate from the tap target).
                      if (selected)
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: splitEqual
                              ? Text(Formatters.money(share),
                                  style: TextStyle(
                                      color: AppColors.income,
                                      fontWeight: FontWeight.w600))
                              : SizedBox(
                                  width: 84,
                                  child: TextField(
                                    controller: customShares[f.id],
                                    onChanged: (_) => onCustomChanged(),
                                    keyboardType: const TextInputType
                                        .numberWithOptions(decimal: true),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                          RegExp(r'^\d*\.?\d{0,2}')),
                                    ],
                                    style: TextStyle(
                                        color: AppColors.textPrimary),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      prefixText: '₹',
                                      prefixStyle: TextStyle(
                                          color: AppColors.textSecondary),
                                      hintText: '0',
                                      hintStyle:
                                          TextStyle(color: AppColors.textMuted),
                                      filled: true,
                                      fillColor: AppColors.background,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                    ],
                  ),
                ),
              );
            }),
            if (selectedFriendIds.isNotEmpty) ...[
              const SizedBox(height: 4),
              ..._previews(),
              const SizedBox(height: 6),
            ],
            // Pick anyone from the phone's contacts to split with — even if
            // they aren't a saved friend.
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onAddFromContacts,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.person_add_alt_1_rounded,
                        color: AppColors.primaryBright, size: 20),
                    const SizedBox(width: 10),
                    Text('Add from contacts',
                        style: TextStyle(
                            color: AppColors.primaryBright,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _previews() {
    return selectedFriendIds.map((id) {
      final friend = state.friendById(id);
      final share = shareFor(id);
      if (share.amount <= 0) return const SizedBox.shrink();
      final name = friend?.name ?? 'Friend';
      return Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          iOweThem
              ? 'You will owe $name ${Formatters.money(share)}'
              : '$name will owe you ${Formatters.money(share)}',
          style: TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
      );
    }).toList();
  }

  Widget _modeChip(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.2)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected
                    ? AppColors.primaryBright
                    : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              )),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PrimaryButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.glow.withValues(alpha: 0.4),
              blurRadius: 16,
              spreadRadius: -2,
            ),
          ],
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
