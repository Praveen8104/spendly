import 'package:equatable/equatable.dart';

import '../value_objects/money.dart';

/// A savings goal the user contributes money toward over time.
class Goal extends Equatable {
  final String id;
  final String title;
  final Money targetAmount;
  final Money savedAmount;
  final String iconCode;
  final String colorHex;
  final DateTime createdAt;
  final DateTime lastUpdated;

  const Goal({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.savedAmount,
    required this.iconCode,
    required this.colorHex,
    required this.createdAt,
    required this.lastUpdated,
  });

  double get progress => targetAmount.amount <= 0
      ? 0
      : (savedAmount.amount / targetAmount.amount).clamp(0.0, 1.0);

  bool get isCompleted => savedAmount.amount >= targetAmount.amount;

  Money get remaining {
    final diff = targetAmount.amount - savedAmount.amount;
    return Money(diff < 0 ? 0 : diff, targetAmount.currency);
  }

  Goal copyWith({
    String? title,
    Money? targetAmount,
    Money? savedAmount,
    String? iconCode,
    String? colorHex,
    required DateTime lastUpdated,
  }) {
    return Goal(
      id: id,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      iconCode: iconCode ?? this.iconCode,
      colorHex: colorHex ?? this.colorHex,
      createdAt: createdAt,
      lastUpdated: lastUpdated,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        targetAmount,
        savedAmount,
        iconCode,
        colorHex,
        createdAt,
        lastUpdated,
      ];
}
