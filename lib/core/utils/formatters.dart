import 'package:intl/intl.dart';

import '../../domain/value_objects/money.dart';

/// Currency + date formatting helpers shared across screens.
abstract final class Formatters {
  static final Map<String, String> _symbols = {
    'INR': '₹',
    'USD': '\$',
    'EUR': '€',
    'GBP': '£',
  };

  static String symbol(String currency) => _symbols[currency] ?? '$currency ';

  /// "₹1,250.00"
  static String money(Money m) {
    final fmt = NumberFormat.currency(
      symbol: symbol(m.currency),
      decimalDigits: 2,
    );
    return fmt.format(m.amount);
  }

  /// Signed for ledger rows: "+₹500.00" / "-₹120.00".
  static String moneySigned(Money m, {required bool isExpense}) {
    final sign = isExpense ? '-' : '+';
    return '$sign${money(m.abs())}';
  }

  /// "₹1,250" — compact, no decimals, for hero figures.
  static String moneyCompact(Money m) {
    final fmt = NumberFormat.currency(
      symbol: symbol(m.currency),
      decimalDigits: 0,
    );
    return fmt.format(m.amount);
  }

  static String dayLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('EEE, d MMM').format(date);
  }

  static String time(DateTime date) => DateFormat('h:mm a').format(date);

  static String dateOnly(DateTime date) => DateFormat('d MMM yyyy').format(date);

  static String fullDate(DateTime date) =>
      DateFormat('EEE, d MMM yyyy · h:mm a').format(date);

  static String monthName(DateTime date) => DateFormat('MMMM yyyy').format(date);

  /// Compact relative time, e.g. "just now", "5 min ago", "2 h ago",
  /// "Yesterday", or a date for anything older than a week.
  static String relativeTime(DateTime time) {
    final d = DateTime.now().difference(time);
    if (d.inSeconds < 45) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    if (d.inDays == 1) return 'Yesterday';
    if (d.inDays < 7) return '${d.inDays} days ago';
    return dateOnly(time);
  }
}
