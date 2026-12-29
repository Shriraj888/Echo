import 'dart:async';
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
import 'package:echo/presentation/windows/components/echo_celebration_view.dart';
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
  Completer<String>? openingCompleter;

  @override
  Future<String> generateOpening({
    required String task,
    required ActivityObservation activity,
    required int callNumber,
    required LanguageMode language,
    required VoiceProfile voiceProfile,
    required List<ExcuseHistoryItem> history,
  }) async {
    if (openingCompleter != null) return openingCompleter!.future;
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
    // Judge fail-open must NOT grant 5m grace, consume call cap, or pollute history.
    expect(controller.state, SessionState.watching);
    expect(controller.session!.graceRecords, isEmpty);
    expect(controller.session!.previousExcuses, isEmpty);
    expect(controller.session!.callCount, 0);
    expect(controller.session!.warningMessage, isNotNull);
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

  test('pause is ignored during active calls and closing countdown', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.92,
    );
    monitor.emitSample(identifier: 'com.instagram.android', displayName: 'Instagram');
    await scheduler.elapse(const Duration(seconds: 22));
    expect(controller.state, SessionState.ringing);
    expect(controller.session!.callCount, 1);

    await controller.pause();
    expect(controller.state, SessionState.ringing);
    expect(controller.session!.counters.pauseCount, 0);

    controller.answerCall();
    judge.nextVerdict = const ExcuseVerdict(
      transcript: 'Just bored',
      verdict: Verdict.reject,
      repeated: false,
      replyText: 'Stay focused.',
    );
    await controller.submitExcuse('Just bored');
    expect(controller.state, SessionState.closing);

    await controller.pause();
    expect(controller.state, SessionState.closing);
  });

  test('ending a session while paused credits elapsed paused duration', () async {
    expect(await controller.startSession(config), isTrue);
    await controller.pause();
    await scheduler.elapse(const Duration(minutes: 3));
    await controller.endSession();
    expect(controller.lastRecap!.totalPausedDuration, const Duration(minutes: 3));
  });

  test('website and browser grace keys are scoped by channel or title', () {
    final t0 = DateTime.utc(2026, 12, 27, 10, 0, 0);
    final tutorial = ActivityObservation(
      eventId: 'e1',
      observedAt: t0,
      platform: ActivityPlatform.windows,
      kind: ActivityKind.website,
      identifier: 'youtube.com',
      displayName: 'youtube.com',
      title: 'Flutter BLoC Course',
      channel: 'Flutter Official',
      source: ActivitySource.chromeExtension,
      granularity: ActivityGranularity.tab,
    );
    final shorts = tutorial.copyWith(
      eventId: 'e2',
      title: 'Funny Cat Shorts',
      channel: 'Random Memes',
    );
    expect(tutorial.graceKey, isNot(shorts.graceKey));

    final bareChrome = ActivityObservation(
      eventId: 'e3',
      observedAt: t0,
      platform: ActivityPlatform.windows,
      kind: ActivityKind.application,
      identifier: 'chrome.exe',
      displayName: 'Google Chrome',
      source: ActivitySource.win32Window,
      granularity: ActivityGranularity.application,
    );
    expect(bareChrome.isBlanketBrowserGraceBlocked, isTrue);

    // Unread notification counter prefixes must not change classificationKey.
    final discord1 = bareChrome.copyWith(
      eventId: 'e4',
      identifier: 'discord.exe',
      displayName: 'Discord',
      title: '(1) Discord',
    );
    final discord2 = discord1.copyWith(eventId: 'e5', title: '(4) Discord');
    expect(discord1.classificationKey, discord2.classificationKey);
  });

  test('sticky dwell preserves elapsed time across brief alt-tabs', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.92,
    );
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(milliseconds: 1600));
    expect(controller.state, SessionState.suspect);

    // Stay on drifting app for 15s, briefly flash away for 1s, then return.
    await scheduler.elapse(const Duration(seconds: 15));
    monitor.emitSample(identifier: 'com.editor', displayName: 'Editor');
    await scheduler.elapse(const Duration(seconds: 1));
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    // Only ~5s remain (plus 1.5s debounce), NOT a fresh 20s dwell.
    await scheduler.elapse(const Duration(seconds: 8));
    expect(controller.state, SessionState.ringing);
  });

  test('classification cache expires after TTL and second empty retry rejects', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.onTask,
      pDrift: 0.05,
    );
    monitor.emitSample(identifier: 'com.app.docs', displayName: 'Docs');
    await scheduler.elapse(const Duration(seconds: 2));
    expect(classifier.callCount, 1);

    // After 3m (> 2m TTL), re-entering the same app calls classifier again.
    await scheduler.elapse(const Duration(minutes: 3));
    monitor.emitSample(identifier: 'com.app.other', displayName: 'Other');
    await scheduler.elapse(const Duration(seconds: 2));
    monitor.emitSample(identifier: 'com.app.docs', displayName: 'Docs');
    await scheduler.elapse(const Duration(seconds: 2));
    expect(classifier.callCount, 3);

    // Two consecutive needsRepeat results reject into closing instead of looping.
    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.95,
    );
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(seconds: 22));
    controller.answerCall();
    final wav = Uint8List.fromList(List<int>.filled(64, 1));
    judge.nextVerdict = const ExcuseVerdict(
      transcript: '',
      verdict: Verdict.probe,
      repeated: false,
      needsRepeat: true,
      replyText: 'Say again?',
    );
    await controller.submitAudioExcuse(wav);
    expect(controller.state, SessionState.probing);
    await controller.submitAudioExcuse(wav);
    expect(controller.state, SessionState.closing);
  });

  test('answer timeout on round 1 or 2 enforces closing and cooldown', () async {
    expect(await controller.startSession(config), isTrue);
    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.95,
    );
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(seconds: 22));
    controller.answerCall();
    await scheduler.elapse(const Duration(seconds: 91));
    expect(controller.state, SessionState.closing);
    expect(controller.session!.cooldownUntil, isNotNull);
    expect(controller.session!.previousExcuses.last.text, '(no answer)');
  });

  test('3 consecutive judge fail-opens escalate cooldown from 30s to 5m', () async {
    expect(await controller.startSession(config), isTrue);
    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.95,
    );
    judge.errorToThrow = Exception('timeout');

    for (var i = 0; i < 3; i++) {
      monitor.emitSample(identifier: 'com.game', displayName: 'Game');
      await scheduler.elapse(const Duration(seconds: 22));
      expect(controller.state, SessionState.ringing);
      controller.answerCall();
      await controller.submitExcuse('Working');
      expect(controller.state, SessionState.watching);
      if (i < 2) {
        // First 2 fail-opens use 30s cooldown.
        await scheduler.elapse(const Duration(seconds: 31));
      }
    }

    // 3rd fail-open uses 5m cooldown so repeated judge outages don't spam calls.
    await scheduler.elapse(const Duration(seconds: 35));
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(seconds: 25));
    expect(controller.state, SessionState.watching);

    // Still on cooldown at 4m 50s, then auto-recheck + 20s dwell rings after 5m.
    await scheduler.elapse(const Duration(minutes: 3, seconds: 50));
    expect(controller.state, SessionState.watching);
    await scheduler.elapse(const Duration(seconds: 35));
    expect(controller.state, SessionState.ringing);
  });

  test('pause and interruption freeze clocks and keep elapsed + remaining == planned', () async {
    expect(await controller.startSession(config), isTrue); // 25m
    await scheduler.elapse(const Duration(minutes: 5));
    expect(controller.elapsedAt(), const Duration(minutes: 5));
    expect(controller.remainingAt(), const Duration(minutes: 20));

    // Pause for 4m: clocks stay frozen at 5m elapsed / 20m remaining.
    await controller.pause();
    await scheduler.elapse(const Duration(minutes: 4));
    expect(controller.elapsedAt(), const Duration(minutes: 5));
    expect(controller.remainingAt(), const Duration(minutes: 20));

    // Revoke permission before resume -> paused time is banked, not dropped.
    monitor.setPermissionStatus(PermissionStatus.denied);
    expect(await controller.resume(), isFalse);
    expect(controller.state, SessionState.interrupted);
    await scheduler.elapse(const Duration(minutes: 2));
    expect(controller.elapsedAt(), const Duration(minutes: 5));
    expect(controller.remainingAt(), const Duration(minutes: 20));

    // Restore permission & resume -> finishes after remaining 20m active focus.
    monitor.setPermissionStatus(PermissionStatus.granted);
    expect(await controller.resume(), isTrue);
    expect(controller.session!.counters.totalPausedDuration, const Duration(minutes: 4));
    expect(controller.session!.counters.totalInterruption, const Duration(minutes: 2));

    await scheduler.elapse(const Duration(minutes: 20));
    expect(controller.state, SessionState.completed);
    expect(controller.lastRecap!.actualDuration, const Duration(minutes: 25));
    expect(controller.lastRecap!.totalPausedDuration, const Duration(minutes: 4));
    expect(controller.lastRecap!.interruptionDuration, const Duration(minutes: 2));
  });

  test('ending a session while interrupted credits elapsed interruption duration', () async {
    expect(await controller.startSession(config), isTrue);
    await scheduler.elapse(const Duration(minutes: 6));
    await controller.reportCollectorInterruption('lost access');
    await scheduler.elapse(const Duration(minutes: 3));
    await controller.endSession();
    expect(controller.lastRecap!.interruptionDuration, const Duration(minutes: 3));
    expect(controller.lastRecap!.actualDuration, const Duration(minutes: 6));
  });

  test('dismissCall exits listening to watching with cooldown', () async {
    expect(await controller.startSession(config), isTrue);
    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.92,
    );
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(seconds: 22));
    controller.answerCall();
    expect(controller.state, SessionState.listening);

    controller.dismissCall();
    expect(controller.state, SessionState.watching);
    expect(controller.session!.activeInteraction, isNull);
    expect(controller.session!.cooldownUntil, isNotNull);

    // Must not later time out into closing.
    await scheduler.elapse(const Duration(seconds: 95));
    expect(controller.state, isNot(SessionState.closing));
  });

  test('pause and takeBreak are ignored during preparing state', () async {
    final startFuture = controller.startSession(config);
    expect(controller.state, SessionState.preparing);

    await controller.pause();
    expect(await controller.takeBreak(), isFalse);
    expect(await startFuture, isTrue);
    expect(controller.state, SessionState.watching);
    expect(controller.session!.breakUsed, isFalse);
    expect(controller.session!.counters.pauseCount, 0);
  });

  test('notifySystemLocked cancels active suspect dwell timer', () async {
    expect(await controller.startSession(config), isTrue);
    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.95,
    );
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(seconds: 2));
    expect(controller.state, SessionState.suspect);

    controller.notifySystemLocked(true);
    expect(controller.state, SessionState.watching);

    await scheduler.elapse(const Duration(seconds: 25));
    expect(controller.state, SessionState.watching);
    expect(controller.session!.callCount, 0);
  });

  test('switching away during generateOpening cancels stale call without freezing classifier', () async {
    expect(await controller.startSession(config), isTrue);
    final pendingOpening = Completer<String>();
    judge.openingCompleter = pendingOpening;

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.95,
    );
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(seconds: 22));
    expect(controller.state, SessionState.suspect);

    final callsBeforeSwitch = classifier.callCount;
    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.onTask,
      pDrift: 0.05,
    );
    monitor.emitSample(identifier: 'com.editor', displayName: 'Editor');
    await scheduler.elapse(const Duration(seconds: 2));
    expect(classifier.callCount, greaterThan(callsBeforeSwitch));
    expect(controller.state, SessionState.watching);

    pendingOpening.complete('Stale opening for Game');
    await Future<void>.delayed(Duration.zero);
    expect(controller.state, SessionState.watching);
    expect(controller.session!.callCount, 0);
  });

  test('elapsedAt and remainingAt freeze while paused and stay synced on resume', () async {
    expect(await controller.startSession(config), isTrue);

    await scheduler.elapse(const Duration(minutes: 5));
    expect(controller.elapsedAt(), const Duration(minutes: 5));
    expect(controller.remainingAt(), const Duration(minutes: 20));

    await controller.pause();
    expect(controller.state, SessionState.paused);

    // Time passes while paused — displayed elapsed & remaining stay frozen.
    await scheduler.elapse(const Duration(minutes: 3));
    expect(controller.elapsedAt(), const Duration(minutes: 5));
    expect(controller.remainingAt(), const Duration(minutes: 20));

    expect(await controller.resume(), isTrue);
    expect(controller.elapsedAt(), const Duration(minutes: 5));
    expect(controller.remainingAt(), const Duration(minutes: 20));

    await scheduler.elapse(const Duration(minutes: 2));
    expect(controller.elapsedAt(), const Duration(minutes: 7));
    expect(controller.remainingAt(), const Duration(minutes: 18));
    expect(
      controller.elapsedAt() + controller.remainingAt(),
      config.plannedDuration,
    );
  });

  test('records live Prism driftSamples on classification', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.unsure,
      pDrift: 0.38,
    );
    monitor.emitSample(
      identifier: 'com.docs',
      displayName: 'Python Docs',
      title: 'Welcome to Python.org',
    );
    await scheduler.elapse(const Duration(seconds: 2));

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.88,
    );
    monitor.emitSample(identifier: 'com.game', displayName: 'Game');
    await scheduler.elapse(const Duration(seconds: 2));

    final samples = controller.session!.driftSamples;
    expect(samples, hasLength(2));
    expect(samples.first.pDrift, closeTo(0.38, 0.001));
    expect(samples.first.label, ClassificationLabel.unsure);
    expect(samples.first.activityLabel, 'Python Docs');
    expect(samples.last.pDrift, closeTo(0.88, 0.001));
    expect(samples.last.label, ClassificationLabel.drifting);
  });

  test('triggers Call 2 automatically after warning dismissal and cooldown without app switch', () async {
    expect(await controller.startSession(config), isTrue);

    classifier.nextResult = const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.92,
    );
    monitor.emitSample(identifier: 'com.instagram.android', displayName: 'Instagram');
    await scheduler.elapse(const Duration(seconds: 22));
    expect(controller.state, SessionState.ringing);
    expect(controller.session!.callCount, 1);

    controller.answerCall();
    judge.nextVerdict = const ExcuseVerdict(
      transcript: 'Scrolling',
      verdict: Verdict.reject,
      repeated: false,
      replyText: 'Stay focused.',
    );
    await controller.submitExcuse('Scrolling');
    expect(controller.state, SessionState.closing);

    controller.dismissAfterReject();
    expect(controller.state, SessionState.watching);

    // Stay on Instagram through the 1-minute cooldown + 20s dwell -> Call 2 fires.
    await scheduler.elapse(const Duration(minutes: 1, seconds: 25));
    expect(controller.state, SessionState.ringing);
    expect(controller.session!.callCount, 2);
  });

  test('stopped 5s session with 0 signals computes 0% focus and excludes paused duration', () async {
    expect(await controller.startSession(config), isTrue);
    await scheduler.elapse(const Duration(seconds: 5));
    await controller.pause();
    await scheduler.elapse(const Duration(minutes: 4));
    await controller.endSession();

    final recap = controller.lastRecap!;
    expect(recap.actualDuration, const Duration(seconds: 5));
    expect(computeEchoRecapPresentation(recap).focusPct, 0);
  });
}
