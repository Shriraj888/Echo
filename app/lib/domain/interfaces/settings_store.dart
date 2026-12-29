import '../models/user_settings.dart';

/// Abstraction for persisting user settings without coupling domain/UI to a
/// specific storage plugin.
abstract interface class SettingsStore {
  Future<UserSettings> load();
  Future<void> save(UserSettings settings);
  Future<void> clear();
}
