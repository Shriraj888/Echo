import '../models/session.dart';

/// Persists minimal session state for recovery and completed session recaps.
abstract interface class SessionStore {
  Future<void> saveActiveSession(Session session);
  Future<Session?> loadActiveSession();
  Future<void> clearActiveSession();

  Future<void> saveRecap(SessionRecap recap);
  Future<List<SessionRecap>> loadRecaps();
  Future<void> clearRecaps();
}
