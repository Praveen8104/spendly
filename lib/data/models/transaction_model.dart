import 'package:isar_community/isar.dart';

import '../../core/utils/fast_hash.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/value_objects/money.dart';
import '../../domain/value_objects/split_details.dart';

part 'transaction_model.g.dart';

/// Isar persistence DTO for [Transaction]. Maps to/from the domain entity.
@collection
class TransactionModel {
  /// Isar's int primary key, derived from the domain [id].
  Id get isarId => fastHash(id);

  @Index(unique: true, replace: true)
  late String id;

  late String title;
  late double amount;
  late String currency;

  @Index()
  late DateTime date;

  late String categoryId;

  @Enumerated(EnumType.name)
  late TransactionType type;

  late List<SplitDetailsModel> splits;

  late String note;
  late String paymentMode;
  late DateTime lastUpdated;

  TransactionModel();

  factory TransactionModel.fromDomain(Transaction t) {
    return TransactionModel()
      ..id = t.id
      ..title = t.title
      ..amount = t.amount.amount
      ..currency = t.amount.currency
      ..date = t.date
      ..categoryId = t.categoryId
      ..type = t.type
      ..splits = t.splitDetails.map(SplitDetailsModel.fromDomain).toList()
      ..note = t.note
      ..paymentMode = t.paymentMode
      ..lastUpdated = t.lastUpdated;
  }

  Transaction toDomain() {
    return Transaction(
      id: id,
      title: title,
      amount: Money(amount, currency),
      date: date,
      categoryId: categoryId,
      type: type,
      splitDetails: splits.map((s) => s.toDomain(currency)).toList(),
      note: note,
      paymentMode: paymentMode,
      lastUpdated: lastUpdated,
    );
  }
}

/// Embedded split row. Money is flattened to primitives to avoid nesting
/// embedded objects (an Isar limitation).
@embedded
class SplitDetailsModel {
  String friendId = '';
  double shareAmount = 0;
  String shareCurrency = 'INR';
  bool isSettled = false;

  /// true ⇒ the user owes the friend this share (the friend paid).
  bool owedByUser = false;

  SplitDetailsModel();

  factory SplitDetailsModel.fromDomain(SplitDetails s) {
    return SplitDetailsModel()
      ..friendId = s.friendId
      ..shareAmount = s.friendShareAmount.amount
      ..shareCurrency = s.friendShareAmount.currency
      ..isSettled = s.isSettled
      ..owedByUser = s.owedByUser;
  }

  SplitDetails toDomain([String? fallbackCurrency]) {
    return SplitDetails(
      friendId: friendId,
      friendShareAmount: Money(shareAmount, shareCurrency),
      isSettled: isSettled,
      owedByUser: owedByUser,
    );
  }
}
