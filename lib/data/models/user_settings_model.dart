import 'package:isar_community/isar.dart';

import '../../domain/entities/rollover_preference.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/value_objects/budget_value.dart';
import '../../domain/value_objects/upi_account.dart';

part 'user_settings_model.g.dart';

/// Single-row settings collection. Always stored under [singletonId].
@collection
class UserSettingsModel {
  /// Fixed primary key — there is only ever one settings row.
  Id id = singletonId;

  static const int singletonId = 0;

  late String userName;
  late double overallBudgetLimit;
  late double overallBudgetWarningThreshold;
  late double monthlySavingsGoal;

  @Enumerated(EnumType.name)
  late RolloverPreference rolloverPreference;

  bool rolloverEnabled = false;

  late double accumulatedFlexFundBalance;
  late bool isCloudSyncEnabled;
  late List<UpiAccountModel> upiAccounts;
  late String currency;
  late bool isDarkMode;
  late bool onboardingDone;
  String themePalette = 'violet';

  // Home screen section visibility (default on for pre-existing rows).
  bool showSavingsGoal = true;
  bool showSpendingByCategory = true;
  bool showFriendsSummary = true;
  bool showMyQr = true;

  /// Local-only timestamp of the last completed cloud sync.
  DateTime? lastSyncAt;

  /// Last settings change — the LWW clock for settings sync.
  DateTime? updatedAt;

  UserSettingsModel();

  factory UserSettingsModel.fromDomain(UserSettings s) {
    return UserSettingsModel()
      ..userName = s.userName
      ..overallBudgetLimit = s.overallBudget.limit
      ..overallBudgetWarningThreshold = s.overallBudget.warningThreshold
      ..monthlySavingsGoal = s.monthlySavingsGoal
      ..rolloverPreference = s.rolloverPreference
      ..rolloverEnabled = s.rolloverEnabled
      ..accumulatedFlexFundBalance = s.accumulatedFlexFundBalance
      ..isCloudSyncEnabled = s.isCloudSyncEnabled
      ..upiAccounts = s.upiAccounts.map(UpiAccountModel.fromDomain).toList()
      ..currency = s.currency
      ..isDarkMode = s.isDarkMode
      ..onboardingDone = s.onboardingDone
      ..themePalette = s.themePalette
      ..showSavingsGoal = s.showSavingsGoal
      ..showSpendingByCategory = s.showSpendingByCategory
      ..showFriendsSummary = s.showFriendsSummary
      ..showMyQr = s.showMyQr
      ..lastSyncAt = s.lastSyncAt
      ..updatedAt = s.updatedAt;
  }

  UserSettings toDomain() {
    return UserSettings(
      userName: userName,
      overallBudget: BudgetValue(
        limit: overallBudgetLimit,
        warningThreshold: overallBudgetWarningThreshold,
      ),
      monthlySavingsGoal: monthlySavingsGoal,
      rolloverPreference: rolloverPreference,
      rolloverEnabled: rolloverEnabled,
      accumulatedFlexFundBalance: accumulatedFlexFundBalance,
      isCloudSyncEnabled: isCloudSyncEnabled,
      upiAccounts: upiAccounts.map((a) => a.toDomain()).toList(),
      currency: currency,
      isDarkMode: isDarkMode,
      onboardingDone: onboardingDone,
      themePalette: themePalette,
      showSavingsGoal: showSavingsGoal,
      showSpendingByCategory: showSpendingByCategory,
      showFriendsSummary: showFriendsSummary,
      showMyQr: showMyQr,
      lastSyncAt: lastSyncAt,
      updatedAt: updatedAt,
    );
  }
}

@embedded
class UpiAccountModel {
  String accountId = '';
  String label = '';
  String upiId = '';
  bool isDefault = false;

  UpiAccountModel();

  factory UpiAccountModel.fromDomain(UpiAccount a) {
    return UpiAccountModel()
      ..accountId = a.id
      ..label = a.label
      ..upiId = a.upiId
      ..isDefault = a.isDefault;
  }

  UpiAccount toDomain() {
    return UpiAccount(
      id: accountId,
      label: label,
      upiId: upiId,
      isDefault: isDefault,
    );
  }
}
