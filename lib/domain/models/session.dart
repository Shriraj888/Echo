import 'activity_observation.dart';
import 'classification_result.dart';
import 'excuse_verdict.dart';
import 'language_mode.dart';
import 'voice_profile.dart';

/// Lifecycle states for a focus session (`docs/04_SESSION_ENGINE.md`).
enum SessionState {
  idle,
  preparing,
  watching,
  suspect,
  ringing,
  listening,
  judging,
  probing,
  grace,
  closing,
  paused,
  interrupted,
  completed,
  stopped;

  static SessionState? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }

  bool get isTerminal =>
      this == SessionState.completed || this == SessionState.stopped;

  bool get isActive => this != SessionState.idle && !isTerminal;

  bool get isInCall =>
      this == SessionState.ringing ||
      this == SessionState.listening ||
      this == SessionState.judging ||
      this == SessionState.probing;

  String get displayLabel => switch (this) {
    SessionState.idle => 'Idle',
    SessionState.preparing => 'Preparing',
    SessionState.watching => 'Watching',
    SessionState.suspect => 'Checking drift',
    SessionState.ringing => 'Echo calling',
    SessionState.listening => 'Listening',
    SessionState.judging => 'Evaluating',
    SessionState.probing => 'Follow-up',
    SessionState.grace => 'Grace period',
    SessionState.closing => 'Countdown',
    SessionState.paused => 'Paused',
    SessionState.interrupted => 'Interrupted',
    SessionState.completed => 'Completed',
    SessionState.stopped => 'Stopped',
  };
}

/// Platform-appropriate intervention action after a rejected explanation or
/// unanswered ring timeout.
enum InterventionType {
  /// Non-destructive notification or in-app reminder (Android).
  reminder,

  /// Visible countdown followed by closing the monitored browser tab (Windows).
  tabClose,
}

final class SessionConfig {
  const SessionConfig({
    required this.taskDescription,
    required this.plannedDuration,
    required this.languageMode,
    required this.voiceProfile,
  });

  final String taskDescription;
  final Duration plannedDuration;
  final LanguageMode languageMode;
  final VoiceProfile voiceProfile;
}

final class GraceRecord {
  const GraceRecord({
    required this.graceKey,
    required this.displayName,
    required this.grantedAt,
    required this.expiresAt,
  });

  final String graceKey;
  final String displayName;
  final DateTime grantedAt;
  final DateTime expiresAt;

  bool isActiveAt(DateTime instant) => instant.isBefore(expiresAt);

  Duration get duration => expiresAt.difference(grantedAt);

  Map<String, Object?> toJson() => {
    'graceKey': graceKey,
    'displayName': displayName,
    'grantedAt': grantedAt.toUtc().toIso8601String(),
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  };

  factory GraceRecord.fromJson(Map<String, Object?> json) {
    return GraceRecord(
      graceKey: (json['graceKey'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? '',
      grantedAt:
          DateTime.tryParse((json['grantedAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      expiresAt:
          DateTime.tryParse((json['expiresAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

/// Minimal excuse history entry aligned with backend `ExcuseHistoryItem`.
final class ExcuseHistoryItem {
  const ExcuseHistoryItem({
    required this.at,
    required this.text,
    required this.hostOrIdentifier,
    required this.verdict,
  });

  final DateTime at;
  final String text;
  final String hostOrIdentifier;
  final Verdict verdict;

  Map<String, Object> toJson() => {
    'at': at.millisecondsSinceEpoch,
    'text': text,
    'host': hostOrIdentifier,
    'verdict': verdict.wireValue,
  };

  static ExcuseHistoryItem? tryFromJson(Map<String, Object?> json) {
    final atMs = (json['at'] as num?)?.toInt();
    final text = json['text'] as String?;
    final host = json['host'] as String?;
    final verdict = Verdict.tryParse(json['verdict'] as String?);
    if (atMs == null || text == null || host == null || verdict == null) {
      return null;
    }
    return ExcuseHistoryItem(
      at: DateTime.fromMillisecondsSinceEpoch(atMs, isUtc: true),
      text: text,
      hostOrIdentifier: host,
      verdict: verdict,
    );
  }
}

final class ActiveInteraction {
  const ActiveInteraction({
    required this.interactionId,
    required this.callNumber,
    required this.activity,
    required this.openingText,
    required this.round,
    this.startedAt,
    this.firstExcuse,
    this.probeQuestion,
    this.lastVerdict,
    this.needsRepeat = false,
  });

  final String interactionId;
  final int callNumber;
  final ActivityObservation activity;
  final String openingText;
  final int round;
  final DateTime? startedAt;
  final String? firstExcuse;
  final String? probeQuestion;
  final ExcuseVerdict? lastVerdict;
  final bool needsRepeat;

  ActiveInteraction copyWith({
    int? round,
    String? firstExcuse,
    String? probeQuestion,
    ExcuseVerdict? lastVerdict,
    bool? needsRepeat,
  }) {
    return ActiveInteraction(
      interactionId: interactionId,
      callNumber: callNumber,
      activity: activity,
      openingText: openingText,
      round: round ?? this.round,
      startedAt: startedAt,
      firstExcuse: firstExcuse ?? this.firstExcuse,
      probeQuestion: probeQuestion ?? this.probeQuestion,
      lastVerdict: lastVerdict ?? this.lastVerdict,
      needsRepeat: needsRepeat ?? this.needsRepeat,
    );
  }
}

final class PendingIntervention {
  const PendingIntervention({
    required this.type,
    required this.activity,
    required this.reason,
    required this.expiresAt,
  });

  final InterventionType type;
  final ActivityObservation activity;
  final String reason;
  final DateTime expiresAt;
}

final class SessionEventRecord {
  const SessionEventRecord({
    required this.timestamp,
    required this.fromState,
    required this.toState,
    required this.reasonCode,
  });

  final DateTime timestamp;
  final SessionState fromState;
  final SessionState toState;
  final String reasonCode;
}

final class SessionCounters {
  const SessionCounters({
    this.onTaskCount = 0,
    this.unsureCount = 0,
    this.driftingCount = 0,
    this.acceptedCount = 0,
    this.probedCount = 0,
    this.rejectedCount = 0,
    this.repeatDetectedCount = 0,
    this.pauseCount = 0,
    this.breakCount = 0,
    this.totalPausedDuration = Duration.zero,
    this.interruptionCount = 0,
    this.totalInterruption = Duration.zero,
  });

  final int onTaskCount;
  final int unsureCount;
  final int driftingCount;
  final int acceptedCount;
  final int probedCount;
  final int rejectedCount;
  final int repeatDetectedCount;
  final int pauseCount;
  final int breakCount;
  final Duration totalPausedDuration;
  final int interruptionCount;
  final Duration totalInterruption;

  SessionCounters copyWith({
    int? onTaskCount,
    int? unsureCount,
    int? driftingCount,
    int? acceptedCount,
    int? probedCount,
    int? rejectedCount,
    int? repeatDetectedCount,
    int? pauseCount,
    int? breakCount,
    Duration? totalPausedDuration,
    int? interruptionCount,
    Duration? totalInterruption,
  }) {
    return SessionCounters(
      onTaskCount: onTaskCount ?? this.onTaskCount,
      unsureCount: unsureCount ?? this.unsureCount,
      driftingCount: driftingCount ?? this.driftingCount,
      acceptedCount: acceptedCount ?? this.acceptedCount,
      probedCount: probedCount ?? this.probedCount,
      rejectedCount: rejectedCount ?? this.rejectedCount,
      repeatDetectedCount: repeatDetectedCount ?? this.repeatDetectedCount,
      pauseCount: pauseCount ?? this.pauseCount,
      breakCount: breakCount ?? this.breakCount,
      totalPausedDuration: totalPausedDuration ?? this.totalPausedDuration,
      interruptionCount: interruptionCount ?? this.interruptionCount,
      totalInterruption: totalInterruption ?? this.totalInterruption,
    );
  }

  Map<String, Object> toJson() => {
    'onTaskCount': onTaskCount,
    'unsureCount': unsureCount,
    'driftingCount': driftingCount,
    'acceptedCount': acceptedCount,
    'probedCount': probedCount,
    'rejectedCount': rejectedCount,
    'repeatDetectedCount': repeatDetectedCount,
    'pauseCount': pauseCount,
    'breakCount': breakCount,
    'totalPausedDurationMs': totalPausedDuration.inMilliseconds,
    'interruptionCount': interruptionCount,
    'totalInterruptionMs': totalInterruption.inMilliseconds,
  };

  factory SessionCounters.fromJson(Map<String, Object?> json) {
    return SessionCounters(
      onTaskCount: (json['onTaskCount'] as num?)?.toInt() ?? 0,
      unsureCount: (json['unsureCount'] as num?)?.toInt() ?? 0,
      driftingCount: (json['driftingCount'] as num?)?.toInt() ?? 0,
      acceptedCount: (json['acceptedCount'] as num?)?.toInt() ?? 0,
      probedCount: (json['probedCount'] as num?)?.toInt() ?? 0,
      rejectedCount: (json['rejectedCount'] as num?)?.toInt() ?? 0,
      repeatDetectedCount: (json['repeatDetectedCount'] as num?)?.toInt() ?? 0,
      pauseCount: (json['pauseCount'] as num?)?.toInt() ?? 0,
      breakCount: (json['breakCount'] as num?)?.toInt() ?? 0,
      totalPausedDuration: Duration(
        milliseconds: (json['totalPausedDurationMs'] as num?)?.toInt() ?? 0,
      ),
      interruptionCount: (json['interruptionCount'] as num?)?.toInt() ?? 0,
      totalInterruption: Duration(
        milliseconds: (json['totalInterruptionMs'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}

final class SessionRecap {
  const SessionRecap({
    required this.sessionId,
    required this.taskDescription,
    required this.startedAt,
    required this.endedAt,
    required this.plannedDuration,
    required this.actualDuration,
    required this.endState,
    required this.promptCount,
    required this.onTaskObservations,
    required this.unsureObservations,
    required this.driftingObservations,
    required this.acceptedCount,
    required this.probedCount,
    required this.rejectedCount,
    required this.totalGraceGranted,
    required this.pauseCount,
    this.totalPausedDuration = Duration.zero,
    required this.breakUsed,
    required this.interruptionDuration,
    this.interruptionReason,
    required this.summaryMessage,
  });

  final String sessionId;
  final String taskDescription;
  final DateTime startedAt;
  final DateTime endedAt;
  final Duration plannedDuration;
  final Duration actualDuration;
  final SessionState endState;
  final int promptCount;
  final int onTaskObservations;
  final int unsureObservations;
  final int driftingObservations;
  final int acceptedCount;
  final int probedCount;
  final int rejectedCount;
  final Duration totalGraceGranted;
  final int pauseCount;
  final Duration totalPausedDuration;
  final bool breakUsed;
  final Duration interruptionDuration;
  final String? interruptionReason;
  final String summaryMessage;

  Map<String, Object?> toJson() => {
    'sessionId': sessionId,
    'taskDescription': taskDescription,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'endedAt': endedAt.toUtc().toIso8601String(),
    'plannedDurationMs': plannedDuration.inMilliseconds,
    'actualDurationMs': actualDuration.inMilliseconds,
    'endState': endState.name,
    'promptCount': promptCount,
    'onTaskObservations': onTaskObservations,
    'unsureObservations': unsureObservations,
    'driftingObservations': driftingObservations,
    'acceptedCount': acceptedCount,
    'probedCount': probedCount,
    'rejectedCount': rejectedCount,
    'totalGraceGrantedMs': totalGraceGranted.inMilliseconds,
    'pauseCount': pauseCount,
    'totalPausedDurationMs': totalPausedDuration.inMilliseconds,
    'breakUsed': breakUsed,
    'interruptionDurationMs': interruptionDuration.inMilliseconds,
    'interruptionReason': interruptionReason,
    'summaryMessage': summaryMessage,
  };

  static SessionRecap? tryFromJson(Map<String, Object?> json) {
    final sessionId = json['sessionId'] as String?;
    final taskDescription = json['taskDescription'] as String?;
    final startedAt = DateTime.tryParse((json['startedAt'] as String?) ?? '');
    final endedAt = DateTime.tryParse((json['endedAt'] as String?) ?? '');
    final endState = SessionState.tryParse(json['endState'] as String?);
    if (sessionId == null ||
        taskDescription == null ||
        startedAt == null ||
        endedAt == null ||
        endState == null) {
      return null;
    }

    return SessionRecap(
      sessionId: sessionId,
      taskDescription: taskDescription,
      startedAt: startedAt,
      endedAt: endedAt,
      plannedDuration: Duration(
        milliseconds: (json['plannedDurationMs'] as num?)?.toInt() ?? 0,
      ),
      actualDuration: Duration(
        milliseconds: (json['actualDurationMs'] as num?)?.toInt() ?? 0,
      ),
      endState: endState,
      promptCount: (json['promptCount'] as num?)?.toInt() ?? 0,
      onTaskObservations: (json['onTaskObservations'] as num?)?.toInt() ?? 0,
      unsureObservations: (json['unsureObservations'] as num?)?.toInt() ?? 0,
      driftingObservations:
          (json['driftingObservations'] as num?)?.toInt() ?? 0,
      acceptedCount: (json['acceptedCount'] as num?)?.toInt() ?? 0,
      probedCount: (json['probedCount'] as num?)?.toInt() ?? 0,
      rejectedCount: (json['rejectedCount'] as num?)?.toInt() ?? 0,
      totalGraceGranted: Duration(
        milliseconds: (json['totalGraceGrantedMs'] as num?)?.toInt() ?? 0,
      ),
      pauseCount: (json['pauseCount'] as num?)?.toInt() ?? 0,
      totalPausedDuration: Duration(
        milliseconds: (json['totalPausedDurationMs'] as num?)?.toInt() ?? 0,
      ),
      breakUsed: json['breakUsed'] == true,
      interruptionDuration: Duration(
        milliseconds: (json['interruptionDurationMs'] as num?)?.toInt() ?? 0,
      ),
      interruptionReason: json['interruptionReason'] as String?,
      summaryMessage: (json['summaryMessage'] as String?) ?? '',
    );
  }
}

/// Immutable snapshot of a live or completed focus session.
final class Session {
  const Session({
    required this.sessionId,
    required this.taskDescription,
    required this.startedAt,
    required this.plannedDuration,
    required this.endsAt,
    required this.languageMode,
    required this.voiceProfile,
    required this.state,
    required this.lastTransitionAt,
    this.endedAt,
    this.callCount = 0,
    this.breakUsed = false,
    this.isOnBreak = false,
    this.breakEndsAt,
    this.pausedAt,
    this.syncEnabled = false,
    this.activeCallDeviceId,
    this.previousExcuses = const [],
    this.graceRecords = const [],
    this.cooldownUntil,
    this.currentActivity,
    this.lastProcessedEventId,
    this.lastProcessedAt,
    this.suspectUntil,
    this.ringEndsAt,
    this.answerEndsAt,
    this.activeInteraction,
    this.pendingIntervention,
    this.warningMessage,
    this.interruptionReason,
    this.interruptedAt,
    this.eventHistory = const [],
    this.driftSamples = const [],
    this.counters = const SessionCounters(),
    this.lastVerdict,
  });

  final String sessionId;
  final String taskDescription;
  final DateTime startedAt;
  final Duration plannedDuration;
  final DateTime endsAt;
  final DateTime? endedAt;
  final LanguageMode languageMode;
  final VoiceProfile voiceProfile;
  final SessionState state;
  final DateTime lastTransitionAt;

  final int callCount;
  final bool breakUsed;
  final bool isOnBreak;
  final DateTime? breakEndsAt;
  final DateTime? pausedAt;
  final bool syncEnabled;
  final String? activeCallDeviceId;

  final List<ExcuseHistoryItem> previousExcuses;
  final List<GraceRecord> graceRecords;
  final DateTime? cooldownUntil;

  final ActivityObservation? currentActivity;
  final String? lastProcessedEventId;
  final DateTime? lastProcessedAt;

  final DateTime? suspectUntil;
  final DateTime? ringEndsAt;
  final DateTime? answerEndsAt;

  final ActiveInteraction? activeInteraction;
  final PendingIntervention? pendingIntervention;
  final String? warningMessage;
  final String? interruptionReason;
  final DateTime? interruptedAt;
  final List<SessionEventRecord> eventHistory;
  final List<DriftSample> driftSamples;
  final SessionCounters counters;
  final ExcuseVerdict? lastVerdict;

  GraceRecord? activeGraceFor(ActivityObservation observation, DateTime now) {
    final key = observation.graceKey;
    for (final record in graceRecords.reversed) {
      if (record.graceKey == key && record.isActiveAt(now)) {
        return record;
      }
    }
    return null;
  }

  GraceRecord? latestActiveGrace(DateTime now) {
    for (final record in graceRecords.reversed) {
      if (record.isActiveAt(now)) return record;
    }
    return null;
  }

  Session copyWith({
    SessionState? state,
    DateTime? lastTransitionAt,
    DateTime? endedAt,
    bool clearEndedAt = false,
    DateTime? endsAt,
    int? callCount,
    bool? breakUsed,
    bool? isOnBreak,
    DateTime? breakEndsAt,
    bool clearBreakEndsAt = false,
    DateTime? pausedAt,
    bool clearPausedAt = false,
    bool? syncEnabled,
    String? activeCallDeviceId,
    bool clearActiveCallDeviceId = false,
    List<ExcuseHistoryItem>? previousExcuses,
    List<GraceRecord>? graceRecords,
    DateTime? cooldownUntil,
    bool clearCooldownUntil = false,
    ActivityObservation? currentActivity,
    String? lastProcessedEventId,
    DateTime? lastProcessedAt,
    DateTime? suspectUntil,
    bool clearSuspectUntil = false,
    DateTime? ringEndsAt,
    bool clearRingEndsAt = false,
    DateTime? answerEndsAt,
    bool clearAnswerEndsAt = false,
    ActiveInteraction? activeInteraction,
    bool clearActiveInteraction = false,
    PendingIntervention? pendingIntervention,
    bool clearPendingIntervention = false,
    String? warningMessage,
    bool clearWarningMessage = false,
    String? interruptionReason,
    bool clearInterruptionReason = false,
    DateTime? interruptedAt,
    bool clearInterruptedAt = false,
    List<SessionEventRecord>? eventHistory,
    List<DriftSample>? driftSamples,
    SessionCounters? counters,
    ExcuseVerdict? lastVerdict,
    bool clearLastVerdict = false,
  }) {
    return Session(
      sessionId: sessionId,
      taskDescription: taskDescription,
      startedAt: startedAt,
      plannedDuration: plannedDuration,
      endsAt: endsAt ?? this.endsAt,
      endedAt: clearEndedAt ? null : (endedAt ?? this.endedAt),
      languageMode: languageMode,
      voiceProfile: voiceProfile,
      state: state ?? this.state,
      lastTransitionAt: lastTransitionAt ?? this.lastTransitionAt,
      callCount: callCount ?? this.callCount,
      breakUsed: breakUsed ?? this.breakUsed,
      isOnBreak: isOnBreak ?? this.isOnBreak,
      breakEndsAt: clearBreakEndsAt ? null : (breakEndsAt ?? this.breakEndsAt),
      pausedAt: clearPausedAt ? null : (pausedAt ?? this.pausedAt),
      syncEnabled: syncEnabled ?? this.syncEnabled,
      activeCallDeviceId: clearActiveCallDeviceId
          ? null
          : (activeCallDeviceId ?? this.activeCallDeviceId),
      previousExcuses: previousExcuses ?? this.previousExcuses,
      graceRecords: graceRecords ?? this.graceRecords,
      cooldownUntil: clearCooldownUntil
          ? null
          : (cooldownUntil ?? this.cooldownUntil),
      currentActivity: currentActivity ?? this.currentActivity,
      lastProcessedEventId: lastProcessedEventId ?? this.lastProcessedEventId,
      lastProcessedAt: lastProcessedAt ?? this.lastProcessedAt,
      suspectUntil: clearSuspectUntil
          ? null
          : (suspectUntil ?? this.suspectUntil),
      ringEndsAt: clearRingEndsAt ? null : (ringEndsAt ?? this.ringEndsAt),
      answerEndsAt: clearAnswerEndsAt
          ? null
          : (answerEndsAt ?? this.answerEndsAt),
      activeInteraction: clearActiveInteraction
          ? null
          : (activeInteraction ?? this.activeInteraction),
      pendingIntervention: clearPendingIntervention
          ? null
          : (pendingIntervention ?? this.pendingIntervention),
      warningMessage: clearWarningMessage
          ? null
          : (warningMessage ?? this.warningMessage),
      interruptionReason: clearInterruptionReason
          ? null
          : (interruptionReason ?? this.interruptionReason),
      interruptedAt: clearInterruptedAt
          ? null
          : (interruptedAt ?? this.interruptedAt),
      eventHistory: eventHistory ?? this.eventHistory,
      driftSamples: driftSamples ?? this.driftSamples,
      counters: counters ?? this.counters,
      lastVerdict: clearLastVerdict ? null : (lastVerdict ?? this.lastVerdict),
    );
  }

  /// Minimal snapshot persisted for interrupted-session recovery after restart.
  /// Excludes raw audio, full activity streams, and transient call UI state.
  Map<String, Object?> toRecoveryJson() => {
    'sessionId': sessionId,
    'taskDescription': taskDescription,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'plannedDurationMs': plannedDuration.inMilliseconds,
    'endsAt': endsAt.toUtc().toIso8601String(),
    'languageMode': languageMode.apiCode,
    'voiceProfile': voiceProfile.toJson(),
    'state': state.name,
    'lastTransitionAt': lastTransitionAt.toUtc().toIso8601String(),
    'callCount': callCount,
    'breakUsed': breakUsed,
    'isOnBreak': isOnBreak,
    'breakEndsAt': breakEndsAt?.toUtc().toIso8601String(),
    'pausedAt': pausedAt?.toUtc().toIso8601String(),
    'syncEnabled': syncEnabled,
    'activeCallDeviceId': activeCallDeviceId,
    'hadActivePenalty': state.isInCall || state == SessionState.closing,
    'cooldownUntil': cooldownUntil?.toUtc().toIso8601String(),
    'lastProcessedEventId': lastProcessedEventId,
    'lastProcessedAt': lastProcessedAt?.toUtc().toIso8601String(),
    'interruptionReason': interruptionReason,
    'interruptedAt': interruptedAt?.toUtc().toIso8601String(),
    'graceRecords': [for (final g in graceRecords) g.toJson()],
    'previousExcuses': [for (final e in previousExcuses) e.toJson()],
    'driftSamples': [for (final d in driftSamples) d.toJson()],
    'counters': counters.toJson(),
  };

  /// Reconstructs a minimal active session from recovery JSON, or `null` when
  /// missing/malformed or already terminal.
  static Session? tryFromRecoveryJson(Map<String, Object?> json) {
    final sessionId = json['sessionId'] as String?;
    final taskDescription = json['taskDescription'] as String?;
    final startedAt = DateTime.tryParse((json['startedAt'] as String?) ?? '');
    final endsAt = DateTime.tryParse((json['endsAt'] as String?) ?? '');
    final lastTransitionAt = DateTime.tryParse(
      (json['lastTransitionAt'] as String?) ?? '',
    );
    final rawState = SessionState.tryParse(json['state'] as String?);
    if (sessionId == null ||
        taskDescription == null ||
        startedAt == null ||
        endsAt == null ||
        lastTransitionAt == null ||
        rawState == null ||
        !rawState.isActive) {
      return null;
    }

    final voiceRaw = json['voiceProfile'];
    final language = LanguageMode.fromApiCode(json['languageMode'] as String?);
    final voiceProfile = voiceRaw is Map
        ? VoiceProfile.fromJson(Map<String, Object?>.from(voiceRaw))
        : VoiceProfile.defaultFallback.copyWith(language: language);

    final graceList = <GraceRecord>[];
    final rawGrace = json['graceRecords'];
    if (rawGrace is List) {
      for (final item in rawGrace) {
        if (item is Map) {
          final parsed = GraceRecord.fromJson(Map<String, Object?>.from(item));
          if (parsed.graceKey.isNotEmpty) graceList.add(parsed);
        }
      }
    }

    final excuses = <ExcuseHistoryItem>[];
    final rawExcuses = json['previousExcuses'];
    if (rawExcuses is List) {
      for (final item in rawExcuses) {
        if (item is Map) {
          final parsed = ExcuseHistoryItem.tryFromJson(
            Map<String, Object?>.from(item),
          );
          if (parsed != null) excuses.add(parsed);
        }
      }
    }

    final samples = <DriftSample>[];
    final rawSamples = json['driftSamples'];
    if (rawSamples is List) {
      for (final item in rawSamples) {
        if (item is Map) {
          final parsed = DriftSample.tryFromJson(
            Map<String, Object?>.from(item),
          );
          if (parsed != null) samples.add(parsed);
        }
      }
    }

    final countersRaw = json['counters'];
    final counters = countersRaw is Map
        ? SessionCounters.fromJson(Map<String, Object?>.from(countersRaw))
        : const SessionCounters();
    final plannedMs = (json['plannedDurationMs'] as num?)?.toInt() ?? 0;
    if (plannedMs <= 0) return null;
    final hadPenalty =
        json['hadActivePenalty'] == true ||
        rawState.isInCall ||
        rawState == SessionState.closing;

    return Session(
      sessionId: sessionId,
      taskDescription: taskDescription,
      startedAt: startedAt,
      plannedDuration: Duration(milliseconds: plannedMs),
      endsAt: endsAt,
      languageMode: language,
      voiceProfile: voiceProfile,
      state: rawState,
      lastTransitionAt: lastTransitionAt,
      callCount: (json['callCount'] as num?)?.toInt() ?? 0,
      breakUsed: json['breakUsed'] == true,
      isOnBreak: json['isOnBreak'] == true,
      breakEndsAt: DateTime.tryParse((json['breakEndsAt'] as String?) ?? ''),
      pausedAt: DateTime.tryParse((json['pausedAt'] as String?) ?? ''),
      syncEnabled: json['syncEnabled'] == true,
      activeCallDeviceId: () {
        final raw = (json['activeCallDeviceId'] as String?)?.trim();
        return (raw == null || raw.isEmpty) ? null : raw;
      }(),
      cooldownUntil:
          DateTime.tryParse((json['cooldownUntil'] as String?) ?? '') ??
          (hadPenalty
              ? lastTransitionAt.add(const Duration(minutes: 1))
              : null),
      lastProcessedEventId: json['lastProcessedEventId'] as String?,
      lastProcessedAt: DateTime.tryParse(
        (json['lastProcessedAt'] as String?) ?? '',
      ),
      warningMessage: hadPenalty
          ? 'Echo restarted during an active check-in. Monitoring will resume cleanly when you continue.'
          : null,
      interruptionReason: json['interruptionReason'] as String?,
      interruptedAt: DateTime.tryParse(
        (json['interruptedAt'] as String?) ?? '',
      ),
      graceRecords: graceList,
      previousExcuses: excuses,
      driftSamples: samples.length > 24
          ? samples.sublist(samples.length - 24)
          : samples,
      counters: counters,
    );
  }
}

/// Live Prism classification point plotted in the session drift ribbon.
final class DriftSample {
  const DriftSample({
    required this.timestamp,
    required this.pDrift,
    required this.label,
    required this.activityLabel,
    this.subtitle = '',
  });

  final DateTime timestamp;
  final double pDrift;
  final ClassificationLabel label;
  final String activityLabel;
  final String subtitle;

  Map<String, Object> toJson() => {
    'at': timestamp.toUtc().toIso8601String(),
    'pDrift': pDrift,
    'label': label.wireValue,
    'activity': activityLabel,
    'subtitle': subtitle,
  };

  static DriftSample? tryFromJson(Map<String, Object?> json) {
    final at = DateTime.tryParse((json['at'] as String?) ?? '');
    final pDrift = (json['pDrift'] as num?)?.toDouble();
    final label = ClassificationLabel.tryParse(json['label'] as String?);
    final activity = json['activity'] as String?;
    if (at == null || pDrift == null || label == null || activity == null) {
      return null;
    }
    return DriftSample(
      timestamp: at,
      pDrift: pDrift.clamp(0.0, 1.0),
      label: label,
      activityLabel: activity,
      subtitle: (json['subtitle'] as String?) ?? '',
    );
  }
}
