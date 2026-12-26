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
  DateTime? _pausedAt;
  bool _judgeInFlight = false;
  int _rejectCloseTapCount = 0;
  int _sessionCounter = 0;
  int _interactionCounter = 0;
  int _asyncEpoch = 0;
  bool _disposed = false;

  final Map<String, ClassificationResult> _classificationCache =
      <String, ClassificationResult>{};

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
  Future<void> pause() async {
    final current = _session;
    if (current == null || !current.state.isActive) return;
    if (current.state == SessionState.paused) return;

    _asyncEpoch++;
    _judgeInFlight = false;
    _cancelActivityAndCallTimers();
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _pausedAt = _clock.now();
    _onPromptCleared?.call();

    await _stopMonitoringQuietly();
    if (_disposed || _session == null) return;

    _updateSession(
      current.copyWith(
        isOnBreak: false,
        clearBreakEndsAt: true,
        clearSuspectUntil: true,
        clearRingEndsAt: true,
        clearAnswerEndsAt: true,
        clearActiveInteraction: true,
        clearPendingIntervention: true,
        counters: current.counters.copyWith(
          pauseCount: current.counters.pauseCount + 1,
        ),
      ),
    );
    _transitionTo(SessionState.paused, reason: 'user_pause');
  }

  /// Uses the session's single break allowance (5 min default).
  Future<bool> takeBreak() async {
    final current = _session;
    if (current == null || !_policy.canTakeBreak(current)) return false;

    final now = _clock.now();
    _asyncEpoch++;
    _judgeInFlight = false;
    _cancelActivityAndCallTimers();
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _pausedAt = now;
    _onPromptCleared?.call();

    await _stopMonitoringQuietly();
    if (_disposed || _session == null) return false;

    final breakEndsAt = now.add(defaults.breakDuration);
    _updateSession(
      current.copyWith(
        breakUsed: true,
        isOnBreak: true,
        breakEndsAt: breakEndsAt,
        clearSuspectUntil: true,
        clearRingEndsAt: true,
        clearAnswerEndsAt: true,
        clearActiveInteraction: true,
        clearPendingIntervention: true,
        counters: current.counters.copyWith(
          breakCount: current.counters.breakCount + 1,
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
      _updateSession(
        _session!.copyWith(
          interruptionReason:
              'Activity permission is missing or was revoked. Re-enable it to resume.',
          interruptedAt: _session!.interruptedAt ?? _clock.now(),
        ),
      );
      _transitionTo(SessionState.interrupted, reason: 'permission_revoked');
      return false;
    }

    try {
      await _subscribeAndStartMonitoring(current.sessionId);
    } catch (_) {
      if (_disposed || epoch != _asyncEpoch || _session == null) return false;
      _updateSession(
        _session!.copyWith(
          interruptionReason: 'Activity collector could not restart.',
          interruptedAt: _session!.interruptedAt ?? _clock.now(),
        ),
      );
      _transitionTo(SessionState.interrupted, reason: 'collector_unavailable');
      return false;
    }

    if (_disposed || epoch != _asyncEpoch || _session == null) return false;

    final now = _clock.now();
    final pauseStart = _pausedAt ?? current.interruptedAt ?? now;
    final pausedDelta = now.isAfter(pauseStart)
        ? now.difference(pauseStart)
        : Duration.zero;
    final newEndsAt = current.endsAt.add(pausedDelta);
    final remaining = newEndsAt.isAfter(now)
        ? newEndsAt.difference(now)
        : Duration.zero;

    var updatedCounters = current.counters;
    if (current.state == SessionState.paused && _pausedAt != null) {
      updatedCounters = updatedCounters.copyWith(
        totalPausedDuration: updatedCounters.totalPausedDuration + pausedDelta,
      );
    } else if (current.state == SessionState.interrupted &&
        current.interruptedAt != null) {
      final interDelta = now.isAfter(current.interruptedAt!)
          ? now.difference(current.interruptedAt!)
          : Duration.zero;
      updatedCounters = updatedCounters.copyWith(
        totalInterruption: updatedCounters.totalInterruption + interDelta,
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
        clearWarningMessage: true,
        clearInterruptionReason: true,
        clearInterruptedAt: true,
        counters: updatedCounters,
      ),
    );
    _transitionTo(SessionState.watching, reason: 'user_resume');
    _scheduleSessionCompletion(remaining);
    return true;
  }

  /// Reports a monitoring interruption (e.g., permission revoked mid-session).
  Future<void> reportCollectorInterruption(String reason) async {
    final current = _session;
    if (current == null || !current.state.isActive) return;
    if (current.state == SessionState.interrupted) return;

    _asyncEpoch++;
    _judgeInFlight = false;
    _cancelActivityAndCallTimers();
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _onPromptCleared?.call();
    await _stopMonitoringQuietly();
    if (_disposed || _session == null) return;

    final now = _clock.now();
    _updateSession(
      current.copyWith(
        interruptionReason: reason,
        interruptedAt: now,
        clearSuspectUntil: true,
        clearRingEndsAt: true,
        clearAnswerEndsAt: true,
        clearActiveInteraction: true,
        clearPendingIntervention: true,
        counters: current.counters.copyWith(
          interruptionCount: current.counters.interruptionCount + 1,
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
      _transitionTo(SessionState.watching, reason: 'decline_no_activity');
      return;
    }
    _startClosingCountdown(activity, reason: 'call_declined');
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
    _updateSession(current.copyWith(clearPendingIntervention: true));
    _transitionTo(
      SessionState.watching,
      reason: 'rejected_modal_dismissed_after_taps',
    );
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

    // Ignore activity events while paused, interrupted, or inside a call/countdown.
    if (current.state != SessionState.watching &&
        current.state != SessionState.suspect &&
        current.state != SessionState.grace) {
      return;
    }

    final mapped = _mapper.accept(raw, now: _clock.now());
    if (!mapped.isAccepted) return;
    final rawAccepted = mapped.observation!;
    final observation =
        (!rawAccepted.isExcluded && (_isAppExcluded?.call(rawAccepted) ?? false))
        ? rawAccepted.copyWith(isProtected: true)
        : rawAccepted;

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

    // Staying on the same drifting activity preserves its running dwell timer.
    if (_session!.state == SessionState.suspect && sameActivity) {
      _notify();
      return;
    }

    // Activity changed: cancel any prior dwell/debounce and re-classify after debounce.
    if (_session!.state == SessionState.suspect && !sameActivity) {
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

  Future<void> _classifyObservation(ActivityObservation observation) async {
    final current = _session;
    if (current == null ||
        (current.state != SessionState.watching &&
            current.state != SessionState.suspect)) {
      return;
    }

    final cacheKey =
        '${current.taskDescription.toLowerCase()}::${observation.classificationKey}';
    ClassificationResult result;
    final cached = _classificationCache[cacheKey];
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
          _classificationCache[cacheKey] = result;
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
    switch (result.label) {
      case ClassificationLabel.onTask:
        _dwellTimer?.cancel();
        _dwellTimer = null;
        _dwellKey = null;
        _updateSession(
          live.copyWith(
            clearSuspectUntil: true,
            clearWarningMessage: !result.fallback,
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
        _updateSession(
          live.copyWith(
            clearSuspectUntil: true,
            clearWarningMessage: !result.fallback,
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
          _updateSession(live.copyWith(counters: updatedCounters));
          _notify();
          return;
        }
        if (live.state == SessionState.suspect &&
            _dwellKey == observation.classificationKey) {
          _updateSession(live.copyWith(counters: updatedCounters));
          _notify();
          return;
        }
        _dwellKey = observation.classificationKey;
        final suspectUntil = now.add(defaults.driftingDwell);
        _updateSession(
          live.copyWith(
            suspectUntil: suspectUntil,
            clearWarningMessage: !result.fallback,
            counters: updatedCounters,
          ),
        );
        _transitionTo(SessionState.suspect, reason: 'classified_drifting');
        _dwellTimer?.cancel();
        _dwellTimer = _scheduler.schedule(defaults.driftingDwell, () {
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
    }

    if (_disposed || epoch != _asyncEpoch || _session == null) return;
    if (_session!.state != SessionState.suspect) return;

    final live = _session!;
    final ringEndsAt = _clock.now().add(defaults.ringTimeout);
    final interaction = ActiveInteraction(
      interactionId: interactionId,
      callNumber: callNumber,
      activity: observation,
      openingText: opening,
      round: 1,
      startedAt: _clock.now(),
    );

    _updateSession(
      live.copyWith(
        callCount: callNumber,
        clearSuspectUntil: true,
        ringEndsAt: ringEndsAt,
        activeInteraction: interaction,
        clearLastVerdict: true,
      ),
    );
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
        final graceDuration = result.graceSeconds != null
            ? Duration(seconds: result.graceSeconds!)
            : defaults.acceptedGrace;
        final grace = GraceRecord(
          graceKey: interaction.activity.graceKey,
          displayName: interaction.activity.displayName,
          grantedAt: now,
          expiresAt: now.add(graceDuration),
        );
        final history = _appendExcuse(
          current.previousExcuses,
          ExcuseHistoryItem(
            at: now,
            text: transcript,
            hostOrIdentifier: interaction.activity.identifier,
            verdict: Verdict.accept,
          ),
        );
        _updateSession(
          current.copyWith(
            previousExcuses: history,
            graceRecords: [...current.graceRecords, grace],
            cooldownUntil: now.add(defaults.callCooldown),
            clearActiveInteraction: true,
            lastVerdict: result,
            warningMessage: result.isFailOpen ? result.replyText : null,
            clearWarningMessage: !result.isFailOpen,
            counters: current.counters.copyWith(
              acceptedCount: current.counters.acceptedCount + 1,
            ),
          ),
        );
        _transitionTo(
          SessionState.grace,
          reason: result.isFailOpen ? 'judge_fail_open' : 'excuse_accepted',
        );
        _graceTimer?.cancel();
        _graceTimer = _scheduler.schedule(graceDuration, () {
          final live = _session;
          if (_disposed || live == null || live.state != SessionState.grace) {
            return;
          }
          _transitionTo(SessionState.watching, reason: 'grace_expired');
          final latest = live.currentActivity;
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
          final failOpen = ExcuseVerdict.failOpen(
            transcript: transcript,
            replyText:
                'Follow-up limit reached with an unclear verdict. Returning to focus without closing anything.',
          );
          _updateSession(
            current.copyWith(
              cooldownUntil: now.add(defaults.callCooldown),
              clearActiveInteraction: true,
              lastVerdict: failOpen,
              warningMessage: failOpen.replyText,
            ),
          );
          _transitionTo(SessionState.watching, reason: 'probe_limit_fail_open');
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
        final history = _appendExcuse(
          current.previousExcuses,
          ExcuseHistoryItem(
            at: now,
            text: transcript,
            hostOrIdentifier: interaction.activity.identifier,
            verdict: Verdict.reject,
          ),
        );
        _updateSession(
          current.copyWith(
            previousExcuses: history,
            cooldownUntil: now.add(defaults.callCooldown),
            clearActiveInteraction: true,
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
        clearRingEndsAt: true,
        clearAnswerEndsAt: true,
        clearActiveInteraction: true,
        pendingIntervention: intervention,
      ),
    );
    _transitionTo(SessionState.closing, reason: reason);

    // On Windows tabClose, auto-trigger after the visible 10s countdown.
    // On Android reminder, keep the rejected modal open until the user taps
    // the small `×` 3 consecutive times (or uses Emergency stop / End session).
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
        _updateSession(live.copyWith(clearPendingIntervention: true));
        _transitionTo(SessionState.watching, reason: 'intervention_completed');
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
      final activity = live.activeInteraction?.activity ?? live.currentActivity;
      // Fail safely on Android (non-destructive reminder) if probe/answer times out.
      if (activity != null &&
          _policy.interventionFor(activity) == InterventionType.tabClose &&
          live.activeInteraction?.round == 1) {
        _startClosingCountdown(activity, reason: 'answer_timeout');
      } else {
        _updateSession(
          live.copyWith(
            clearAnswerEndsAt: true,
            clearActiveInteraction: true,
            warningMessage:
                'Answer window timed out. Returning to your focus session.',
          ),
        );
        _transitionTo(SessionState.watching, reason: 'answer_timeout_safe');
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
    _cancelAllTimers();
    _pausedAt = null;

    final endedAt = _clock.now();
    var finalCounters = current.counters;
    if (current.state == SessionState.paused && _pausedAt != null) {
      final pauseDelta = endedAt.isAfter(_pausedAt!)
          ? endedAt.difference(_pausedAt!)
          : Duration.zero;
      finalCounters = finalCounters.copyWith(
        totalPausedDuration: finalCounters.totalPausedDuration + pauseDelta,
      );
    }
    _onPromptCleared?.call();

    final finishedSession = current.copyWith(
      state: terminalState,
      endedAt: endedAt,
      lastTransitionAt: endedAt,
      isOnBreak: false,
      clearBreakEndsAt: true,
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
