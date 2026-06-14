import 'dart:async';

import 'package:isar_community/isar.dart';

import '../../core/utils/fast_hash.dart';
import '../../domain/entities/goal.dart';
import '../../domain/repositories/goal_repository.dart';
import '../datasources/local/isar_service.dart';
import '../datasources/remote/remote_sync_data_source.dart';
import '../models/goal_model.dart';

class GoalRepositoryImpl implements GoalRepository {
  final IsarService _isar;
  final RemoteSyncDataSource _remote;

  GoalRepositoryImpl(this._isar, this._remote);

  Isar get _db => _isar.instance;

  @override
  Future<List<Goal>> getAll() async {
    final models = await _db.goalModels.where().findAll();
    models.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return models.map((m) => m.toDomain()).toList();
  }

  @override
  Stream<List<Goal>> watchAll() async* {
    yield await getAll();
    yield* _db.goalModels.watchLazy().asyncMap((_) => getAll());
  }

  @override
  Future<Goal?> getById(String id) async {
    final model = await _db.goalModels.get(fastHash(id));
    return model?.toDomain();
  }

  @override
  Future<void> upsert(Goal goal) async {
    final model = GoalModel.fromDomain(goal);
    await _db.writeTxn(() => _db.goalModels.put(model));
    if (_remote.isEnabled) unawaited(_remote.pushGoal(goal));
  }

  @override
  Future<void> delete(String id) async {
    await _db.writeTxn(() => _db.goalModels.delete(fastHash(id)));
    if (_remote.isEnabled) unawaited(_remote.deleteGoal(id));
  }
}
