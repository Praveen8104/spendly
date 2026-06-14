import 'package:equatable/equatable.dart';

import 'transaction_type.dart';
import '../value_objects/budget_value.dart';

/// A spending/income bucket. Identity is [id].
///
/// [iconCode] stores a Material icon codepoint (as used by the prior apps'
/// icon picker) and [colorHex] an `#RRGGBB` string.
class Category extends Equatable {
  final String id;
  final String name;
  final String iconCode;
  final String colorHex;

  /// Optional per-category budget. Null means "no dedicated limit".
  final BudgetValue? budget;

  /// Whether the category is shown in pickers. Disabled categories are kept so
  /// historical transactions still resolve their category.
  final bool isActive;

  /// Categories can be income- or expense-oriented (mirrors the prior apps).
  final TransactionType applicableType;

  /// Display/order index in the Category Manager.
  final int sortOrder;

  const Category({
    required this.id,
    required this.name,
    required this.iconCode,
    required this.colorHex,
    this.budget,
    this.isActive = true,
    this.applicableType = TransactionType.expense,
    this.sortOrder = 0,
  });

  Category copyWith({
    String? name,
    String? iconCode,
    String? colorHex,
    BudgetValue? budget,
    bool clearBudget = false,
    bool? isActive,
    TransactionType? applicableType,
    int? sortOrder,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      iconCode: iconCode ?? this.iconCode,
      colorHex: colorHex ?? this.colorHex,
      budget: clearBudget ? null : (budget ?? this.budget),
      isActive: isActive ?? this.isActive,
      applicableType: applicableType ?? this.applicableType,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  List<Object?> get props =>
      [id, name, iconCode, colorHex, budget, isActive, applicableType, sortOrder];
}
