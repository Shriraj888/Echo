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

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<UserSettings> load() async {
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
    } on FormatException {
      // Corrupt persisted JSON falls back safely to defaults.
    }
    return const UserSettings();
  }

  @override
  Future<void> save(UserSettings settings) async {
    final prefs = await _instance();
    await prefs.setString(settingsKey, jsonEncode(settings.toJson()));
  }

  @override
  Future<void> clear() async {
    final prefs = await _instance();
    await prefs.remove(settingsKey);
  }
}
