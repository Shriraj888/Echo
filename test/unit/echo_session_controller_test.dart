import 'dart:typed_data';

import 'package:echo/data/storage/in_memory_session_store.dart';
import 'package:echo/domain/interfaces/activity_classifier.dart';
import 'package:echo/domain/interfaces/excuse_judge.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/domain/models/classification_result.dart';
import 'package:echo/domain/models/excuse_verdict.dart';
import 'package:echo/domain/models/language_mode.dart';
import 'package:echo/domain/models/permission_status.dart';
import 'package:echo/domain/models/session.dart';
import 'package:echo/domain/models/voice_profile.dart';
import 'package:echo/domain/services/echo_session_controller.dart';
import 'package:echo/platform/fake/fake_activity_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_clock.dart';

final class _StubClassifier implements ActivityClassifier {
  int callCount = 0;
  ClassificationResult nextResult = const ClassificationResult(
    label: ClassificationLabel.onTask,
    pDrift: 0.05,
  );
  Object? errorToThrow;

  @override
  Future<ClassificationResult> classify({
    required String task,
    required ActivityObservation activity,
  }) async {
    callCount++;
    if (errorToThrow != null) throw errorToThrow!;
    return nextResult;
  }
}

final class _StubJudge implements ExcuseJudge {
  int judgeCallCount = 0;
  String? lastFirstExcuse;
  String? lastProbeQuestion;
  int? lastRound;
  Uint8List? lastAudioBytes;
  bool? lastEmptyRetry;
  ExcuseVerdict nextVerdict = const ExcuseVerdict(
    transcript: 'Checking docs',
    verdict: Verdict.accept,
    repeated: false,
    replyText: 'Accepted',
  );
  Object? errorToThrow;

  @override
  Future<String> generateOpening({
    required String task,
    required ActivityObservation activity,
    required int callNumber,
    required LanguageMode language,
    required VoiceProfile voiceProfile,
    required List<ExcuseHistoryItem> history,
  }) async {
    return 'Opening #$callNumber for ${activity.displayName}';
  }

  @override
  Future<ExcuseVerdict> judgeExcuse({
    required String interactionId,
    required String task,
    required ActivityObservation activity,
    required String excuseText,
    required int round,
    required LanguageMode language,
    required VoiceProfile voiceProfile,
    required List<ExcuseHistoryItem> history,
    Uint8List? audioBytes,
    String filename = 'excuse.wav',
    bool emptyRetry = false,
    String? firstExcuse,
    String? probeQuestion,
  }) async {
    judgeCallCount++;
    lastRound = round;
    lastAudioBytes = audioBytes;
    lastEmptyRetry = emptyRetry;
    lastFirstExcuse = firstExcuse;
    lastProbeQuestion = probeQuestion;
    if (errorToThrow != null) throw errorToThrow!;
    return nextVerdict;
  }
}

void main() {
  late FakeClock clock;
  late FakeTimerScheduler scheduler;
  late FakeActivityMonitor monitor;
  late _StubClassifier classifier;
  late _StubJudge judge;
  late InMemorySessionStore store;
  late List<PendingIntervention> triggeredInterventions;
  late EchoSessionController controller;

  const config = SessionConfig(
    taskDescription: 'Study Flutter architecture',
    plannedDuration: Duration(minutes: 25),
    languageMode: LanguageMode.enIn,
    voiceProfile: VoiceProfile.defaultFallback,
  );

  void buildController({
    ActivityPlatform platform = ActivityPlatform.android,
    PermissionStatus initialPermission = PermissionStatus.granted,
    void Function(PendingIntervention intervention)? onIntervention,
    bool Function(ActivityObservation observation)? isAppExcluded,
  }) {
    clock = FakeClock(DateTime.utc(2026, 12, 26, 10, 0, 0));
    scheduler = FakeTimerScheduler(clock);
    monitor = FakeActivityMonitor(
      platform: platform,
      initialPermission: initialPermission,
      clock: clock,
    );
    classifier = _StubClassifier();
    judge = _StubJudge();
    store = InMemorySessionStore();
    triggeredInterventions = <PendingIntervention>[];
    controller = EchoSessionController(
      activityMonitor: monitor,
      classifier: classifier,
      excuseJudge: judge,
      sessionStore: store,
      clock: clock,
      scheduler: scheduler,
      isAppExcluded: isAppExcluded,
      onInterventionTriggered: onIntervention ?? triggeredInterventions.add,
    );
  }

  setUp(() => buildController());

  tearDown(() async {
    controller.dispose();
    await monitor.dispose();
  });

  test('blocks starting session when monitoring permission is denied', () async {
    controller.dispose();
    await monitor.dispose();
    buildController(initialPermission: PermissionStatus.denied);

    final started = await controller.startSession(config);
    expect(started, isFalse);
    expect(controller.state, SessionState.idle);
    expect(controller.startError, isNotNull);
    expect(await monitor.isMonitoring, isFalse);
  });

  test('debounces rapid switches and caches classification per session', () async {
    expect(await controller.startSession(config), isTrue);
    expect(controller.state, SessionState.watching);

    // Emit two rapid observations inside 1.5s debounce window.
    monitor.emitSample(identifier: 'com.app.one', displayName: 'One');
    await scheduler.elapse(const Duration(milliseconds: 500));
    monitor.emitSample(identifier: 'com.app.two', displayName: 'Two');
    await scheduler.elapse(const Duration(milliseconds: 1600));

    expect(classifier.callCount, 1);

    // Switch back to first app, then return to second app — cached result reused.
    monitor.emitSample(identifier: 'com.app.one', displayName: 'One');
    await scheduler.elapse(const Duration(milliseconds: 1600));
    expect(classifier.callCount, 2);

    monitor.emitSample(identifier: 'com.app.two', displayName: 'Two');
    await scheduler.elapse(const Duration(milliseconds: 1600));
    expect(classifier.callCount, 2);
  });

  test('on_task and unsure cancel active drift dwell timer', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.90,
    );
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(milliseconds: 1600));
    expect(controller.state, SessionState.suspect);

    // Switch to unsure activity before 20s dwell finishes.
    await scheduler.elapse(const Duration(seconds: 5));
    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.unsure,
      pDrift: 0.35,
    );
    monitor.emitSample(
      identifier: 'com.google.android.youtube',
      displayName: 'YouTube',
    );
    await scheduler.elapse(const Duration(milliseconds: 1600));
    expect(controller.state, SessionState.watching);

    // Even after 25 more seconds, no call rings.
    await scheduler.elapse(const Duration(seconds: 25));
    expect(controller.state, SessionState.watching);
    expect(controller.session!.callCount, 0);
  });

  test('drifting -> dwell -> ringing -> accept grants grace and sets cooldown', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.92,
    );
    monitor.emitSample(identifier: 'com.instagram.android', displayName: 'Instagram');
    await scheduler.elapse(const Duration(milliseconds: 1600));
    expect(controller.state, SessionState.suspect);

    await scheduler.elapse(const Duration(seconds: 20));
    expect(controller.state, SessionState.ringing);
    expect(controller.session!.callCount, 1);

    controller.answerCall();
    expect(controller.state, SessionState.listening);

    judge.nextVerdict = const ExcuseVerdict(
      transcript: 'Messaging teammate about sprint task',
      verdict: Verdict.accept,
      repeated: false,
      replyText: 'Got it, 5 minutes of grace.',
      graceSeconds: 300,
    );
    await controller.submitExcuse('Messaging teammate about sprint task');

    expect(controller.state, SessionState.grace);
    expect(controller.session!.graceRecords, hasLength(1));
    expect(controller.session!.cooldownUntil, isNotNull);

    // After 5m grace expires, state returns to watching.
    await scheduler.elapse(const Duration(minutes: 5));
    expect(controller.state, SessionState.watching);
  });

  test('probe allows exactly one follow-up with first excuse and question in context', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.90,
    );
    monitor.emitSample(identifier: 'com.reddit.app', displayName: 'Reddit');
    await scheduler.elapse(const Duration(seconds: 22));
    expect(controller.state, SessionState.ringing);

    controller.answerCall();
    judge.nextVerdict = const ExcuseVerdict(
      transcript: 'Just checking',
      verdict: Verdict.probe,
      repeated: false,
      replyText: 'Which thread relates to Flutter architecture?',
    );
    await controller.submitExcuse('Just checking');

    expect(controller.state, SessionState.probing);
    expect(controller.session!.previousExcuses, isEmpty);
    expect(controller.session!.activeInteraction!.round, 2);

    judge.nextVerdict = const ExcuseVerdict(
      transcript: 'Reading a state-management RFC thread',
      verdict: Verdict.accept,
      repeated: false,
      replyText: 'Clear enough — grace granted.',
      graceSeconds: 300,
    );
    await controller.submitExcuse('Reading a state-management RFC thread');

    expect(judge.lastRound, 2);
    expect(judge.lastFirstExcuse, 'Just checking');
    expect(judge.lastProbeQuestion, 'Which thread relates to Flutter architecture?');
    expect(controller.state, SessionState.grace);
  });

  test('reject on Windows triggers tabClose intervention after countdown', () async {
    controller.dispose();
    await monitor.dispose();
    buildController(platform: ActivityPlatform.windows);

    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.95,
    );
    monitor.emitSample(
      identifier: 'www.youtube.com',
      displayName: 'YouTube',
      title: 'Top 10 funny fails',
    );
    await scheduler.elapse(const Duration(seconds: 22));
    expect(controller.state, SessionState.ringing);

    controller.answerCall();
    judge.nextVerdict = const ExcuseVerdict(
      transcript: 'Taking a break',
      verdict: Verdict.reject,
      repeated: false,
      replyText: 'Not related to your task.',
    );
    await controller.submitExcuse('Taking a break');

    expect(controller.state, SessionState.closing);
    expect(
      controller.session!.pendingIntervention!.type,
      InterventionType.tabClose,
    );
    expect(triggeredInterventions, isEmpty);

    await scheduler.elapse(const Duration(seconds: 10));
    expect(triggeredInterventions, hasLength(1));
    expect(triggeredInterventions.single.type, InterventionType.tabClose);
    expect(controller.state, SessionState.watching);
  });

  test('emergencyStop overrides closing countdown without triggering intervention', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.90,
    );
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(seconds: 22));
    controller.answerCall();

    judge.nextVerdict = const ExcuseVerdict(
      transcript: 'Bored',
      verdict: Verdict.reject,
      repeated: false,
      replyText: 'Heading back.',
    );
    await controller.submitExcuse('Bored');
    expect(controller.state, SessionState.closing);

    await controller.emergencyStop();
    expect(controller.state, SessionState.stopped);
    expect(await monitor.isMonitoring, isFalse);

    await scheduler.elapse(const Duration(seconds: 15));
    expect(triggeredInterventions, isEmpty);
  });

  test('classifier and judge errors fail open without closing anything', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.errorToThrow = Exception('network offline');
    monitor.emitSample(identifier: 'com.unknown', displayName: 'Unknown');
    await scheduler.elapse(const Duration(seconds: 25));
    expect(controller.state, SessionState.watching);
    expect(controller.session!.warningMessage, isNotNull);

    classifier.errorToThrow = null;
    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.90,
    );
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(seconds: 22));
    expect(controller.state, SessionState.ringing);

    controller.answerCall();
    judge.errorToThrow = Exception('timeout');
    await controller.submitExcuse('Checking something');
    expect(controller.state, SessionState.grace);
    expect(triggeredInterventions, isEmpty);
  });

  test('enforces single break per session and preserves remaining time', () async {
    expect(await controller.startSession(config), isTrue);
    final originalEndsAt = controller.session!.endsAt;

    expect(await controller.takeBreak(), isTrue);
    expect(controller.state, SessionState.paused);
    expect(controller.session!.breakUsed, isTrue);

    await scheduler.elapse(const Duration(minutes: 5));
    expect(await controller.resume(), isTrue);
    expect(controller.state, SessionState.watching);
    expect(
      controller.session!.endsAt,
      originalEndsAt.add(const Duration(minutes: 5)),
    );

    // Second break is refused.
    expect(await controller.takeBreak(), isFalse);
  });

  test('collector interruption halts monitoring and requires resume', () async {
    expect(await controller.startSession(config), isTrue);
    monitor.emitError(StateError('Usage Access revoked'));
    await scheduler.elapse(const Duration(milliseconds: 50));

    expect(controller.state, SessionState.interrupted);
    expect(await monitor.isMonitoring, isFalse);

    monitor.setPermissionStatus(PermissionStatus.denied);
    expect(await controller.resume(), isFalse);
    expect(controller.state, SessionState.interrupted);

    monitor.setPermissionStatus(PermissionStatus.granted);
    expect(await controller.resume(), isTrue);
    expect(controller.state, SessionState.watching);
  });

  test('completes session on planned duration and stores recap', () async {
    expect(await controller.startSession(config), isTrue);
    await scheduler.elapse(const Duration(minutes: 25));

    expect(controller.state, SessionState.completed);
    expect(await monitor.isMonitoring, isFalse);
    expect(controller.lastRecap, isNotNull);

    final recaps = await store.loadRecaps();
    expect(recaps, hasLength(1));
    expect(recaps.single.taskDescription, config.taskDescription);
  });

  test('skips classification for approved protected apps and tracks paused time', () async {
    controller.dispose();
    await monitor.dispose();
    buildController(
      isAppExcluded: (obs) => obs.identifier == 'com.example.bank',
    );

    expect(await controller.startSession(config), isTrue);
    monitor.emitSample(identifier: 'com.example.bank', displayName: 'Bank');
    await scheduler.elapse(const Duration(seconds: 25));
    expect(classifier.callCount, 0);
    expect(controller.state, SessionState.watching);

    await controller.pause();
    await scheduler.elapse(const Duration(minutes: 4));
    expect(await controller.resume(), isTrue);
    expect(
      controller.session!.counters.totalPausedDuration,
      const Duration(minutes: 4),
    );
    await controller.endSession();
    expect(controller.lastRecap!.totalPausedDuration, const Duration(minutes: 4));
  });

  test('Android rejected modal requires 3 consecutive × taps and resets on pause/timeout', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.92,
    );
    monitor.emitSample(identifier: 'com.instagram.android', displayName: 'Instagram');
    await scheduler.elapse(const Duration(seconds: 22));
    expect(controller.state, SessionState.ringing);

    controller.answerCall();
    judge.nextVerdict = const ExcuseVerdict(
      transcript: 'Just scrolling',
      verdict: Verdict.reject,
      repeated: false,
      replyText: 'No good reason found.',
    );
    await controller.submitExcuse('Just scrolling');
    expect(controller.state, SessionState.closing);

    // Unlike Windows tabClose, Android modal stays open past 10s.
    await scheduler.elapse(const Duration(seconds: 15));
    expect(controller.state, SessionState.closing);

    // Two taps followed by >4s pause resets the streak back to 0.
    expect(controller.tapCloseRejectedModal(), isFalse);
    expect(controller.tapCloseRejectedModal(), isFalse);
    expect(controller.rejectCloseTapCount, 2);
    await scheduler.elapse(const Duration(seconds: 5));
    expect(controller.rejectCloseTapCount, 0);
    expect(controller.state, SessionState.closing);

    // Three taps interrupted by resetRejectCloseTaps also fails to dismiss.
    expect(controller.tapCloseRejectedModal(), isFalse);
    controller.resetRejectCloseTaps();
    expect(controller.rejectCloseTapCount, 0);

    // Three consecutive taps dismiss cleanly back to watching.
    expect(controller.tapCloseRejectedModal(), isFalse);
    expect(controller.tapCloseRejectedModal(), isFalse);
    expect(controller.tapCloseRejectedModal(), isTrue);
    expect(controller.state, SessionState.watching);
    expect(controller.rejectCloseTapCount, 0);
  });

  test('submits in-memory audio excuse and retries with emptyRetry after needsRepeat', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.90,
    );
    monitor.emitSample(identifier: 'com.instagram.android', displayName: 'Instagram');
    await scheduler.elapse(const Duration(seconds: 22));
    controller.answerCall();

    final wav = Uint8List.fromList(List<int>.filled(64, 1));
    judge.nextVerdict = const ExcuseVerdict(
      transcript: '',
      verdict: Verdict.probe,
      repeated: false,
      needsRepeat: true,
      replyText: "Didn't catch that — mind saying it again?",
    );
    await controller.submitAudioExcuse(wav);

    expect(judge.lastAudioBytes, wav);
    expect(judge.lastEmptyRetry, isFalse);
    expect(controller.state, SessionState.probing);
    expect(controller.session!.activeInteraction!.needsRepeat, isTrue);

    judge.nextVerdict = const ExcuseVerdict(
      transcript: 'Checking a work message',
      verdict: Verdict.accept,
      repeated: false,
      replyText: 'Accepted.',
    );
    await controller.submitAudioExcuse(wav);
    expect(judge.lastEmptyRetry, isTrue);
    expect(controller.state, SessionState.grace);
  });
}
