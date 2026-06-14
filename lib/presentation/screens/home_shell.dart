import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/update/update_service.dart';
import '../widgets/update_sheet.dart';
import '../state/spendly_cubit.dart';
import '../state/spendly_state.dart';
import '../widgets/glass_card.dart';
import 'dashboard/dashboard_screen.dart';
import 'add_transaction/add_transaction_sheet.dart';
import 'goals/goals_screen.dart';
import 'settings/settings_screen.dart';
import 'split_hub/split_hub_screen.dart';
import 'transactions/transactions_screen.dart';

/// Lets descendant screens switch the active bottom tab (e.g. Dashboard's
/// "See All" jumps to the History tab).
class HomeNavigation extends InheritedWidget {
  final void Function(int index) goToTab;

  const HomeNavigation({
    required this.goToTab,
    required super.child,
    super.key,
  });

  static HomeNavigation? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeNavigation>();

  @override
  bool updateShouldNotify(HomeNavigation oldWidget) => false;
}

/// Bottom tab indices.
abstract final class HomeTab {
  static const dashboard = 0;
  static const friends = 1;
  static const goals = 2;
  static const history = 3;
  static const settings = 4;
}

/// Root scaffold: the active tab body, a floating Add button (hidden on
/// Settings), and a 5-tab glass bottom bar.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _checkForUpdate();
  }

  /// One-shot OTA update check on launch — offers the new APK if the hosted
  /// manifest advertises a higher build. No-op when the updater is unconfigured.
  Future<void> _checkForUpdate() async {
    final update = await UpdateService().checkForUpdate();
    if (!mounted || update == null) return;
    // Let the first frame settle before showing the sheet.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showUpdateSheet(context, update);
    });
  }

  static const _tabs = [
    DashboardScreen(),
    SplitHubScreen(),
    GoalsScreen(),
    TransactionsScreen(),
    SettingsScreen(),
  ];

  void _openAddTransaction() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddTransactionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild the shell (nav bar, FAB, background, status bar) when the theme
    // or accent changes, so the whole app re-themes instantly.
    return BlocBuilder<SpendlyCubit, SpendlyState>(
      buildWhen: (a, b) =>
          a.settings.isDarkMode != b.settings.isDarkMode ||
          a.settings.themePalette != b.settings.themePalette,
      builder: (context, _) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.overlayStyleFor(AppColors.palette),
          child: HomeNavigation(
            goToTab: (i) => setState(() => _index = i),
            child: Scaffold(
              extendBody: true,
              backgroundColor: AppColors.background,
              body: SafeArea(
                bottom: false,
                child: IndexedStack(index: _index, children: _tabs),
              ),
              // Add-Transaction FAB only on Home & History — Friends/Goals have
              // their own add actions (so the FAB isn't mistaken for them).
              floatingActionButton: (_index == HomeTab.dashboard ||
                      _index == HomeTab.history)
                  ? _AddFab(onTap: _openAddTransaction)
                  : null,
              bottomNavigationBar: _GlassBottomBar(
                index: _index,
                onSelect: (i) => setState(() => _index = i),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AddFab extends StatelessWidget {
  final VoidCallback onTap;
  const _AddFab({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.primaryGradient,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const Icon(Icons.add_rounded, size: 30, color: Colors.white),
        ),
      ),
    );
  }
}

class _GlassBottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;

  const _GlassBottomBar({required this.index, required this.onSelect});

  static const _tabs = <(IconData, String, int)>[
    (Icons.dashboard_rounded, 'Home', HomeTab.dashboard),
    (Icons.call_split_rounded, 'Split', HomeTab.friends),
    (Icons.flag_rounded, 'Goals', HomeTab.goals),
    (Icons.receipt_long_rounded, 'History', HomeTab.history),
    (Icons.settings_rounded, 'Settings', HomeTab.settings),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        borderRadius: 28,
        glowColor: AppColors.glow,
        child: LayoutBuilder(
          builder: (context, c) {
            final cellW = c.maxWidth / _tabs.length;
            return SizedBox(
              height: 50,
              child: Stack(
                children: [
                  // Active pill jumps straight to the selected tab — no slide.
                  Positioned(
                    left: index * cellW,
                    top: 0,
                    bottom: 0,
                    width: cellW,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (final t in _tabs)
                        _NavItem(
                          icon: t.$1,
                          label: t.$2,
                          selected: index == t.$3,
                          onTap: () => onSelect(t.$3),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Colors flip instantly (cheap); only the pill behind animates.
    final color = selected ? Colors.white : AppColors.textSecondary;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                  color: color,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                )),
          ],
        ),
      ),
    );
  }
}
