import '../entities/goal.dart';

abstract interface class GoalRepository {
  Stream<List<Goal>> watchAll();

  Future<List<Goal>> getAll();

  Future<Goal?> getById(String id);

  Future<void> upsert(Goal goal);

  Future<void> delete(String id);
}
