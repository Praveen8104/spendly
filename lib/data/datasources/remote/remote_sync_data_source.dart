import '../../../domain/entities/transaction.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/friend.dart';
import '../../../domain/entities/goal.dart';
import '../../../domain/entities/user_settings.dart';

/// Abstraction over the cloud backend (Firebase today, a custom API later).
///
/// The repositories depend only on this interface, so swapping Firebase for a
/// REST backend never touches domain or presentation code. A [NoopRemoteSyncDataSource]
/// keeps the app fully functional offline until a real implementation is wired in.
abstract interface class RemoteSyncDataSource {
  /// Whether a user is signed in and remote sync is currently active.
  bool get isEnabled;

  Future<void> pushTransaction(Transaction transaction);
  Future<void> deleteTransaction(String id);
  Future<List<Transaction>> fetchTransactions();

  Future<void> pushCategory(Category category);
  Future<void> deleteCategory(String id);
  Future<List<Category>> fetchCategories();

  Future<void> pushFriend(Friend friend);
  Future<void> deleteFriend(String id);
  Future<List<Friend>> fetchFriends();

  Future<void> pushGoal(Goal goal);
  Future<void> deleteGoal(String id);
  Future<List<Goal>> fetchGoals();

  Future<void> pushSettings(UserSettings settings);
  Future<UserSettings?> fetchSettings();

  // ── Bulk pushes (batched) — used by the initial sync/merge for speed ────────
  Future<void> pushTransactions(List<Transaction> items);
  Future<void> pushCategories(List<Category> items);
  Future<void> pushFriends(List<Friend> items);
  Future<void> pushGoals(List<Goal> items);

  /// Permanently deletes ALL of the signed-in user's cloud data.
  Future<void> deleteAllCloudData();
}

/// Default no-op remote used while running purely offline. Every push is
/// silently dropped and every fetch returns empty, so repositories behave as if
/// there is simply nothing in the cloud yet.
class NoopRemoteSyncDataSource implements RemoteSyncDataSource {
  const NoopRemoteSyncDataSource();

  @override
  bool get isEnabled => false;

  @override
  Future<void> pushTransaction(Transaction transaction) async {}

  @override
  Future<void> deleteTransaction(String id) async {}

  @override
  Future<List<Transaction>> fetchTransactions() async => const [];

  @override
  Future<void> pushCategory(Category category) async {}

  @override
  Future<void> deleteCategory(String id) async {}

  @override
  Future<List<Category>> fetchCategories() async => const [];

  @override
  Future<void> pushFriend(Friend friend) async {}

  @override
  Future<void> deleteFriend(String id) async {}

  @override
  Future<List<Friend>> fetchFriends() async => const [];

  @override
  Future<void> pushGoal(Goal goal) async {}

  @override
  Future<void> deleteGoal(String id) async {}

  @override
  Future<List<Goal>> fetchGoals() async => const [];

  @override
  Future<void> pushSettings(UserSettings settings) async {}

  @override
  Future<UserSettings?> fetchSettings() async => null;

  @override
  Future<void> pushTransactions(List<Transaction> items) async {}

  @override
  Future<void> pushCategories(List<Category> items) async {}

  @override
  Future<void> pushFriends(List<Friend> items) async {}

  @override
  Future<void> pushGoals(List<Goal> items) async {}

  @override
  Future<void> deleteAllCloudData() async {}
}
