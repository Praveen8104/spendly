import 'package:flutter_test/flutter_test.dart';
import 'package:spendly_v2/core/utils/split_math.dart';

void main() {
  group('SplitMath.equalShares', () {
    test('shares always sum exactly to the total', () {
      for (final total in [100.0, 99.99, 0.10, 1234.56, 7.0]) {
        for (var n = 1; n <= 7; n++) {
          final shares = SplitMath.equalShares(total, n);
          final sumPaise =
              shares.fold<int>(0, (a, s) => a + (s * 100).round());
          expect(sumPaise, (total * 100).round(),
              reason: 'total=$total n=$n shares=$shares');
        }
      }
    });

    test('₹100 across 3 → 33.34 + 33.33 + 33.33', () {
      expect(SplitMath.equalShares(100, 3), [33.34, 33.33, 33.33]);
    });

    test('even split has no remainder', () {
      expect(SplitMath.equalShares(100, 4), [25.0, 25.0, 25.0, 25.0]);
    });

    test('single participant gets the whole amount', () {
      expect(SplitMath.equalShares(49.99, 1), [49.99]);
    });

    test('zero participants returns empty', () {
      expect(SplitMath.equalShares(100, 0), isEmpty);
    });
  });
}
