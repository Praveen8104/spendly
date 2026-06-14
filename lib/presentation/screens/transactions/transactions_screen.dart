import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/transaction.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../state/spendly_cubit.dart';
import '../../state/spendly_state.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';
import '../transaction_details/transaction_details_screen.dart';

enum SortMode {
  dateDesc('Newest first', 'Newest'),
  dateAsc('Oldest first', 'Oldest'),
  amountDesc('Amount: high to low', 'High ₹'),
  amountAsc('Amount: low to high', 'Low ₹');

  const SortMode(this.label, this.short);
  final String label;
  final String short;
}

/// Full transaction history with a sticky search bar, type filter chips, sort
/// menu, and date-grouped sections (Today / Yesterday / date).
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _query = '';
  TransactionType? _typeFilter; // null = all types
  SortMode _sort = SortMode.dateDesc;

  bool get _isDateSort =>
      _sort == SortMode.dateDesc || _sort == SortMode.dateAsc;

  @override
  Widget build(BuildContext context) {
    // Bottom-tab body (no Scaffold/AppBar).
    return BlocBuilder<SpendlyCubit, SpendlyState>(
      builder: (context, state) {
        final filtered = _applyFilters(state.transactions);
        final groups = _isDateSort ? _groupByDay(filtered) : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
              child: Row(
                children: [
                  Text('History',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.bold)),
                  const Spacer(),
                  _SortPill(
                    sort: _sort,
                    onSort: (m) => setState(() => _sort = m),
                  ),
                ],
              ),
            ),
            _SearchBar(onChanged: (v) => setState(() => _query = v)),
            _TypeFilterRow(
              selectedType: _typeFilter,
              onType: (t) => setState(() => _typeFilter = t),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: (_query.isNotEmpty || _typeFilter != null)
                          ? const EmptyState(
                              icon: Icons.search_off_rounded,
                              title: 'No matches',
                              message:
                                  'Try a different search or filter.',
                            )
                          : const EmptyState(
                              icon: Icons.receipt_long_rounded,
                              title: 'No transactions yet',
                              message:
                                  'Tap the + button to record your first one.',
                            ),
                    )
                  : _isDateSort
                      ? ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 150),
                          itemCount: groups!.length,
                          itemBuilder: (_, i) => _DayGroup(
                            label: groups[i].label,
                            transactions: groups[i].items,
                            state: state,
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 150),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: TransactionRow(
                                transaction: filtered[i], state: state),
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }

  List<Transaction> _applyFilters(List<Transaction> all) {
    final q = _query.trim().toLowerCase();
    final list = all.where((t) {
      final matchesQuery = q.isEmpty || t.title.toLowerCase().contains(q);
      final matchesType = _typeFilter == null || t.type == _typeFilter;
      return matchesQuery && matchesType;
    }).toList();
    switch (_sort) {
      case SortMode.dateDesc:
        list.sort((a, b) => b.date.compareTo(a.date));
      case SortMode.dateAsc:
        list.sort((a, b) => a.date.compareTo(b.date));
      case SortMode.amountDesc:
        list.sort((a, b) => b.amount.amount.compareTo(a.amount.amount));
      case SortMode.amountAsc:
        list.sort((a, b) => a.amount.amount.compareTo(b.amount.amount));
    }
    return list;
  }

  List<_Group> _groupByDay(List<Transaction> txns) {
    final groups = <_Group>[];
    for (final t in txns) {
      final label = Formatters.dayLabel(t.date);
      if (groups.isNotEmpty && groups.last.label == label) {
        groups.last.items.add(t);
      } else {
        groups.add(_Group(label, [t]));
      }
    }
    return groups;
  }
}

class _Group {
  final String label;
  final List<Transaction> items;
  _Group(this.label, this.items);
}

/// Full-width, horizontally scrollable transaction-type filter pills. Sorting
/// lives separately in the header so the two controls never crowd each other.
class _TypeFilterRow extends StatelessWidget {
  final TransactionType? selectedType;
  final ValueChanged<TransactionType?> onType;

  const _TypeFilterRow({required this.selectedType, required this.onType});

  Color _accentFor(TransactionType? t) => switch (t) {
        TransactionType.expense => AppColors.expense,
        TransactionType.income => AppColors.income,
        TransactionType.savings => AppColors.savings,
        null => AppColors.primaryBright,
      };

  @override
  Widget build(BuildContext context) {
    const entries = <(TransactionType?, String)>[
      (null, 'All'),
      (TransactionType.expense, 'Expense'),
      (TransactionType.income, 'Income'),
      (TransactionType.savings, 'Savings'),
    ];
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
        children: [
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _TypePill(
                label: e.$2,
                accent: _accentFor(e.$1),
                selected: e.$1 == selectedType,
                onTap: () => onType(e.$1),
              ),
            ),
        ],
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;
  const _TypePill({
    required this.label,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? accent : AppColors.glassFill,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
              color: selected ? accent : AppColors.glassStroke),
        ),
        child: Text(label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textSecondary,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            )),
      ),
    );
  }
}

class _SortPill extends StatelessWidget {
  final SortMode sort;
  final ValueChanged<SortMode> onSort;
  const _SortPill({required this.sort, required this.onSort});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<SortMode>(
      color: AppColors.backgroundElevated,
      initialValue: sort,
      onSelected: onSort,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (_) => SortMode.values
          .map((m) => PopupMenuItem(
                value: m,
                child: Row(
                  children: [
                    if (m == sort)
                      Icon(Icons.check_rounded,
                          size: 18, color: AppColors.primaryBright)
                    else
                      const SizedBox(width: 18),
                    const SizedBox(width: 8),
                    Text(m.label,
                        style: TextStyle(
                          color: m == sort
                              ? AppColors.primaryBright
                              : AppColors.textPrimary,
                        )),
                  ],
                ),
              ))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.glassStroke),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swap_vert_rounded,
                size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Text(sort.short,
                style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const _SearchBar({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        onChanged: onChanged,
        style: TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Search transactions',
          hintStyle: TextStyle(color: AppColors.textMuted),
          prefixIcon: Icon(Icons.search_rounded, color: AppColors.textSecondary),
          filled: true,
          fillColor: AppColors.glassFill,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
      ),
    );
  }
}

class _DayGroup extends StatelessWidget {
  final String label;
  final List<Transaction> transactions;
  final SpendlyState state;

  const _DayGroup({
    required this.label,
    required this.transactions,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
          child: Text(label,
              style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ),
        ...transactions.map((t) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TransactionRow(transaction: t, state: state),
            )),
      ],
    );
  }
}

/// A single tappable ledger row → opens the details screen.
class TransactionRow extends StatelessWidget {
  final Transaction transaction;
  final SpendlyState state;

  const TransactionRow({
    super.key,
    required this.transaction,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final cat = state.categoryById(t.categoryId);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TransactionDetailsScreen(transactionId: t.id),
        ),
      ),
      child: Row(
        children: [
          CategoryAvatar(category: cat),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        t.title.isEmpty ? (cat?.name ?? 'Transaction') : t.title,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                    if (t.isSplit) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.group_rounded,
                          size: 14, color: AppColors.primaryBright),
                    ],
                  ],
                ),
                Text(Formatters.time(t.date),
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          Text(
            Formatters.moneySigned(t.amount, isExpense: t.isExpense),
            style: TextStyle(
              color: t.isExpense ? AppColors.expense : AppColors.income,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
