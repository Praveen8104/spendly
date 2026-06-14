import 'package:get_it/get_it.dart';

import '../utils/fast_hash.dart';
import '../../data/datasources/local/isar_service.dart';
import '../../data/datasources/remote/remote_sync_data_source.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/category_repository_impl.dart';
import '../../data/repositories/friend_repository_impl.dart';
import '../../data/repositories/goal_repository_impl.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../data/repositories/user_settings_repository_impl.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/friend_repository.dart';
import '../../domain/repositories/goal_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/repositories/user_settings_repository.dart';
import '../../data/datasources/remote/auth_service.dart';
import '../../data/datasources/remote/firebase_remote_sync_data_source.dart';
import '../constants/default_categories.dart';
import '../sync/firebase_bootstrap.dart';
import '../sync/sync_service.dart';

final GetIt sl = GetIt.instance;

/// Initializes Isar, seeds first-launch data, and registers repositories.
/// Call once from `main()` before `runApp`.
Future<void> setupServiceLocator() async {
  // ── Local storage ────────────────────────────────────────────────────────
  final isarService = IsarService();
  await isarService.open();
  sl.registerSingleton<IsarService>(isarService);

  await _seedAndMigrateDefaults(isarService);

  // ── Remote: Firebase when configured & initialized, else offline no-op ────
  if (firebaseReady) {
    sl.registerSingleton<RemoteSyncDataSource>(
        FirebaseRemoteSyncDataSource());
    sl.registerSingleton<AuthService>(AuthService());
  } else {
    sl.registerSingleton<RemoteSyncDataSource>(
        const NoopRemoteSyncDataSource());
  }

  // ── Repositories ─────────────────────────────────────────────────────────
  sl.registerLazySingleton<TransactionRepository>(
    () => TransactionRepositoryImpl(sl(), sl()),
  );
  sl.registerLazySingleton<CategoryRepository>(
    () => CategoryRepositoryImpl(sl(), sl()),
  );
  sl.registerLazySingleton<FriendRepository>(
    () => FriendRepositoryImpl(sl(), sl()),
  );
  sl.registerLazySingleton<UserSettingsRepository>(
    () => UserSettingsRepositoryImpl(sl(), sl()),
  );
  sl.registerLazySingleton<GoalRepository>(
    () => GoalRepositoryImpl(sl(), sl()),
  );

  // ── Sync orchestrator (only when Firebase is live) ────────────────────────
  if (firebaseReady) {
    sl.registerLazySingleton<SyncService>(
      () => SyncService(
        sl<TransactionRepository>(),
        sl<CategoryRepository>(),
        sl<FriendRepository>(),
        sl<GoalRepository>(),
        sl<UserSettingsRepository>(),
        sl<RemoteSyncDataSource>(),
        sl<AuthService>(),
      ),
    );
  }
}

/// Seeds [kDefaultCategories] on first launch, and on later launches inserts
/// any newly-added defaults (e.g. income categories) and refreshes the icon +
/// color of existing default categories — while preserving the user's name,
/// active state, ordering, and budgets.
Future<void> _seedAndMigrateDefaults(IsarService isarService) async {
  final isar = isarService.instance;
  await isar.writeTxn(() async {
    for (final def in kDefaultCategories) {
      final existing = await isar.categoryModels.get(fastHash(def.id));
      if (existing == null) {
        await isar.categoryModels.put(CategoryModel.fromDomain(def));
      } else {
        existing.iconCode = def.iconCode;
        existing.colorHex = def.colorHex;
        await isar.categoryModels.put(existing);
      }
    }
    // Friends-split is no longer a category — it's a "Split with friends"
    // toggle in Add Transaction. Remove the legacy seeded category.
    await isar.categoryModels.delete(fastHash('cat_friends'));
  });
}
