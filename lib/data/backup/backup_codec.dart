import '../../domain/entities/category.dart';
import '../../domain/entities/friend.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/rollover_preference.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/value_objects/budget_value.dart';
import '../../domain/value_objects/money.dart';
import '../../domain/value_objects/split_details.dart';
import '../../domain/value_objects/upi_account.dart';

/// Serializes the app's domain entities to/from plain JSON maps for the
/// backup (export/import) feature. Kept separate from the Isar models so the
/// on-disk backup format is stable and human-readable.
abstract final class BackupCodec {
  static const int version = 1;

  // ── Money ─────────────────────────────────────────────────────────────────
  static Map<String, dynamic> money(Money m) =>
      {'amount': m.amount, 'currency': m.currency};

  static Money moneyFrom(Map<String, dynamic> j) =>
      Money((j['amount'] as num).toDouble(), j['currency'] as String? ?? 'INR');

  // ── Transactions ───────────────────────────────────────────────────────────
  static Map<String, dynamic> transaction(Transaction t) => {
        'id': t.id,
        'title': t.title,
        'amount': money(t.amount),
        'date': t.date.toIso8601String(),
        'categoryId': t.categoryId,
        'type': t.type.name,
        'note': t.note,
        'paymentMode': t.paymentMode,
        'lastUpdated': t.lastUpdated.toIso8601String(),
        'splits': t.splitDetails.map(_split).toList(),
      };

  static Transaction transactionFrom(Map<String, dynamic> j) => Transaction(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        amount: moneyFrom(j['amount'] as Map<String, dynamic>),
        date: DateTime.parse(j['date'] as String),
        categoryId: j['categoryId'] as String? ?? '',
        type: TransactionType.values.byName(j['type'] as String? ?? 'expense'),
        note: j['note'] as String? ?? '',
        paymentMode: j['paymentMode'] as String? ?? 'CASH',
        lastUpdated: DateTime.parse(j['lastUpdated'] as String),
        splitDetails: ((j['splits'] as List?) ?? const [])
            .map((s) => _splitFrom(s as Map<String, dynamic>))
            .toList(),
      );

  static Map<String, dynamic> _split(SplitDetails s) => {
        'friendId': s.friendId,
        'amount': money(s.friendShareAmount),
        'isSettled': s.isSettled,
        'owedByUser': s.owedByUser,
      };

  static SplitDetails _splitFrom(Map<String, dynamic> j) => SplitDetails(
        friendId: j['friendId'] as String,
        friendShareAmount: moneyFrom(j['amount'] as Map<String, dynamic>),
        isSettled: j['isSettled'] as bool? ?? false,
        owedByUser: j['owedByUser'] as bool? ?? false,
      );

  // ── Categories ─────────────────────────────────────────────────────────────
  static Map<String, dynamic> category(Category c) => {
        'id': c.id,
        'name': c.name,
        'iconCode': c.iconCode,
        'colorHex': c.colorHex,
        'isActive': c.isActive,
        'type': c.applicableType.name,
        'sortOrder': c.sortOrder,
        'budget': c.budget == null ? null : _budget(c.budget!),
      };

  static Category categoryFrom(Map<String, dynamic> j) => Category(
        id: j['id'] as String,
        name: j['name'] as String,
        iconCode: j['iconCode'] as String? ?? '',
        colorHex: j['colorHex'] as String? ?? '#9E9E9E',
        isActive: j['isActive'] as bool? ?? true,
        applicableType:
            TransactionType.values.byName(j['type'] as String? ?? 'expense'),
        sortOrder: (j['sortOrder'] as num?)?.toInt() ?? 0,
        budget: j['budget'] == null
            ? null
            : _budgetFrom(j['budget'] as Map<String, dynamic>),
      );

  static Map<String, dynamic> _budget(BudgetValue b) =>
      {'limit': b.limit, 'warningThreshold': b.warningThreshold};

  static BudgetValue _budgetFrom(Map<String, dynamic> j) => BudgetValue(
        limit: (j['limit'] as num).toDouble(),
        warningThreshold: (j['warningThreshold'] as num?)?.toDouble() ?? 0.8,
      );

  // ── Friends ────────────────────────────────────────────────────────────────
  static Map<String, dynamic> friend(Friend f) => {
        'id': f.id,
        'name': f.name,
        'upiId': f.upiId,
        'phone': f.phone,
        'isSaved': f.isSaved,
        'profileImageUrl': f.profileImageUrl,
      };

  static Friend friendFrom(Map<String, dynamic> j) => Friend(
        id: j['id'] as String,
        name: j['name'] as String,
        upiId: j['upiId'] as String?,
        phone: j['phone'] as String?,
        isSaved: j['isSaved'] as bool? ?? true,
        profileImageUrl: j['profileImageUrl'] as String?,
      );

  // ── Goals ──────────────────────────────────────────────────────────────────
  static Map<String, dynamic> goal(Goal g) => {
        'id': g.id,
        'title': g.title,
        'target': money(g.targetAmount),
        'saved': money(g.savedAmount),
        'iconCode': g.iconCode,
        'colorHex': g.colorHex,
        'createdAt': g.createdAt.toIso8601String(),
        'lastUpdated': g.lastUpdated.toIso8601String(),
      };

  static Goal goalFrom(Map<String, dynamic> j) => Goal(
        id: j['id'] as String,
        title: j['title'] as String,
        targetAmount: moneyFrom(j['target'] as Map<String, dynamic>),
        savedAmount: moneyFrom(j['saved'] as Map<String, dynamic>),
        iconCode: j['iconCode'] as String? ?? '',
        colorHex: j['colorHex'] as String? ?? '#9E9E9E',
        createdAt: DateTime.parse(j['createdAt'] as String),
        lastUpdated: DateTime.parse(j['lastUpdated'] as String),
      );

  // ── Settings ───────────────────────────────────────────────────────────────
  static Map<String, dynamic> settings(UserSettings s) => {
        'userName': s.userName,
        'budgetLimit': s.overallBudget.limit,
        'budgetWarningThreshold': s.overallBudget.warningThreshold,
        'monthlySavingsGoal': s.monthlySavingsGoal,
        'rolloverPreference': s.rolloverPreference.name,
        'rolloverEnabled': s.rolloverEnabled,
        'accumulatedFlexFundBalance': s.accumulatedFlexFundBalance,
        'isCloudSyncEnabled': s.isCloudSyncEnabled,
        'currency': s.currency,
        'isDarkMode': s.isDarkMode,
        'onboardingDone': s.onboardingDone,
        'themePalette': s.themePalette,
        'updatedAt': s.updatedAt?.toIso8601String(),
        'upiAccounts': s.upiAccounts.map(_upi).toList(),
      };

  static UserSettings settingsFrom(Map<String, dynamic> j) => UserSettings(
        userName: j['userName'] as String? ?? '',
        overallBudget: BudgetValue(
          limit: (j['budgetLimit'] as num?)?.toDouble() ?? 0,
          warningThreshold:
              (j['budgetWarningThreshold'] as num?)?.toDouble() ?? 0.8,
        ),
        monthlySavingsGoal: (j['monthlySavingsGoal'] as num?)?.toDouble() ?? 0,
        rolloverPreference: RolloverPreference.fromStorage(
            j['rolloverPreference'] as String? ?? 'rolloverToNextMonth'),
        rolloverEnabled: j['rolloverEnabled'] as bool? ?? true,
        accumulatedFlexFundBalance:
            (j['accumulatedFlexFundBalance'] as num?)?.toDouble() ?? 0,
        isCloudSyncEnabled: j['isCloudSyncEnabled'] as bool? ?? false,
        currency: j['currency'] as String? ?? 'INR',
        isDarkMode: j['isDarkMode'] as bool? ?? true,
        onboardingDone: j['onboardingDone'] as bool? ?? false,
        themePalette: j['themePalette'] as String? ?? 'violet',
        updatedAt: j['updatedAt'] == null
            ? null
            : DateTime.tryParse(j['updatedAt'] as String),
        upiAccounts: ((j['upiAccounts'] as List?) ?? const [])
            .map((u) => _upiFrom(u as Map<String, dynamic>))
            .toList(),
      );

  static Map<String, dynamic> _upi(UpiAccount a) =>
      {'id': a.id, 'label': a.label, 'upiId': a.upiId, 'isDefault': a.isDefault};

  static UpiAccount _upiFrom(Map<String, dynamic> j) => UpiAccount(
        id: j['id'] as String,
        label: j['label'] as String,
        upiId: j['upiId'] as String,
        isDefault: j['isDefault'] as bool? ?? false,
      );
}
