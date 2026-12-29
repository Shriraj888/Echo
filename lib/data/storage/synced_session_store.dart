import 'dart:async';

import '../../domain/interfaces/session_store.dart';
import '../../domain/models/session.dart';

/// Local-first [SessionStore] decorator that always persists locally first and
/// forwards discrete changes to Supabase sync callbacks when signed in.
///
/// Failures in remote sync callbacks are swallowed so offline/local mode and
/// active focus sessions are never blocked.
final class SyncedSessionStore implements SessionStore {
  SyncedSessionStore({required this._local});

  final SessionStore _local;

  Future<void> Function(Session session)? _onActiveSessionChanged;
  Future<void> Function(String? sessionId)? _onActiveSessionCleared;
  Future<void> Function(SessionRecap recap)? _onRecapSaved;
  Future<void> Function()? _onRecapsCleared;
  bool Function()? _isCurrentSessionSynced;
  String? Function()? _currentSessionId;

  int _suppressDepth = 0;
  Future<void> _remoteChain = Future<void>.value();

  /// Runs [action] with outbound remote pushes suppressed (ref-counted for
  /// overlapping async callers).
  Future<T> runSuppressed<T>(Future<T> Function() action) async {
    _suppressDepth++;
    try {
      return await action();
    } finally {
      _suppressDepth--;
    }
  }

  void bindCallbacks({
    Future<void> Function(Session session)? onActiveSessionChanged,
    Future<void> Function(String? sessionId)? onActiveSessionCleared,
    Future<void> Function(SessionRecap recap)? onRecapSaved,
    Future<void> Function()? onRecapsCleared,
    bool Function()? isCurrentSessionSynced,
    String? Function()? currentSessionId,
  }) {
    _onActiveSessionChanged = onActiveSessionChanged;
    _onActiveSessionCleared = onActiveSessionCleared;
    _onRecapSaved = onRecapSaved;
    _onRecapsCleared = onRecapsCleared;
    _isCurrentSessionSynced = isCurrentSessionSynced;
    _currentSessionId = currentSessionId;
  }

  void _enqueueRemote(Future<void> Function() action) {
    final next = _remoteChain.then((_) => action(), onError: (_) => action());
    _remoteChain = next.catchError((_) {});
  }

  @override
  Future<void> saveActiveSession(Session session) async {
    // Capture suppression synchronously before awaiting local I/O.
    final suppressed = _suppressDepth > 0;
    await _local.saveActiveSession(session);
    if (!suppressed && session.syncEnabled && session.state.isActive) {
      final cb = _onActiveSessionChanged;
      if (cb != null) {
        _enqueueRemote(() => cb(session));
      }
    }
  }

  @override
  Future<Session?> loadActiveSession() => _local.loadActiveSession();

  @override
  Future<void> clearActiveSession() async {
    final suppressed = _suppressDepth > 0;
    final wasSynced = _isCurrentSessionSynced?.call() ?? true;
    final clearedSessionId = _currentSessionId?.call();
    await _local.clearActiveSession();
    if (!suppressed && wasSynced) {
      final cb = _onActiveSessionCleared;
      if (cb != null) {
        _enqueueRemote(() => cb(clearedSessionId));
      }
    }
  }

  @override
  Future<void> saveRecap(SessionRecap recap) async {
    final suppressed = _suppressDepth > 0;
    final sessionSynced = _isCurrentSessionSynced?.call();
    await _local.saveRecap(recap);
    if (!suppressed && sessionSynced != false) {
      final cb = _onRecapSaved;
      if (cb != null) {
        _enqueueRemote(() => cb(recap));
      }
    }
  }

  @override
  Future<List<SessionRecap>> loadRecaps() => _local.loadRecaps();

  @override
  Future<void> clearRecaps() async {
    final suppressed = _suppressDepth > 0;
    await _local.clearRecaps();
    if (!suppressed) {
      final cb = _onRecapsCleared;
      if (cb != null) {
        _enqueueRemote(cb);
      }
    }
  }
}
