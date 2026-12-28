import '../models/session.dart';

/// Builds a calm, non-shaming recap from a finished session snapshot.
final class SessionRecapBuilder {
  const SessionRecapBuilder();

  SessionRecap build(Session session, {required DateTime endedAt}) {
    final wallDuration = endedAt.isAfter(session.startedAt)
        ? endedAt.difference(session.startedAt)
        : Duration.zero;
    final nonFocusDuration =
        session.counters.totalPausedDuration +
        session.counters.totalInterruption;
    final actualDuration = wallDuration > nonFocusDuration
        ? wallDuration - nonFocusDuration
        : Duration.zero;
    final graceTotal = session.graceRecords.fold<Duration>(
      Duration.zero,
      (sum, record) => sum + record.duration,
    );

    final summary = switch (session.state) {
      SessionState.completed =>
        session.callCount == 0
            ? 'You completed your focus session without needing a check-in. Observed signals are estimates and may be incomplete.'
            : 'Session complete with ${session.callCount} check-in${session.callCount == 1 ? '' : 's'}. Observed signals are estimates and may be incomplete.',
      _ =>
        'Session ended early after ${_formatShort(actualDuration)}. Pick up whenever you are ready.',
    };

    return SessionRecap(
      sessionId: session.sessionId,
      taskDescription: session.taskDescription,
      startedAt: session.startedAt,
      endedAt: endedAt,
      plannedDuration: session.plannedDuration,
      actualDuration: actualDuration,
      endState: session.state,
      promptCount: session.callCount,
      onTaskObservations: session.counters.onTaskCount,
      unsureObservations: session.counters.unsureCount,
      driftingObservations: session.counters.driftingCount,
      acceptedCount: session.counters.acceptedCount,
      probedCount: session.counters.probedCount,
      rejectedCount: session.counters.rejectedCount,
      totalGraceGranted: graceTotal,
      pauseCount: session.counters.pauseCount,
      totalPausedDuration: session.counters.totalPausedDuration,
      breakUsed: session.breakUsed,
      interruptionDuration: session.counters.totalInterruption,
      interruptionReason: session.interruptionReason,
      summaryMessage: summary,
    );
  }

  static String _formatShort(Duration duration) {
    final minutes = duration.inMinutes;
    if (minutes >= 1) return '${minutes}m';
    return '${duration.inSeconds}s';
  }
}
