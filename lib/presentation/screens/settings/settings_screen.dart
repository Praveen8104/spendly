import 'dart:io';

import 'package:file_selector/file_selector.dart' as fs;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/rollover_preference.dart';
import '../../../domain/entities/user_settings.dart';
import '../../../domain/value_objects/money.dart';
import '../../../domain/value_objects/upi_account.dart';
import '../../state/spendly_cubit.dart';
import '../../state/spendly_state.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/glass_card.dart';
import 'category_manager_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Bottom-tab body (no Scaffold/AppBar).
    return BlocBuilder<SpendlyCubit, SpendlyState>(
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
          children: [
            Text('Settings',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _ProfileCard(state: state),
            _SectionLabel('Account'),
            _CloudSyncCard(state: state),
            _SectionLabel('Payments'),
            _TitledCard(
              title: 'My UPI IDs',
              icon: Icons.account_balance_wallet_rounded,
              child: _UpiCard(state: state),
            ),
            _SectionLabel('Preferences'),
            _TitledCard(
              title: 'Appearance',
              icon: Icons.palette_rounded,
              child: _AppearanceCard(state: state),
            ),
            const SizedBox(height: 12),
            _CollapsibleCard(
              title: 'Home Screen',
              icon: Icons.dashboard_customize_rounded,
              child: _HomeSectionsCard(state: state),
            ),
            const SizedBox(height: 12),
            _ManageCategoriesCard(state: state),
            const SizedBox(height: 12),
            _TitledCard(
              title: 'Budget & Savings',
              icon: Icons.savings_rounded,
              child: _BudgetCard(state: state),
            ),
            const SizedBox(height: 12),
            _TitledCard(
              title: 'Rollover Preference',
              icon: Icons.sync_alt_rounded,
              child: _RolloverCard(state: state),
            ),
            _SectionLabel('Data'),
            _TitledCard(
              title: 'Backup & Restore',
              icon: Icons.backup_rounded,
              child: _BackupBody(),
            ),
            const SizedBox(height: 24),
            const Center(child: _VersionFooter()),
          ],
        );
      },
    );
  }
}

/// Shows the installed app version + build at the bottom of Settings.
class _VersionFooter extends StatelessWidget {
  const _VersionFooter();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snap) {
        final info = snap.data;
        // Show only the human version name; the build number is internal.
        final label = info == null ? '' : 'Spendly ${info.version}';
        return Text(label,
            style: TextStyle(color: AppColors.textMuted, fontSize: 12));
      },
    );
  }
}

/// Small uppercase group heading between settings sections.
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
      child: Text(text.toUpperCase(),
          style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1)),
    );
  }
}

/// A plain (non-collapsing) glass card with an icon + title header and body.
class _TitledCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _TitledCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.accentCyan, size: 20),
              const SizedBox(width: 12),
              Text(title,
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

/// A titled glass card whose body collapses/expands when the header is tapped.
class _CollapsibleCard extends StatefulWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _CollapsibleCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  State<_CollapsibleCard> createState() => _CollapsibleCardState();
}

class _CollapsibleCardState extends State<_CollapsibleCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Row(
              children: [
                Icon(widget.icon, color: AppColors.accentCyan, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(widget.title,
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                ),
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.expand_more_rounded,
                      color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: widget.child,
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}

class _CloudSyncCard extends StatelessWidget {
  final SpendlyState state;
  const _CloudSyncCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SpendlyCubit>();
    final signedIn = state.cloudEmail != null;

    // Firebase not set up on this build → tell the user, don't pretend.
    if (!cubit.cloudAvailable) {
      return GlassCard(
        child: Row(
          children: [
            Icon(Icons.cloud_off_rounded, color: AppColors.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cloud Sync',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600)),
                  Text('Not configured on this build',
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_sync_rounded, color: AppColors.accentCyan),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(signedIn ? 'Synced with Google' : 'Cloud Sync',
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600)),
                    Text(
                        state.syncing
                            ? 'Syncing…'
                            : signedIn
                                ? '${state.cloudEmail}'
                                : 'Sign in to back up & sync across devices',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 12)),
                    if (signedIn && !state.syncing)
                      Text(
                          state.settings.lastSyncAt == null
                              ? 'Not synced yet'
                              : 'Last synced ${Formatters.relativeTime(state.settings.lastSyncAt!)}',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 11)),
                  ],
                ),
              ),
              if (state.syncing)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.primaryBright),
                ),
            ],
          ),
          if (state.syncError != null) ...[
            const SizedBox(height: 8),
            Text(state.syncError!,
                style: TextStyle(color: AppColors.expense, fontSize: 12)),
          ],
          const SizedBox(height: 14),
          if (!signedIn)
            _CloudButton(
              icon: Icons.login_rounded,
              label: 'Sign in with Google',
              filled: true,
              onTap: state.syncing ? null : () => cubit.signInAndSync(),
            )
          else
            Row(
              children: [
                Expanded(
                  child: _CloudButton(
                    icon: Icons.sync_rounded,
                    label: 'Sync now',
                    filled: true,
                    onTap: state.syncing
                        ? null
                        : () {
                            showToast(context, 'Syncing your data…',
                                type: ToastType.info);
                            cubit.syncNow();
                          },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CloudButton(
                    icon: Icons.logout_rounded,
                    label: 'Sign out',
                    filled: false,
                    onTap: state.syncing
                        ? null
                        : () => _confirmSignOut(context, cubit),
                  ),
                ),
              ],
            ),
          if (signedIn) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: state.syncing
                    ? null
                    : () => _confirmDeleteCloud(context, cubit),
                icon: Icon(Icons.cloud_off_rounded,
                    color: AppColors.expense, size: 18),
                label: Text('Delete cloud data & sign out',
                    style: TextStyle(color: AppColors.expense)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmDeleteCloud(
      BuildContext context, SpendlyCubit cubit) async {
    final overlay = Overlay.of(context, rootOverlay: true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dc) => AlertDialog(
        backgroundColor: AppColors.backgroundElevated,
        title: Text('Delete cloud data & sign out?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
            'This permanently erases everything backed up to the cloud for '
            'this account and signs you out, so nothing re-uploads. Data on '
            'this device is kept. This cannot be undone.',
            style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dc, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dc, true),
            child: Text('Delete', style: TextStyle(color: AppColors.expense)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await cubit.deleteCloudData();
      showToastOnOverlay(overlay, 'Cloud data deleted · signed out',
          type: ToastType.success);
    } catch (_) {
      showToastOnOverlay(overlay, 'Could not delete cloud data',
          type: ToastType.error);
    }
  }

  Future<void> _confirmSignOut(BuildContext context, SpendlyCubit cubit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dc) => AlertDialog(
        backgroundColor: AppColors.backgroundElevated,
        title: Text('Sign out?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
            'Your data stays on this device. You can sign back in anytime to '
            'resume syncing.',
            style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dc, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dc, true),
            child: Text('Sign out',
                style: TextStyle(color: AppColors.expense)),
          ),
        ],
      ),
    );
    if (confirmed == true) await cubit.signOutOfCloud();
  }
}

class _CloudButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback? onTap;

  const _CloudButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            gradient: filled ? AppColors.primaryGradient : null,
            color: filled ? null : AppColors.glassFill,
            borderRadius: BorderRadius.circular(14),
            border: filled
                ? null
                : Border.all(color: AppColors.glassStroke),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 18,
                  color: filled ? Colors.white : AppColors.textSecondary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: filled ? Colors.white : AppColors.textSecondary,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManageCategoriesCard extends StatelessWidget {
  final SpendlyState state;
  const _ManageCategoriesCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CategoryManagerScreen()),
      ),
      child: Row(
        children: [
          Icon(Icons.category_rounded, color: AppColors.accentCyan),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Manage Categories',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500)),
          ),
          Text('${state.categories.length}',
              style: TextStyle(color: AppColors.textMuted)),
          Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

/// Toggles for which cards appear on the Home (dashboard) screen.
class _HomeSectionsCard extends StatelessWidget {
  final SpendlyState state;
  const _HomeSectionsCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    final cubit = context.read<SpendlyCubit>();
    Widget toggle(String label, bool value, UserSettings Function(bool) apply) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(label, style: TextStyle(color: AppColors.textPrimary)),
        value: value,
        activeThumbColor: AppColors.primaryBright,
        onChanged: (v) => cubit.saveSettings(apply(v)),
      );
    }

    return Column(
      children: [
        toggle('Savings Goal', s.showSavingsGoal,
            (v) => s.copyWith(showSavingsGoal: v)),
        toggle('Spending by Category', s.showSpendingByCategory,
            (v) => s.copyWith(showSpendingByCategory: v)),
        toggle('Owed to you / You owe', s.showFriendsSummary,
            (v) => s.copyWith(showFriendsSummary: v)),
        toggle('My UPI QR', s.showMyQr, (v) => s.copyWith(showMyQr: v)),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final SpendlyState state;
  const _ProfileCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final signedIn = state.cloudEmail != null;
    // When signed in, the Google account name/photo takes over.
    final googleName = state.cloudDisplayName?.trim() ?? '';
    final name = signedIn && googleName.isNotEmpty
        ? googleName
        : state.settings.userName;
    final photo = state.cloudPhotoUrl;
    final subtitle =
        signedIn ? (state.cloudEmail ?? 'Signed in') : 'Not signed in to Google';
    return GlassCard(
      gradient: AppColors.heroGradient,
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.glassFillStrong,
            backgroundImage: photo != null ? NetworkImage(photo) : null,
            child: photo != null
                ? null
                : Icon(Icons.person_rounded,
                    color: AppColors.textPrimary, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name.isEmpty ? 'Set your name' : name,
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          // Manual name edit only matters when not signed in.
          if (!signedIn)
            IconButton(
              icon: Icon(Icons.edit_rounded, color: AppColors.primaryBright),
              onPressed: () => _editName(context, state.settings.userName),
            ),
        ],
      ),
    );
  }

  void _editName(BuildContext context, String current) {
    final controller = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (dc) => AlertDialog(
        backgroundColor: AppColors.backgroundElevated,
        title: Text('Your Name',
            style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          style: TextStyle(color: AppColors.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () {
              context.read<SpendlyCubit>().saveSettings(
                  state.settings.copyWith(userName: controller.text.trim()));
              Navigator.pop(dc);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  final SpendlyState state;
  const _AppearanceCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    final cubit = context.read<SpendlyCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
          // Light / Dark segmented toggle.
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _modeSegment(context, 'Light', Icons.light_mode_rounded,
                    !s.isDarkMode, () => cubit.saveSettings(s.copyWith(isDarkMode: false))),
                _modeSegment(context, 'Dark', Icons.dark_mode_rounded,
                    s.isDarkMode, () => cubit.saveSettings(s.copyWith(isDarkMode: true))),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Accent',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 10),
          Row(
            children: AppPalette.keys.map((key) {
              final preview = AppPalette.resolve(key, s.isDarkMode);
              final selected = s.themePalette == key;
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () => cubit.saveSettings(s.copyWith(themePalette: key)),
                  child: Column(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: preview.primaryGradient,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? AppColors.textPrimary
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: selected
                            ? const Icon(Icons.check_rounded,
                                color: Colors.white, size: 20)
                            : null,
                      ),
                      const SizedBox(height: 4),
                      Text(preview.name,
                          style: TextStyle(
                              color: selected
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                              fontSize: 11)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
    );
  }

  Widget _modeSegment(BuildContext context, String label, IconData icon,
      bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.2)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: selected ? AppColors.primaryBright : Colors.transparent),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 18,
                  color: selected
                      ? AppColors.primaryBright
                      : AppColors.textSecondary),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                    color: selected
                        ? AppColors.primaryBright
                        : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final SpendlyState state;
  const _BudgetCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    final cubit = context.read<SpendlyCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _BudgetTile(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Monthly Budget',
                value: Formatters.moneyCompact(
                    Money(s.overallBudget.limit, state.currency)),
                color: AppColors.primaryBright,
                onTap: () => _editNumber(
                  context,
                  'Monthly Budget',
                  s.overallBudget.limit,
                  (v) => cubit.saveSettings(
                    s.copyWith(
                        overallBudget: s.overallBudget.copyWith(limit: v)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BudgetTile(
                icon: Icons.savings_rounded,
                label: 'Savings Goal',
                value: Formatters.moneyCompact(
                    Money(s.monthlySavingsGoal, state.currency)),
                color: AppColors.savings,
                onTap: () => _editNumber(
                  context,
                  'Savings Goal',
                  s.monthlySavingsGoal,
                  (v) => cubit
                      .saveSettings(s.copyWith(monthlySavingsGoal: v)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _EditableRow(
          label: 'Warning Threshold',
          value:
              '${(s.overallBudget.warningThreshold * 100).toStringAsFixed(0)}%',
          onEdit: () => _editNumber(
            context,
            'Warning Threshold (%)',
            s.overallBudget.warningThreshold * 100,
            (v) => cubit.saveSettings(
              s.copyWith(
                  overallBudget: s.overallBudget
                      .copyWith(warningThreshold: (v / 100).clamp(0, 1))),
            ),
          ),
        ),
      ],
    );
  }

  void _editNumber(BuildContext context, String title, double current,
      ValueChanged<double> onSave) {
    final controller =
        TextEditingController(text: current == 0 ? '' : current.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (dc) => AlertDialog(
        backgroundColor: AppColors.backgroundElevated,
        title: Text(title, style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: TextStyle(color: AppColors.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () {
              final v = double.tryParse(controller.text.trim());
              if (v != null) onSave(v);
              Navigator.pop(dc);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _RolloverCard extends StatelessWidget {
  final SpendlyState state;
  const _RolloverCard({required this.state});

  static const _options = <(RolloverPreference, String, IconData)>[
    (RolloverPreference.rolloverToNextMonth, 'Rollover to next month',
        Icons.calendar_month_rounded),
    (RolloverPreference.sweepToSavings, 'Sweep to Savings',
        Icons.savings_rounded),
    (RolloverPreference.transferToFlexFund, 'Transfer to Flex Fund',
        Icons.account_balance_rounded),
    (RolloverPreference.transferToGoals, 'Send to Goals', Icons.flag_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    final cubit = context.read<SpendlyCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Master on/off.
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Enable rollover',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500)),
                  Text('Carry unused budget forward each month',
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            Switch(
              value: s.rolloverEnabled,
              activeThumbColor: AppColors.primaryBright,
              onChanged: (v) =>
                  cubit.saveSettings(s.copyWith(rolloverEnabled: v)),
            ),
          ],
        ),
        if (s.rolloverEnabled) ...[
          const SizedBox(height: 8),
          Text('Where should leftover budget go?',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 10),
          for (final o in _options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _SelectableRow(
                icon: o.$3,
                label: o.$2,
                selected: s.rolloverPreference == o.$1,
                onTap: () =>
                    cubit.saveSettings(s.copyWith(rolloverPreference: o.$1)),
              ),
            ),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Leftover budget stays within its month.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ),
      ],
    );
  }
}

/// A tappable, highlighted option row (radio replacement).
class _SelectableRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SelectableRow({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.14)
              : AppColors.glassFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primaryBright : AppColors.glassStroke,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 20,
                color: selected
                    ? AppColors.primaryBright
                    : AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w400)),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.circle_outlined,
              size: 20,
              color: selected ? AppColors.primaryBright : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _UpiCard extends StatelessWidget {
  final SpendlyState state;
  const _UpiCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final accounts = state.settings.upiAccounts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
          if (accounts.isEmpty)
            Text('No UPI IDs yet',
                style: TextStyle(color: AppColors.textMuted))
          else
            ...accounts.map((a) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => _upiSheet(context, existing: a),
                  leading: Icon(Icons.account_balance_wallet_rounded,
                      color: AppColors.accentCyan),
                  title: Text(a.label,
                      style: TextStyle(color: AppColors.textPrimary)),
                  subtitle: Text(a.upiId,
                      style: TextStyle(color: AppColors.textMuted)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (a.isDefault)
                        Icon(Icons.star_rounded, color: AppColors.warning),
                      const SizedBox(width: 4),
                      Icon(Icons.edit_rounded,
                          color: AppColors.textMuted, size: 18),
                    ],
                  ),
                )),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _addUpi(context),
              icon: Icon(Icons.add_circle_outline_rounded,
                  color: AppColors.primaryBright, size: 20),
              label: Text('Add UPI ID',
                  style: TextStyle(color: AppColors.primaryBright)),
            ),
          ),
        ],
    );
  }

  void _addUpi(BuildContext context) => _upiSheet(context);

  /// Add (when [existing] is null) or edit a UPI account. Editing also lets the
  /// user change the label/ID, mark it the default, or delete it.
  void _upiSheet(BuildContext context, {UpiAccount? existing}) {
    final labelController = TextEditingController(text: existing?.label ?? '');
    final upiController = TextEditingController(text: existing?.upiId ?? '');
    final cubit = context.read<SpendlyCubit>();
    var makeDefault = existing?.isDefault ?? false;

    void save() {
      final label = labelController.text.trim();
      final upi = upiController.text.trim();
      if (label.isEmpty || upi.isEmpty) return;
      final s = state.settings;
      final List<UpiAccount> updated;
      if (existing == null) {
        final now = DateTime.now();
        final willBeDefault = makeDefault || s.upiAccounts.isEmpty;
        updated = [
          ...s.upiAccounts
              .map((a) => willBeDefault ? a.copyWith(isDefault: false) : a),
          UpiAccount(
            id: 'upi_${now.microsecondsSinceEpoch}',
            label: label,
            upiId: upi,
            isDefault: willBeDefault,
          ),
        ];
      } else {
        updated = s.upiAccounts.map((a) {
          if (a.id == existing.id) {
            return a.copyWith(
                label: label, upiId: upi, isDefault: makeDefault);
          }
          // Only one account may be the default at a time.
          return makeDefault ? a.copyWith(isDefault: false) : a;
        }).toList();
        // Never leave the list without a default.
        if (updated.isNotEmpty && !updated.any((a) => a.isDefault)) {
          updated[0] = updated[0].copyWith(isDefault: true);
        }
      }
      cubit.saveSettings(s.copyWith(upiAccounts: updated));
      Navigator.of(context).pop();
    }

    void delete() {
      final s = state.settings;
      final updated =
          s.upiAccounts.where((a) => a.id != existing!.id).toList();
      // Promote a new default if we removed the default one.
      if (updated.isNotEmpty && !updated.any((a) => a.isDefault)) {
        updated[0] = updated[0].copyWith(isDefault: true);
      }
      cubit.saveSettings(s.copyWith(upiAccounts: updated));
      Navigator.of(context).pop();
    }

    showAppSheet(
      context,
      title: existing == null ? 'Add UPI ID' : 'Edit UPI ID',
      primaryLabel: existing == null ? 'Add UPI ID' : 'Save Changes',
      children: [
        AppField(
            controller: labelController,
            label: 'Label (e.g. HDFC Bank)',
            autofocus: existing == null),
        AppField(
            controller: upiController,
            label: 'UPI ID (name@bank)',
            textCapitalization: TextCapitalization.none),
        StatefulBuilder(
          builder: (context, setSheet) => SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Set as default',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 14)),
            value: makeDefault,
            activeThumbColor: AppColors.primaryBright,
            onChanged: (v) => setSheet(() => makeDefault = v),
          ),
        ),
        if (existing != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: delete,
              icon: Icon(Icons.delete_outline_rounded,
                  color: AppColors.expense, size: 20),
              label: Text('Delete UPI ID',
                  style: TextStyle(color: AppColors.expense)),
            ),
          ),
      ],
      onPrimary: save,
    );
  }
}

/// Export-to-file and import-from-file actions for full data backup.
class _BackupBody extends StatelessWidget {
  const _BackupBody();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ActionRow(
          icon: Icons.upload_file_rounded,
          label: 'Export backup',
          subtitle: 'Save all data as JSON or Excel',
          onTap: () => _export(context),
        ),
        const SizedBox(height: 10),
        _ActionRow(
          icon: Icons.download_rounded,
          label: 'Import backup',
          subtitle: 'Restore from a JSON or Excel backup',
          onTap: () => _import(context),
        ),
      ],
    );
  }

  static String _stamp() => DateTime.now()
      .toIso8601String()
      .replaceAll(':', '-')
      .split('.')
      .first;

  Future<void> _export(BuildContext context) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.backgroundElevated,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            ListTile(
              leading: Icon(Icons.data_object_rounded,
                  color: AppColors.primaryBright),
              title: Text('JSON (full backup)',
                  style: TextStyle(color: AppColors.textPrimary)),
              subtitle: Text('Can be imported back into Spendly',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              onTap: () => Navigator.pop(context, 'json'),
            ),
            ListTile(
              leading: Icon(Icons.table_chart_rounded,
                  color: AppColors.income),
              title: Text('Excel (.xlsx)',
                  style: TextStyle(color: AppColors.textPrimary)),
              subtitle: Text('For viewing in a spreadsheet app',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              onTap: () => Navigator.pop(context, 'excel'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    if (choice == 'json') {
      await _exportJson(context);
    } else {
      await _exportExcel(context);
    }
  }

  Future<void> _exportJson(BuildContext context) async {
    final cubit = context.read<SpendlyCubit>();
    final overlay = Overlay.of(context, rootOverlay: true);
    try {
      final jsonStr = cubit.exportJson();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/spendly_backup_${_stamp()}.json');
      await file.writeAsString(jsonStr);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        text: 'Spendly backup',
      ));
    } catch (e) {
      showToastOnOverlay(overlay, 'Export failed: $e', type: ToastType.error);
    }
  }

  Future<void> _exportExcel(BuildContext context) async {
    final cubit = context.read<SpendlyCubit>();
    final overlay = Overlay.of(context, rootOverlay: true);
    try {
      final bytes = cubit.exportExcelBytes();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/spendly_backup_${_stamp()}.xlsx');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile(file.path,
              mimeType:
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')
        ],
        text: 'Spendly backup (Excel)',
      ));
    } catch (e) {
      showToastOnOverlay(overlay, 'Export failed: $e', type: ToastType.error);
    }
  }

  Future<void> _import(BuildContext context) async {
    final cubit = context.read<SpendlyCubit>();
    final overlay = Overlay.of(context, rootOverlay: true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dc) => AlertDialog(
        backgroundColor: AppColors.backgroundElevated,
        title: Text('Import backup?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
            'Choose a Spendly JSON or Excel backup. Items with the same id are '
            'overwritten; new items are added.',
            style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dc, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(dc, true),
              child: const Text('Choose file')),
        ],
      ),
    );
    if (confirmed != true) return;
    final group = fs.XTypeGroup(
        label: 'Spendly backup', extensions: const ['json', 'xlsx']);
    final picked = await fs.openFile(acceptedTypeGroups: [group]);
    if (picked == null) return;
    try {
      final isExcel = picked.name.toLowerCase().endsWith('.xlsx');
      final counts = isExcel
          ? await cubit.importExcel(await picked.readAsBytes())
          : await cubit.importJson(await picked.readAsString());
      showToastOnOverlay(
        overlay,
        'Imported ${counts['transactions']} transactions · ${counts['friends']} friends · ${counts['categories']} categories',
        type: ToastType.success,
      );
    } catch (_) {
      showToastOnOverlay(overlay, 'Import failed — not a valid Spendly backup',
          type: ToastType.error);
    }
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.glassStroke),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryBright, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500)),
                  Text(subtitle,
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// A prominent tap-to-edit value tile used in the Budget section.
class _BudgetTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  const _BudgetTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.glassStroke),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 18),
                const Spacer(),
                Icon(Icons.edit_rounded,
                    color: AppColors.textMuted, size: 15),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _EditableRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onEdit;

  const _EditableRow({
    required this.label,
    required this.value,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(color: AppColors.textSecondary)),
            Row(
              children: [
                Text(value,
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600)),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded,
                    color: AppColors.textMuted, size: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
