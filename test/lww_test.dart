import 'package:flutter_test/flutter_test.dart';
import 'package:spendly_v2/core/sync/lww.dart';

void main() {
  group('lwwChoice (sync conflict resolution)', () {
    final earlier = DateTime(2026, 1, 1, 10);
    final later = DateTime(2026, 1, 1, 11);

    test('newer cloud wins', () {
      expect(lwwChoice(earlier, later), MergeChoice.takeCloud);
    });

    test('newer local wins', () {
      expect(lwwChoice(later, earlier), MergeChoice.takeLocal);
    });

    test('equal timestamps are in sync (no write either way)', () {
      expect(lwwChoice(earlier, earlier), MergeChoice.inSync);
    });
  });
}
