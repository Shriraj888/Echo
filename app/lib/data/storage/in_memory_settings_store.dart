import '../../domain/interfaces/settings_store.dart';
import '../../domain/models/user_settings.dart';

/// In-memory [SettingsStore] used during Phase 1 foundation work.
///
/// Stores a JSON-cloned copy so callers cannot mutate persisted state by
/// reference, and makes swapping in a persistent store later straightforward.
final class InMemorySettingsStore implements SettingsStore {
  InMemorySettingsStore({UserSettings initial = const UserSettings()})
    : _snapshot = initial.toJson();

  Map<String, Object?> _snapshot;

  @override
  Future<UserSettings> load() async => UserSettings.fromJson(_snapshot);

  @override
  Future<void> save(UserSettings settings) async {
    _snapshot = settings.toJson();
  }

  @override
  Future<void> clear() async {
    _snapshot = const UserSettings().toJson();
  }
}
