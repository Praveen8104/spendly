import 'dart:async';

import 'package:isar_community/isar.dart';

import '../../core/utils/fast_hash.dart';
import '../../domain/entities/friend.dart';
import '../../domain/repositories/friend_repository.dart';
import '../datasources/local/isar_service.dart';
import '../datasources/remote/remote_sync_data_source.dart';
import '../models/friend_model.dart';

class FriendRepositoryImpl implements FriendRepository {
  final IsarService _isar;
  final RemoteSyncDataSource _remote;

  FriendRepositoryImpl(this._isar, this._remote);

  Isar get _db => _isar.instance;

  @override
  Future<List<Friend>> getAll() async {
    final models = await _db.friendModels.where().findAll();
    models.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return models.map((m) => m.toDomain()).toList();
  }

  @override
  Stream<List<Friend>> watchAll() async* {
    yield await getAll();
    yield* _db.friendModels.watchLazy().asyncMap((_) => getAll());
  }

  @override
  Future<Friend?> getById(String id) async {
    final model = await _db.friendModels.get(fastHash(id));
    return model?.toDomain();
  }

  @override
  Future<void> upsert(Friend friend) async {
    final model = FriendModel.fromDomain(friend);
    await _db.writeTxn(() => _db.friendModels.put(model));
    if (_remote.isEnabled) unawaited(_remote.pushFriend(friend));
  }

  @override
  Future<void> delete(String id) async {
    await _db.writeTxn(() => _db.friendModels.delete(fastHash(id)));
    if (_remote.isEnabled) unawaited(_remote.deleteFriend(id));
  }
}
