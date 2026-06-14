import 'package:firebase_auth/firebase_auth.dart';

import '../../data/datasources/remote/auth_service.dart';
import '../../data/datasources/remote/remote_sync_data_source.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/transaction.dart';
import 'lww.dart';
import 'settings_merge.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/friend_repository.dart';
import '../../domain/repositories/goal_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/repositories/user_settings_repository.dart';

/// Orchestrates two-way sync between the local Isar store and Firestore.
///
/// Conflict policy:
///  - Transactions carry [lastUpdated], so they use Last-Write-Wins.
///  - Categories & friends have no timestamp: items missing on either side are
///    merged in; on an id clash the local copy is pushed (local wins).
///  - Settings is a singleton: a fresh local profile pulls the cloud copy,
///    otherwise the local copy is pushed.
///
/// After the initial merge, ongoing local writes auto-push via the
/// repositories, and [syncNow] re-runs the merge to pull remote changes.
class SyncService {
  final TransactionRepository _transactions;
  final CategoryRepository _categories;
  final FriendRepository _friends;
  final GoalRepository _goals;
  final UserSettingsRepository _settings;
  final RemoteSyncDataSource _remote;
  final AuthService _auth;

  SyncService(
    this._transactions,
    this._categories,
    this._friends,
    this._goals,
    this._settings,
    this._remote,
    this._auth,
  );

  Stream<User?> authStateChanges() => _auth.authStateChanges();
  bool get isSignedIn => _auth.isSignedIn;
  String? get email => _auth.email;

  /// Pre-warms the Google sign-in client for a faster first picker.
  Future<void> warmUp() => _auth.warmUp();

  /// Sign in with Google only (no merge). The caller runs the merge separately
  /// so the UI can proceed as soon as authentication succeeds.
  Future<void> signInOnly() => _auth.signInWithGoogle();

  /// Sign in with Google then perform the initial two-way merge.
  Future<void> signIn() async {
    await signInOnly();
    await mergeAll();
  }

  Future<void> signOut() => _auth.signOut();

  /// Permanently deletes the signed-in user's cloud data (local data is kept).
  Future<void> deleteCloudData() => _remote.deleteAllCloudData();

  /// Pulls remote changes and pushes local ones. Safe to call repeatedly.
  Future<void> mergeAll() async {
    if (!_remote.isEnabled) return;
    // Independent collections — merge them concurrently so the network
    // round-trips overlap instead of running back-to-back.
    await Future.wait([
      _mergeTransactions(),
      _mergeCategories(),
      _mergeFriends(),
      _mergeGoals(),
      _mergeSettings(),
    ]);
  }

  Future<void> _mergeTransactions() async {
    final fetched = await Future.wait([
      _transactions.getAll(),
      _remote.fetchTransactions(),
    ]);
    final local = {for (final t in fetched[0]) t.id: t};
    final cloud = {for (final t in fetched[1]) t.id: t};
    final toPush = <Transaction>[];
    for (final id in {...local.keys, ...cloud.keys}) {
      final l = local[id];
      final c = cloud[id];
      if (l != null && c != null) {
        switch (lwwChoice(l.lastUpdated, c.lastUpdated)) {
          case MergeChoice.takeCloud:
            await _transactions.update(c); // cloud newer → adopt locally
          case MergeChoice.takeLocal:
            toPush.add(l);
          case MergeChoice.inSync:
            break;
        }
      } else if (c != null) {
        await _transactions.add(c); // cloud-only → pull down
      } else if (l != null) {
        toPush.add(l);
      }
    }
    await _remote.pushTransactions(toPush); // one batched round-trip
  }

  Future<void> _mergeCategories() async {
    final fetched = await Future.wait([
      _categories.getAll(),
      _remote.fetchCategories(),
    ]);
    final local = fetched[0];
    final localIds = {for (final c in local) c.id};
    for (final c in fetched[1]) {
      if (!localIds.contains(c.id)) await _categories.upsert(c);
    }
    await _remote.pushCategories(local);
  }

  Future<void> _mergeFriends() async {
    final fetched = await Future.wait([
      _friends.getAll(),
      _remote.fetchFriends(),
    ]);
    final local = fetched[0];
    final localIds = {for (final f in local) f.id};
    for (final f in fetched[1]) {
      if (!localIds.contains(f.id)) await _friends.upsert(f);
    }
    await _remote.pushFriends(local);
  }

  Future<void> _mergeGoals() async {
    // Goals carry lastUpdated, so use Last-Write-Wins like transactions.
    final fetched = await Future.wait([
      _goals.getAll(),
      _remote.fetchGoals(),
    ]);
    final local = {for (final g in fetched[0]) g.id: g};
    final cloud = {for (final g in fetched[1]) g.id: g};
    final toPush = <Goal>[];
    for (final id in {...local.keys, ...cloud.keys}) {
      final l = local[id];
      final c = cloud[id];
      if (l != null && c != null) {
        switch (lwwChoice(l.lastUpdated, c.lastUpdated)) {
          case MergeChoice.takeCloud:
            await _goals.upsert(c);
          case MergeChoice.takeLocal:
            toPush.add(l);
          case MergeChoice.inSync:
            break;
        }
      } else if (c != null) {
        await _goals.upsert(c);
      } else if (l != null) {
        toPush.add(l);
      }
    }
    await _remote.pushGoals(toPush);
  }

  Future<void> _mergeSettings() async {
    final local = await _settings.get();
    final cloud = await _remote.fetchSettings();
    if (cloud == null) {
      await _remote.pushSettings(local);
      return;
    }
    // Field-level, data-preserving merge (unions UPI, keeps non-zero
    // budget/savings) so an empty-but-newer profile can't wipe cloud data.
    final merged = mergeUserSettings(local, cloud);
    await _settings.save(merged);        // updates local
    await _remote.pushSettings(merged);  // and converges the cloud copy
  }
}
