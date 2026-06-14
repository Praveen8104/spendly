import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/transaction.dart';
import '../../../domain/value_objects/split_details.dart';
import '../../state/spendly_cubit.dart';
import '../../state/spendly_state.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/glass_card.dart';
import '../add_transaction/add_transaction_sheet.dart';

/// Full detail view for a single transaction, reached by tapping a ledger row.
class TransactionDetailsScreen extends StatelessWidget {
  final String transactionId;
  const TransactionDetailsScreen({super.key, required this.transactionId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Details')),
      body: BlocBuilder<SpendlyCubit, SpendlyState>(
        builder: (context, state) {
          Transaction? txn;
          for (final t in state.transactions) {
            if (t.id == transactionId) {
              txn = t;
              break;
            }
          }
          if (txn == null) {
            return Center(
              child: Text('Transaction deleted',
                  style: TextStyle(color: AppColors.textMuted)),
            );
          }
          final t = txn;
          final cat = state.categoryById(t.categoryId);
          final amountColor = switch (t.type.name) {
            'income' => AppColors.income,
            'savings' => AppColors.savings,
            _ => AppColors.expense,
          };

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              GlassCard(
                gradient: AppColors.heroGradient,
                child: Column(
                  children: [
                    CategoryAvatar(category: cat, size: 64),
                    const SizedBox(height: 12),
                    Text(t.title.isEmpty ? (cat?.name ?? 'Transaction') : t.title,
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(
                      Formatters.moneySigned(t.amount, isExpense: t.isExpense),
                      style: TextStyle(
                          color: amountColor,
                          fontSize: 30,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(Formatters.fullDate(t.date),
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _MetaCard(txn: t, categoryName: cat?.name ?? 'Uncategorized'),
              if (t.isSplit) ...[
                const SizedBox(height: 16),
                _SplitCard(txn: t, state: state),
              ],
              const SizedBox(height: 16),
              _Actions(txn: t),
            ],
          );
        },
      ),
    );
  }
}

class _MetaCard extends StatelessWidget {
  final Transaction txn;
  final String categoryName;
  const _MetaCard({required this.txn, required this.categoryName});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        children: [
          _row(Icons.category_rounded, 'Category', categoryName),
          Divider(color: AppColors.glassStroke, height: 20),
          _row(Icons.payments_rounded, 'Payment Mode', txn.paymentMode),
          if (txn.note.isNotEmpty) ...[
            Divider(color: AppColors.glassStroke, height: 20),
            _row(Icons.notes_rounded, 'Note', txn.note),
          ],
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.accentCyan, size: 20),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: AppColors.textSecondary)),
        const Spacer(),
        Flexible(
          child: Text(value,
              textAlign: TextAlign.right,
              style: TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }
}

class _SplitCard extends StatelessWidget {
  final Transaction txn;
  final SpendlyState state;
  const _SplitCard({required this.txn, required this.state});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Split Details',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              _StatusBadge(settled: txn.isFullySettled),
            ],
          ),
          const SizedBox(height: 4),
          // Tap a friend row to toggle settled/unsettled (so an accidental
          // settle can be undone). The Request button asks that one friend for
          // their share only.
          ...txn.splitDetails.map((s) {
            final friend = state.friendById(s.friendId);
            final name = friend?.name ?? 'Friend';
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => context
                  .read<SpendlyCubit>()
                  .setSplitSettled(txn.id, s.friendId, !s.isSettled),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      s.isSettled
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color:
                          s.isSettled ? AppColors.income : AppColors.textMuted,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                          s.owedByUser
                              ? 'You owe $name'
                              : '$name owes you',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              decoration: s.isSettled
                                  ? TextDecoration.lineThrough
                                  : null)),
                    ),
                    Text(Formatters.money(s.friendShareAmount),
                        style: TextStyle(
                            color: s.owedByUser
                                ? AppColors.expense
                                : AppColors.income,
                            fontWeight: FontWeight.w600)),
                    if (!s.isSettled && !s.owedByUser) ...[
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => _requestShare(context, s, name),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('Request',
                              style: TextStyle(
                                  color: AppColors.primaryBright,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
          if (!txn.isFullySettled) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () {
                final cubit = context.read<SpendlyCubit>();
                for (final s in txn.splitDetails) {
                  if (!s.isSettled) cubit.settleSplit(txn.id, s.friendId);
                }
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: [AppColors.income, const Color(0xFF2FA968)]),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text('Mark All Settled',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Shares a UPI payment request for a single friend's share only.
  void _requestShare(BuildContext context, SplitDetails s, String friendName) {
    final upi = state.settings.defaultUpiAccount;
    final amount = s.friendShareAmount;
    final payee = state.settings.userName.isEmpty
        ? (upi?.label ?? 'me')
        : state.settings.userName;
    final what = txn.title.isEmpty ? 'our split' : '"${txn.title}"';
    final link = upi == null
        ? 'Hi $friendName, please pay ${Formatters.money(amount)} for $what.'
        : 'Hi $friendName, pay ${Formatters.money(amount)} for $what via UPI: '
            'upi://pay?pa=${upi.upiId}&pn=${Uri.encodeComponent(payee)}&am=${amount.amount.toStringAsFixed(2)}&cu=${amount.currency}';
    SharePlus.instance.share(ShareParams(text: link));
  }
}

class _StatusBadge extends StatelessWidget {
  final bool settled;
  const _StatusBadge({required this.settled});

  @override
  Widget build(BuildContext context) {
    final color = settled ? AppColors.income : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(settled ? 'Settled' : 'Unsettled',
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _Actions extends StatelessWidget {
  final Transaction txn;
  const _Actions({required this.txn});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ActionButton(
          icon: Icons.edit_rounded,
          label: 'Edit',
          color: AppColors.accentCyan,
          onTap: () => _edit(context),
        ),
        _ActionButton(
          icon: Icons.delete_outline_rounded,
          label: 'Delete',
          color: AppColors.expense,
          onTap: () => _delete(context),
        ),
      ],
    );
  }

  void _edit(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTransactionSheet(existing: txn),
    );
  }

  void _delete(BuildContext context) {
    final cubit = context.read<SpendlyCubit>();
    showDialog(
      context: context,
      builder: (dc) => AlertDialog(
        backgroundColor: AppColors.backgroundElevated,
        title: Text('Delete transaction?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Text('This cannot be undone.',
            style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dc), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              cubit.deleteTransaction(txn.id);
              Navigator.pop(dc);
              Navigator.pop(context);
            },
            child: Text('Delete',
                style: TextStyle(color: AppColors.expense)),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 15, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
