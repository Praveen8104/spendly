import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

import '../value_objects/money.dart';
import '../value_objects/split_details.dart';
import 'transaction_type.dart';

/// A single money movement (expense, income, or savings transfer).
///
/// Identity is the [id]. The factory [Transaction.create] derives that id
/// deterministically from (date + category + amount + title) so that the same
/// logical transaction created on two devices collapses to one row during sync
/// instead of duplicating.
class Transaction extends Equatable {
  final String id;
  final String title;
  final Money amount;
  final DateTime date;
  final String categoryId;
  final TransactionType type;

  /// Per-friend split breakdown. Empty when the transaction is not split.
  final List<SplitDetails> splitDetails;

  final String note;
  final String paymentMode;

  /// Wall-clock time of the last mutation. Used by the sync layer for
  /// Last-Write-Wins conflict resolution.
  final DateTime lastUpdated;

  const Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.categoryId,
    required this.type,
    this.splitDetails = const [],
    this.note = '',
    this.paymentMode = 'CASH',
    required this.lastUpdated,
  });

  /// Creates a transaction with a unique id.
  ///
  /// A fresh UUID is used per creation so two genuinely-separate but identical
  /// entries (e.g. the same ₹50 coffee twice) never collapse into one. Cloud
  /// sync dedups by this id, and editing preserves it. [now] is injected by the
  /// data layer so the domain stays clock-free.
  factory Transaction.create({
    required String title,
    required Money amount,
    required DateTime date,
    required String categoryId,
    required TransactionType type,
    required DateTime now,
    List<SplitDetails> splitDetails = const [],
    String note = '',
    String paymentMode = 'CASH',
    String? id,
  }) {
    return Transaction(
      id: id ?? const Uuid().v4(),
      title: title,
      amount: amount,
      date: date,
      categoryId: categoryId,
      type: type,
      splitDetails: splitDetails,
      note: note,
      paymentMode: paymentMode,
      lastUpdated: now,
    );
  }


  bool get isExpense => type.isExpense;
  bool get isSplit => splitDetails.isNotEmpty;
  bool get isFullySettled =>
      splitDetails.isNotEmpty && splitDetails.every((s) => s.isSettled);

  /// Total amount owed to the user across all unsettled splits.
  Money get outstandingSplitTotal {
    if (splitDetails.isEmpty) return Money.zero(amount.currency);
    return splitDetails
        .where((s) => !s.isSettled)
        .fold(Money.zero(amount.currency), (sum, s) => sum + s.friendShareAmount);
  }

  Transaction copyWith({
    String? title,
    Money? amount,
    DateTime? date,
    String? categoryId,
    TransactionType? type,
    List<SplitDetails>? splitDetails,
    String? note,
    String? paymentMode,
    required DateTime lastUpdated,
  }) {
    return Transaction(
      id: id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      categoryId: categoryId ?? this.categoryId,
      type: type ?? this.type,
      splitDetails: splitDetails ?? this.splitDetails,
      note: note ?? this.note,
      paymentMode: paymentMode ?? this.paymentMode,
      lastUpdated: lastUpdated,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        amount,
        date,
        categoryId,
        type,
        splitDetails,
        note,
        paymentMode,
        lastUpdated,
      ];
}
