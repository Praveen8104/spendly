import 'dart:async';

import 'package:isar_community/isar.dart';

import '../../core/utils/fast_hash.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../datasources/local/isar_service.dart';
import '../datasources/remote/remote_sync_data_source.dart';
import '../models/category_model.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  final IsarService _isar;
  final RemoteSyncDataSource _remote;

  CategoryRepositoryImpl(this._isar, this._remote);

  Isar get _db => _isar.instance;

  @override
  Future<List<Category>> getAll() async {
    final models = await _db.categoryModels.where().findAll();
    models.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return models.map((m) => m.toDomain()).toList();
  }

  @override
  Stream<List<Category>> watchAll() async* {
    yield await getAll();
    yield* _db.categoryModels.watchLazy().asyncMap((_) => getAll());
  }

  @override
  Future<Category?> getById(String id) async {
    final model = await _db.categoryModels.get(fastHash(id));
    return model?.toDomain();
  }

  @override
  Future<void> upsert(Category category) async {
    final model = CategoryModel.fromDomain(category);
    await _db.writeTxn(() => _db.categoryModels.put(model));
    if (_remote.isEnabled) unawaited(_remote.pushCategory(category));
  }

  @override
  Future<void> delete(String id) async {
    await _db.writeTxn(() => _db.categoryModels.delete(fastHash(id)));
    if (_remote.isEnabled) unawaited(_remote.deleteCategory(id));
  }

  @override
  Future<void> reorder(List<String> orderedIds) async {
    await _db.writeTxn(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        final model = await _db.categoryModels.get(fastHash(orderedIds[i]));
        if (model != null) {
          model.sortOrder = i;
          await _db.categoryModels.put(model);
        }
      }
    });
  }
}
