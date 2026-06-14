// Domain-level smoke tests. Widget tests that boot the full app need Isar +
// path_provider mocks, so the UI is verified on-device instead (see run task).

import 'package:flutter_test/flutter_test.dart';
import 'package:spendly_v2/domain/entities/transaction.dart';
import 'package:spendly_v2/domain/entities/transaction_type.dart';
import 'package:spendly_v2/domain/value_objects/money.dart';

void main() {
  test('Money rejects currency mismatch on add', () {
    const a = Money(100, 'INR');
    const b = Money(5, 'USD');
    expect(() => a + b, throwsA(isA<CurrencyMismatchException>()));
  });

  test('Money adds within same currency', () {
    const a = Money(100, 'INR');
    const b = Money(50, 'INR');
    expect((a + b).amount, 150);
  });

  test('Two identical transactions get distinct ids (no collapse)', () {
    final date = DateTime(2026, 1, 1, 12);
    Transaction make() => Transaction.create(
          title: 'Coffee',
          amount: const Money(50, 'INR'),
          date: date,
          categoryId: 'cat_food',
          type: TransactionType.expense,
          now: date,
        );
    expect(make().id, isNot(make().id));
  });
}
