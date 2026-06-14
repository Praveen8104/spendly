import 'package:isar_community/isar.dart';

import '../../core/utils/fast_hash.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/value_objects/budget_value.dart';

part 'category_model.g.dart';

@collection
class CategoryModel {
  Id get isarId => fastHash(id);

  @Index(unique: true, replace: true)
  late String id;

  late String name;
  late String iconCode;
  late String colorHex;

  /// Null when the category has no dedicated budget.
  double? budgetLimit;
  double? budgetWarningThreshold;

  late bool isActive;

  @Enumerated(EnumType.name)
  late TransactionType applicableType;

  late int sortOrder;

  CategoryModel();

  factory CategoryModel.fromDomain(Category c) {
    return CategoryModel()
      ..id = c.id
      ..name = c.name
      ..iconCode = c.iconCode
      ..colorHex = c.colorHex
      ..budgetLimit = c.budget?.limit
      ..budgetWarningThreshold = c.budget?.warningThreshold
      ..isActive = c.isActive
      ..applicableType = c.applicableType
      ..sortOrder = c.sortOrder;
  }

  Category toDomain() {
    return Category(
      id: id,
      name: name,
      iconCode: iconCode,
      colorHex: colorHex,
      budget: budgetLimit == null
          ? null
          : BudgetValue(
              limit: budgetLimit!,
              warningThreshold: budgetWarningThreshold ?? 0.8,
            ),
      isActive: isActive,
      applicableType: applicableType,
      sortOrder: sortOrder,
    );
  }
}
