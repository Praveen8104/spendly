import 'package:equatable/equatable.dart';

/// Immutable value object representing a monetary amount in a specific currency.
///
/// Compared by value (amount + currency), not by reference. Arithmetic operators
/// are overloaded to guard against accidentally combining mismatched currencies.
class Money extends Equatable implements Comparable<Money> {
  final double amount;
  final String currency;

  const Money(this.amount, [this.currency = 'INR']);

  /// Zero in the given currency. Handy as an accumulator seed.
  const Money.zero([this.currency = 'INR']) : amount = 0.0;

  /// Builds a Money rounded to 2 decimal places — use this whenever an amount
  /// enters the system (user input, division) so stored doubles never carry
  /// floating-point drift (e.g. 0.1 + 0.2 = 0.30000000000000004).
  factory Money.amount(double value, [String currency = 'INR']) =>
      Money(round2(value), currency);

  /// Rounds a raw double to 2 decimal places (paise-precise).
  static double round2(double value) => (value * 100).roundToDouble() / 100;

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(round2(amount + other.amount), currency);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(round2(amount - other.amount), currency);
  }

  Money operator *(num factor) => Money(round2(amount * factor), currency);

  Money operator /(num divisor) => Money(round2(amount / divisor), currency);

  bool operator >(Money other) {
    _assertSameCurrency(other);
    return amount > other.amount;
  }

  bool operator <(Money other) {
    _assertSameCurrency(other);
    return amount < other.amount;
  }

  bool operator >=(Money other) {
    _assertSameCurrency(other);
    return amount >= other.amount;
  }

  bool operator <=(Money other) {
    _assertSameCurrency(other);
    return amount <= other.amount;
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return amount.compareTo(other.amount);
  }

  bool get isZero => amount == 0.0;
  bool get isNegative => amount < 0.0;

  Money abs() => Money(amount.abs(), currency);

  void _assertSameCurrency(Money other) {
    if (currency != other.currency) {
      throw CurrencyMismatchException(currency, other.currency);
    }
  }

  @override
  List<Object?> get props => [amount, currency];

  @override
  String toString() => 'Money($amount $currency)';
}

/// Thrown when an operation is attempted between two [Money] values that do not
/// share the same currency.
class CurrencyMismatchException implements Exception {
  final String left;
  final String right;

  const CurrencyMismatchException(this.left, this.right);

  @override
  String toString() =>
      'CurrencyMismatchException: cannot combine $left with $right';
}
