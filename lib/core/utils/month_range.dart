/// Helpers for month/day/week boundaries used by dashboard & analytics
/// aggregation. Ported from the prior app's DateUtils.
abstract final class MonthRange {
  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);

  static DateTime endOfMonth(DateTime d) =>
      DateTime(d.year, d.month + 1, 1).subtract(const Duration(milliseconds: 1));

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  /// Monday as the first day of the week.
  static DateTime startOfWeek(DateTime d) {
    final monday = d.subtract(Duration(days: d.weekday - 1));
    return startOfDay(monday);
  }

  /// Index (0-based) of which week-of-month a date falls in, for the analytics
  /// weekly bar chart.
  static int weekOfMonth(DateTime d) => ((d.day - 1) ~/ 7);
}
