/// The nature of a transaction. The Add Transaction screen exposes these as a
/// three-way segmented control (Expense / Income / Savings transfer).
///
/// The build plan originally specified a bare `bool isExpense`; this enum
/// supersedes it to support the Savings transfer case while still offering an
/// [isExpense] convenience on [Transaction].
enum TransactionType {
  expense,
  income,
  savings;

  bool get isExpense => this == TransactionType.expense;
  bool get isIncome => this == TransactionType.income;
  bool get isSavings => this == TransactionType.savings;

  String get storageKey => name; // 'expense' | 'income' | 'savings'

  static TransactionType fromStorage(String key) =>
      TransactionType.values.firstWhere(
        (t) => t.name == key,
        orElse: () => TransactionType.expense,
      );
}
