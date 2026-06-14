import '../entities/user_settings.dart';

abstract interface class UserSettingsRepository {
  /// Live stream of the single settings object.
  Stream<UserSettings> watch();

  Future<UserSettings> get();

  Future<void> save(UserSettings settings);

  /// Writes settings to the local DB only — does NOT push to the cloud. Used
  /// when a subsequent sync/merge will handle the cloud write, so we never push
  /// a partial/empty profile that could clobber cloud data.
  Future<void> saveLocal(UserSettings settings);

  /// Persists only the local-only last-sync timestamp, without pushing to the
  /// cloud (it's a device-local value).
  Future<void> setLastSyncAt(DateTime time);
}
