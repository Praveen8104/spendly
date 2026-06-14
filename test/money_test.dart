import 'package:flutter_test/flutter_test.dart';
import 'package:spendly_v2/domain/value_objects/money.dart';

void main() {
  group('Money precision', () {
    test('round2 kills floating-point drift', () {
      expect(Money.round2(0.1 + 0.2), 0.3);
      expect(Money.round2(33.333333), 33.33);
      expect(Money.round2(33.335), 33.34); // rounds half up
    });

    test('addition stays paise-clean', () {
      const a = Money(0.1, 'INR');
      const b = Money(0.2, 'INR');
      expect((a + b).amount, 0.3); // not 0.30000000000000004
    });

    test('repeated additions do not drift', () {
      var total = const Money(0, 'INR');
      for (var i = 0; i < 10; i++) {
        total = total + const Money(0.1, 'INR');
      }
      expect(total.amount, 1.0);
    });

    test('division rounds to paise', () {
      final third = const Money(100, 'INR') / 3;
      expect(third.amount, 33.33);
    });

    test('Money.amount factory rounds raw input', () {
      expect(Money.amount(10.005).amount, 10.01);
      expect(Money.amount(10.004).amount, 10.0);
    });
  });
}
