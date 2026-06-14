import 'dart:async';

import 'package:isar_community/isar.dart';

import '../../domain/entities/user_settings.dart';
import '../../domain/repositories/user_settings_repository.dart';
import '../datasources/local/isar_service.dart';
import '../datasources/remote/remote_sync_data_source.dart';
import '../models/user_settings_model.dart';

class UserSettingsRepositoryImpl implements UserSettingsRepository {
  final IsarService _isar;
  final RemoteSyncDataSource _remote;

  UserSettingsRepositoryImpl(this._isar, this._remote);

  Isar get _db => _isar.instance;

  @override
  Future<UserSettings> get() async {
    final model = await _db.userSettingsModels.get(UserSettingsModel.singletonId);
    return model?.toDomain() ?? const UserSettings();
  }

  @override
  Stream<UserSettings> watch() async* {
    yield await get();
    yield* _db.userSettingsModels.watchLazy().asyncMap((_) => get());
  }

  @override
  Future<void> save(UserSettings settings) async {
    // Stamp the LWW clock so sync can resolve settings conflicts by recency.
    final stamped = settings.copyWith(updatedAt: DateTime.now());
    final model = UserSettingsModel.fromDomain(stamped);
    await _db.writeTxn(() => _db.userSettingsModels.put(model));
    if (_remote.isEnabled) unawaited(_remote.pushSettings(stamped));
  }

  @override
  Future<void> saveLocal(UserSettings settings) async {
    final model = UserSettingsModel.fromDomain(settings);
    await _db.writeTxn(() => _db.userSettingsModels.put(model));
  }

  @override
  Future<void> setLastSyncAt(DateTime time) async {
    final current = await get();
    final model = UserSettingsModel.fromDomain(
        current.copyWith(lastSyncAt: time));
    // Local write only — no remote push (last-sync time is device-local).
    await _db.writeTxn(() => _db.userSettingsModels.put(model));
  }
}
