import 'package:equatable/equatable.dart';

/// A spending limit plus the fraction at which the UI should start warning.
///
/// [warningThreshold] is a ratio in the range 0..1 (e.g. 0.8 = warn at 80%).
class BudgetValue extends Equatable {
  final double limit;
  final double warningThreshold;

  const BudgetValue({
    required this.limit,
    this.warningThreshold = 0.8,
  });

  /// The absolute amount at which the warning state begins.
  double get warningAmount => limit * warningThreshold;

  /// Fraction of the budget consumed by [spent], clamped to 0..(unbounded).
  double progress(double spent) => limit <= 0 ? 0 : spent / limit;

  bool isWarning(double spent) => spent >= warningAmount && spent < limit;
  bool isExceeded(double spent) => spent > limit;

  BudgetValue copyWith({double? limit, double? warningThreshold}) {
    return BudgetValue(
      limit: limit ?? this.limit,
      warningThreshold: warningThreshold ?? this.warningThreshold,
    );
  }

  @override
  List<Object?> get props => [limit, warningThreshold];
}
