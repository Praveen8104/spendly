import '../entities/transaction.dart';

/// Contract for reading and mutating transactions. Implemented in the data
/// layer over a local (Isar) source with optional remote (Firebase) sync.
abstract interface class TransactionRepository {
  /// Live stream of all transactions, newest first.
  Stream<List<Transaction>> watchAll();

  /// Transactions whose [Transaction.date] falls within [start]..[end].
  Stream<List<Transaction>> watchInRange(DateTime start, DateTime end);

  Future<List<Transaction>> getAll();

  Future<Transaction?> getById(String id);

  Future<void> add(Transaction transaction);

  Future<void> update(Transaction transaction);

  Future<void> delete(String id);

  /// Marks the split with [friendId] on [transactionId] as settled.
  Future<void> settleSplit(String transactionId, String friendId);

  /// Sets the settled state of the split with [friendId] on [transactionId],
  /// allowing a previously-settled split to be marked unsettled again.
  Future<void> setSplitSettled(
      String transactionId, String friendId, bool settled);
}
