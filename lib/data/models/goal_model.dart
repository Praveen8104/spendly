import 'package:isar_community/isar.dart';

import '../../core/utils/fast_hash.dart';
import '../../domain/entities/goal.dart';
import '../../domain/value_objects/money.dart';

part 'goal_model.g.dart';

@collection
class GoalModel {
  Id get isarId => fastHash(id);

  @Index(unique: true, replace: true)
  late String id;

  late String title;
  late double targetAmount;
  late double savedAmount;
  late String currency;
  late String iconCode;
  late String colorHex;
  late DateTime createdAt;
  late DateTime lastUpdated;

  GoalModel();

  factory GoalModel.fromDomain(Goal g) {
    return GoalModel()
      ..id = g.id
      ..title = g.title
      ..targetAmount = g.targetAmount.amount
      ..savedAmount = g.savedAmount.amount
      ..currency = g.targetAmount.currency
      ..iconCode = g.iconCode
      ..colorHex = g.colorHex
      ..createdAt = g.createdAt
      ..lastUpdated = g.lastUpdated;
  }

  Goal toDomain() {
    return Goal(
      id: id,
      title: title,
      targetAmount: Money(targetAmount, currency),
      savedAmount: Money(savedAmount, currency),
      iconCode: iconCode,
      colorHex: colorHex,
      createdAt: createdAt,
      lastUpdated: lastUpdated,
    );
  }
}
