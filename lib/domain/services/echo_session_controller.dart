import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/clock.dart';
import '../../core/config/session_defaults.dart';
import '../interfaces/activity_classifier.dart';
import '../interfaces/activity_monitor.dart';
import '../interfaces/excuse_judge.dart';
import '../interfaces/session_store.dart';
import '../models/activity_observation.dart';
import '../models/classification_result.dart';
import '../models/excuse_verdict.dart';
import '../models/permission_status.dart';
import '../models/session.dart';
import 'activity_event_mapper.dart';
import 'session_policy.dart';
import 'session_recap_builder.dart';

/// Single authoritative session state machine shared across Android and Windows.
///
/// Platform adapters only emit normalized [ActivityObservation] events; this
/// controller owns debouncing, caching, dwell timers, calls, verdicts, grace,
/// cooldowns, breaks, fail-open behaviour, and recap generation.
final class EchoSessionController extends ChangeNotifier {
  EchoSessionController({
    required this._activityMonitor,
    required this._classifier,
    required this._excuseJudge,
    required this._sessionStore,
    this._clock = const SystemClock(),
    this._scheduler = const SystemTimerScheduler(),
    this.defaults = SessionDefaults.baseline,
    this._onInterventionTriggered,
    this._isAppExcluded,
    this._onPromptActive,
    this._onPromptCleared,
    this._onStopAudio,
    this._shouldSyncNewSession,
    this._localDeviceIdProvider,
    this._onClaimCallLock,
  }) : _policy = SessionPolicy(defaults: defaults),
       _mapper = ActivityEventMapper(defaults: defaults),
       _recapBuilder = const SessionRecapBuilder();

  final ActivityMonitor _activityMonitor;
  final ActivityClassifier _classifier;
  final ExcuseJudge _excuseJudge;
  final SessionStore _sessionStore;
  final Clock _clock;
  final TimerScheduler _scheduler;
  final SessionDefaults defaults;
  final SessionPolicy _policy;
  final ActivityEventMapper _mapper;
  final SessionRecapBuilder _recapBuilder;
  final void Function(PendingIntervention intervention)?
  _onInterventionTriggered;
  final bool Function(ActivityObservation observation)? _isAppExcluded;
  final void Function(ActiveInteraction interaction)? _onPromptActive;
  final VoidCallback? _onPromptCleared;
  final VoidCallback? _onStopAudio;
  final bool Function()? _shouldSyncNewSession;
  final String Function()? _localDeviceIdProvider;
  final Future<bool> Function(Session ringingSnapshot)? _onClaimCallLock;

  Session? _session;
  SessionRecap? _lastRecap;
  String? _startError;

  StreamSubscription<ActivityObservation>? _observationSub;
  ScheduledTimer? _debounceTimer;
  ScheduledTimer? _dwellTimer;
  ScheduledTimer? _ringTimer;
  ScheduledTimer? _answerTimer;
  ScheduledTimer? _closingTimer;
  ScheduledTimer? _graceTimer;
  ScheduledTimer? _breakTimer;
  ScheduledTimer? _sessionTimer;
  ScheduledTimer? _rejectTapResetTimer;

  String? _dwellKey;
  String? _stickyDriftKey;
  DateTime? _stickyDriftStartedAt;
  DateTime? _lastLeftDriftAt;
  DateTime? _pausedAt;
  bool _judgeInFlight = false;
  bool _openingInFlight = false;
  String? _openingForKey;
  int _openingToken = 0;
  bool _breakStarting = false;
  ActivityObservation? _latestForegroundObservation;
  int _rejectCloseTapCount = 0;
  int _sessionCounter = 0;
  int _interactionCounter = 0;
  int _asyncEpoch = 0;
  int _consecutiveJudgeFailOpens = 0;
  bool _disposed = false;

  static const int _maxCacheEntries = 256;
  static const Duration _onTaskCacheTtl = Duration(minutes: 2);
  static const Duration _driftingCacheTtl = Duration(minutes: 1);
  static const Duration _stickySwitchGrace = Duration(seconds: 3);

  final Map<String, ({ClassificationResult result, DateTime cachedAt})>
  _classificationCache =
      <String, ({ClassificationResult result, DateTime cachedAt})>{};

  Session? get session => _session;
  SessionState get state => _session?.state ?? SessionState.idle;
  SessionRecap? get lastRecap => _lastRecap;
  String? get startError => _startError;
  ActivityMonitor get activityMonitor => _activityMonitor;
  int get rejectCloseTapCount => _rejectCloseTapCount;
  int get requiredCloseTaps => state == SessionState.closing
      ? defaults.rejectCloseTapsRequired
      : 1;
  DateTime now() => _clock.now();

  DateTime _effectiveNow(Session s, DateTime instant) {
    if (s.state.isTerminal && s.endedAt != null) {
      return s.endedAt!;
    }
    final pauseStart = switch (s.state) {
      SessionState.paused => _pausedAt ?? s.pausedAt ?? s.lastTransitionAt,
      SessionState.interrupted =>
        _pausedAt ?? s.pausedAt ?? s.interruptedAt ?? s.lastTransitionAt,
      _ => null,
    };
    return pauseStart != null && pauseStart.isBefore(instant)
        ? pauseStart
        : instant;
  }

  /// Active elapsed focus time (excludes paused/interrupted intervals) clamped
  /// to `plannedDuration` so `elapsedAt() + remainingAt() == plannedDuration`.
  Duration elapsedAt([DateTime? instant]) {
    final s = _session;
    if (s == null) return Duration.zero;
    final ref = _effectiveNow(s, instant ?? _clock.now());
    final raw = ref.isAfter(s.startedAt)
        ? ref.difference(s.startedAt)
        : Duration.zero;
    final excluded =
        s.counters.totalPausedDuration + s.counters.totalInterruption;
    final active = raw > excluded ? raw - excluded : Duration.zero;
    return active > s.plannedDuration ? s.plannedDuration : active;
  }

  /// Remaining focus time, frozen while paused or interrupted.
  Duration remainingAt([DateTime? instant]) {
    final s = _session;
    if (s == null) return Duration.zero;
    final elapsed = elapsedAt(instant);
    return s.plannedDuration > elapsed
        ? s.plannedDuration - elapsed
        : Duration.zero;
  }

  Session _bankPausedOrInterruptedForInterruption(
    Session current,
    DateTime now,
  ) {
    final pauseStart = _pausedAt;
    if (current.state == SessionState.paused && pauseStart != null) {
      _pausedAt = null;
      final pausedDelta = now.isAfter(pauseStart)
          ? now.difference(pauseStart)
          : Duration.zero;
      return current.copyWith(
        endsAt: current.endsAt.add(pausedDelta),
        isOnBreak: false,
        clearBreakEndsAt: true,
        clearPausedAt: true,
        counters: current.counters.copyWith(
          totalPausedDuration:
              current.counters.totalPausedDuration + pausedDelta,
        ),
      );
    }
    return current;
  }

  /// Restores a previously active session after app restart in `interrupted`
  /// state without silently restarting activity monitoring.
  Future<void> restoreInterruptedSession() async {
    if (_session != null && _session!.state.isActive) return;
    final recovered = await _sessionStore.loadActiveSession();
    if (_disposed || recovered == null || !recovered.state.isActive) return;

    final now = _clock.now();
    _session = recovered.copyWith(
      state: SessionState.interrupted,
      lastTransitionAt: now,
      interruptedAt: recovered.interruptedAt ?? recovered.lastTransitionAt,
      interruptionReason:
          recovered.interruptionReason ??
          'Echo restarted while a focus session was active. Resume or end the session when ready.',
    );
    _notify();
  }

  /// Starts a new focus session after validating input and collector permission.
  Future<bool> startSession(SessionConfig config) async {
    _startError = null;
    if (_session != null && _session!.state.isActive) {
      _startError = 'A focus session is already active.';
      _notify();
      return false;
    }

    final validationError = _policy.validateSessionConfig(config);
    if (validationError != null) {
      _startError = validationError;
      _notify();
      return false;
    }

    final startedAt = _clock.now();
    _sessionCounter++;
    final sessionId =
        'session_${startedAt.millisecondsSinceEpoch}_$_sessionCounter';
    _mapper.reset();
    _classificationCache.clear();
    _cancelAllTimers();
    _judgeInFlight = false;
    _openingInFlight = false;
    _openingForKey = null;
    _openingToken++;
    _breakStarting = false;
    _consecutiveJudgeFailOpens = 0;
    _latestForegroundObservation = null;
    _stickyDriftKey = null;
    _stickyDriftStartedAt = null;
    _lastLeftDriftAt = null;
    _pausedAt = null;
    _asyncEpoch++;
    final epoch = _asyncEpoch;

    _session = Session(
      sessionId: sessionId,
      taskDescription: config.taskDescription.trim(),
      startedAt: startedAt,
      plannedDuration: config.plannedDuration,
      endsAt: startedAt.add(config.plannedDuration),
      languageMode: config.languageMode,
      voiceProfile: config.voiceProfile,
      state: SessionState.preparing,
      lastTransitionAt: startedAt,
      syncEnabled: _shouldSyncNewSession?.call() ?? false,
    );
    _notify();

    PermissionStatus status;
    try {
      status = await _activityMonitor.getPermissionStatus();
    } catch (_) {
      status = PermissionStatus.unknown;
    }

    if (_disposed || epoch != _asyncEpoch || _session == null) return false;

    if (!status.allowsMonitoring) {
      _startError = switch (status) {
        PermissionStatus.permanentlyDeniedOrRestricted =>
          'Activity monitoring permission is restricted on this device.',
        PermissionStatus.denied =>
          'Grant activity monitoring permission before starting a focus session.',
        _ => 'Could not verify activity monitoring permission.',
      };
      _session = null;
      _notify();
      return false;
    }

    try {
      await _subscribeAndStartMonitoring(sessionId);
    } catch (_) {
      if (_disposed || epoch != _asyncEpoch) return false;
      _startError = 'Activity monitor could not start. Please try again.';
      _session = null;
      _notify();
      return false;
    }

    if (_disposed || epoch != _asyncEpoch || _session == null) return false;

    _transitionTo(SessionState.watching, reason: 'session_started');
    _scheduleSessionCompletion(config.plannedDuration);
    unawaited(_sessionStore.saveActiveSession(_session!));
    return true;
  }

  /// Pauses evaluation and timers without penalizing the user.
  ///
  /// Refused during active calls, closing countdowns, or `interrupted` state so
  /// pausing cannot be abused to cancel accountability checks or burn the
  /// session call cap. Use [endSession] or [emergencyStop] to exit immediately.
  Future<void> pause() async {
    final current = _session;
    if (current == null || !current.state.isActive) return;
    if (current.state == SessionState.paused ||
        current.state == SessionState.preparing ||
        current.state == SessionState.interrupted ||
        current.state.isInCall ||
        current.state == SessionState.closing) {
      return;
    }

    final epoch = ++_asyncEpoch;
    _judgeInFlight = false;
    _openingInFlight = false;
    _openingForKey = null;
    _openingToken++;
    _stickyDriftKey = null;
    _stickyDriftStartedAt = null;
    _lastLeftDriftAt = null;
    _cancelActivityAndCallTimers();
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _pausedAt = _clock.now();
    _onPromptCleared?.call();
    _onStopAudio?.call();

    await _stopMonitoringQuietly();
    if (_disposed ||
        epoch != _asyncEpoch ||
        _session == null ||
        !_session!.state.isActive) {
      return;
    }

    final live = _session!;
    _updateSession(
      live.copyWith(
        isOnBreak: false,
        pausedAt: _pausedAt,
        clearBreakEndsAt: true,
        clearSuspectUntil: true,
        clearRingEndsAt: true,
        clearAnswerEndsAt: true,
        clearActiveInteraction: true,
        clearPendingIntervention: true,
        clearActiveCallDeviceId: true,
        counters: live.counters.copyWith(
          pauseCount: live.counters.pauseCount + 1,
        ),
      ),
    );
    _transitionTo(SessionState.paused, reason: 'user_pause');
  }

  /// Uses the session's single break allowance (5 min default).
  Future<bool> takeBreak() async {
    final current = _session;
    if (current == null ||
        _breakStarting ||
        !_policy.canTakeBreak(current) ||
        current.state.isInCall ||
        current.state == SessionState.closing ||
        current.state == SessionState.interrupted) {
      return false;
    }

    _breakStarting = true;
    final now = _clock.now();
    final epoch = ++_asyncEpoch;
    _judgeInFlight = false;
    _openingInFlight = false;
    _openingForKey = null;
    _openingToken++;
    _stickyDriftKey = null;
    _stickyDriftStartedAt = null;
    _lastLeftDriftAt = null;
    _cancelActivityAndCallTimers();
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _pausedAt = now;
    _onPromptCleared?.call();
    _onStopAudio?.call();

    // Wait for monitoring teardown BEFORE entering paused so a fast Resume
    // can never be killed by a late stopMonitoring() call.
    await _stopMonitoringQuietly();
    _breakStarting = false;
    if (_disposed ||
        epoch != _asyncEpoch ||
        _session == null ||
        !_session!.state.isActive) {
      return false;
    }

    final live = _session!;
    final breakEndsAt = now.add(defaults.breakDuration);
    _updateSession(
      live.copyWith(
        breakUsed: true,
        isOnBreak: true,
        breakEndsAt: breakEndsAt,
        pausedAt: _pausedAt,
        clearSuspectUntil: true,
        clearRingEndsAt: true,
        clearAnswerEndsAt: true,
        clearActiveInteraction: true,
        clearPendingIntervention: true,
        clearActiveCallDeviceId: true,
        counters: live.counters.copyWith(
          breakCount: live.counters.breakCount + 1,
        ),
      ),
    );
    _transitionTo(SessionState.paused, reason: 'user_break');

    _breakTimer = _scheduler.schedule(defaults.breakDuration, () {
      final live = _session;
      if (_disposed || live == null || live.state != SessionState.paused) {
        return;
      }
      if (!live.isOnBreak) return;
      _updateSession(
        live.copyWith(
          warningMessage: 'Break finished. Resume when you are ready.',
        ),
      );
      _notify();
    });
    return true;
  }

  /// Resumes from `paused` or `interrupted` only if monitoring permission is healthy.
  Future<bool> resume() async {
    final current = _session;
    if (current == null) return false;
    if (current.state != SessionState.paused &&
        current.state != SessionState.interrupted) {
      return false;
    }

    _asyncEpoch++;
    final epoch = _asyncEpoch;
    PermissionStatus status;
    try {
      status = await _activityMonitor.getPermissionStatus();
    } catch (_) {
      status = PermissionStatus.unknown;
    }
    if (_disposed || epoch != _asyncEpoch || _session == null) return false;

    if (!status.allowsMonitoring) {
      final now = _clock.now();
      final banked = _bankPausedOrInterruptedForInterruption(_session!, now);
      _updateSession(
        banked.copyWith(
          interruptionReason:
              'Activity permission is missing or was revoked. Re-enable it to resume.',
          interruptedAt: banked.interruptedAt ?? now,
        ),
      );
      _transitionTo(SessionState.interrupted, reason: 'permission_revoked');
      return false;
    }

    try {
      await _subscribeAndStartMonitoring(current.sessionId);
    } catch (_) {
      if (_disposed || epoch != _asyncEpoch || _session == null) return false;
      final now = _clock.now();
      final banked = _bankPausedOrInterruptedForInterruption(_session!, now);
      _updateSession(
        banked.copyWith(
          interruptionReason: 'Activity collector could not restart.',
          interruptedAt: banked.interruptedAt ?? now,
        ),
      );
      _transitionTo(SessionState.interrupted, reason: 'collector_unavailable');
      return false;
    }

    if (_disposed || epoch != _asyncEpoch || _session == null) return false;

    final now = _clock.now();
    final pauseStart =
        _pausedAt ?? current.pausedAt ?? current.interruptedAt ?? now;
    final pausedDelta = now.isAfter(pauseStart)
        ? now.difference(pauseStart)
        : Duration.zero;
    final newEndsAt = current.endsAt.add(pausedDelta);
    final remaining = newEndsAt.isAfter(now)
        ? newEndsAt.difference(now)
        : Duration.zero;

    var updatedCounters = current.counters;
    if (current.state == SessionState.paused &&
        (_pausedAt != null || current.pausedAt != null)) {
      updatedCounters = updatedCounters.copyWith(
        totalPausedDuration: updatedCounters.totalPausedDuration + pausedDelta,
      );
    } else if (current.state == SessionState.interrupted) {
      updatedCounters = updatedCounters.copyWith(
        totalInterruption: updatedCounters.totalInterruption + pausedDelta,
      );
    }

    _pausedAt = null;
    _breakTimer?.cancel();
    _breakTimer = null;

    _updateSession(
      current.copyWith(
        endsAt: newEndsAt,
        isOnBreak: false,
        clearBreakEndsAt: true,
        clearPausedAt: true,
        clearWarningMessage: true,
        clearInterruptionReason: true,
        clearInterruptedAt: true,
        counters: updatedCounters,
      ),
    );
    _transitionTo(SessionState.watching, reason: 'user_resume');
    _scheduleSessionCompletion(remaining);
    _scheduleCurrentActivityRecheck();
    return true;
  }

  /// Reports a monitoring interruption (e.g., permission revoked mid-session).
  Future<void> reportCollectorInterruption(String reason) async {
    final current = _session;
    if (current == null || !current.state.isActive) return;
    if (current.state == SessionState.interrupted) return;

    final now = _clock.now();
    final epoch = ++_asyncEpoch;
    _judgeInFlight = false;
    _openingInFlight = false;
    _openingForKey = null;
    _openingToken++;
    _stickyDriftKey = null;
    _stickyDriftStartedAt = null;
    _lastLeftDriftAt = null;
    _cancelActivityAndCallTimers();
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _onPromptCleared?.call();
    _onStopAudio?.call();
    await _stopMonitoringQuietly();
    if (_disposed ||
        epoch != _asyncEpoch ||
        _session == null ||
        !_session!.state.isActive) {
      return;
    }

    final banked = _bankPausedOrInterruptedForInterruption(_session!, now);
    _updateSession(
      banked.copyWith(
        interruptionReason: reason,
        interruptedAt: now,
        clearSuspectUntil: true,
        clearRingEndsAt: true,
        clearAnswerEndsAt: true,
        clearActiveInteraction: true,
        clearPendingIntervention: true,
        clearActiveCallDeviceId: true,
        counters: banked.counters.copyWith(
          interruptionCount: banked.counters.interruptionCount + 1,
        ),
      ),
    );
    _transitionTo(SessionState.interrupted, reason: 'collector_interrupted');
  }

  /// Answers an incoming accountability call.
  void answerCall() {
    final current = _session;
    if (current == null || current.state != SessionState.ringing) return;

    _ringTimer?.cancel();
    _ringTimer = null;
    _onPromptCleared?.call();
    _onStopAudio?.call();

    final answerEndsAt = _clock.now().add(defaults.answerTimeout);
    _updateSession(
      current.copyWith(clearRingEndsAt: true, answerEndsAt: answerEndsAt),
    );
    _transitionTo(SessionState.listening, reason: 'call_answered');
    _scheduleAnswerTimeout();
  }

  /// Allows responding to a follow-up probe question.
  void beginFollowUpResponse() {
    final current = _session;
    if (current == null || current.state != SessionState.probing) return;

    final answerEndsAt = _clock.now().add(defaults.answerTimeout);
    _updateSession(current.copyWith(answerEndsAt: answerEndsAt));
    _transitionTo(SessionState.listening, reason: 'probe_answered');
    _scheduleAnswerTimeout();
  }

  /// Declines a ringing call, moving into the platform-appropriate countdown.
  void declineCall() {
    final current = _session;
    if (current == null || current.state != SessionState.ringing) return;
    final activity = current.activeInteraction?.activity ?? current.currentActivity;
    if (activity == null) {
      _ringTimer?.cancel();
      _ringTimer = null;
      _onPromptCleared?.call();
      _onStopAudio?.call();
      _updateSession(
        current.copyWith(
          clearRingEndsAt: true,
          clearActiveInteraction: true,
          clearActiveCallDeviceId: true,
        ),
      );
      _transitionTo(SessionState.watching, reason: 'decline_no_activity');
      return;
    }
    _startClosingCountdown(activity, reason: 'call_declined');
  }

  /// Dismisses an active call interaction when the user closes the overlay
  /// during `listening` or `probing`, returning to `watching` with cooldown
  /// instead of stranding the call until the 90s answer timeout.
  void dismissCall() {
    final current = _session;
    if (current == null) return;
    if (current.state != SessionState.listening &&
        current.state != SessionState.probing) {
      return;
    }
    _answerTimer?.cancel();
    _answerTimer = null;
    _onPromptCleared?.call();
    _onStopAudio?.call();
    _updateSession(
      current.copyWith(
        cooldownUntil:
            current.cooldownUntil ?? _clock.now().add(defaults.callCooldown),
        clearAnswerEndsAt: true,
        clearActiveInteraction: true,
        clearActiveCallDeviceId: true,
      ),
    );
    _transitionTo(SessionState.watching, reason: 'overlay_dismissed');
    _scheduleCurrentActivityRecheck();
  }

  /// Registers a tap on the small `×` close button when an explanation has been
  /// rejected. Returns `true` when the modal is dismissed (on the 3rd
  /// consecutive tap by default).
  bool tapCloseRejectedModal() {
    final current = _session;
    if (current == null || current.state != SessionState.closing) return false;

    _rejectCloseTapCount++;
    _rejectTapResetTimer?.cancel();

    if (_rejectCloseTapCount >= defaults.rejectCloseTapsRequired) {
      dismissAfterReject();
      return true;
    }

    _rejectTapResetTimer = _scheduler.schedule(
      defaults.rejectCloseTapResetWindow,
      resetRejectCloseTaps,
    );
    _notify();
    return false;
  }

  /// Resets the partial 3-tap close streak (e.g. tap elsewhere or timeout).
  void resetRejectCloseTaps() {
    _rejectTapResetTimer?.cancel();
    _rejectTapResetTimer = null;
    if (_rejectCloseTapCount != 0) {
      _rejectCloseTapCount = 0;
      _notify();
    }
  }

  /// Dismisses the rejected modal after the user completes the required
  /// consecutive taps on the `×` button.
  void dismissAfterReject() {
    final current = _session;
    if (current == null || current.state != SessionState.closing) return;
    _closingTimer?.cancel();
    _closingTimer = null;
    _rejectTapResetTimer?.cancel();
    _rejectTapResetTimer = null;
    _rejectCloseTapCount = 0;
    final pending = current.pendingIntervention;
    if (pending != null) {
      _onInterventionTriggered?.call(pending);
    }
    _updateSession(
      current.copyWith(
        clearPendingIntervention: true,
        clearActiveCallDeviceId: true,
      ),
    );
    _transitionTo(
      SessionState.watching,
      reason: 'rejected_modal_dismissed_after_taps',
    );
    _scheduleCurrentActivityRecheck();
  }

  /// Submits a typed (or already-transcribed) excuse for judgement.
  Future<void> submitExcuse(String excuseText) async {
    final trimmed = excuseText.trim();
    if (trimmed.isEmpty) {
      final current = _session;
      if (current != null &&
          (current.state == SessionState.listening ||
              current.state == SessionState.probing)) {
        _updateSession(
          current.copyWith(
            warningMessage: 'Type a brief explanation before submitting.',
          ),
        );
        _notify();
      }
      return;
    }
    await _submitForJudgement(typedText: trimmed);
  }

  /// Submits an in-memory WAV voice excuse for transcription and judgement.
  ///
  /// Audio bytes are never persisted or logged.
  Future<void> submitAudioExcuse(
    Uint8List audioBytes, {
    String filename = 'excuse.wav',
  }) async {
    if (audioBytes.isEmpty) return;
    await _submitForJudgement(
      typedText: '',
      audioBytes: audioBytes,
      filename: filename,
    );
  }

  Future<void> _submitForJudgement({
    required String typedText,
    Uint8List? audioBytes,
    String filename = 'excuse.wav',
  }) async {
    final current = _session;
    final interaction = current?.activeInteraction;
    if (current == null || interaction == null) return;
    if (current.state != SessionState.listening &&
        current.state != SessionState.probing) {
      return;
    }
    if (_judgeInFlight) return;

    _answerTimer?.cancel();
    _answerTimer = null;
    _onStopAudio?.call();
    _judgeInFlight = true;
    final epoch = ++_asyncEpoch;
    final interactionId = interaction.interactionId;
    final emptyRetry = interaction.needsRepeat;

    _updateSession(
      current.copyWith(clearAnswerEndsAt: true, clearWarningMessage: true),
    );
    _transitionTo(SessionState.judging, reason: 'excuse_submitted');

    ExcuseVerdict result;
    try {
      result = await _excuseJudge.judgeExcuse(
        interactionId: interactionId,
        task: current.taskDescription,
        activity: interaction.activity,
        excuseText: typedText,
        round: interaction.round,
        language: current.languageMode,
        voiceProfile: current.voiceProfile,
        history: current.previousExcuses,
        audioBytes: audioBytes,
        filename: filename,
        emptyRetry: emptyRetry,
        firstExcuse: interaction.round == 2 ? interaction.firstExcuse : null,
        probeQuestion:
            interaction.round == 2 ? interaction.probeQuestion : null,
      );
    } catch (_) {
      result = ExcuseVerdict.failOpen(transcript: typedText);
    } finally {
      if (epoch == _asyncEpoch) {
        _judgeInFlight = false;
      }
    }

    if (_disposed ||
        epoch != _asyncEpoch ||
        _session == null ||
        _session!.activeInteraction?.interactionId != interactionId ||
        _session!.state != SessionState.judging) {
      return;
    }

    _applyVerdict(
      typedText.isNotEmpty ? typedText : result.transcript,
      result,
    );
  }

  /// Applies an active session pulled from Supabase sync without echoing it
  /// back to the server. Never overrides an active local offline session.
  Future<void> applyRemoteSession(
    Session remote, {
    required String localDeviceId,
  }) async {
    if (_disposed) return;
    final current = _session;
    if (current != null && current.state.isActive && !current.syncEnabled) {
      return;
    }

    final remotePaused = remote.state == SessionState.paused;
    final remoteOwner = remote.activeCallDeviceId;
    final otherHasCall =
        remoteOwner != null &&
        remoteOwner.isNotEmpty &&
        remoteOwner != localDeviceId;

    // Fresh remote session started on another device.
    if (current == null || !current.state.isActive || current.sessionId != remote.sessionId) {
      final epoch = ++_asyncEpoch;
      _cancelAllTimers();
      _judgeInFlight = false;
      _openingInFlight = false;
      _openingForKey = null;
      _openingToken++;
      _stickyDriftKey = null;
      _stickyDriftStartedAt = null;
      _lastLeftDriftAt = null;
      _latestForegroundObservation = null;
      _mapper.reset();
      _classificationCache.clear();
      _pausedAt = remotePaused ? (remote.pausedAt ?? remote.lastTransitionAt) : null;
      _onPromptCleared?.call();
      _onStopAudio?.call();

      final targetState = remotePaused
          ? SessionState.paused
          : SessionState.watching;
      _session = remote.copyWith(
        state: targetState,
        syncEnabled: true,
        pausedAt: _pausedAt,
        clearPausedAt: _pausedAt == null,
      );
      _notify();

      if (targetState == SessionState.paused) {
        await _stopMonitoringQuietly();
        return;
      }
      if (targetState == SessionState.watching) {
        PermissionStatus status;
        try {
          status = await _activityMonitor.getPermissionStatus();
        } catch (_) {
          status = PermissionStatus.unknown;
        }
        if (_disposed ||
            epoch != _asyncEpoch ||
            _session?.sessionId != remote.sessionId ||
            !_session!.state.isActive) {
          return;
        }
        if (!status.allowsMonitoring) {
          _updateSession(
            _session!.copyWith(
              state: SessionState.interrupted,
              interruptedAt: _clock.now(),
              interruptionReason:
                  'Synced session active — grant monitoring permission to watch this device.',
            ),
          );
          _notify();
          return;
        }
        try {
          await _subscribeAndStartMonitoring(remote.sessionId);
        } catch (_) {
          if (_disposed ||
              epoch != _asyncEpoch ||
              _session?.sessionId != remote.sessionId ||
              !_session!.state.isActive) {
            return;
          }
          _updateSession(
            _session!.copyWith(
              state: SessionState.interrupted,
              interruptedAt: _clock.now(),
              interruptionReason: 'Activity collector could not start on this device.',
            ),
          );
          _notify();
          return;
        }
        if (_disposed ||
            epoch != _asyncEpoch ||
            _session?.sessionId != remote.sessionId ||
            _session!.state != SessionState.watching) {
          return;
        }
        _scheduleSessionCompletion(remainingAt());
      }
      return;
    }

    // Same synced session updated remotely (pause, resume, grace, call lock).
    if (remotePaused && current.state != SessionState.paused) {
      final epoch = ++_asyncEpoch;
      _cancelAllTimers();
      _judgeInFlight = false;
      _openingInFlight = false;
      _openingForKey = null;
      _openingToken++;
      _stickyDriftKey = null;
      _stickyDriftStartedAt = null;
      _lastLeftDriftAt = null;
      _latestForegroundObservation = null;
      final pauseAt = remote.pausedAt ?? remote.lastTransitionAt;
      _pausedAt = pauseAt;
      _onPromptCleared?.call();
      _onStopAudio?.call();
      await _stopMonitoringQuietly();
      if (_disposed ||
          epoch != _asyncEpoch ||
          _session?.sessionId != remote.sessionId ||
          !_session!.state.isActive) {
        return;
      }
      final banked = current.state == SessionState.interrupted
          ? _bankPausedOrInterruptedForInterruption(current, pauseAt)
          : current;
      _updateSession(
        remote.copyWith(
          state: SessionState.paused,
          syncEnabled: true,
          pausedAt: _pausedAt,
          clearActiveInteraction: true,
          clearPendingIntervention: true,
          clearActiveCallDeviceId: true,
          counters: banked.counters,
        ),
      );
      _notify();
      return;
    }

    if (!remotePaused && current.state == SessionState.paused) {
      final epoch = ++_asyncEpoch;
      _pausedAt = null;
      _breakTimer?.cancel();
      _breakTimer = null;
      _updateSession(
        remote.copyWith(
          state: SessionState.watching,
          syncEnabled: true,
          clearPausedAt: true,
          clearBreakEndsAt: true,
          isOnBreak: false,
        ),
      );
      PermissionStatus status;
      try {
        status = await _activityMonitor.getPermissionStatus();
      } catch (_) {
        status = PermissionStatus.unknown;
      }
      if (_disposed ||
          epoch != _asyncEpoch ||
          _session?.sessionId != remote.sessionId ||
          !_session!.state.isActive) {
        return;
      }
      if (!status.allowsMonitoring) {
        _updateSession(
          _session!.copyWith(
            state: SessionState.interrupted,
            interruptedAt: _clock.now(),
            interruptionReason:
                'Synced session resumed — grant monitoring permission to watch this device.',
          ),
        );
        _notify();
        return;
      }
      try {
        await _subscribeAndStartMonitoring(remote.sessionId);
      } catch (_) {
        if (_disposed ||
            epoch != _asyncEpoch ||
            _session?.sessionId != remote.sessionId ||
            !_session!.state.isActive) {
          return;
        }
        _updateSession(
          _session!.copyWith(
            state: SessionState.interrupted,
            interruptedAt: _clock.now(),
            interruptionReason: 'Activity collector could not restart on this device.',
          ),
        );
        _notify();
        return;
      }
      if (_disposed ||
          epoch != _asyncEpoch ||
          _session?.sessionId != remote.sessionId ||
          _session!.state != SessionState.watching) {
        return;
      }
      _scheduleSessionCompletion(remainingAt());
      _notify();
      return;
    }

    if (remotePaused &&
        current.state == SessionState.paused &&
        remote.pausedAt != null) {
      _pausedAt = remote.pausedAt;
    }

    final cancelingLocalCall = otherHasCall && current.state.isInCall;
    final cancelingLocalSuspect =
        otherHasCall && current.state == SessionState.suspect;
    if (cancelingLocalCall || cancelingLocalSuspect) {
      _asyncEpoch++;
      _cancelActivityAndCallTimers();
      _judgeInFlight = false;
      _openingInFlight = false;
      _openingForKey = null;
      _openingToken++;
      _stickyDriftKey = null;
      _stickyDriftStartedAt = null;
      _lastLeftDriftAt = null;
      if (cancelingLocalCall) {
        _onPromptCleared?.call();
        _onStopAudio?.call();
      }
    }

    final keepLocalCall = !otherHasCall && current.state.isInCall;
    final nextState = keepLocalCall
        ? current.state
        : ((cancelingLocalCall || cancelingLocalSuspect)
              ? SessionState.watching
              : current.state);
    final mergedGraceMap = <String, GraceRecord>{
      for (final g in current.graceRecords)
        '${g.graceKey}|${g.grantedAt.millisecondsSinceEpoch}': g,
      for (final g in remote.graceRecords)
        '${g.graceKey}|${g.grantedAt.millisecondsSinceEpoch}': g,
    };
    final mergedGrace = mergedGraceMap.values.toList()
      ..sort((a, b) => a.grantedAt.compareTo(b.grantedAt));
    final mergedExcuseMap = <String, ExcuseHistoryItem>{
      for (final e in current.previousExcuses)
        '${e.at.millisecondsSinceEpoch}|${e.hostOrIdentifier}|${e.verdict.wireValue}|${e.text}':
            e,
      for (final e in remote.previousExcuses)
        '${e.at.millisecondsSinceEpoch}|${e.hostOrIdentifier}|${e.verdict.wireValue}|${e.text}':
            e,
    };
    final sortedExcuses = mergedExcuseMap.values.toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    final mergedExcuses = sortedExcuses.length > defaults.maxExcuseHistory
        ? sortedExcuses.sublist(sortedExcuses.length - defaults.maxExcuseHistory)
        : sortedExcuses;
    final maxPaused =
        remote.counters.totalPausedDuration > current.counters.totalPausedDuration
        ? remote.counters.totalPausedDuration
        : current.counters.totalPausedDuration;
    final maxInterruption =
        remote.counters.totalInterruption > current.counters.totalInterruption
        ? remote.counters.totalInterruption
        : current.counters.totalInterruption;
    final resolvedOwner = keepLocalCall
        ? (remoteOwner ?? current.activeCallDeviceId)
        : remoteOwner;
    _updateSession(
      current.copyWith(
        endsAt: remote.endsAt,
        callCount: remote.callCount > current.callCount
            ? remote.callCount
            : current.callCount,
        breakUsed: remote.breakUsed || current.breakUsed,
        graceRecords: mergedGrace,
        previousExcuses: mergedExcuses,
        activeCallDeviceId: resolvedOwner,
        clearActiveCallDeviceId: resolvedOwner == null,
        state: nextState,
        clearSuspectUntil: cancelingLocalSuspect,
        clearActiveInteraction: otherHasCall,
        clearRingEndsAt: otherHasCall,
        clearAnswerEndsAt: otherHasCall,
        clearLastVerdict: cancelingLocalCall,
        clearWarningMessage: cancelingLocalCall,
        counters: current.counters.copyWith(
          totalPausedDuration: maxPaused,
          totalInterruption: maxInterruption,
          pauseCount: remote.counters.pauseCount > current.counters.pauseCount
              ? remote.counters.pauseCount
              : current.counters.pauseCount,
        ),
      ),
    );
    final liveState = _session!.state;
    if (!liveState.isInCall &&
        liveState != SessionState.paused &&
        liveState != SessionState.interrupted) {
      _scheduleSessionCompletion(remainingAt());
      if (cancelingLocalCall || cancelingLocalSuspect) {
        _scheduleCurrentActivityRecheck();
      }
    }
    _notify();
  }

  /// Ends the active synced session because another device ended it remotely.
  Future<void> endLocalFromRemote() async {
    final current = _session;
    if (current == null || !current.state.isActive || !current.syncEnabled) {
      return;
    }
    await _finishSession(SessionState.stopped, reason: 'ended_on_other_device');
  }

  /// Ends the session immediately with no penalty.
  Future<void> endSession() => _finishSession(
    SessionState.stopped,
    reason: 'user_stopped',
  );

  /// Dismisses active prompts/countdowns, stops monitoring, and stops the session.
  Future<void> emergencyStop() => _finishSession(
    SessionState.stopped,
    reason: 'emergency_stop',
  );

  /// Clears the last recap shown in UI (does not delete history store).
  void dismissRecap() {
    _lastRecap = null;
    _notify();
  }

  /// Returns `true` when the user clears stored history from Settings/History.
  void clearSessionHistory() {
    _lastRecap = null;
    _notify();
  }

  Future<void> _subscribeAndStartMonitoring(String sessionId) async {
    await _observationSub?.cancel();
    _observationSub = _activityMonitor.observations.listen(
      _onObservation,
      onError: (Object error) {
        unawaited(
          reportCollectorInterruption(
            'Monitoring error: ${error.toString()}',
          ),
        );
      },
    );
    await _activityMonitor.startMonitoring(
      MonitoringOptions(
        sessionId: sessionId,
        taskLabel: _session?.taskDescription ?? 'Focus session',
      ),
    );
  }

  void _onObservation(ActivityObservation raw) {
    final current = _session;
    if (current == null || !current.state.isActive) return;

    final mapped = _mapper.accept(raw, now: _clock.now());
    if (!mapped.isAccepted) return;
    final rawAccepted = mapped.observation!;
    final observation =
        (!rawAccepted.isExcluded && (_isAppExcluded?.call(rawAccepted) ?? false))
        ? rawAccepted.copyWith(isProtected: true)
        : rawAccepted;

    // Track the live foreground window even during calls/closing so returning
    // to `watching` re-evaluates what is actually on screen (never re-calling
    // on an already-closed game or tab).
    _latestForegroundObservation = observation;

    // Ignore state transitions while paused, interrupted, or inside a call/countdown.
    if (current.state != SessionState.watching &&
        current.state != SessionState.suspect &&
        current.state != SessionState.grace) {
      return;
    }

    final now = _clock.now();
    final sameActivity =
        current.currentActivity?.classificationKey ==
        observation.classificationKey;

    _updateSession(
      current.copyWith(
        currentActivity: observation,
        lastProcessedEventId: observation.eventId,
        lastProcessedAt: observation.observedAt,
      ),
    );

    if (observation.isExcluded) {
      _cancelDwellAndDebounce();
      if (_openingInFlight) {
        _openingInFlight = false;
        _openingForKey = null;
        _openingToken++;
      }
      if (_stickyDriftKey != null && _lastLeftDriftAt == null) {
        _lastLeftDriftAt = now;
      }
      if (_session!.state != SessionState.watching) {
        _updateSession(_session!.copyWith(clearSuspectUntil: true));
        _transitionTo(SessionState.watching, reason: 'protected_activity');
      } else {
        _notify();
      }
      return;
    }

    // Active grace covers this app/host without triggering classifier requests.
    if (_session!.activeGraceFor(observation, now) != null) {
      _cancelDwellAndDebounce();
      if (_openingInFlight) {
        _openingInFlight = false;
        _openingForKey = null;
        _openingToken++;
      }
      _stickyDriftKey = null;
      _stickyDriftStartedAt = null;
      _lastLeftDriftAt = null;
      if (_session!.state != SessionState.grace) {
        _transitionTo(SessionState.grace, reason: 'active_grace');
      } else {
        _notify();
      }
      return;
    }

    // Leaving a graced activity returns to watching and evaluates the new one.
    if (_session!.state == SessionState.grace) {
      _transitionTo(SessionState.watching, reason: 'left_graced_activity');
    }

    // Staying on the same drifting activity (or while opening is in-flight
    // for that exact activity) preserves its running dwell timer.
    if (_openingInFlight) {
      if (_session!.state == SessionState.suspect &&
          _openingForKey == observation.classificationKey) {
        _notify();
        return;
      }
      _openingInFlight = false;
      _openingForKey = null;
      _openingToken++;
    }
    if (_session!.state == SessionState.suspect && sameActivity) {
      _lastLeftDriftAt = null;
      _notify();
      return;
    }

    // Activity changed: record when we left the drifting window so brief
    // <3s alt-tabs back to the same drifting target keep their elapsed budget.
    if (_session!.state == SessionState.suspect && !sameActivity) {
      _lastLeftDriftAt = now;
      _dwellTimer?.cancel();
      _dwellTimer = null;
      _dwellKey = null;
      _updateSession(_session!.copyWith(clearSuspectUntil: true));
      _transitionTo(SessionState.watching, reason: 'activity_changed');
    }

    _debounceTimer?.cancel();
    _debounceTimer = _scheduler.schedule(defaults.activityDebounce, () {
      unawaited(_classifyObservation(observation));
    });
    _notify();
  }

  /// Clears active dwell checks cleanly when the OS locks or sleeps.
  void notifySystemLocked(bool locked) {
    final current = _session;
    if (current == null || !current.state.isActive) return;
    if (locked) {
      _cancelDwellAndDebounce();
      _stickyDriftKey = null;
      _stickyDriftStartedAt = null;
      _lastLeftDriftAt = null;
      if (current.state == SessionState.suspect) {
        _updateSession(current.copyWith(clearSuspectUntil: true));
        _transitionTo(SessionState.watching, reason: 'system_locked');
      }
    } else if (current.state == SessionState.watching) {
      _scheduleCurrentActivityRecheck();
    }
  }

  void _scheduleCurrentActivityRecheck() {
    final live = _session;
    if (live == null || live.state != SessionState.watching) return;
    final latest = _latestForegroundObservation ?? live.currentActivity;
    if (latest == null || latest.isExcluded) return;
    final now = _clock.now();
    if (live.activeGraceFor(latest, now) != null) return;
    var delay = defaults.activityDebounce;
    final cooldownUntil = live.cooldownUntil;
    if (cooldownUntil != null && cooldownUntil.isAfter(now)) {
      final untilCooldown = cooldownUntil.difference(now);
      if (untilCooldown >= delay) {
        delay = untilCooldown + const Duration(milliseconds: 50);
      }
    }
    _debounceTimer?.cancel();
    _debounceTimer = _scheduler.schedule(
      delay,
      () => unawaited(_classifyObservation(latest)),
    );
  }

  ClassificationResult? _lookupCache(String cacheKey, DateTime now) {
    final entry = _classificationCache.remove(cacheKey);
    if (entry == null) return null;
    final ttl = entry.result.label == ClassificationLabel.drifting
        ? _driftingCacheTtl
        : _onTaskCacheTtl;
    if (now.difference(entry.cachedAt) > ttl) {
      return null;
    }
    // Re-insert at tail for LRU ordering.
    _classificationCache[cacheKey] = entry;
    return entry.result;
  }

  void _storeCache(String cacheKey, ClassificationResult result, DateTime now) {
    _classificationCache.remove(cacheKey);
    while (_classificationCache.length >= _maxCacheEntries) {
      _classificationCache.remove(_classificationCache.keys.first);
    }
    _classificationCache[cacheKey] = (result: result, cachedAt: now);
  }

  Future<void> _classifyObservation(ActivityObservation observation) async {
    final current = _session;
    if (current == null ||
        (current.state != SessionState.watching &&
            current.state != SessionState.suspect)) {
      return;
    }

    final lookupNow = _clock.now();
    final cacheKey =
        '${current.taskDescription.toLowerCase()}::${observation.classificationKey}';
    ClassificationResult result;
    final cached = _lookupCache(cacheKey, lookupNow);
    if (cached != null) {
      result = cached;
    } else {
      final epoch = _asyncEpoch;
      try {
        result = await _classifier.classify(
          task: current.taskDescription,
          activity: observation,
        );
        if (!result.fallback) {
          _storeCache(cacheKey, result, _clock.now());
        }
      } catch (_) {
        // Fail open: network/provider errors never trigger drift or close anything.
        result = ClassificationResult.failOpen();
        if (!_disposed && _session != null) {
          _updateSession(
            _session!.copyWith(
              warningMessage:
                  'Classifier unavailable right now. Failing open without interrupting.',
            ),
          );
        }
      }

      if (_disposed || epoch != _asyncEpoch || _session == null) return;
      if (_session!.state != SessionState.watching &&
          _session!.state != SessionState.suspect) {
        return;
      }
      if (_session!.currentActivity?.classificationKey !=
          observation.classificationKey) {
        return;
      }
    }

    final live = _session!;
    final now = _clock.now();
    if (kDebugMode) {
      debugPrint(
        '[echo-classify] ${observation.source.name} ${observation.identifier} '
        '("${observation.displayName}" | "${observation.title ?? ""}") '
        '-> ${result.label.wireValue} pDrift=${result.pDrift.toStringAsFixed(3)} '
        'cached=${cached != null} fallback=${result.fallback}',
      );
    }
    final sample = DriftSample(
      timestamp: now,
      pDrift: result.pDrift,
      label: result.label,
      activityLabel: observation.displayName,
      subtitle: observation.title ?? '',
    );
    final nextDriftSamples = [
      ...live.driftSamples,
      sample,
    ];
    if (nextDriftSamples.length > 24) {
      nextDriftSamples.removeRange(0, nextDriftSamples.length - 24);
    }

    switch (result.label) {
      case ClassificationLabel.onTask:
        _dwellTimer?.cancel();
        _dwellTimer = null;
        _dwellKey = null;
        if (_stickyDriftKey != null && _lastLeftDriftAt == null) {
          _lastLeftDriftAt = now;
        }
        _updateSession(
          live.copyWith(
            clearSuspectUntil: true,
            clearWarningMessage: !result.fallback,
            driftSamples: nextDriftSamples,
            counters: live.counters.copyWith(
              onTaskCount: live.counters.onTaskCount + 1,
            ),
          ),
        );
        if (_session!.state == SessionState.suspect) {
          _transitionTo(SessionState.watching, reason: 'classified_on_task');
        } else {
          _notify();
        }
      case ClassificationLabel.unsure:
        _dwellTimer?.cancel();
        _dwellTimer = null;
        _dwellKey = null;
        if (_stickyDriftKey != null && _lastLeftDriftAt == null) {
          _lastLeftDriftAt = now;
        }
        _updateSession(
          live.copyWith(
            clearSuspectUntil: true,
            clearWarningMessage: !result.fallback,
            driftSamples: nextDriftSamples,
            counters: live.counters.copyWith(
              unsureCount: live.counters.unsureCount + 1,
            ),
          ),
        );
        if (_session!.state == SessionState.suspect) {
          _transitionTo(SessionState.watching, reason: 'classified_unsure');
        } else {
          _notify();
        }
      case ClassificationLabel.drifting:
        final updatedCounters = live.counters.copyWith(
          driftingCount: live.counters.driftingCount + 1,
        );
        if (!_policy.canInitiateDriftCheck(live, observation, now)) {
          _dwellTimer?.cancel();
          _dwellTimer = null;
          _dwellKey = null;
          _updateSession(
            live.copyWith(
              clearSuspectUntil: true,
              driftSamples: nextDriftSamples,
              counters: updatedCounters,
            ),
          );
          if (live.state == SessionState.suspect) {
            _transitionTo(
              SessionState.watching,
              reason: 'drift_suppressed_by_policy',
            );
          } else {
            _notify();
          }
          if (live.activeGraceFor(observation, now) == null &&
              _policy.isInCooldown(live, now) &&
              !_policy.hasReachedCallLimit(live)) {
            _scheduleCurrentActivityRecheck();
          }
          return;
        }
        if (live.state == SessionState.suspect &&
            _dwellKey == observation.classificationKey) {
          _updateSession(
            live.copyWith(
              driftSamples: nextDriftSamples,
              counters: updatedCounters,
            ),
          );
          _notify();
          return;
        }
        // Sticky dwell budget: returning to the same drifting activity within
        // 3s (accounting for debounce) preserves elapsed dwell time instead of
        // restarting from 0s.
        final effectiveArrival = now.subtract(defaults.activityDebounce);
        final withinStickyWindow =
            _stickyDriftKey == observation.classificationKey &&
            _stickyDriftStartedAt != null &&
            (_lastLeftDriftAt == null ||
                effectiveArrival.difference(_lastLeftDriftAt!) <=
                    _stickySwitchGrace);
        final elapsed = withinStickyWindow
            ? now.difference(_stickyDriftStartedAt!)
            : Duration.zero;
        final remainingDwell = elapsed >= defaults.driftingDwell
            ? Duration.zero
            : defaults.driftingDwell - elapsed;
        _stickyDriftKey = observation.classificationKey;
        _stickyDriftStartedAt = withinStickyWindow
            ? _stickyDriftStartedAt
            : now;
        _lastLeftDriftAt = null;
        _dwellKey = observation.classificationKey;
        final suspectUntil = now.add(remainingDwell);
        _updateSession(
          live.copyWith(
            suspectUntil: suspectUntil,
            clearWarningMessage: !result.fallback,
            driftSamples: nextDriftSamples,
            counters: updatedCounters,
          ),
        );
        _transitionTo(SessionState.suspect, reason: 'classified_drifting');
        _dwellTimer?.cancel();
        _dwellTimer = _scheduler.schedule(remainingDwell, () {
          unawaited(_triggerCall(observation));
        });
    }
  }

  Future<void> _triggerCall(ActivityObservation observation) async {
    final current = _session;
    if (current == null || current.state != SessionState.suspect) return;

    final now = _clock.now();
    if (!_policy.canInitiateDriftCheck(current, observation, now)) {
      _updateSession(current.copyWith(clearSuspectUntil: true));
      _transitionTo(SessionState.watching, reason: 'call_suppressed_by_policy');
      return;
    }

    _interactionCounter++;
    final interactionId = 'int_${now.millisecondsSinceEpoch}_$_interactionCounter';
    final callNumber = current.callCount + 1;
    final epoch = _asyncEpoch;
    final openingToken = ++_openingToken;
    _openingInFlight = true;
    _openingForKey = observation.classificationKey;

    String opening;
    try {
      opening = await _excuseJudge.generateOpening(
        task: current.taskDescription,
        activity: observation,
        callNumber: callNumber,
        language: current.languageMode,
        voiceProfile: current.voiceProfile,
        history: current.previousExcuses,
      );
    } catch (_) {
      opening =
          "Quick check-in: you switched to ${observation.displayName} during '${current.taskDescription}'. What's up?";
    } finally {
      if (epoch == _asyncEpoch && openingToken == _openingToken) {
        _openingInFlight = false;
        _openingForKey = null;
      }
    }

    if (_disposed ||
        epoch != _asyncEpoch ||
        openingToken != _openingToken ||
        _session == null) {
      return;
    }
    if (_session!.state != SessionState.suspect) return;
    if (_session!.currentActivity?.classificationKey !=
        observation.classificationKey) {
      _dwellTimer = null;
      _dwellKey = null;
      _stickyDriftKey = null;
      _stickyDriftStartedAt = null;
      _lastLeftDriftAt = null;
      _updateSession(_session!.copyWith(clearSuspectUntil: true));
      _transitionTo(
        SessionState.watching,
        reason: 'activity_changed_during_opening',
      );
      _scheduleCurrentActivityRecheck();
      return;
    }
    _stickyDriftKey = null;
    _stickyDriftStartedAt = null;
    _lastLeftDriftAt = null;

    final live = _session!;
    final localId = _localDeviceIdProvider?.call();
    var ringNow = _clock.now();
    var interaction = ActiveInteraction(
      interactionId: interactionId,
      callNumber: callNumber,
      activity: observation,
      openingText: opening,
      round: 1,
      startedAt: ringNow,
    );
    var ringingSnapshot = live.copyWith(
      state: SessionState.ringing,
      callCount: callNumber,
      clearSuspectUntil: true,
      ringEndsAt: ringNow.add(defaults.ringTimeout),
      activeInteraction: interaction,
      activeCallDeviceId: localId,
      clearLastVerdict: true,
    );

    if (live.syncEnabled && _onClaimCallLock != null) {
      bool acquired;
      try {
        acquired = await _onClaimCallLock(ringingSnapshot);
      } catch (_) {
        acquired = true;
      }
      final post = _session;
      final postNow = _clock.now();
      final stillValid =
          !_disposed &&
          epoch == _asyncEpoch &&
          openingToken == _openingToken &&
          post != null &&
          post.state == SessionState.suspect &&
          post.currentActivity?.classificationKey ==
              observation.classificationKey &&
          _policy.canInitiateDriftCheck(post, observation, postNow);
      if (!stillValid) {
        if (acquired &&
            !_disposed &&
            post != null &&
            post.state.isActive &&
            !post.state.isInCall &&
            post.syncEnabled) {
          unawaited(
            _sessionStore.saveActiveSession(
              post.copyWith(clearActiveCallDeviceId: true),
            ),
          );
        }
        return;
      }
      if (!acquired) {
        _dwellTimer = null;
        _dwellKey = null;
        _updateSession(post.copyWith(clearSuspectUntil: true));
        _transitionTo(
          SessionState.watching,
          reason: 'call_claimed_by_other_device',
        );
        return;
      }
      // Rebuild from live `_session` so any 409-merged fields stay intact.
      ringNow = postNow;
      final refreshedCallNumber = post.callCount + 1;
      interaction = ActiveInteraction(
        interactionId: interactionId,
        callNumber: refreshedCallNumber,
        activity: observation,
        openingText: opening,
        round: 1,
        startedAt: ringNow,
      );
      ringingSnapshot = post.copyWith(
        state: SessionState.ringing,
        callCount: refreshedCallNumber,
        clearSuspectUntil: true,
        ringEndsAt: ringNow.add(defaults.ringTimeout),
        activeInteraction: interaction,
        activeCallDeviceId: localId,
        clearLastVerdict: true,
      );
    }

    _updateSession(ringingSnapshot);
    _transitionTo(SessionState.ringing, reason: 'dwell_elapsed');
    _onPromptActive?.call(interaction);

    _ringTimer?.cancel();
    _ringTimer = _scheduler.schedule(defaults.ringTimeout, () {
      final afterRing = _session;
      if (_disposed ||
          afterRing == null ||
          afterRing.state != SessionState.ringing ||
          afterRing.activeInteraction?.interactionId != interactionId) {
        return;
      }
      _startClosingCountdown(observation, reason: 'ring_timeout');
    });
  }

  void _applyVerdict(String submittedExcuse, ExcuseVerdict result) {
    final current = _session!;
    final interaction = current.activeInteraction!;
    final now = _clock.now();

    if (result.needsRepeat) {
      // Allow at most one empty-transcript retry per call so silence cannot
      // stretch the call window indefinitely.
      if (interaction.needsRepeat) {
        _updateSession(
          current.copyWith(
            cooldownUntil: now.add(defaults.callCooldown),
            clearActiveInteraction: true,
            clearActiveCallDeviceId: true,
            lastVerdict: result,
            counters: current.counters.copyWith(
              rejectedCount: current.counters.rejectedCount + 1,
            ),
          ),
        );
        _startClosingCountdown(
          interaction.activity,
          reason: 'empty_transcript_rejected',
        );
        return;
      }
      final updated = interaction.copyWith(
        lastVerdict: result,
        needsRepeat: true,
      );
      _updateSession(
        current.copyWith(
          activeInteraction: updated,
          lastVerdict: result,
          answerEndsAt: now.add(defaults.answerTimeout),
        ),
      );
      _transitionTo(SessionState.probing, reason: 'empty_transcript_retry');
      _scheduleAnswerTimeout();
      return;
    }

    final transcript = result.transcript.trim().isNotEmpty
        ? result.transcript.trim()
        : submittedExcuse;

    switch (result.verdict) {
      case Verdict.accept:
        // Never grant 5-minute grace, consume the call cap, increment
        // acceptedCount, or record unjudged text in repeat history when the
        // judge failed open due to an outage, timeout, 429, or 400 error.
        if (result.isFailOpen) {
          _consecutiveJudgeFailOpens++;
          final failOpenCooldown = _consecutiveJudgeFailOpens >= 3
              ? const Duration(minutes: 5)
              : const Duration(seconds: 30);
          final refundedCalls = (current.callCount - 1).clamp(
            0,
            defaults.maxCallsPerSession,
          );
          _updateSession(
            current.copyWith(
              callCount: refundedCalls,
              cooldownUntil: now.add(failOpenCooldown),
              clearActiveInteraction: true,
              clearActiveCallDeviceId: true,
              lastVerdict: result,
              warningMessage: result.replyText,
            ),
          );
          _transitionTo(SessionState.watching, reason: 'judge_fail_open');
          _scheduleCurrentActivityRecheck();
          return;
        }
        _consecutiveJudgeFailOpens = 0;
        final requestedGrace = result.graceSeconds != null
            ? Duration(seconds: result.graceSeconds!.clamp(30, 600))
            : defaults.acceptedGrace;
        // Never grant a full 5-minute blanket pass to bare browser processes
        // when no tab/window title was available.
        final graceDuration = interaction.activity.isBlanketBrowserGraceBlocked
            ? (requestedGrace > const Duration(seconds: 60)
                  ? const Duration(seconds: 60)
                  : requestedGrace)
            : requestedGrace;
        final grace = GraceRecord(
          graceKey: interaction.activity.graceKey,
          displayName: interaction.activity.displayName,
          grantedAt: now,
          expiresAt: now.add(graceDuration),
        );
        final acceptBaseHistory =
            (interaction.round == 2 &&
                (interaction.firstExcuse?.trim().isNotEmpty ?? false))
            ? _appendExcuse(
                current.previousExcuses,
                ExcuseHistoryItem(
                  at: now,
                  text: _sanitizeHistoryText(interaction.firstExcuse!, 1000),
                  hostOrIdentifier: _sanitizeHistoryText(
                    interaction.activity.identifier,
                    255,
                  ),
                  verdict: Verdict.probe,
                ),
              )
            : current.previousExcuses;
        final history = _appendExcuse(
          acceptBaseHistory,
          ExcuseHistoryItem(
            at: now,
            text: _sanitizeHistoryText(transcript, 1000),
            hostOrIdentifier: _sanitizeHistoryText(
              interaction.activity.identifier,
              255,
            ),
            verdict: Verdict.accept,
          ),
        );
        _updateSession(
          current.copyWith(
            previousExcuses: history,
            graceRecords: [...current.graceRecords, grace],
            cooldownUntil: now.add(defaults.callCooldown),
            clearActiveInteraction: true,
            clearActiveCallDeviceId: true,
            lastVerdict: result,
            clearWarningMessage: true,
            counters: current.counters.copyWith(
              acceptedCount: current.counters.acceptedCount + 1,
            ),
          ),
        );
        _transitionTo(SessionState.grace, reason: 'excuse_accepted');
        _graceTimer?.cancel();
        _graceTimer = _scheduler.schedule(graceDuration, () {
          final live = _session;
          if (_disposed || live == null || live.state != SessionState.grace) {
            return;
          }
          final latest = live.currentActivity;
          if (latest != null &&
              live.activeGraceFor(latest, _clock.now()) != null) {
            return;
          }
          _transitionTo(SessionState.watching, reason: 'grace_expired');
          if (latest != null && !latest.isExcluded) {
            _debounceTimer?.cancel();
            _debounceTimer = _scheduler.schedule(
              defaults.activityDebounce,
              () => unawaited(_classifyObservation(latest)),
            );
          }
        });

      case Verdict.probe:
        // Only one follow-up turn is allowed (`docs/04_SESSION_ENGINE.md`).
        if (interaction.round >= 2) {
          final history = (interaction.firstExcuse?.trim().isNotEmpty ?? false)
              ? _appendExcuse(
                  current.previousExcuses,
                  ExcuseHistoryItem(
                    at: now,
                    text: _sanitizeHistoryText(interaction.firstExcuse!, 1000),
                    hostOrIdentifier: _sanitizeHistoryText(
                      interaction.activity.identifier,
                      255,
                    ),
                    verdict: Verdict.probe,
                  ),
                )
              : current.previousExcuses;
          final failOpen = ExcuseVerdict.failOpen(
            transcript: transcript,
            replyText:
                'Follow-up limit reached with an unclear verdict. Returning to focus without closing anything.',
          );
          _updateSession(
            current.copyWith(
              previousExcuses: history,
              cooldownUntil: now.add(defaults.callCooldown),
              clearActiveInteraction: true,
              clearActiveCallDeviceId: true,
              lastVerdict: failOpen,
              warningMessage: failOpen.replyText,
            ),
          );
          _transitionTo(SessionState.watching, reason: 'probe_limit_fail_open');
          _scheduleCurrentActivityRecheck();
          return;
        }
        // Borderline first response is NOT recorded in repeat history yet.
        _updateSession(
          current.copyWith(
            activeInteraction: interaction.copyWith(
              round: 2,
              firstExcuse: transcript,
              probeQuestion: result.replyText,
              lastVerdict: result,
              needsRepeat: false,
            ),
            lastVerdict: result,
            answerEndsAt: now.add(defaults.answerTimeout),
            counters: current.counters.copyWith(
              probedCount: current.counters.probedCount + 1,
            ),
          ),
        );
        _transitionTo(SessionState.probing, reason: 'excuse_probed');
        _scheduleAnswerTimeout();

      case Verdict.reject:
        final baseHistory =
            (interaction.round == 2 &&
                (interaction.firstExcuse?.trim().isNotEmpty ?? false))
            ? _appendExcuse(
                current.previousExcuses,
                ExcuseHistoryItem(
                  at: now,
                  text: _sanitizeHistoryText(interaction.firstExcuse!, 1000),
                  hostOrIdentifier: _sanitizeHistoryText(
                    interaction.activity.identifier,
                    255,
                  ),
                  verdict: Verdict.probe,
                ),
              )
            : current.previousExcuses;
        final history = _appendExcuse(
          baseHistory,
          ExcuseHistoryItem(
            at: now,
            text: _sanitizeHistoryText(transcript, 1000),
            hostOrIdentifier: _sanitizeHistoryText(
              interaction.activity.identifier,
              255,
            ),
            verdict: Verdict.reject,
          ),
        );
        _updateSession(
          current.copyWith(
            previousExcuses: history,
            cooldownUntil: now.add(defaults.callCooldown),
            clearActiveInteraction: true,
            clearActiveCallDeviceId: true,
            lastVerdict: result,
            counters: current.counters.copyWith(
              rejectedCount: current.counters.rejectedCount + 1,
              repeatDetectedCount:
                  current.counters.repeatDetectedCount +
                  (result.repeated ? 1 : 0),
            ),
          ),
        );
        _startClosingCountdown(
          interaction.activity,
          reason: result.repeated ? 'repeat_excuse_rejected' : 'excuse_rejected',
        );
    }
  }

  void _startClosingCountdown(
    ActivityObservation activity, {
    required String reason,
  }) {
    final current = _session;
    if (current == null || !current.state.isActive) return;

    _ringTimer?.cancel();
    _ringTimer = null;
    _answerTimer?.cancel();
    _answerTimer = null;
    _closingTimer?.cancel();
    _rejectTapResetTimer?.cancel();
    _rejectTapResetTimer = null;
    _rejectCloseTapCount = 0;
    _onPromptCleared?.call();

    final interventionType = _policy.interventionFor(activity);
    final intervention = PendingIntervention(
      type: interventionType,
      activity: activity,
      reason: reason,
      expiresAt: _clock.now().add(defaults.rejectionCountdown),
    );
    _updateSession(
      current.copyWith(
        cooldownUntil: current.cooldownUntil ??
            _clock.now().add(defaults.callCooldown),
        clearRingEndsAt: true,
        clearAnswerEndsAt: true,
        clearActiveInteraction: true,
        clearActiveCallDeviceId: true,
        pendingIntervention: intervention,
      ),
    );
    _transitionTo(SessionState.closing, reason: reason);

    // On Windows tabClose, auto-trigger after the visible 10s countdown.
    // On Android/Win32 reminder, keep the rejected modal open until the user
    // taps the small `×` 3 consecutive times (or uses Emergency stop / End).
    if (interventionType == InterventionType.tabClose) {
      _closingTimer = _scheduler.schedule(defaults.rejectionCountdown, () {
        final live = _session;
        if (_disposed || live == null || live.state != SessionState.closing) {
          return;
        }
        final pending = live.pendingIntervention;
        if (pending != null) {
          _onInterventionTriggered?.call(pending);
        }
        _updateSession(
          live.copyWith(
            clearPendingIntervention: true,
            clearActiveCallDeviceId: true,
          ),
        );
        _transitionTo(SessionState.watching, reason: 'intervention_completed');
        _scheduleCurrentActivityRecheck();
      });
    }
  }

  void _scheduleAnswerTimeout() {
    _answerTimer?.cancel();
    _answerTimer = _scheduler.schedule(defaults.answerTimeout, () {
      final live = _session;
      if (_disposed || live == null) return;
      if (live.state != SessionState.listening &&
          live.state != SessionState.probing) {
        return;
      }
      final now = _clock.now();
      final interaction = live.activeInteraction;
      final activity = interaction?.activity ?? live.currentActivity;
      final recordedText =
          (interaction?.firstExcuse?.trim().isNotEmpty ?? false)
          ? _sanitizeHistoryText(interaction!.firstExcuse!, 1000)
          : '(no answer)';
      final history = activity != null
          ? _appendExcuse(
              live.previousExcuses,
              ExcuseHistoryItem(
                at: now,
                text: recordedText,
                hostOrIdentifier: _sanitizeHistoryText(
                  activity.identifier,
                  255,
                ),
                verdict: Verdict.reject,
              ),
            )
          : live.previousExcuses;
      _updateSession(
        live.copyWith(
          previousExcuses: history,
          cooldownUntil: now.add(defaults.callCooldown),
          counters: live.counters.copyWith(
            rejectedCount: live.counters.rejectedCount + 1,
          ),
        ),
      );
      if (activity != null) {
        _startClosingCountdown(activity, reason: 'answer_timeout');
      } else {
        _updateSession(
          _session!.copyWith(
            clearAnswerEndsAt: true,
            clearActiveInteraction: true,
            clearActiveCallDeviceId: true,
            warningMessage:
                'Answer window timed out. Returning to your focus session.',
          ),
        );
        _transitionTo(SessionState.watching, reason: 'answer_timeout');
        _scheduleCurrentActivityRecheck();
      }
    });
  }

  void _scheduleSessionCompletion(Duration remaining) {
    _sessionTimer?.cancel();
    if (remaining <= Duration.zero) {
      unawaited(
        _finishSession(SessionState.completed, reason: 'duration_elapsed'),
      );
      return;
    }
    _sessionTimer = _scheduler.schedule(remaining, () {
      unawaited(
        _finishSession(SessionState.completed, reason: 'duration_elapsed'),
      );
    });
  }

  Future<void> _finishSession(
    SessionState terminalState, {
    required String reason,
  }) async {
    final current = _session;
    if (current == null || current.state.isTerminal) return;

    _asyncEpoch++;
    _judgeInFlight = false;
    _openingInFlight = false;
    _openingForKey = null;
    _openingToken++;
    _consecutiveJudgeFailOpens = 0;
    _cancelAllTimers();

    final endedAt = _clock.now();
    final pauseStart = _pausedAt ?? current.pausedAt;
    _pausedAt = null;
    var finalCounters = current.counters;
    if (current.state == SessionState.paused && pauseStart != null) {
      final pauseDelta = endedAt.isAfter(pauseStart)
          ? endedAt.difference(pauseStart)
          : Duration.zero;
      finalCounters = finalCounters.copyWith(
        totalPausedDuration: finalCounters.totalPausedDuration + pauseDelta,
      );
    } else if (current.state == SessionState.interrupted &&
        current.interruptedAt != null) {
      final interDelta = endedAt.isAfter(current.interruptedAt!)
          ? endedAt.difference(current.interruptedAt!)
          : Duration.zero;
      finalCounters = finalCounters.copyWith(
        totalInterruption: finalCounters.totalInterruption + interDelta,
      );
    }
    _onPromptCleared?.call();
    _onStopAudio?.call();

    final finishedSession = current.copyWith(
      state: terminalState,
      endedAt: endedAt,
      lastTransitionAt: endedAt,
      isOnBreak: false,
      clearBreakEndsAt: true,
      clearPausedAt: true,
      clearActiveCallDeviceId: true,
      clearSuspectUntil: true,
      clearRingEndsAt: true,
      clearAnswerEndsAt: true,
      clearActiveInteraction: true,
      clearPendingIntervention: true,
      counters: finalCounters,
    );
    final recap = _recapBuilder.build(finishedSession, endedAt: endedAt);
    _updateSession(finishedSession);
    _lastRecap = recap;

    // Kick off persistence and teardown immediately, while updating state
    // synchronously so Stop / Emergency Stop dismisses prompts with zero delay.
    final stopFuture = _stopMonitoringQuietly();
    final saveFuture = _sessionStore.saveRecap(recap);
    final clearFuture = _sessionStore.clearActiveSession();
    _transitionTo(terminalState, reason: reason, fromState: current.state);

    await Future.wait([stopFuture, saveFuture, clearFuture]);
  }

  Future<void> _stopMonitoringQuietly() async {
    final sub = _observationSub;
    _observationSub = null;
    await sub?.cancel();
    try {
      await _activityMonitor.stopMonitoring();
    } catch (_) {
      // Stopping must never throw and trap the user inside a session.
    }
  }

  static String _sanitizeHistoryText(String raw, int maxRunes) {
    final cleaned = raw
        .replaceAll(
          RegExp(r'[\u0000-\u001F\u007F\u202A-\u202E\u2066-\u2069]'),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.runes.length <= maxRunes) return cleaned;
    return String.fromCharCodes(cleaned.runes.take(maxRunes)).trim();
  }

  List<ExcuseHistoryItem> _appendExcuse(
    List<ExcuseHistoryItem> existing,
    ExcuseHistoryItem item,
  ) {
    final next = [...existing, item];
    if (next.length > defaults.maxExcuseHistory) {
      return next.sublist(next.length - defaults.maxExcuseHistory);
    }
    return next;
  }

  void _transitionTo(
    SessionState nextState, {
    required String reason,
    SessionState? fromState,
  }) {
    final current = _session;
    if (current == null) return;
    if (kDebugMode) {
      debugPrint(
        '[echo-state] ${(fromState ?? current.state).name} -> ${nextState.name} ($reason)',
      );
    }
    final now = _clock.now();
    final event = SessionEventRecord(
      timestamp: now,
      fromState: fromState ?? current.state,
      toState: nextState,
      reasonCode: reason,
    );
    final history = [...current.eventHistory, event];
    final bounded = history.length > defaults.maxEventHistory
        ? history.sublist(history.length - defaults.maxEventHistory)
        : history;

    _session = current.copyWith(
      state: nextState,
      lastTransitionAt: now,
      eventHistory: bounded,
    );
    if (nextState.isActive && nextState != SessionState.preparing) {
      unawaited(_sessionStore.saveActiveSession(_session!));
    }
    _notify();
  }

  void _updateSession(Session updated) {
    _session = updated;
  }

  void _cancelDwellAndDebounce() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _dwellTimer?.cancel();
    _dwellTimer = null;
    _dwellKey = null;
  }

  void _cancelActivityAndCallTimers() {
    _cancelDwellAndDebounce();
    _ringTimer?.cancel();
    _ringTimer = null;
    _answerTimer?.cancel();
    _answerTimer = null;
    _closingTimer?.cancel();
    _closingTimer = null;
    _rejectTapResetTimer?.cancel();
    _rejectTapResetTimer = null;
    _rejectCloseTapCount = 0;
    _graceTimer?.cancel();
    _graceTimer = null;
    _breakTimer?.cancel();
    _breakTimer = null;
  }

  void _cancelAllTimers() {
    _cancelActivityAndCallTimers();
    _sessionTimer?.cancel();
    _sessionTimer = null;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelAllTimers();
    unawaited(_stopMonitoringQuietly());
    super.dispose();
  }
}
