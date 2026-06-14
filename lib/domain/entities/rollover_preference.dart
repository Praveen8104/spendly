/// What happens to leftover monthly budget at the end of a month.
///
/// Surfaced in Settings → Rollover Preferences.
enum RolloverPreference {
  /// Add the leftover to next month's budget limit.
  rolloverToNextMonth,

  /// Add the leftover to the savings goal progress.
  sweepToSavings,

  /// Park the leftover in a Flex Fund buffer to cover future overspends.
  transferToFlexFund,

  /// Contribute the leftover toward savings goals.
  transferToGoals;

  String get storageKey => name;

  static RolloverPreference fromStorage(String key) =>
      RolloverPreference.values.firstWhere(
        (p) => p.name == key,
        orElse: () => RolloverPreference.rolloverToNextMonth,
      );
}
