/// Central, configurable defaults matching Echo's baseline specification
/// (`docs/04_SESSION_ENGINE.md` and `docs/API_JSON_BODIES.md`).
final class SessionDefaults {
  const SessionDefaults({
    this.durationPresetsMinutes = const [25, 50, 90],
    this.minDurationMinutes = 1,
    this.maxDurationMinutes = 180,
    this.defaultDurationMinutes = 25,
    this.activityDebounce = const Duration(milliseconds: 1500),
    this.driftingDwell = const Duration(seconds: 20),
    this.acceptedGrace = const Duration(minutes: 5),
    this.callCooldown = const Duration(minutes: 3),
    this.maxCallsPerSession = 4,
    this.breakDuration = const Duration(minutes: 5),
    this.maxBreaksPerSession = 1,
    this.ringTimeout = const Duration(seconds: 30),
    this.answerTimeout = const Duration(seconds: 90),
    this.recordedSpeechLimit = const Duration(seconds: 29),
    this.rejectionCountdown = const Duration(seconds: 10),
    this.rejectCloseTapsRequired = 3,
    this.rejectCloseTapResetWindow = const Duration(seconds: 4),
    this.driftThreshold = 0.65,
    this.solidThreshold = 0.60,
    this.weakThreshold = 0.60,
    this.repeatThreshold = 0.70,
    this.maxSeenEventIds = 256,
    this.maxEventHistory = 200,
    this.maxExcuseHistory = 50,
    this.defaultBackendBaseUrl = 'https://backend-echo-2z00.onrender.com',
  });

  final List<int> durationPresetsMinutes;
  final int minDurationMinutes;
  final int maxDurationMinutes;
  final int defaultDurationMinutes;

  final Duration activityDebounce;
  final Duration driftingDwell;
  final Duration acceptedGrace;
  final Duration callCooldown;
  final int maxCallsPerSession;
  final Duration breakDuration;
  final int maxBreaksPerSession;
  final Duration ringTimeout;
  final Duration answerTimeout;
  final Duration recordedSpeechLimit;
  final Duration rejectionCountdown;
  final int rejectCloseTapsRequired;
  final Duration rejectCloseTapResetWindow;

  final double driftThreshold;
  final double solidThreshold;
  final double weakThreshold;
  final double repeatThreshold;

  final int maxSeenEventIds;
  final int maxEventHistory;
  final int maxExcuseHistory;

  /// Hosted default backend URL; never embed secrets in client builds.
  final String defaultBackendBaseUrl;

  static const SessionDefaults baseline = SessionDefaults();
}
