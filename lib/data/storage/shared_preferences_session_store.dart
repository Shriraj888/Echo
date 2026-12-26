import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/interfaces/session_store.dart';
import '../../domain/models/session.dart';

/// Persists minimal active-session recovery state and bounded session recaps
/// locally using `shared_preferences`.
///
/// No raw audio or full activity event streams are ever stored.
final class SharedPreferencesSessionStore implements SessionStore {
  SharedPreferencesSessionStore({
    this._prefs,
    this.maxRecaps = 50,
    this._shouldPersistRecaps,
  });

  static const String activeSessionKey = 'echo.active_session.v1';
  static const String recapsKey = 'echo.session_recaps.v1';

  SharedPreferences? _prefs;
  final int maxRecaps;
  final bool Function()? _shouldPersistRecaps;

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<void> saveActiveSession(Session session) async {
    final prefs = await _instance();
    if (!session.state.isActive) {
      await prefs.remove(activeSessionKey);
      return;
    }
    await prefs.setString(activeSessionKey, jsonEncode(session.toRecoveryJson()));
  }

  @override
  Future<Session?> loadActiveSession() async {
    final prefs = await _instance();
    final raw = prefs.getString(activeSessionKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Session.tryFromRecoveryJson(Map<String, Object?>.from(decoded));
      }
    } on FormatException {
      // Corrupt recovery snapshot is ignored cleanly.
    }
    return null;
  }

  @override
  Future<void> clearActiveSession() async {
    final prefs = await _instance();
    await prefs.remove(activeSessionKey);
  }

  @override
  Future<void> saveRecap(SessionRecap recap) async {
    if (_shouldPersistRecaps != null && !_shouldPersistRecaps()) {
      return;
    }
    final prefs = await _instance();
    final existing = await loadRecaps();
    final updated = [recap, ...existing];
    final bounded = updated.length > maxRecaps
        ? updated.sublist(0, maxRecaps)
        : updated;
    await prefs.setString(
      recapsKey,
      jsonEncode([for (final item in bounded) item.toJson()]),
    );
  }

  @override
  Future<List<SessionRecap>> loadRecaps() async {
    final prefs = await _instance();
    final raw = prefs.getString(recapsKey);
    if (raw == null || raw.isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final recaps = <SessionRecap>[];
      for (final item in decoded) {
        if (item is Map) {
          final parsed = SessionRecap.tryFromJson(
            Map<String, Object?>.from(item),
          );
          if (parsed != null) recaps.add(parsed);
        }
      }
      return List<SessionRecap>.unmodifiable(recaps);
    } on FormatException {
      return const [];
    }
  }

  @override
  Future<void> clearRecaps() async {
    final prefs = await _instance();
    await prefs.remove(recapsKey);
  }
}
