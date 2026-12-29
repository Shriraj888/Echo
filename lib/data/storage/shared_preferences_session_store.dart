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
  Future<void> _writeChain = Future<void>.value();

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  /// Serializes read-modify-write and clear calls so a late `saveActiveSession`
  /// can never resurrect a session that `clearActiveSession` already cleared.
  Future<void> _enqueue(Future<void> Function() action) {
    final next = _writeChain.then((_) => action(), onError: (_) => action());
    _writeChain = next.catchError((_) {});
    return next;
  }

  @override
  Future<void> saveActiveSession(Session session) {
    return _enqueue(() async {
      final prefs = await _instance();
      if (!session.state.isActive) {
        await prefs.remove(activeSessionKey);
        return;
      }
      await prefs.setString(
        activeSessionKey,
        jsonEncode(session.toRecoveryJson()),
      );
    });
  }

  @override
  Future<Session?> loadActiveSession() async {
    await _writeChain;
    final prefs = await _instance();
    final raw = prefs.getString(activeSessionKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Session.tryFromRecoveryJson(Map<String, Object?>.from(decoded));
      }
    } catch (_) {
      // Corrupt or type-mismatched recovery snapshot is ignored cleanly.
    }
    return null;
  }

  @override
  Future<void> clearActiveSession() {
    return _enqueue(() async {
      final prefs = await _instance();
      await prefs.remove(activeSessionKey);
    });
  }

  @override
  Future<void> saveRecap(SessionRecap recap) {
    return _enqueue(() async {
      if (_shouldPersistRecaps != null && !_shouldPersistRecaps()) {
        return;
      }
      final prefs = await _instance();
      final existing = await _loadRecapsUnlocked(prefs);
      final updated = [
        recap,
        for (final item in existing)
          if (item.sessionId != recap.sessionId) item,
      ];
      final bounded = updated.length > maxRecaps
          ? updated.sublist(0, maxRecaps)
          : updated;
      await prefs.setString(
        recapsKey,
        jsonEncode([for (final item in bounded) item.toJson()]),
      );
    });
  }

  @override
  Future<List<SessionRecap>> loadRecaps() async {
    await _writeChain;
    final prefs = await _instance();
    return _loadRecapsUnlocked(prefs);
  }

  Future<List<SessionRecap>> _loadRecapsUnlocked(
    SharedPreferences prefs,
  ) async {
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
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> clearRecaps() {
    return _enqueue(() async {
      final prefs = await _instance();
      await prefs.remove(recapsKey);
    });
  }
}
