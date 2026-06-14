import 'package:equatable/equatable.dart';

import 'rollover_preference.dart';
import '../value_objects/budget_value.dart';
import '../value_objects/upi_account.dart';

/// App-wide configuration and the user's financial targets. Effectively a
/// singleton entity (one per user/profile).
class UserSettings extends Equatable {
  final String userName;

  /// Overall monthly spending budget + warning threshold.
  final BudgetValue overallBudget;

  final double monthlySavingsGoal;

  final RolloverPreference rolloverPreference;

  /// Whether month-end rollover is applied at all. When false, leftover budget
  /// simply stays within its month.
  final bool rolloverEnabled;

  /// Running balance of the Flex Fund buffer (see [RolloverPreference]).
  final double accumulatedFlexFundBalance;

  final bool isCloudSyncEnabled;

  /// Configured UPI handles (Settle Up / Request Payment).
  final List<UpiAccount> upiAccounts;

  final String currency;
  final bool isDarkMode;
  final bool onboardingDone;

  /// Accent palette key (e.g. 'violet', 'ocean', 'emerald').
  final String themePalette;

  // ── Home screen section visibility (all default on) ────────────────────────
  final bool showSavingsGoal;
  final bool showSpendingByCategory;
  final bool showFriendsSummary;
  final bool showMyQr;

  /// Local-only: when cloud sync last completed. NOT synced to the cloud (so it
  /// reflects this device), hence excluded from the backup serialization.
  final DateTime? lastSyncAt;

  /// When these settings were last changed — used as the Last-Write-Wins clock
  /// for resolving settings conflicts during sync. Synced to the cloud.
  final DateTime? updatedAt;

  const UserSettings({
    this.userName = '',
    this.overallBudget = const BudgetValue(limit: 0),
    this.monthlySavingsGoal = 0.0,
    this.rolloverPreference = RolloverPreference.rolloverToNextMonth,
    this.rolloverEnabled = false,
    this.accumulatedFlexFundBalance = 0.0,
    this.isCloudSyncEnabled = false,
    this.upiAccounts = const [],
    this.currency = 'INR',
    this.isDarkMode = true,
    this.onboardingDone = false,
    this.themePalette = 'violet',
    this.showSavingsGoal = true,
    this.showSpendingByCategory = true,
    this.showFriendsSummary = true,
    this.showMyQr = true,
    this.lastSyncAt,
    this.updatedAt,
  });

  UpiAccount? get defaultUpiAccount {
    if (upiAccounts.isEmpty) return null;
    return upiAccounts.firstWhere(
      (a) => a.isDefault,
      orElse: () => upiAccounts.first,
    );
  }

  UserSettings copyWith({
    String? userName,
    BudgetValue? overallBudget,
    double? monthlySavingsGoal,
    RolloverPreference? rolloverPreference,
    bool? rolloverEnabled,
    double? accumulatedFlexFundBalance,
    bool? isCloudSyncEnabled,
    List<UpiAccount>? upiAccounts,
    String? currency,
    bool? isDarkMode,
    bool? onboardingDone,
    String? themePalette,
    bool? showSavingsGoal,
    bool? showSpendingByCategory,
    bool? showFriendsSummary,
    bool? showMyQr,
    DateTime? lastSyncAt,
    DateTime? updatedAt,
  }) {
    return UserSettings(
      userName: userName ?? this.userName,
      overallBudget: overallBudget ?? this.overallBudget,
      monthlySavingsGoal: monthlySavingsGoal ?? this.monthlySavingsGoal,
      rolloverPreference: rolloverPreference ?? this.rolloverPreference,
      rolloverEnabled: rolloverEnabled ?? this.rolloverEnabled,
      accumulatedFlexFundBalance:
          accumulatedFlexFundBalance ?? this.accumulatedFlexFundBalance,
      isCloudSyncEnabled: isCloudSyncEnabled ?? this.isCloudSyncEnabled,
      upiAccounts: upiAccounts ?? this.upiAccounts,
      currency: currency ?? this.currency,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      themePalette: themePalette ?? this.themePalette,
      showSavingsGoal: showSavingsGoal ?? this.showSavingsGoal,
      showSpendingByCategory:
          showSpendingByCategory ?? this.showSpendingByCategory,
      showFriendsSummary: showFriendsSummary ?? this.showFriendsSummary,
      showMyQr: showMyQr ?? this.showMyQr,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        userName,
        overallBudget,
        monthlySavingsGoal,
        rolloverPreference,
        rolloverEnabled,
        accumulatedFlexFundBalance,
        isCloudSyncEnabled,
        upiAccounts,
        currency,
        isDarkMode,
        onboardingDone,
        themePalette,
        showSavingsGoal,
        showSpendingByCategory,
        showFriendsSummary,
        showMyQr,
        lastSyncAt,
        updatedAt,
      ];
}
