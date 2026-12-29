import 'package:echo/data/storage/shared_preferences_session_store.dart';
import 'package:echo/data/storage/shared_preferences_settings_store.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/domain/models/excuse_verdict.dart';
import 'package:echo/domain/models/language_mode.dart';
import 'package:echo/domain/models/session.dart';
import 'package:echo/domain/models/user_settings.dart';
import 'package:echo/domain/models/voice_profile.dart';
import 'package:echo/domain/services/echo_session_controller.dart';
import 'package:echo/data/mock/mock_ai_services.dart';
import 'package:echo/platform/fake/fake_activity_monitor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_clock.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final startedAt = DateTime.utc(2026, 12, 26, 10, 0, 0);

  SessionRecap sampleRecap(String id, {String task = 'Deep work'}) {
    return SessionRecap(
      sessionId: id,
      taskDescription: task,
      startedAt: startedAt,
      endedAt: startedAt.add(const Duration(minutes: 25)),
      plannedDuration: const Duration(minutes: 25),
      actualDuration: const Duration(minutes: 25),
      endState: SessionState.completed,
      promptCount: 1,
      onTaskObservations: 4,
      unsureObservations: 1,
      driftingObservations: 1,
      acceptedCount: 1,
      probedCount: 0,
      rejectedCount: 0,
      totalGraceGranted: const Duration(minutes: 5),
      pauseCount: 0,
      breakUsed: false,
      interruptionDuration: Duration.zero,
      summaryMessage: 'Session complete with 1 check-in.',
    );
  }

  group('SharedPreferencesSettingsStore', () {
    test('round-trips settings across store instances and clears cleanly', () async {
      final writer = SharedPreferencesSettingsStore();
      const saved = UserSettings(
        defaultDurationMinutes: 50,
        languageMode: LanguageMode.hinglish,
        voiceProfile: VoiceProfile(
          source: VoiceSource.bulbul,
          language: LanguageMode.hinglish,
          speakerId: 'priya',
          displayName: 'Priya',
        ),
        backendBaseUrl: 'http://10.0.2.2:8787',
        retainHistory: false,
        microphoneEnabled: false,
        onboardingCompleted: true,
        developerMode: true,
      );
      await writer.save(saved);

      final reader = SharedPreferencesSettingsStore();
      final loaded = await reader.load();
      expect(loaded.defaultDurationMinutes, 50);
      expect(loaded.languageMode, LanguageMode.hinglish);
      expect(loaded.voiceProfile.speakerId, 'priya');
      expect(loaded.backendBaseUrl, 'http://10.0.2.2:8787');
      expect(loaded.retainHistory, isFalse);
      expect(loaded.microphoneEnabled, isFalse);
      expect(loaded.onboardingCompleted, isTrue);
      expect(loaded.developerMode, isTrue);

      await reader.clear();
      final reset = await SharedPreferencesSettingsStore().load();
      expect(reset.defaultDurationMinutes, 25);
      expect(reset.languageMode, LanguageMode.enIn);
      expect(reset.backendBaseUrl, 'https://backend-echo-2z00.onrender.com');
      expect(reset.onboardingCompleted, isFalse);
      expect(reset.developerMode, isFalse);
    });

    test('falls back to defaults on corrupt or wrong-typed JSON', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesSettingsStore.settingsKey: '{not valid json',
      });
      final loaded = await SharedPreferencesSettingsStore().load();
      expect(loaded.defaultDurationMinutes, 25);
      expect(loaded.languageMode, LanguageMode.enIn);

      SharedPreferences.setMockInitialValues({
        SharedPreferencesSettingsStore.settingsKey:
            '{"defaultDurationMinutes":"25"}',
      });
      final typedFallback = await SharedPreferencesSettingsStore().load();
      expect(typedFallback.defaultDurationMinutes, 25);
      expect(typedFallback.languageMode, LanguageMode.enIn);
    });

    test('serializes concurrent save and clear calls in FIFO order', () async {
      final store = SharedPreferencesSettingsStore();
      final saveFuture = store.save(
        const UserSettings(defaultDurationMinutes: 75),
      );
      final clearFuture = store.clear();
      await Future.wait([saveFuture, clearFuture]);

      final loaded = await store.load();
      expect(loaded.defaultDurationMinutes, 25);
    });
  });

  group('SharedPreferencesSessionStore', () {
    test('persists recaps newest-first, caps length, and respects retainHistory', () async {
      final store = SharedPreferencesSessionStore(maxRecaps: 2);
      await store.saveRecap(sampleRecap('s1', task: 'First'));
      await store.saveRecap(sampleRecap('s2', task: 'Second'));
      await store.saveRecap(sampleRecap('s3', task: 'Third'));

      final reloaded = await SharedPreferencesSessionStore().loadRecaps();
      expect(reloaded.map((r) => r.sessionId).toList(), ['s3', 's2']);

      final noRetainStore = SharedPreferencesSessionStore(
        shouldPersistRecaps: () => false,
      );
      await noRetainStore.saveRecap(sampleRecap('s4', task: 'Should skip'));
      final afterSkip = await SharedPreferencesSessionStore().loadRecaps();
      expect(afterSkip.map((r) => r.sessionId).toList(), ['s3', 's2']);

      await store.clearRecaps();
      expect(await SharedPreferencesSessionStore().loadRecaps(), isEmpty);
    });

    test('ignores corrupt and wrong-typed recap/recovery JSON gracefully', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesSessionStore.recapsKey: 'corrupt',
        SharedPreferencesSessionStore.activeSessionKey: '[]',
      });
      final store = SharedPreferencesSessionStore();
      expect(await store.loadRecaps(), isEmpty);
      expect(await store.loadActiveSession(), isNull);

      SharedPreferences.setMockInitialValues({
        SharedPreferencesSessionStore.recapsKey: '[{"sessionId":123}]',
        SharedPreferencesSessionStore.activeSessionKey: '{"sessionId":123}',
      });
      expect(await store.loadRecaps(), isEmpty);
      expect(await store.loadActiveSession(), isNull);
    });

    test('restores active session after restart in interrupted state without monitoring', () async {
      final session = Session(
        sessionId: 'recovered_1',
        taskDescription: 'Finish persistence layer',
        startedAt: startedAt,
        plannedDuration: const Duration(minutes: 25),
        endsAt: startedAt.add(const Duration(minutes: 25)),
        languageMode: LanguageMode.enIn,
        voiceProfile: VoiceProfile.defaultFallback,
        state: SessionState.watching,
        lastTransitionAt: startedAt.add(const Duration(minutes: 3)),
        callCount: 1,
        breakUsed: true,
        graceRecords: [
          GraceRecord(
            graceKey: 'app:com.example.docs',
            displayName: 'Docs',
            grantedAt: startedAt.add(const Duration(minutes: 2)),
            expiresAt: startedAt.add(const Duration(minutes: 7)),
          ),
        ],
        previousExcuses: [
          ExcuseHistoryItem(
            at: startedAt.add(const Duration(minutes: 2)),
            text: 'Checking API docs',
            hostOrIdentifier: 'com.example.docs',
            verdict: Verdict.accept,
          ),
        ],
        counters: const SessionCounters(onTaskCount: 5, acceptedCount: 1),
      );

      final store = SharedPreferencesSessionStore();
      await store.saveActiveSession(session);

      final clock = FakeClock(startedAt.add(const Duration(minutes: 10)));
      final scheduler = FakeTimerScheduler(clock);
      final monitor = FakeActivityMonitor(
        platform: ActivityPlatform.android,
        clock: clock,
      );
      final controller = EchoSessionController(
        activityMonitor: monitor,
        classifier: const MockActivityClassifier(),
        excuseJudge: const MockExcuseJudge(),
        sessionStore: SharedPreferencesSessionStore(),
        clock: clock,
        scheduler: scheduler,
      );
      addTearDown(() async {
        controller.dispose();
        await monitor.dispose();
      });

      await controller.restoreInterruptedSession();

      expect(controller.state, SessionState.interrupted);
      expect(await monitor.isMonitoring, isFalse);
      expect(controller.session!.sessionId, 'recovered_1');
      expect(controller.session!.taskDescription, 'Finish persistence layer');
      expect(controller.session!.callCount, 1);
      expect(controller.session!.breakUsed, isTrue);
      expect(controller.session!.graceRecords, hasLength(1));
      expect(controller.session!.previousExcuses, hasLength(1));
      expect(controller.session!.interruptionReason, isNotNull);
    });
  });
}
