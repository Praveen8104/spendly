import 'package:equatable/equatable.dart';

import '../../core/utils/month_range.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/friend.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/value_objects/money.dart';

/// Immutable snapshot of all app data + the month currently in focus.
/// Derived dashboard/analytics figures are computed as getters so they always
/// stay consistent with the underlying lists.
class SpendlyState extends Equatable {
  final bool loading;
  final List<Transaction> transactions;
  final List<Category> categories;
  final List<Friend> friends;
  final List<Goal> goals;
  final UserSettings settings;
  final DateTime focusedMonth;

  // ── Cloud sync status ──────────────────────────────────────────────────────
  /// Email of the signed-in Google account, or null when signed out.
  final String? cloudEmail;

  /// Google account display name & photo, when signed in.
  final String? cloudDisplayName;
  final String? cloudPhotoUrl;
  final bool syncing;
  final DateTime? lastSyncAt;
  final String? syncError;

  // Not const: derived figures are memoized in `late final` fields below, so
  // each is computed at most once per state instance (multiple widgets read the
  // same getters during one build).
  SpendlyState({
    this.loading = true,
    this.transactions = const [],
    this.categories = const [],
    this.friends = const [],
    this.goals = const [],
    this.settings = const UserSettings(),
    required this.focusedMonth,
    this.cloudEmail,
    this.cloudDisplayName,
    this.cloudPhotoUrl,
    this.syncing = false,
    this.lastSyncAt,
    this.syncError,
  });

  factory SpendlyState.initial(DateTime now) =>
      SpendlyState(focusedMonth: DateTime(now.year, now.month));

  String get currency => settings.currency;

  late final List<Category> activeCategories =
      categories.where((c) => c.isActive).toList();

  /// Friends the user has explicitly kept (shown in the Friends tab). Excludes
  /// one-time split participants picked from contacts ([Friend.isSaved] false).
  late final List<Friend> savedFriends =
      friends.where((f) => f.isSaved).toList();

  // O(1) id lookups instead of scanning the list each call.
  late final Map<String, Category> _categoriesById = {
    for (final c in categories) c.id: c
  };
  Category? categoryById(String id) => _categoriesById[id];

  late final Map<String, Friend> _friendsById = {
    for (final f in friends) f.id: f
  };
  Friend? friendById(String id) => _friendsById[id];

  // ── Month-scoped slices ───────────────────────────────────────────────────

  late final List<Transaction> monthTransactions = _computeMonthTransactions();

  List<Transaction> _computeMonthTransactions() {
    final start = MonthRange.startOfMonth(focusedMonth);
    final end = MonthRange.endOfMonth(focusedMonth);
    return transactions
        .where((t) => !t.date.isBefore(start) && !t.date.isAfter(end))
        .toList();
  }

  Money _sum(Iterable<Transaction> txns) => txns.fold(
        Money.zero(currency),
        (acc, t) => acc + Money(t.amount.amount, currency),
      );

  late final Money monthIncome =
      _sum(monthTransactions.where((t) => t.type.isIncome));

  late final Money monthExpense =
      _sum(monthTransactions.where((t) => t.type.isExpense));

  late final Money monthSavings =
      _sum(monthTransactions.where((t) => t.type.isSavings));

  /// Money still available after spending AND money moved into savings — a
  /// savings transfer reduces what's left to spend, so it's subtracted here.
  late final Money netBalance = monthIncome - monthExpense - monthSavings;

  // ── Budget ring ───────────────────────────────────────────────────────────

  double get overallBudgetLimit => settings.overallBudget.limit;

  double get budgetSpent => monthExpense.amount;

  double get budgetProgress =>
      overallBudgetLimit <= 0 ? 0 : (budgetSpent / overallBudgetLimit);

  Money get budgetRemaining =>
      Money(overallBudgetLimit - budgetSpent, currency);

  // ── Savings goal ──────────────────────────────────────────────────────────

  double get savingsProgress => settings.monthlySavingsGoal <= 0
      ? 0
      : (monthSavings.amount / settings.monthlySavingsGoal);

  // ── Friends ledger ────────────────────────────────────────────────────────
  // Computed in a single pass over all splits, then memoized — the per-friend
  // and total getters all read from it instead of re-scanning.

  late final _Ledger _ledger = _computeLedger();

  _Ledger _computeLedger() {
    final owes = <String, double>{}; // friend → owes you
    final owed = <String, double>{}; // friend → you owe them
    var totalOwes = 0.0;
    var totalOwed = 0.0;
    for (final t in transactions) {
      for (final s in t.splitDetails) {
        if (s.isSettled) continue;
        final amt = s.friendShareAmount.amount;
        if (s.owedByUser) {
          owed[s.friendId] = (owed[s.friendId] ?? 0) + amt;
          totalOwed += amt;
        } else {
          owes[s.friendId] = (owes[s.friendId] ?? 0) + amt;
          totalOwes += amt;
        }
      }
    }
    return _Ledger(owes, owed, Money.round2(totalOwes), Money.round2(totalOwed));
  }

  /// Total others owe you across all unsettled splits (you paid).
  late final Money owedToYou = Money(_ledger.totalOwes, currency);

  /// Total you owe others across all unsettled splits (a friend paid).
  late final Money youOwe = Money(_ledger.totalOwed, currency);

  /// Unsettled amount [friendId] owes you (you paid).
  Money friendOwesYou(String friendId) =>
      Money(Money.round2(_ledger.owes[friendId] ?? 0), currency);

  /// Unsettled amount you owe [friendId] (they paid).
  Money youOweFriend(String friendId) =>
      Money(Money.round2(_ledger.owed[friendId] ?? 0), currency);

  /// Net balance with a friend: positive ⇒ they owe you, negative ⇒ you owe
  /// them, zero ⇒ settled.
  double netWithFriend(String friendId) => Money.round2(
      (_ledger.owes[friendId] ?? 0) - (_ledger.owed[friendId] ?? 0));

  /// Back-compat alias: amount the friend owes you.
  Money owedByFriend(String friendId) => friendOwesYou(friendId);

  // ── Category breakdown (analytics donut) ──────────────────────────────────

  late final Map<String, double> expenseByCategory = () {
    final map = <String, double>{};
    for (final t in monthTransactions.where((t) => t.type.isExpense)) {
      map.update(t.categoryId, (v) => v + t.amount.amount,
          ifAbsent: () => t.amount.amount);
    }
    return map;
  }();

  /// Spend totals bucketed into weeks of the focused month (analytics bars).
  late final List<double> weeklyExpenseTotals = () {
    final weeks = List<double>.filled(6, 0);
    for (final t in monthTransactions.where((t) => t.type.isExpense)) {
      final w = MonthRange.weekOfMonth(t.date);
      if (w >= 0 && w < weeks.length) weeks[w] += t.amount.amount;
    }
    // Trim trailing empty weeks beyond week 5.
    return weeks.sublist(0, 5);
  }();

  late final List<Transaction> recentTransactions =
      ([...transactions]..sort((a, b) => b.date.compareTo(a.date)))
          .take(3)
          .toList();

  SpendlyState copyWith({
    bool? loading,
    List<Transaction>? transactions,
    List<Category>? categories,
    List<Friend>? friends,
    List<Goal>? goals,
    UserSettings? settings,
    DateTime? focusedMonth,
    String? cloudEmail,
    String? cloudDisplayName,
    String? cloudPhotoUrl,
    bool clearCloudEmail = false,
    bool? syncing,
    DateTime? lastSyncAt,
    String? syncError,
    bool clearSyncError = false,
  }) {
    return SpendlyState(
      loading: loading ?? this.loading,
      transactions: transactions ?? this.transactions,
      categories: categories ?? this.categories,
      friends: friends ?? this.friends,
      goals: goals ?? this.goals,
      settings: settings ?? this.settings,
      focusedMonth: focusedMonth ?? this.focusedMonth,
      cloudEmail: clearCloudEmail ? null : (cloudEmail ?? this.cloudEmail),
      cloudDisplayName:
          clearCloudEmail ? null : (cloudDisplayName ?? this.cloudDisplayName),
      cloudPhotoUrl:
          clearCloudEmail ? null : (cloudPhotoUrl ?? this.cloudPhotoUrl),
      syncing: syncing ?? this.syncing,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      syncError: clearSyncError ? null : (syncError ?? this.syncError),
    );
  }

  @override
  List<Object?> get props => [
        loading,
        transactions,
        categories,
        friends,
        goals,
        settings,
        focusedMonth,
        cloudEmail,
        cloudDisplayName,
        cloudPhotoUrl,
        syncing,
        lastSyncAt,
        syncError,
      ];
}

/// Memoized friend-ledger totals (computed once per state in a single pass).
class _Ledger {
  final Map<String, double> owes; // friendId → amount they owe you
  final Map<String, double> owed; // friendId → amount you owe them
  final double totalOwes;
  final double totalOwed;
  const _Ledger(this.owes, this.owed, this.totalOwes, this.totalOwed);
}
