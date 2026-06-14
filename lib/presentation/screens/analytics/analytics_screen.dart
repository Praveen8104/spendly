import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/value_objects/budget_value.dart';
import '../../../domain/value_objects/money.dart';
import '../../state/spendly_cubit.dart';
import '../../state/spendly_state.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Insights')),
      body: BlocBuilder<SpendlyCubit, SpendlyState>(
        builder: (context, state) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              _OverviewCard(state: state),
              const SizedBox(height: 16),
              _DonutCard(state: state),
              const SizedBox(height: 16),
              _WeeklyTrendCard(state: state),
              const SizedBox(height: 16),
              _BudgetThresholdsCard(state: state),
            ],
          );
        },
      ),
    );
  }
}

/// Month header + Income / Expense / Savings summary tiles.
class _OverviewCard extends StatelessWidget {
  final SpendlyState state;
  const _OverviewCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      gradient: AppColors.heroGradient,
      glowColor: AppColors.glow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_rounded,
                  color: AppColors.primaryBright, size: 20),
              const SizedBox(width: 8),
              Text('Overview',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(Formatters.monthName(state.focusedMonth),
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _Stat(
                label: 'Income',
                amount: Formatters.moneyCompact(state.monthIncome),
                color: AppColors.income,
                icon: Icons.south_west_rounded,
              ),
              _Stat(
                label: 'Expense',
                amount: Formatters.moneyCompact(state.monthExpense),
                color: AppColors.expense,
                icon: Icons.north_east_rounded,
              ),
              _Stat(
                label: 'Savings',
                amount: Formatters.moneyCompact(state.monthSavings),
                color: AppColors.savings,
                icon: Icons.savings_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  final IconData icon;
  const _Stat({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 5),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(amount,
                style: TextStyle(
                    color: color,
                    fontSize: 15,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _DonutCard extends StatelessWidget {
  final SpendlyState state;
  const _DonutCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final byCat = state.expenseByCategory;
    final total = byCat.values.fold<double>(0, (a, b) => a + b);
    // Largest categories first for a readable legend.
    final entries = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Spending by Category',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            const EmptyState(
              compact: true,
              icon: Icons.donut_large_rounded,
              title: 'No spending this month',
              message: 'Add some expenses to see where your money goes.',
            )
          else ...[
            SizedBox(
              height: 200,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 64,
                      sections: entries.map((e) {
                        final cat = state.categoryById(e.key);
                        final color = cat == null
                            ? AppColors.textMuted
                            : AppColors.fromHex(cat.colorHex);
                        return PieChartSectionData(
                          value: e.value,
                          color: color,
                          radius: 28,
                          showTitle: false,
                        );
                      }).toList(),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Total spent',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                      const SizedBox(height: 2),
                      Text(
                          Formatters.moneyCompact(Money(total, state.currency)),
                          style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...entries.map((e) {
              final cat = state.categoryById(e.key);
              final color = cat == null
                  ? AppColors.textMuted
                  : AppColors.fromHex(cat.colorHex);
              final pct = total == 0 ? 0.0 : e.value / total;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                                color: color, shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(cat?.name ?? 'Unknown',
                              style: TextStyle(
                                  color: AppColors.textPrimary, fontSize: 13)),
                        ),
                        Text('${(pct * 100).toStringAsFixed(0)}%',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 12)),
                        const SizedBox(width: 10),
                        Text(
                            Formatters.money(Money(e.value, state.currency)),
                            style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 5,
                        backgroundColor: AppColors.glassFillStrong,
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _WeeklyTrendCard extends StatelessWidget {
  final SpendlyState state;
  const _WeeklyTrendCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final weeks = state.weeklyExpenseTotals;
    final maxVal = weeks.fold<double>(0, (a, b) => b > a ? b : a);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Weekly Trend',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('Expenses per week this month',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 18),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                maxY: maxVal == 0 ? 100 : maxVal * 1.25,
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppColors.backgroundElevated,
                    getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                      Formatters.moneyCompact(
                          Money(rod.toY, state.currency)),
                      TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12),
                    ),
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('W${v.toInt() + 1}',
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 11)),
                      ),
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < weeks.length; i++)
                    BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                        toY: weeks[i],
                        width: 20,
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(7),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxVal == 0 ? 100 : maxVal * 1.25,
                          color: AppColors.glassFill,
                        ),
                      ),
                    ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetThresholdsCard extends StatelessWidget {
  final SpendlyState state;
  const _BudgetThresholdsCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final budgeted = state.categories.where((c) => c.budget != null).toList();
    final byCat = state.expenseByCategory;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Budget Thresholds',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          if (budgeted.isEmpty)
            const EmptyState(
              compact: true,
              icon: Icons.tune_rounded,
              title: 'No category budgets',
              message: 'Set per-category limits in Manage Categories.',
            )
          else
            ...budgeted.map((c) {
              final spent = byCat[c.id] ?? 0;
              final BudgetValue b = c.budget!;
              final progress = b.progress(spent).clamp(0.0, 1.0);
              Color color = AppColors.income;
              if (b.isExceeded(spent)) {
                color = AppColors.expense;
              } else if (b.isWarning(spent)) {
                color = AppColors.warning;
              }
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(c.name,
                            style: TextStyle(
                                color: AppColors.textPrimary, fontSize: 13)),
                        Text(
                          '${Formatters.moneyCompact(Money(spent, state.currency))} / ${Formatters.moneyCompact(Money(b.limit, state.currency))}',
                          style: TextStyle(color: color, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: AppColors.glassFillStrong,
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
