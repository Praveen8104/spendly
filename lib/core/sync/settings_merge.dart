import '../../domain/entities/user_settings.dart';
import '../../domain/value_objects/upi_account.dart';

/// Merges a local and cloud [UserSettings] without losing data.
///
/// Settings sync as one object, so plain last-write-wins is dangerous: a
/// trivial change on an otherwise-empty profile (e.g. typing your name during
/// onboarding right after a reinstall) would otherwise clobber the cloud's
/// UPI IDs / budget / savings. This merge instead:
///   - uses the newer side (by [UserSettings.updatedAt]) as the base for
///     preferences/toggles and the name,
///   - **unions UPI accounts** by id (a UPI is never dropped),
///   - keeps a **non-zero** budget / savings over a zero one,
/// so money-bearing settings survive even when one side is empty.
UserSettings mergeUserSettings(UserSettings local, UserSettings cloud) {
  final zero = DateTime.fromMillisecondsSinceEpoch(0);
  final localAt = local.updatedAt ?? zero;
  final cloudAt = cloud.updatedAt ?? zero;
  final localNewer = !cloudAt.isAfter(localAt); // local wins ties
  final base = localNewer ? local : cloud;
  final other = localNewer ? cloud : local;

  // Union UPI accounts by id; the newer side wins an id clash (label edits).
  final upiById = <String, UpiAccount>{};
  for (final a in other.upiAccounts) {
    upiById[a.id] = a;
  }
  for (final a in base.upiAccounts) {
    upiById[a.id] = a;
  }
  var upi = upiById.values.toList();
  // Guarantee exactly one default.
  if (upi.isNotEmpty && !upi.any((a) => a.isDefault)) {
    upi = [
      upi.first.copyWith(isDefault: true),
      ...upi.skip(1),
    ];
  }

  double nonZero(double b, double o) => b != 0 ? b : o;

  return base.copyWith(
    userName: base.userName.isNotEmpty ? base.userName : other.userName,
    upiAccounts: upi,
    overallBudget: base.overallBudget.copyWith(
      limit: nonZero(base.overallBudget.limit, other.overallBudget.limit),
    ),
    monthlySavingsGoal:
        nonZero(base.monthlySavingsGoal, other.monthlySavingsGoal),
    // Preserve this device's local-only sync clock.
    lastSyncAt: local.lastSyncAt,
  );
}
