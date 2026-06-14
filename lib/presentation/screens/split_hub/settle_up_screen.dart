import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/friend.dart';
import '../../../domain/entities/transaction.dart';
import '../../../domain/value_objects/money.dart';
import '../../state/spendly_cubit.dart';
import '../../state/spendly_state.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';

/// Lists a friend's unsettled split bills, lets the user mark them settled, and
/// generates a UPI QR for on-the-spot payment.
class SettleUpScreen extends StatelessWidget {
  final String friendId;
  const SettleUpScreen({super.key, required this.friendId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Settle Up')),
      body: BlocBuilder<SpendlyCubit, SpendlyState>(
        builder: (context, state) {
          final friend = state.friendById(friendId);
          if (friend == null) {
            return const Center(child: Text('Friend not found'));
          }
          final bills = state.transactions
              .where((t) => t.splitDetails
                  .any((s) => s.friendId == friendId && !s.isSettled))
              .toList();
          final history = state.transactions
              .where((t) =>
                  t.splitDetails.any((s) => s.friendId == friendId))
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));
          final net = state.netWithFriend(friendId);
          final theyOwe = net > 0;
          final amount = Money(net.abs(), state.currency);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              GlassCard(
                gradient: AppColors.heroGradient,
                child: Column(
                  children: [
                    Text(friend.name,
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                        net == 0
                            ? 'All settled'
                            : theyOwe
                                ? '${Formatters.money(amount)} owed to you'
                                : 'You owe ${Formatters.money(amount)}',
                        style: TextStyle(
                            color: net == 0
                                ? AppColors.textMuted
                                : theyOwe
                                    ? AppColors.income
                                    : AppColors.expense)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text('Unsettled Bills',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              if (bills.isEmpty)
                GlassCard(
                  child: const EmptyState(
                    compact: true,
                    icon: Icons.check_circle_rounded,
                    title: 'All settled',
                    message: 'No outstanding bills with this person.',
                  ),
                )
              else
                ...bills.map((t) => _BillRow(txn: t, friendId: friendId)),
              const SizedBox(height: 24),
              if (net != 0) ...[
                if (theyOwe)
                  _RequestPaymentButton(
                    onTap: () =>
                        _requestPayment(context, friend.name, amount),
                  )
                else
                  // You owe the friend — open a UPI app to pay them.
                  _MakePaymentButton(
                    onTap: () => _makePayment(context, friend, amount),
                  ),
                const SizedBox(height: 12),
                _PrimaryButton(
                  label: 'Record Settle Up',
                  onTap: () => _settleAll(context, bills),
                ),
                // QR to collect only applies when the friend owes you.
                if (theyOwe) ...[
                  const SizedBox(height: 16),
                  _UpiQrCard(
                    state: state,
                    amount: amount,
                    payeeName: state.settings.userName,
                  ),
                ],
              ],
              const SizedBox(height: 24),
              Text('Split History',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text('Tap a row to mark it settled or undo',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              const SizedBox(height: 12),
              if (history.isEmpty)
                GlassCard(
                  child: EmptyState(
                    compact: true,
                    icon: Icons.history_rounded,
                    title: 'No splits yet',
                    message: 'Bills you split with ${friend.name} appear here.',
                  ),
                )
              else
                ...history.map((t) => _HistoryRow(txn: t, friendId: friendId)),
            ],
          );
        },
      ),
    );
  }

  void _settleAll(BuildContext context, List<Transaction> bills) {
    final cubit = context.read<SpendlyCubit>();
    // Snapshot exactly what we settle so UNDO restores only those.
    final settledIds = bills.map((t) => t.id).toList();
    for (final id in settledIds) {
      cubit.setSplitSettled(id, friendId, true);
    }
    showToast(
      context,
      'Marked as settled',
      type: ToastType.success,
      actionLabel: 'UNDO',
      onAction: () {
        for (final id in settledIds) {
          cubit.setSplitSettled(id, friendId, false);
        }
      },
    );
  }

  /// Opens a UPI app on the phone to pay the friend the [amount] you owe them.
  /// Goes straight to the app chooser — the friend's UPI id is pre-filled when
  /// known, otherwise the user picks/enters the payee inside their UPI app.
  Future<void> _makePayment(
      BuildContext context, Friend friend, Money amount) async {
    final overlay = Overlay.of(context, rootOverlay: true);
    final pa = friend.upiId?.trim() ?? '';
    final query = <String>[
      if (pa.isNotEmpty) 'pa=$pa',
      'pn=${Uri.encodeComponent(friend.name)}',
      'am=${amount.amount.toStringAsFixed(2)}',
      'cu=${amount.currency}',
    ].join('&');
    final uri = Uri.parse('upi://pay?$query');
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        showToastOnOverlay(overlay, 'No UPI app found to open',
            type: ToastType.error);
      }
    } catch (_) {
      showToastOnOverlay(overlay, 'Could not open a UPI app',
          type: ToastType.error);
    }
  }

  /// Shares a UPI payment request for everything this friend currently owes.
  void _requestPayment(BuildContext context, String friendName, Money owed) {
    final state = context.read<SpendlyCubit>().state;
    final upi = state.settings.defaultUpiAccount;
    final payee = state.settings.userName.isEmpty
        ? (upi?.label ?? 'me')
        : state.settings.userName;
    final link = upi == null
        ? 'Hi $friendName, please pay ${Formatters.money(owed)} you owe me.'
        : 'Hi $friendName, pay ${Formatters.money(owed)} you owe me via UPI: '
            'upi://pay?pa=${upi.upiId}&pn=${Uri.encodeComponent(payee)}&am=${owed.amount.toStringAsFixed(2)}&cu=${owed.currency}';
    SharePlus.instance.share(ShareParams(text: link));
  }
}

class _RequestPaymentButton extends StatelessWidget {
  final VoidCallback onTap;
  const _RequestPaymentButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.share_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text('Request Payment',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _MakePaymentButton extends StatelessWidget {
  final VoidCallback onTap;
  const _MakePaymentButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.account_balance_wallet_rounded,
                color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text('Make Payment',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  final Transaction txn;
  final String friendId;
  const _BillRow({required this.txn, required this.friendId});

  @override
  Widget build(BuildContext context) {
    final split =
        txn.splitDetails.firstWhere((s) => s.friendId == friendId);
    final amountColor =
        split.owedByUser ? AppColors.expense : AppColors.income;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(txn.title.isEmpty ? 'Split bill' : txn.title,
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500)),
                  Text(
                      '${split.owedByUser ? 'You owe' : 'Owes you'} · ${Formatters.dayLabel(txn.date)}',
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            Text(Formatters.money(split.friendShareAmount),
                style: TextStyle(
                    color: amountColor, fontWeight: FontWeight.w600)),
            IconButton(
              icon: Icon(Icons.check_circle_outline_rounded,
                  color: AppColors.textSecondary),
              onPressed: () {
                final cubit = context.read<SpendlyCubit>();
                cubit.setSplitSettled(txn.id, friendId, true);
                showToast(
                  context,
                  'Marked as settled',
                  type: ToastType.success,
                  actionLabel: 'UNDO',
                  onAction: () =>
                      cubit.setSplitSettled(txn.id, friendId, false),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final Transaction txn;
  final String friendId;
  const _HistoryRow({required this.txn, required this.friendId});

  @override
  Widget build(BuildContext context) {
    final split =
        txn.splitDetails.firstWhere((s) => s.friendId == friendId);
    final color = split.isSettled ? AppColors.income : AppColors.warning;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        // Tap to flip settled ↔ pending, so a settlement can be undone anytime.
        onTap: () => context
            .read<SpendlyCubit>()
            .setSplitSettled(txn.id, friendId, !split.isSettled),
        child: Row(
          children: [
            Icon(
              split.isSettled
                  ? Icons.check_circle_rounded
                  : Icons.schedule_rounded,
              color: color,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(txn.title.isEmpty ? 'Split bill' : txn.title,
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500)),
                  Text(Formatters.dayLabel(txn.date),
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Formatters.money(split.friendShareAmount),
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600)),
                Text(split.isSettled ? 'settled' : 'pending',
                    style: TextStyle(color: color, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UpiQrCard extends StatefulWidget {
  final SpendlyState state;
  final Money amount;
  final String payeeName;

  const _UpiQrCard({
    required this.state,
    required this.amount,
    required this.payeeName,
  });

  @override
  State<_UpiQrCard> createState() => _UpiQrCardState();
}

class _UpiQrCardState extends State<_UpiQrCard> {
  String? _selectedUpiId;

  @override
  Widget build(BuildContext context) {
    final accounts = widget.state.settings.upiAccounts;
    if (accounts.isEmpty) {
      return GlassCard(
        child: Text('Add a UPI ID in Settings to show a payment QR',
            style: TextStyle(color: AppColors.textMuted)),
      );
    }
    // Resolve the selected account (default to the user's default).
    final upi = accounts.firstWhere(
      (a) => a.id == _selectedUpiId,
      orElse: () => widget.state.settings.defaultUpiAccount ?? accounts.first,
    );
    final payee =
        widget.payeeName.isEmpty ? upi.label : widget.payeeName;
    final uri =
        'upi://pay?pa=${upi.upiId}&pn=${Uri.encodeComponent(payee)}&am=${widget.amount.amount.toStringAsFixed(2)}&cu=${widget.amount.currency}';

    return GlassCard(
      child: Column(
        children: [
          Text('Scan to Pay',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          // UPI account selector (when more than one is configured).
          if (accounts.length > 1)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: accounts.map((a) {
                final sel = a.id == upi.id;
                return GestureDetector(
                  onTap: () => setState(() => _selectedUpiId = a.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: sel
                          ? AppColors.primary.withValues(alpha: 0.22)
                          : AppColors.glassFill,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: sel
                              ? AppColors.primaryBright
                              : AppColors.glassStroke),
                    ),
                    child: Text(a.label,
                        style: TextStyle(
                            color: sel
                                ? AppColors.primaryBright
                                : AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight:
                                sel ? FontWeight.w600 : FontWeight.w400)),
                  ),
                );
              }).toList(),
            )
          else
            Text('${upi.label} · ${upi.upiId}',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: QrImageView(
              data: uri,
              size: 180,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text('${upi.upiId} · ${Formatters.money(widget.amount)}',
              style: TextStyle(color: AppColors.textSecondary)),
        ],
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
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: [AppColors.income, Color(0xFF2FA968)]),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text('Record Settle Up',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600)),
      ),
    );
  }
}
