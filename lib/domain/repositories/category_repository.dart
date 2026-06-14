import '../entities/category.dart';

abstract interface class CategoryRepository {
  Stream<List<Category>> watchAll();

  Future<List<Category>> getAll();

  Future<Category?> getById(String id);

  Future<void> upsert(Category category);

  Future<void> delete(String id);

  /// Persists a new ordering of categories (Category Manager reorder).
  Future<void> reorder(List<String> orderedIds);
}
