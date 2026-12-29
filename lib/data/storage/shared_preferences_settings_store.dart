import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/interfaces/settings_store.dart';
import '../../domain/models/user_settings.dart';

/// Persists [UserSettings] locally using `shared_preferences`.
///
/// Corrupted payloads fall back safely to default settings.
final class SharedPreferencesSettingsStore implements SettingsStore {
  SharedPreferencesSettingsStore({this._prefs});

  static const String settingsKey = 'echo.user_settings.v1';

  SharedPreferences? _prefs;
  Future<void> _writeChain = Future<void>.value();

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  /// Serializes writes and clears so stale settings cannot overwrite newer
  /// updates or resurrect cleared preferences.
  Future<void> _enqueue(Future<void> Function() action) {
    final next = _writeChain.then((_) => action(), onError: (_) => action());
    _writeChain = next.catchError((_) {});
    return next;
  }

  @override
  Future<UserSettings> load() async {
    await _writeChain;
    final prefs = await _instance();
    final raw = prefs.getString(settingsKey);
    if (raw == null || raw.isEmpty) return const UserSettings();

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return UserSettings.fromJson(decoded);
      }
      if (decoded is Map) {
        return UserSettings.fromJson(Map<String, Object?>.from(decoded));
      }
    } catch (_) {
      // Corrupt or type-mismatched persisted JSON falls back safely to defaults.
    }
    return const UserSettings();
  }

  @override
  Future<void> save(UserSettings settings) {
    return _enqueue(() async {
      final prefs = await _instance();
      await prefs.setString(settingsKey, jsonEncode(settings.toJson()));
    });
  }

  @override
  Future<void> clear() {
    return _enqueue(() async {
      final prefs = await _instance();
      await prefs.remove(settingsKey);
    });
  }
}
