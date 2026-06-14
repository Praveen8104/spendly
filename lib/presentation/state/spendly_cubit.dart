import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/sync/sync_service.dart';
import '../../data/backup/backup_codec.dart';
import '../../data/backup/excel_exporter.dart';

import '../../domain/entities/category.dart';
import '../../domain/entities/friend.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/friend_repository.dart';
import '../../domain/repositories/goal_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/repositories/user_settings_repository.dart';
import '../../domain/value_objects/money.dart';
import 'spendly_state.dart';

/// Single app-wide cubit wiring the four repository streams into one reactive
/// [SpendlyState] and exposing the write operations the UI needs.
class SpendlyCubit extends Cubit<SpendlyState> with WidgetsBindingObserver {
  final TransactionRepository _transactions;
  final CategoryRepository _categories;
  final FriendRepository _friends;
  final UserSettingsRepository _settings;
  final GoalRepository _goals;

  /// Null when Firebase isn't configured — the whole app stays offline-only.
  final SyncService? _sync;

  StreamSubscription<List<Transaction>>? _txnSub;
  StreamSubscription<List<Category>>? _catSub;
  StreamSubscription<List<Friend>>? _friendSub;
  StreamSubscription<UserSettings>? _settingsSub;
  StreamSubscription<List<Goal>>? _goalSub;
  StreamSubscription<User?>? _authSub;

  SpendlyCubit(
    this._transactions,
    this._categories,
    this._friends,
    this._settings,
    this._goals, {
    SyncService? sync,
    // ignore: prefer_initializing_formals — named params can't be private fields
  })  : _sync = sync,
        super(SpendlyState.initial(DateTime.now()));

  /// Whether cloud sync is available (Firebase configured & initialized).
  bool get cloudAvailable => _sync != null;

  void start() {
    _txnSub = _transactions.watchAll().listen(
          (txns) => emit(state.copyWith(transactions: txns, loading: false)),
        );
    _catSub = _categories.watchAll().listen(
          (cats) => emit(state.copyWith(categories: cats)),
        );
    _friendSub = _friends.watchAll().listen(
          (friends) => emit(state.copyWith(friends: friends)),
        );
    _settingsSub = _settings.watch().listen(
          (settings) => emit(state.copyWith(settings: settings)),
        );
    _goalSub = _goals.watchAll().listen(
          (goals) => emit(state.copyWith(goals: goals)),
        );
    // Reflect Firebase auth state (sign in/out) into the UI.
    final sync = _sync;
    if (sync != null) {
      // Warm up Google sign-in so the first picker opens quickly.
      if (!sync.isSignedIn) unawaited(sync.warmUp());
      WidgetsBinding.instance.addObserver(this);
      _authSub = sync.authStateChanges().listen(
            (user) => emit(user == null
                ? state.copyWith(clearCloudEmail: true)
                : state.copyWith(
                    cloudEmail: user.email,
                    cloudDisplayName: user.displayName,
                    cloudPhotoUrl: user.photoURL,
                  )),
          );
      // Already signed in from a previous launch → reconcile on startup
      // (also catches changes that failed to push while offline last time).
      if (sync.isSignedIn) unawaited(syncNow());
    }
  }

  /// Re-sync when the app returns to the foreground — this is the retry path
  /// for pushes that silently failed while offline or backgrounded.
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed) {
      final sync = _sync;
      if (sync != null && sync.isSignedIn && !state.syncing) {
        unawaited(syncNow());
      }
    }
  }

  // ── Cloud sync ──────────────────────────────────────────────────────────────

  /// Sign in with Google only — returns as soon as authentication succeeds,
  /// WITHOUT waiting for the data merge. Call [syncNow] afterwards (the merge
  /// can run in the background so the UI doesn't block).
  Future<void> signInToCloud() async {
    final sync = _sync;
    if (sync == null) return;
    emit(state.copyWith(syncing: true, clearSyncError: true));
    try {
      await sync.signInOnly();
      emit(state.copyWith(syncing: false, cloudEmail: sync.email));
    } catch (e) {
      emit(state.copyWith(syncing: false, syncError: _syncMessage(e)));
    }
  }

  /// Sign in, then kick off the initial merge in the background. Used where
  /// the user stays on the screen (e.g. Settings).
  Future<void> signInAndSync() async {
    await signInToCloud();
    if (state.cloudEmail != null) unawaited(syncNow());
  }

  /// Pull remote changes and push local ones.
  Future<void> syncNow() async {
    final sync = _sync;
    if (sync == null || !sync.isSignedIn) return;
    emit(state.copyWith(syncing: true, clearSyncError: true));
    try {
      await sync.mergeAll();
      final now = DateTime.now();
      await _settings.setLastSyncAt(now);
      emit(state.copyWith(syncing: false, lastSyncAt: now));
    } catch (e) {
      emit(state.copyWith(syncing: false, syncError: _syncMessage(e)));
    }
  }

  Future<void> signOutOfCloud() async {
    final sync = _sync;
    if (sync == null) return;
    await sync.signOut();
    emit(state.copyWith(clearCloudEmail: true));
  }

  /// Permanently deletes the user's cloud data, then signs out so nothing
  /// re-uploads. Local data on the device is untouched. Throws on failure.
  Future<void> deleteCloudData() async {
    final sync = _sync;
    if (sync == null || !sync.isSignedIn) return;
    emit(state.copyWith(syncing: true, clearSyncError: true));
    try {
      await sync.deleteCloudData();
      await sync.signOut();
      emit(state.copyWith(syncing: false, clearCloudEmail: true));
    } catch (e) {
      emit(state.copyWith(syncing: false, syncError: _syncMessage(e)));
      rethrow;
    }
  }

  String _syncMessage(Object e) {
    final s = e.toString();
    if (s.contains('network')) return 'Network error — check your connection';
    if (s.contains('canceled') || s.contains('cancelled')) {
      return 'Sign-in cancelled';
    }
    return 'Sync failed. Please try again.';
  }

  // ── Month navigation ────────────────────────────────────────────────────
  void focusMonth(DateTime month) =>
      emit(state.copyWith(focusedMonth: DateTime(month.year, month.month)));

  void previousMonth() => focusMonth(
        DateTime(state.focusedMonth.year, state.focusedMonth.month - 1),
      );

  void nextMonth() => focusMonth(
        DateTime(state.focusedMonth.year, state.focusedMonth.month + 1),
      );

  // ── Transactions ──────────────────────────────────────────────────────────
  Future<void> addTransaction(Transaction t) => _transactions.add(t);
  Future<void> updateTransaction(Transaction t) => _transactions.update(t);
  Future<void> deleteTransaction(String id) => _transactions.delete(id);
  Future<void> settleSplit(String txnId, String friendId) =>
      _transactions.settleSplit(txnId, friendId);
  Future<void> setSplitSettled(String txnId, String friendId, bool settled) =>
      _transactions.setSplitSettled(txnId, friendId, settled);

  // ── Categories ────────────────────────────────────────────────────────────
  Future<void> upsertCategory(Category c) => _categories.upsert(c);
  Future<void> deleteCategory(String id) => _categories.delete(id);
  Future<void> reorderCategories(List<String> ids) => _categories.reorder(ids);

  // ── Friends ───────────────────────────────────────────────────────────────
  Future<void> upsertFriend(Friend f) => _friends.upsert(f);
  Future<void> deleteFriend(String id) => _friends.delete(id);

  /// Creates (or reuses) a friend from a picked device contact and returns it.
  ///
  /// Deduped by phone so picking the same person again — even just as a one-time
  /// participant — maps to the same record and their balances aggregate. When
  /// [save] is true the friend joins the Friends tab; otherwise it stays a
  /// one-time participant ([Friend.isSaved] false). Saving a previously
  /// one-time participant simply flips that flag.
  Future<Friend> addParticipantFromContact({
    required String name,
    String? phone,
    String? upiId,
    required bool save,
  }) async {
    final normalized = _normalizePhone(phone);
    final id = normalized.isNotEmpty
        ? 'contact_$normalized'
        : 'contact_${DateTime.now().microsecondsSinceEpoch}';
    final existing = state.friendById(id);
    final friend = Friend(
      id: id,
      name: name,
      phone: phone ?? existing?.phone,
      upiId: upiId ?? existing?.upiId,
      // Never demote a contact that's already a saved friend.
      isSaved: save || (existing?.isSaved ?? false),
    );
    await upsertFriend(friend);
    return friend;
  }

  /// Keeps the last 10 digits so +91 / leading-0 variants resolve to one person.
  static String _normalizePhone(String? phone) {
    if (phone == null) return '';
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
  }

  // ── Settings ──────────────────────────────────────────────────────────────
  Future<void> saveSettings(UserSettings s) => _settings.save(s);

  /// Finishes onboarding: sets the name + onboardingDone on top of the LATEST
  /// persisted settings, saved LOCALLY ONLY. The cloud write is left to the
  /// follow-up [syncNow] merge, so we never push an empty profile that could
  /// wipe the cloud's UPI/budget/savings.
  Future<void> completeOnboarding(String name) async {
    final current = await _settings.get();
    await _settings.saveLocal(current.copyWith(
      onboardingDone: true,
      userName: name.isEmpty ? current.userName : name,
      updatedAt: DateTime.now(),
    ));
  }

  // ── Goals ─────────────────────────────────────────────────────────────────
  Future<void> upsertGoal(Goal g) => _goals.upsert(g);
  Future<void> deleteGoal(String id) => _goals.delete(id);

  /// Adds [amount] to a goal's saved balance.
  Future<void> addToGoal(String goalId, double amount) async {
    Goal? goal;
    for (final g in state.goals) {
      if (g.id == goalId) {
        goal = g;
        break;
      }
    }
    if (goal == null) return;
    final updated = goal.copyWith(
      savedAmount: Money(
        goal.savedAmount.amount + amount,
        goal.savedAmount.currency,
      ),
      lastUpdated: DateTime.now(),
    );
    await _goals.upsert(updated);
  }

  // ── Backup (export / import) ────────────────────────────────────────────────

  /// Serializes all app data to a pretty-printed JSON string.
  String exportJson() {
    final data = {
      'app': 'spendly_v2',
      'version': BackupCodec.version,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': BackupCodec.settings(state.settings),
      'categories': state.categories.map(BackupCodec.category).toList(),
      'friends': state.friends.map(BackupCodec.friend).toList(),
      'goals': state.goals.map(BackupCodec.goal).toList(),
      'transactions': state.transactions.map(BackupCodec.transaction).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Builds an `.xlsx` workbook of all data. Readable sheets for viewing, plus
  /// an embedded JSON sheet so it can be re-imported losslessly.
  List<int> exportExcelBytes() => ExcelExporter.toBytes(
        transactions: state.transactions,
        categories: state.categories,
        friends: state.friends,
        goals: state.goals,
        settings: state.settings,
        backupJson: exportJson(),
      );

  /// Restores from an exported `.xlsx` (reads its embedded backup JSON).
  Future<Map<String, int>> importExcel(List<int> bytes) async {
    final json = ExcelExporter.readBackupJson(bytes);
    if (json == null) {
      throw const FormatException('Not a Spendly Excel backup');
    }
    return importJson(json);
  }

  /// Restores data from an exported JSON string. Records are upserted by id, so
  /// re-importing a backup overwrites matching entries and adds new ones.
  /// Returns a short summary count map. Throws on malformed input.
  Future<Map<String, int>> importJson(String jsonStr) async {
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;
    if (data['app'] != 'spendly_v2') {
      throw const FormatException('Not a Spendly backup file');
    }

    final categories = (data['categories'] as List? ?? const []);
    final friends = (data['friends'] as List? ?? const []);
    final goals = (data['goals'] as List? ?? const []);
    final transactions = (data['transactions'] as List? ?? const []);

    if (data['settings'] != null) {
      await _settings
          .save(BackupCodec.settingsFrom(data['settings'] as Map<String, dynamic>));
    }
    for (final c in categories) {
      await _categories.upsert(BackupCodec.categoryFrom(c as Map<String, dynamic>));
    }
    for (final f in friends) {
      await _friends.upsert(BackupCodec.friendFrom(f as Map<String, dynamic>));
    }
    for (final g in goals) {
      await _goals.upsert(BackupCodec.goalFrom(g as Map<String, dynamic>));
    }
    for (final t in transactions) {
      await _transactions.add(BackupCodec.transactionFrom(t as Map<String, dynamic>));
    }

    return {
      'categories': categories.length,
      'friends': friends.length,
      'goals': goals.length,
      'transactions': transactions.length,
    };
  }

  @override
  Future<void> close() {
    _txnSub?.cancel();
    _catSub?.cancel();
    _friendSub?.cancel();
    _settingsSub?.cancel();
    _goalSub?.cancel();
    _authSub?.cancel();
    if (_sync != null) WidgetsBinding.instance.removeObserver(this);
    return super.close();
  }
}
