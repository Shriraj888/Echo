import '../../core/config/session_defaults.dart';
import '../models/activity_observation.dart';
import '../models/session.dart';

/// Stateless policy checks governing timers, call limits, grace, cooldowns,
/// and platform-appropriate interventions.
final class SessionPolicy {
  const SessionPolicy({this.defaults = SessionDefaults.baseline});

  final SessionDefaults defaults;

  String? validateSessionConfig(SessionConfig config) {
    if (config.taskDescription.trim().isEmpty) {
      return 'Enter a concrete task before starting a focus session.';
    }
    final minutes = config.plannedDuration.inMinutes;
    if (config.plannedDuration.inSeconds < defaults.minDurationMinutes * 60 ||
        minutes > defaults.maxDurationMinutes) {
      return 'Duration must be between ${defaults.minDurationMinutes} and ${defaults.maxDurationMinutes} minutes.';
    }
    if (!config.voiceProfile.isReady) {
      return 'Select a default voice or complete voice-clone consent before starting.';
    }
    return null;
  }

  bool isInCooldown(Session session, DateTime now) {
    final until = session.cooldownUntil;
    return until != null && now.isBefore(until);
  }

  bool hasReachedCallLimit(Session session) {
    return session.callCount >= defaults.maxCallsPerSession;
  }

  bool canTakeBreak(Session session) {
    return !session.breakUsed &&
        defaults.maxBreaksPerSession > 0 &&
        session.state != SessionState.paused &&
        session.state != SessionState.preparing &&
        session.state.isActive;
  }

  /// True when a drifting observation is eligible to start a dwell timer.
  bool canInitiateDriftCheck(
    Session session,
    ActivityObservation observation,
    DateTime now,
  ) {
    if (observation.isExcluded) return false;
    if (hasReachedCallLimit(session)) return false;
    if (isInCooldown(session, now)) return false;
    if (session.activeGraceFor(observation, now) != null) return false;
    return true;
  }

  /// Android never closes arbitrary third-party apps; Windows Chrome extension
  /// may close the monitored tab after a visible countdown.
  InterventionType interventionFor(ActivityObservation observation) {
    return observation.platform == ActivityPlatform.windows &&
            observation.source == ActivitySource.chromeExtension
        ? InterventionType.tabClose
        : InterventionType.reminder;
  }
}
