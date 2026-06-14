import 'package:flutter/material.dart';

import '../../domain/entities/category.dart';
import '../../domain/entities/transaction_type.dart';

/// Codepoint (hex) of a Material icon. Derived from real `Icons.*` constants so
/// every glyph is guaranteed to render (no guessed codepoints). The
/// reconstruction in CategoryAvatar uses the same 'MaterialIcons' font family.
String _code(IconData icon) => icon.codePoint.toRadixString(16);

/// Seed categories inserted on first launch — a runtime list (not const) so it
/// can pull codepoints straight from `Icons`.
List<Category> get kDefaultCategories {
  var order = 0;
  Category cat(String id, String name, IconData icon, String color,
      TransactionType type) {
    return Category(
      id: id,
      name: name,
      iconCode: _code(icon),
      colorHex: color,
      applicableType: type,
      sortOrder: order++,
    );
  }

  return [
    // ── Expenses ──────────────────────────────────────────────────────────
    cat('cat_food', 'Food', Icons.restaurant_rounded, '#FF5252',
        TransactionType.expense),
    cat('cat_drinks', 'Drinks', Icons.local_cafe_rounded, '#FF8A65',
        TransactionType.expense),
    cat('cat_groceries', 'Groceries', Icons.local_grocery_store_rounded,
        '#66BB6A', TransactionType.expense),
    cat('cat_rent', 'Rent', Icons.home_rounded, '#7C4DFF',
        TransactionType.expense),
    cat('cat_bills', 'Bills', Icons.receipt_long_rounded, '#26C6DA',
        TransactionType.expense),
    cat('cat_movies', 'Movies', Icons.movie_rounded, '#EC407A',
        TransactionType.expense),
    cat('cat_shopping', 'Shopping', Icons.shopping_bag_rounded, '#FF4081',
        TransactionType.expense),
    cat('cat_transport', 'Transport', Icons.directions_bus_rounded, '#448AFF',
        TransactionType.expense),
    cat('cat_fuel', 'Fuel', Icons.local_gas_station_rounded, '#FFA726',
        TransactionType.expense),
    cat('cat_health', 'Health', Icons.medical_services_rounded, '#4DD0E1',
        TransactionType.expense),
    cat('cat_others', 'Others', Icons.category_rounded, '#9E9E9E',
        TransactionType.expense),

    // ── Savings ───────────────────────────────────────────────────────────
    cat('cat_savings', 'Savings', Icons.savings_rounded, '#4CAF50',
        TransactionType.savings),

    // ── Income ────────────────────────────────────────────────────────────
    cat('cat_salary', 'Salary', Icons.account_balance_wallet_rounded,
        '#66BB6A', TransactionType.income),
    cat('cat_rewards', 'Rewards', Icons.card_giftcard_rounded, '#AB47BC',
        TransactionType.income),
    cat('cat_cashback', 'Cashback', Icons.currency_exchange_rounded, '#26A69A',
        TransactionType.income),
    cat('cat_pocket', 'Pocket Money', Icons.volunteer_activism_rounded,
        '#FF7043', TransactionType.income),
    cat('cat_interest', 'Interest', Icons.percent_rounded, '#42A5F5',
        TransactionType.income),
    cat('cat_income_other', 'Other Income', Icons.attach_money_rounded,
        '#8D6E63', TransactionType.income),
  ];
}
