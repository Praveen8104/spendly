import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:firebase_auth/firebase_auth.dart';

import '../../../domain/entities/category.dart';
import '../../../domain/entities/friend.dart';
import '../../../domain/entities/goal.dart';
import '../../../domain/entities/transaction.dart';
import '../../../domain/entities/user_settings.dart';
import '../../backup/backup_codec.dart';
import 'remote_sync_data_source.dart';

/// Firestore-backed remote sync, scoped per signed-in user:
///   users/{uid}/transactions/{id}
///   users/{uid}/categories/{id}
///   users/{uid}/friends/{id}
///   users/{uid}/meta/settings
///
/// Entities are (de)serialized with [BackupCodec] so the cloud shape matches
/// the backup format. [isEnabled] is true only while a user is signed in, so
/// the repositories' fire-and-forget pushes become no-ops when signed out.
class FirebaseRemoteSyncDataSource implements RemoteSyncDataSource {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  bool get isEnabled => FirebaseAuth.instance.currentUser != null;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>>? _col(String name) {
    final uid = _uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid).collection(name);
  }

  /// Writes [items] to [colName] using Firestore WriteBatches (≤450 ops each),
  /// so a full push is a couple of network round-trips instead of one per item.
  Future<void> _batchSet<T>(
    String colName,
    List<T> items,
    String Function(T) id,
    Map<String, dynamic> Function(T) data,
  ) async {
    final col = _col(colName);
    if (col == null || items.isEmpty) return;
    for (var i = 0; i < items.length; i += 450) {
      final batch = _db.batch();
      for (final item in items.skip(i).take(450)) {
        batch.set(col.doc(id(item)), data(item));
      }
      await batch.commit();
    }
  }

  @override
  Future<void> pushTransactions(List<Transaction> items) => _batchSet(
      'transactions', items, (t) => t.id, BackupCodec.transaction);

  @override
  Future<void> pushCategories(List<Category> items) =>
      _batchSet('categories', items, (c) => c.id, BackupCodec.category);

  @override
  Future<void> pushFriends(List<Friend> items) =>
      _batchSet('friends', items, (f) => f.id, BackupCodec.friend);

  @override
  Future<void> pushGoals(List<Goal> items) =>
      _batchSet('goals', items, (g) => g.id, BackupCodec.goal);

  @override
  Future<void> deleteAllCloudData() async {
    final uid = _uid;
    if (uid == null) return;
    for (final name in const [
      'transactions',
      'categories',
      'friends',
      'goals',
      'meta',
    ]) {
      final snap = await _db
          .collection('users')
          .doc(uid)
          .collection(name)
          .get();
      for (var i = 0; i < snap.docs.length; i += 450) {
        final batch = _db.batch();
        for (final doc in snap.docs.skip(i).take(450)) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }
  }

  // ── Transactions ───────────────────────────────────────────────────────────
  @override
  Future<void> pushTransaction(Transaction transaction) async {
    await _col('transactions')
        ?.doc(transaction.id)
        .set(BackupCodec.transaction(transaction));
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _col('transactions')?.doc(id).delete();
  }

  @override
  Future<List<Transaction>> fetchTransactions() async {
    final col = _col('transactions');
    if (col == null) return const [];
    final snap = await col.get();
    return snap.docs.map((d) => BackupCodec.transactionFrom(d.data())).toList();
  }

  // ── Categories ─────────────────────────────────────────────────────────────
  @override
  Future<void> pushCategory(Category category) async {
    await _col('categories')
        ?.doc(category.id)
        .set(BackupCodec.category(category));
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _col('categories')?.doc(id).delete();
  }

  @override
  Future<List<Category>> fetchCategories() async {
    final col = _col('categories');
    if (col == null) return const [];
    final snap = await col.get();
    return snap.docs.map((d) => BackupCodec.categoryFrom(d.data())).toList();
  }

  // ── Friends ────────────────────────────────────────────────────────────────
  @override
  Future<void> pushFriend(Friend friend) async {
    await _col('friends')?.doc(friend.id).set(BackupCodec.friend(friend));
  }

  @override
  Future<void> deleteFriend(String id) async {
    await _col('friends')?.doc(id).delete();
  }

  @override
  Future<List<Friend>> fetchFriends() async {
    final col = _col('friends');
    if (col == null) return const [];
    final snap = await col.get();
    return snap.docs.map((d) => BackupCodec.friendFrom(d.data())).toList();
  }

  // ── Goals ──────────────────────────────────────────────────────────────────
  @override
  Future<void> pushGoal(Goal goal) async {
    await _col('goals')?.doc(goal.id).set(BackupCodec.goal(goal));
  }

  @override
  Future<void> deleteGoal(String id) async {
    await _col('goals')?.doc(id).delete();
  }

  @override
  Future<List<Goal>> fetchGoals() async {
    final col = _col('goals');
    if (col == null) return const [];
    final snap = await col.get();
    return snap.docs.map((d) => BackupCodec.goalFrom(d.data())).toList();
  }

  // ── Settings ───────────────────────────────────────────────────────────────
  @override
  Future<void> pushSettings(UserSettings settings) async {
    final uid = _uid;
    if (uid == null) return;
    await _db
        .collection('users')
        .doc(uid)
        .collection('meta')
        .doc('settings')
        .set(BackupCodec.settings(settings));
  }

  @override
  Future<UserSettings?> fetchSettings() async {
    final uid = _uid;
    if (uid == null) return null;
    final doc = await _db
        .collection('users')
        .doc(uid)
        .collection('meta')
        .doc('settings')
        .get();
    final data = doc.data();
    if (data == null) return null;
    return BackupCodec.settingsFrom(data);
  }
}
