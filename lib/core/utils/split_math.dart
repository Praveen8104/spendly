/// Pure helpers for dividing a bill into shares that sum **exactly** to the
/// total, to the paise — no floating-point drift, no "₹0.01 missing".
abstract final class SplitMath {
  /// Splits [total] equally across [participants], returning each share rounded
  /// to 2 decimals. The leftover paise from rounding are distributed one-each
  /// to the earliest participants (largest-remainder), so the shares always sum
  /// back to [total].
  ///
  /// Example: equalShares(100, 3) → [33.34, 33.33, 33.33] (sums to 100.00).
  static List<double> equalShares(double total, int participants) {
    if (participants <= 0) return const [];
    final totalPaise = (total * 100).round();
    final base = totalPaise ~/ participants;
    final remainder = totalPaise - base * participants; // 0..participants-1
    return List.generate(
      participants,
      (i) => (base + (i < remainder ? 1 : 0)) / 100,
    );
  }
}
