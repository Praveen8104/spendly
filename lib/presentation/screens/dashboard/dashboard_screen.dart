import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/value_objects/money.dart';
import '../../state/spendly_cubit.dart';
import '../../state/spendly_state.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';
import '../analytics/analytics_screen.dart';
import '../home_shell.dart';
import '../transaction_details/transaction_details_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SpendlyCubit, SpendlyState>(
      builder: (context, state) {
        if (state.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        final s = state.settings;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
          children: [
            _Greeting(state: state),
            const SizedBox(height: 16),
            _NetBalanceHero(state: state),
            if (s.showSavingsGoal) ...[
              const SizedBox(height: 16),
              _SavingsGoalCard(state: state),
            ],
            if (s.showSpendingByCategory) ...[
              const SizedBox(height: 16),
              _SpendingByCategoryCard(state: state),
            ],
            if (s.showFriendsSummary) ...[
              const SizedBox(height: 16),
              _FriendsSummaryCard(state: state),
            ],
            const SizedBox(height: 16),
            _RecentActivity(state: state),
            if (s.showMyQr) ...[
              const SizedBox(height: 16),
              _MyQrCard(state: state),
            ],
          ],
        );
      },
    );
  }
}

class _Greeting extends StatelessWidget {
  final SpendlyState state;
  const _Greeting({required this.state});

  @override
  Widget build(BuildContext context) {
    // Prefer the signed-in Google name/photo, then the manual name.
    final name = (state.cloudDisplayName?.trim().isNotEmpty ?? false)
        ? state.cloudDisplayName!.trim()
        : state.settings.userName;
    final photo = state.cloudPhotoUrl;
    final display = name.isEmpty ? 'there' : name;
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    return Row(
      children: [
        // Profile avatar on the LEFT (decorative — Settings is a bottom tab).
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.primaryGradient,
            boxShadow: [
              BoxShadow(
                color: AppColors.glow.withValues(alpha: 0.35),
                blurRadius: 12,
                spreadRadius: -2,
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: photo != null
              ? Image.network(photo, fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Center(
                        child: Text(initial,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                      ))
              : Center(
                  child: name.isEmpty
                      ? const Icon(Icons.person_rounded, color: Colors.white)
                      : Text(initial,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Welcome back',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              Text('Hi, $display 👋',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        // Insights shortcut (top-right).
        IconButton(
          icon: Icon(Icons.pie_chart_rounded, color: AppColors.primaryBright),
          tooltip: 'Insights',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
          ),
        ),
      ],
    );
  }
}

class _NetBalanceHero extends StatelessWidget {
  final SpendlyState state;
  const _NetBalanceHero({required this.state});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      gradient: AppColors.heroGradient,
      glowColor: AppColors.glow,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Net Available Balance',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 6),
          // Animated counter — rolls to the new value when a transaction changes
          // the balance.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: state.netBalance.amount),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Text(
              Formatters.money(Money(value, state.currency)),
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 34,
                  fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _MiniIndicator(
                  label: 'Income',
                  amount: Formatters.money(state.monthIncome),
                  color: AppColors.income,
                  icon: Icons.arrow_downward_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniIndicator(
                  label: 'Expenses',
                  amount: Formatters.money(state.monthExpense),
                  color: AppColors.expense,
                  icon: Icons.arrow_upward_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniIndicator(
                  label: 'Savings',
                  amount: Formatters.money(state.monthSavings),
                  color: AppColors.savings,
                  icon: Icons.savings_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniIndicator extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  final IconData icon;

  const _MiniIndicator({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Shrinks to fit so large amounts never overflow the column.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(amount,
                style: TextStyle(
                    color: color, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// Compact spending-by-category donut + top categories; taps through to the
/// full Insights screen.
class _SpendingByCategoryCard extends StatelessWidget {
  final SpendlyState state;
  const _SpendingByCategoryCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final byCat = state.expenseByCategory;
    final total = byCat.values.fold<double>(0, (a, b) => a + b);
    final entries = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = entries.take(4).toList();

    return GlassCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Spending by Category',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              const Spacer(),
              Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 14),
          if (entries.isEmpty)
            const EmptyState(
              compact: true,
              icon: Icons.donut_large_rounded,
              title: 'No spending yet',
              message: 'Your category breakdown shows up here.',
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 112,
                  height: 112,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 34,
                          sections: entries.map((e) {
                            final cat = state.categoryById(e.key);
                            final color = cat == null
                                ? AppColors.textMuted
                                : AppColors.fromHex(cat.colorHex);
                            return PieChartSectionData(
                              value: e.value,
                              color: color,
                              radius: 18,
                              showTitle: false,
                            );
                          }).toList(),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Total',
                              style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 10)),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                                Formatters.moneyCompact(
                                    Money(total, state.currency)),
                                style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final e in top)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: _LegendRow(
                            color: () {
                              final cat = state.categoryById(e.key);
                              return cat == null
                                  ? AppColors.textMuted
                                  : AppColors.fromHex(cat.colorHex);
                            }(),
                            name: state.categoryById(e.key)?.name ?? 'Other',
                            amount: Formatters.moneyCompact(
                                Money(e.value, state.currency)),
                          ),
                        ),
                      if (entries.length > top.length)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text('+${entries.length - top.length} more',
                              style: TextStyle(
                                  color: AppColors.textMuted, fontSize: 11)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String name;
  final String amount;
  const _LegendRow(
      {required this.color, required this.name, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ),
        Text(amount,
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _SavingsGoalCard extends StatelessWidget {
  final SpendlyState state;
  const _SavingsGoalCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final goal = state.settings.monthlySavingsGoal;
    final progress = state.savingsProgress.clamp(0.0, 1.0);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Savings Goal',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              Text('${(progress * 100).toStringAsFixed(0)}% reached',
                  style: TextStyle(color: AppColors.income, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: goal <= 0 ? 0 : progress,
              minHeight: 12,
              backgroundColor: AppColors.glassFillStrong,
              valueColor: AlwaysStoppedAnimation(AppColors.income),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            goal <= 0
                ? 'Set a savings goal in Settings'
                : '${Formatters.money(state.monthSavings)} of ${Formatters.moneyCompact(Money(goal, state.currency))}',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _FriendsSummaryCard extends StatelessWidget {
  final SpendlyState state;
  const _FriendsSummaryCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: () => HomeNavigation.of(context)?.goToTab(HomeTab.friends),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Owed to you',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                Text(Formatters.money(state.owedToYou),
                    style: TextStyle(
                        color: AppColors.income,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Container(width: 1, height: 36, color: AppColors.glassStroke),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('You owe',
                      style:
                          TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  Text(Formatters.money(state.youOwe),
                      style: TextStyle(
                          color: AppColors.expense,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _RecentActivity extends StatelessWidget {
  final SpendlyState state;
  const _RecentActivity({required this.state});

  @override
  Widget build(BuildContext context) {
    final recent = state.recentTransactions;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Recent Activity',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              if (recent.isNotEmpty)
                GestureDetector(
                  onTap: () =>
                      HomeNavigation.of(context)?.goToTab(HomeTab.history),
                  child: Text('See All',
                      style: TextStyle(
                          color: AppColors.primaryBright, fontSize: 13)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            const EmptyState(
              compact: true,
              icon: Icons.receipt_long_rounded,
              title: 'Nothing here yet',
              message: 'Tap + to add your first transaction.',
            )
          else
            ...recent.map((t) {
              final cat = state.categoryById(t.categoryId);
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        TransactionDetailsScreen(transactionId: t.id),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      CategoryAvatar(category: cat),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                t.title.isEmpty
                                    ? (cat?.name ?? 'Transaction')
                                    : t.title,
                                style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w500)),
                            Text(Formatters.dayLabel(t.date),
                                style: TextStyle(
                                    color: AppColors.textMuted, fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(
                        Formatters.moneySigned(t.amount, isExpense: t.isExpense),
                        style: TextStyle(
                          color:
                              t.isExpense ? AppColors.expense : AppColors.income,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// Always-visible "My UPI QR" on the dashboard. The QR pops in with a
/// zoom-out (scale-up) entrance. When several UPI IDs exist, chips switch them.
class _MyQrCard extends StatefulWidget {
  final SpendlyState state;
  const _MyQrCard({required this.state});

  @override
  State<_MyQrCard> createState() => _MyQrCardState();
}

class _MyQrCardState extends State<_MyQrCard> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final accounts = widget.state.settings.upiAccounts;
    if (accounts.isEmpty) {
      return GlassCard(
        child: Row(
          children: [
            Icon(Icons.qr_code_2_rounded, color: AppColors.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Add a UPI ID in Settings to show your payment QR',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ),
          ],
        ),
      );
    }

    final idx = _selected.clamp(0, accounts.length - 1);
    final acc = accounts[idx];
    final name = widget.state.settings.userName.isEmpty
        ? acc.label
        : widget.state.settings.userName;
    final uri =
        'upi://pay?pa=${acc.upiId}&pn=${Uri.encodeComponent(name)}&cu=INR';

    return GlassCard(
      gradient: AppColors.heroGradient,
      glowColor: AppColors.glow,
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.qr_code_rounded, color: AppColors.primaryBright,
                  size: 20),
              const SizedBox(width: 8),
              Text('Scan to pay me',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 14),
          if (accounts.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < accounts.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => _selected = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: i == idx
                              ? AppColors.primary.withValues(alpha: 0.22)
                              : AppColors.glassFill,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: i == idx
                                  ? AppColors.primaryBright
                                  : AppColors.glassStroke),
                        ),
                        child: Text(accounts[i].label,
                            style: TextStyle(
                                color: i == idx
                                    ? AppColors.primaryBright
                                    : AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: i == idx
                                    ? FontWeight.w600
                                    : FontWeight.w400)),
                      ),
                    ),
                ],
              ),
            ),
          // Zoom-out pop entrance — re-runs whenever the selected UPI changes.
          TweenAnimationBuilder<double>(
            key: ValueKey(acc.id),
            tween: Tween(begin: 0.4, end: 1.0),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: QrImageView(
                data: uri,
                size: 190,
                backgroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(acc.label,
              style: TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          Text(acc.upiId,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ],
      ),
    );
  }
}
