import '../../domain/interfaces/session_store.dart';
import '../../domain/models/session.dart';

/// In-memory [SessionStore] used during Phase 1 foundation work and unit tests.
final class InMemorySessionStore implements SessionStore {
  Session? _activeSession;
  final List<SessionRecap> _recaps = <SessionRecap>[];

  @override
  Future<void> saveActiveSession(Session session) async {
    _activeSession = session;
  }

  @override
  Future<Session?> loadActiveSession() async => _activeSession;

  @override
  Future<void> clearActiveSession() async {
    _activeSession = null;
  }

  @override
  Future<void> saveRecap(SessionRecap recap) async {
    _recaps.removeWhere((item) => item.sessionId == recap.sessionId);
    _recaps.insert(0, recap);
  }

  @override
  Future<List<SessionRecap>> loadRecaps() async =>
      List<SessionRecap>.unmodifiable(_recaps);

  @override
  Future<void> clearRecaps() async {
    _recaps.clear();
  }
}
