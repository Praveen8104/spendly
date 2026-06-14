import '../entities/friend.dart';

abstract interface class FriendRepository {
  Stream<List<Friend>> watchAll();

  Future<List<Friend>> getAll();

  Future<Friend?> getById(String id);

  Future<void> upsert(Friend friend);

  Future<void> delete(String id);
}
