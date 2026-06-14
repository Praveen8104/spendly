import 'package:flutter_test/flutter_test.dart';
import 'package:spendly_v2/core/sync/settings_merge.dart';
import 'package:spendly_v2/domain/entities/user_settings.dart';
import 'package:spendly_v2/domain/value_objects/budget_value.dart';
import 'package:spendly_v2/domain/value_objects/upi_account.dart';

void main() {
  final t1 = DateTime(2026, 1, 1, 10);
  final t2 = DateTime(2026, 1, 1, 11); // newer

  const hdfc =
      UpiAccount(id: 'u1', label: 'HDFC', upiId: 'me@hdfc', isDefault: true);

  group('mergeUserSettings — data preservation', () {
    test('empty-but-newer local does NOT wipe cloud money settings', () {
      // The onboarding-after-reinstall bug: fresh local (just a name, newer)
      // vs cloud holding the real UPI/budget/savings.
      final local = UserSettings(userName: 'Praveen', updatedAt: t2);
      final cloud = UserSettings(
        upiAccounts: const [hdfc],
        overallBudget: const BudgetValue(limit: 50000),
        monthlySavingsGoal: 10000,
        updatedAt: t1,
      );

      final m = mergeUserSettings(local, cloud);

      expect(m.userName, 'Praveen');               // kept the newer name
      expect(m.upiAccounts, [hdfc]);               // UPI survived
      expect(m.overallBudget.limit, 50000);        // budget survived
      expect(m.monthlySavingsGoal, 10000);         // savings survived
    });

    test('UPI accounts are unioned across both sides', () {
      const a = UpiAccount(id: 'u1', label: 'HDFC', upiId: 'me@hdfc',
          isDefault: true);
      const b = UpiAccount(id: 'u2', label: 'SBI', upiId: 'me@sbi');
      final local = UserSettings(upiAccounts: const [a], updatedAt: t2);
      final cloud = UserSettings(upiAccounts: const [b], updatedAt: t1);

      final ids = mergeUserSettings(local, cloud).upiAccounts
          .map((e) => e.id)
          .toSet();
      expect(ids, {'u1', 'u2'});
    });

    test('newer non-zero budget is preferred when both set', () {
      final local = UserSettings(
          overallBudget: const BudgetValue(limit: 60000), updatedAt: t2);
      final cloud = UserSettings(
          overallBudget: const BudgetValue(limit: 50000), updatedAt: t1);
      expect(mergeUserSettings(local, cloud).overallBudget.limit, 60000);
    });

    test('keeps exactly one default UPI', () {
      const a = UpiAccount(id: 'u1', label: 'HDFC', upiId: 'me@hdfc');
      const b = UpiAccount(id: 'u2', label: 'SBI', upiId: 'me@sbi');
      final local = UserSettings(upiAccounts: const [a], updatedAt: t2);
      final cloud = UserSettings(upiAccounts: const [b], updatedAt: t1);
      final defaults = mergeUserSettings(local, cloud)
          .upiAccounts
          .where((e) => e.isDefault)
          .length;
      expect(defaults, 1);
    });

    test('local-only lastSyncAt is preserved from local', () {
      final local = UserSettings(lastSyncAt: t2, updatedAt: t1);
      final cloud = UserSettings(updatedAt: t2);
      expect(mergeUserSettings(local, cloud).lastSyncAt, t2);
    });
  });
}
