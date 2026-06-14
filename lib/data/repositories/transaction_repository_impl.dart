import 'dart:async';

import 'package:isar_community/isar.dart';

import '../../core/utils/fast_hash.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../datasources/local/isar_service.dart';
import '../datasources/remote/remote_sync_data_source.dart';
import '../models/transaction_model.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final IsarService _isar;
  final RemoteSyncDataSource _remote;

  /// Clock injected so the layer stays testable and the domain stays clock-free.
  final DateTime Function() _now;

  TransactionRepositoryImpl(
    this._isar,
    this._remote, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  Isar get _db => _isar.instance;

  @override
  Future<List<Transaction>> getAll() async {
    final models = await _db.transactionModels.where().findAll();
    models.sort((a, b) => b.date.compareTo(a.date));
    return models.map((m) => m.toDomain()).toList();
  }

  @override
  Stream<List<Transaction>> watchAll() async* {
    yield await getAll();
    yield* _db.transactionModels.watchLazy().asyncMap((_) => getAll());
  }

  @override
  Stream<List<Transaction>> watchInRange(DateTime start, DateTime end) {
    return watchAll().map(
      (list) => list
          .where((t) => !t.date.isBefore(start) && !t.date.isAfter(end))
          .toList(),
    );
  }

  @override
  Future<Transaction?> getById(String id) async {
    final model = await _db.transactionModels.get(fastHash(id));
    return model?.toDomain();
  }

  @override
  Future<void> add(Transaction transaction) => _put(transaction);

  @override
  Future<void> update(Transaction transaction) => _put(transaction);

  Future<void> _put(Transaction transaction) async {
    final model = TransactionModel.fromDomain(transaction);
    await _db.writeTxn(() => _db.transactionModels.put(model));
    // Fire-and-forget remote push; no-op while offline.
    if (_remote.isEnabled) {
      unawaited(_remote.pushTransaction(transaction));
    }
  }

  @override
  Future<void> delete(String id) async {
    await _db.writeTxn(() => _db.transactionModels.delete(fastHash(id)));
    if (_remote.isEnabled) {
      unawaited(_remote.deleteTransaction(id));
    }
  }

  @override
  Future<void> settleSplit(String transactionId, String friendId) =>
      setSplitSettled(transactionId, friendId, true);

  @override
  Future<void> setSplitSettled(
      String transactionId, String friendId, bool settled) async {
    final current = await getById(transactionId);
    if (current == null) return;
    final updatedSplits = current.splitDetails
        .map((s) =>
            s.friendId == friendId ? s.copyWith(isSettled: settled) : s)
        .toList();
    final updated = current.copyWith(
      splitDetails: updatedSplits,
      lastUpdated: _now(),
    );
    await _put(updated);
  }
}
