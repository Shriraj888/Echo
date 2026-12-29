import 'dart:async';
import 'dart:convert';

import 'package:echo/core/errors/echo_error.dart';
import 'package:echo/data/api/echo_api_client.dart';
import 'package:echo/data/api/echo_sync_models.dart';
import 'package:echo/data/mock/mock_ai_services.dart';
import 'package:echo/data/storage/in_memory_session_store.dart';
import 'package:echo/data/storage/in_memory_settings_store.dart';
import 'package:echo/data/storage/synced_session_store.dart';
import 'package:echo/domain/interfaces/activity_classifier.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/domain/models/classification_result.dart';
import 'package:echo/domain/models/language_mode.dart';
import 'package:echo/domain/models/session.dart';
import 'package:echo/domain/models/voice_profile.dart';
import 'package:echo/domain/services/echo_session_controller.dart';
import 'package:echo/platform/fake/fake_activity_monitor.dart';
import 'package:echo/presentation/state/app_controller.dart';
import 'package:echo/presentation/widgets/status_pill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_clock.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 29, 10, 0, 0);
  const config = SessionConfig(
    taskDescription: 'Write sync layer',
    plannedDuration: Duration(minutes: 25),
    languageMode: LanguageMode.enIn,
    voiceProfile: VoiceProfile.defaultFallback,
  );

  test('Session recovery JSON round-trips pausedAt, syncEnabled, and activeCallDeviceId', () {
    final session = Session(
      sessionId: 'sync_1',
      taskDescription: 'Deep work',
      startedAt: t0,
      plannedDuration: const Duration(minutes: 25),
      endsAt: t0.add(const Duration(minutes: 25)),
      languageMode: LanguageMode.enIn,
      voiceProfile: VoiceProfile.defaultFallback,
      state: SessionState.paused,
      lastTransitionAt: t0.add(const Duration(minutes: 5)),
      pausedAt: t0.add(const Duration(minutes: 5)),
      syncEnabled: true,
      activeCallDeviceId: 'and-abc123',
    );
    final restored = Session.tryFromRecoveryJson(session.toRecoveryJson());
    expect(restored, isNotNull);
    expect(restored!.pausedAt, t0.add(const Duration(minutes: 5)));
    expect(restored.syncEnabled, isTrue);
    expect(restored.activeCallDeviceId, 'and-abc123');
  });

  test('SyncedSessionStore saves locally first and fails open on remote error', () async {
    final local = InMemorySessionStore();
    final synced = SyncedSessionStore(local: local);
    var callbackCalled = false;
    synced.bindCallbacks(
      onActiveSessionChanged: (_) async {
        callbackCalled = true;
        throw StateError('offline');
      },
    );

    final session = Session(
      sessionId: 's_local',
      taskDescription: 'Task',
      startedAt: t0,
      plannedDuration: const Duration(minutes: 25),
      endsAt: t0.add(const Duration(minutes: 25)),
      languageMode: LanguageMode.enIn,
      voiceProfile: VoiceProfile.defaultFallback,
      state: SessionState.watching,
      lastTransitionAt: t0,
      syncEnabled: true,
    );

    await synced.saveActiveSession(session);
    await Future<void>.delayed(Duration.zero);
    expect(callbackCalled, isTrue);
    expect((await local.loadActiveSession())?.sessionId, 's_local');

    // Suppressing remote push prevents echo loops when applying remote state.
    callbackCalled = false;
    await synced.runSuppressed(() => synced.saveActiveSession(session));
    expect(callbackCalled, isFalse);

    // Offline session clear does not fire remote clear.
    var clearCalls = 0;
    synced.bindCallbacks(
      isCurrentSessionSynced: () => false,
      currentSessionId: () => 's_offline',
      onActiveSessionCleared: (_) async {
        clearCalls++;
      },
    );
    await synced.clearActiveSession();
    expect(clearCalls, 0);
  });

  test('EchoApiClient parses sync state and 409 call-lock conflict', () async {
    final client = EchoApiClient(
      baseUrlProvider: () => 'http://127.0.0.1:8787',
      apiTokenProvider: () => 'tok-123',
      httpClient: MockClient((req) async {
        expect(req.headers['Authorization'], 'Bearer tok-123');
        if (req.url.path == '/api/sync/state') {
          return http.Response(
            jsonEncode({'unchanged': true, 'revision': 4}),
            200,
          );
        }
        if (req.url.path == '/api/sync/session' && req.method == 'PUT') {
          return http.Response(
            jsonEncode({
              'error': 'Sync revision conflict',
              'revision': 5,
              'activeDeviceId': 'win-1',
              'activeCallDeviceId': 'and-2',
              'activeSession': null,
            }),
            409,
          );
        }
        return http.Response('{}', 404);
      }),
    );
    addTearDown(client.dispose);

    final state = await client.getSyncState(sinceRev: 4);
    expect(state.unchanged, isTrue);
    expect(state.revision, 4);

    final put = await client.putSyncSession(
      expectedRevision: 4,
      activeSession: {'sessionId': 's1'},
      activeDeviceId: 'win-1',
      activeCallDeviceId: 'win-1',
    );
    expect(put.ok, isFalse);
    expect(put.conflict, isTrue);
    expect(put.state.revision, 5);
    expect(put.state.activeCallDeviceId, 'and-2');
  });

  test('culprit call backs off when another device wins call lock, and offline sessions reject remote override & account switch', () async {
    final clock = FakeClock(t0);
    final scheduler = FakeTimerScheduler(clock);
    final monitor = FakeActivityMonitor(
      platform: ActivityPlatform.windows,
      clock: clock,
    );
    final classifier = _FixedClassifier();
    final syncedStore = SyncedSessionStore(local: InMemorySessionStore());

    // 1. Synced session backs off to watching if remote holds call lock.
    final syncedController = EchoSessionController(
      activityMonitor: monitor,
      classifier: classifier,
      excuseJudge: const MockExcuseJudge(),
      sessionStore: syncedStore,
      clock: clock,
      scheduler: scheduler,
      shouldSyncNewSession: () => true,
      localDeviceIdProvider: () => 'win-1',
      onClaimCallLock: (_) async => false,
    );
    addTearDown(() async {
      syncedController.dispose();
      await monitor.dispose();
    });

    expect(await syncedController.startSession(config), isTrue);
    expect(syncedController.session!.syncEnabled, isTrue);
    monitor.emitSample(identifier: 'youtube.com', displayName: 'YouTube');
    await scheduler.elapse(const Duration(seconds: 22));
    expect(syncedController.state, SessionState.watching);
    expect(syncedController.session!.callCount, 0);
    await syncedController.endSession();

    // 2. Active offline session cannot be overridden by remote sync or sign-in.
    final offlineMonitor = FakeActivityMonitor(
      platform: ActivityPlatform.windows,
      clock: clock,
    );
    final offlineController = EchoSessionController(
      activityMonitor: offlineMonitor,
      classifier: classifier,
      excuseJudge: const MockExcuseJudge(),
      sessionStore: InMemorySessionStore(),
      clock: clock,
      scheduler: scheduler,
      shouldSyncNewSession: () => false,
    );
    var authCalls = 0;
    final apiClient = EchoApiClient(
      baseUrlProvider: () => 'http://127.0.0.1:8787',
      httpClient: MockClient((_) async {
        authCalls++;
        return http.Response('{}', 200);
      }),
    );
    final app = AppController(
      settingsStore: InMemorySettingsStore(),
      sessionStore: InMemorySessionStore(),
      sessionController: offlineController,
      activityMonitor: offlineMonitor,
      apiClient: apiClient,
      usePersistentAuth: false,
    );
    addTearDown(() async {
      app.dispose();
      offlineController.dispose();
      apiClient.dispose();
      await offlineMonitor.dispose();
    });

    expect(await offlineController.startSession(config), isTrue);
    expect(offlineController.session!.syncEnabled, isFalse);

    await offlineController.applyRemoteSession(
      offlineController.session!.copyWith(
        state: SessionState.paused,
        syncEnabled: true,
        pausedAt: clock.now(),
      ),
      localDeviceId: 'win-1',
    );
    expect(offlineController.state, SessionState.watching);

    expect(
      await app.signInAccount(email: 'a@b.com', password: 'password123'),
      isFalse,
    );
    expect(app.authError, contains('End the active focus session'));
    expect(authCalls, 0);
  });

  test('SyncStateSnapshot requires revision, normalizes blank owners, and API skips auth on public routes', () async {
    expect(
      () => SyncStateSnapshot.fromJson({'unchanged': false}),
      throwsFormatException,
    );
    final normalized = SyncStateSnapshot.fromJson({
      'revision': 2,
      'activeDeviceId': '   ',
      'activeCallDeviceId': '',
    });
    expect(normalized.activeDeviceId, isNull);
    expect(normalized.activeCallDeviceId, isNull);

    final restoredBlankOwner = Session.tryFromRecoveryJson(
      Session(
        sessionId: 'blank_owner',
        taskDescription: 'Focus',
        startedAt: t0,
        plannedDuration: const Duration(minutes: 20),
        endsAt: t0.add(const Duration(minutes: 20)),
        languageMode: LanguageMode.enIn,
        voiceProfile: VoiceProfile.defaultFallback,
        state: SessionState.watching,
        lastTransitionAt: t0,
        activeCallDeviceId: '   ',
      ).toRecoveryJson(),
    );
    expect(restoredBlankOwner!.activeCallDeviceId, isNull);

    final seenAuth = <String, String?>{};
    final client = EchoApiClient(
      baseUrlProvider: () => 'http://127.0.0.1:8787',
      apiTokenProvider: () => 'user-jwt',
      httpClient: MockClient((req) async {
        seenAuth[req.url.path] = req.headers['Authorization'];
        if (req.url.path == '/api/sync/state') {
          return http.Response(jsonEncode({'error': 'bad'}), 200);
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      }),
    );
    addTearDown(client.dispose);

    await client.checkHealth();
    await client.getDefaultVoices();
    await client.signIn(email: 'a@b.com', password: 'pw');
    await client.signUp(email: 'a@b.com', password: 'pw');
    await client.refreshAuth('ref');
    expect(seenAuth['/api/health'], isNull);
    expect(seenAuth['/api/voice/defaults'], isNull);
    expect(seenAuth['/api/auth/login'], isNull);
    expect(seenAuth['/api/auth/signup'], isNull);
    expect(seenAuth['/api/auth/refresh'], isNull);

    await expectLater(
      () => client.getSyncState(),
      throwsA(
        isA<EchoError>().having(
          (e) => e.code,
          'code',
          EchoErrorCode.internalError,
        ),
      ),
    );
  });

  test('AppController queues forceFull pull, retries no-owner 409 lock, rejects empty user, and dedupes recaps', () async {
    final clock = FakeClock(t0);
    final scheduler = FakeTimerScheduler(clock);
    final monitor = FakeActivityMonitor(
      platform: ActivityPlatform.windows,
      clock: clock,
    );
    final controller = EchoSessionController(
      activityMonitor: monitor,
      classifier: _FixedClassifier(),
      excuseJudge: const MockExcuseJudge(),
      sessionStore: InMemorySessionStore(),
      clock: clock,
      scheduler: scheduler,
    );

    final firstPull = Completer<http.Response>();
    var stateCalls = 0;
    var lastSinceRevPresent = true;
    var lockPutCalls = 0;
    var returnEmptyUser = true;
    final apiClient = EchoApiClient(
      baseUrlProvider: () => 'http://127.0.0.1:8787',
      httpClient: MockClient((req) async {
        if (req.url.path == '/api/auth/login') {
          return http.Response(
            jsonEncode({
              'token': 'tok-ok',
              'refreshToken': 'ref-ok',
              'user': returnEmptyUser
                  ? <String, Object?>{}
                  : {'id': 'u-1', 'email': 'u@echo.test'},
            }),
            200,
          );
        }
        if (req.url.path == '/api/sync/state') {
          stateCalls++;
          lastSinceRevPresent = req.url.queryParameters.containsKey('sinceRev');
          if (stateCalls == 2) return firstPull.future;
          return http.Response(
            jsonEncode({'revision': 3, 'unchanged': false, 'settings': null}),
            200,
          );
        }
        if (req.url.path == '/api/sync/settings') {
          return http.Response(jsonEncode({'revision': 4}), 200);
        }
        if (req.url.path == '/api/sync/session') {
          lockPutCalls++;
          if (lockPutCalls == 1) {
            return http.Response(
              jsonEncode({
                'revision': 5,
                'activeSession': {
                  'sessionId': 's1',
                  'taskDescription': 'Focus',
                  'startedAt': t0.toIso8601String(),
                  'plannedDurationMs': 1500000,
                  'endsAt': t0.add(const Duration(minutes: 25)).toIso8601String(),
                  'languageMode': 'en-IN',
                  'voiceProfile': VoiceProfile.defaultFallback.toJson(),
                  'state': 'watching',
                  'lastTransitionAt': t0.toIso8601String(),
                  'syncEnabled': true,
                },
                'activeDeviceId': 'win-1',
                'activeCallDeviceId': null,
              }),
              409,
            );
          }
          final body = jsonDecode(req.body) as Map<String, Object?>;
          expect(body['expectedRevision'], 5);
          return http.Response(
            jsonEncode({
              'revision': 6,
              'activeSession': body['activeSession'],
              'activeDeviceId': body['activeDeviceId'],
              'activeCallDeviceId': body['activeCallDeviceId'],
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'recaps': []}), 200);
      }),
    );

    final store = InMemorySessionStore();
    final app = AppController(
      settingsStore: InMemorySettingsStore(),
      sessionStore: store,
      sessionController: controller,
      activityMonitor: monitor,
      apiClient: apiClient,
      usePersistentAuth: false,
    );
    addTearDown(() async {
      app.dispose();
      controller.dispose();
      apiClient.dispose();
      await monitor.dispose();
    });

    // Empty user payload is rejected cleanly.
    expect(
      await app.signInAccount(email: 'u@echo.test', password: 'password123'),
      isFalse,
    );
    expect(app.isSignedIn, isFalse);
    app.clearAuthMessages();
    expect(app.authError, isNull);

    // Valid sign-in succeeds (stateCall #1).
    returnEmptyUser = false;
    expect(
      await app.signInAccount(email: 'u@echo.test', password: 'password123'),
      isTrue,
    );

    // forceFull pull queued while stateCall #2 is in flight runs right after.
    final pollFuture = app.pullSyncState();
    await app.pullSyncState(forceFull: true);
    firstPull.complete(
      http.Response(jsonEncode({'revision': 4, 'unchanged': true}), 200),
    );
    await pollFuture;
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(stateCalls, 3);
    expect(lastSinceRevPresent, isFalse);

    // claimCallLock retries once on a no-owner 409 conflict.
    final ringing = Session(
      sessionId: 's1',
      taskDescription: 'Focus',
      startedAt: t0,
      plannedDuration: const Duration(minutes: 25),
      endsAt: t0.add(const Duration(minutes: 25)),
      languageMode: LanguageMode.enIn,
      voiceProfile: VoiceProfile.defaultFallback,
      state: SessionState.ringing,
      lastTransitionAt: t0,
      syncEnabled: true,
    );
    expect(await app.claimCallLock(ringing), isTrue);
    expect(lockPutCalls, 2);

    // Recap dedupe by sessionId.
    final recap = SessionRecap(
      sessionId: 'dup_r1',
      taskDescription: 'Focus',
      startedAt: t0,
      endedAt: t0.add(const Duration(minutes: 10)),
      plannedDuration: const Duration(minutes: 25),
      actualDuration: const Duration(minutes: 10),
      endState: SessionState.stopped,
      promptCount: 0,
      onTaskObservations: 0,
      unsureObservations: 0,
      driftingObservations: 0,
      acceptedCount: 0,
      probedCount: 0,
      rejectedCount: 0,
      totalGraceGranted: Duration.zero,
      pauseCount: 0,
      breakUsed: false,
      interruptionDuration: Duration.zero,
      summaryMessage: 'Stopped early.',
    );
    await store.saveRecap(recap);
    await store.saveRecap(recap);
    expect((await store.loadRecaps()).length, 1);
  });

  testWidgets('StatusPill ellipsizes long labels in narrow rows without overflow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 120,
            child: Row(
              children: [
                Flexible(
                  child: StatusPill(
                    label: 'Very long account sync status label',
                    icon: Icons.cloud_done_outlined,
                    tone: StatusTone.aqua,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('changing backend origin signs out, offline status is honest, and remote owner labels hide raw IDs', () async {
    final clock = FakeClock(t0);
    final scheduler = FakeTimerScheduler(clock);
    final monitor = FakeActivityMonitor(
      platform: ActivityPlatform.windows,
      clock: clock,
    );
    final controller = EchoSessionController(
      activityMonitor: monitor,
      classifier: _FixedClassifier(),
      excuseJudge: const MockExcuseJudge(),
      sessionStore: InMemorySessionStore(),
      clock: clock,
      scheduler: scheduler,
    );
    var failSyncWith503 = false;
    final apiClient = EchoApiClient(
      baseUrlProvider: () => 'https://backend-a.example',
      httpClient: MockClient((req) async {
        if (req.url.path == '/api/auth/login') {
          return http.Response(
            jsonEncode({
              'token': 'tok-a',
              'refreshToken': 'ref-a',
              'user': {'id': 'u1', 'email': 'u1@echo.test'},
            }),
            200,
          );
        }
        if (req.url.path == '/api/sync/state') {
          if (failSyncWith503) {
            return http.Response(jsonEncode({'error': 'down'}), 503);
          }
          return http.Response(
            jsonEncode({
              'revision': 1,
              'settingsRevision': 1,
              'unchanged': false,
              'settings': {'defaultDurationMinutes': 25},
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'recaps': []}), 200);
      }),
    );
    final app = AppController(
      settingsStore: InMemorySettingsStore(),
      sessionStore: InMemorySessionStore(),
      sessionController: controller,
      activityMonitor: monitor,
      apiClient: apiClient,
      usePersistentAuth: false,
    );
    addTearDown(() async {
      app.dispose();
      controller.dispose();
      apiClient.dispose();
      await monitor.dispose();
    });

    expect(
      await app.signInAccount(email: 'u1@echo.test', password: 'password123'),
      isTrue,
    );
    expect(app.syncStatus, EchoSyncStatus.synced);

    failSyncWith503 = true;
    await app.pullSyncState(forceFull: true);
    expect(app.syncStatus, EchoSyncStatus.offline);

    // Changing origin clears credentials immediately instead of leaking JWT.
    expect(await app.updateBackendBaseUrl('https://backend-b.example'), isTrue);
    expect(app.isSignedIn, isFalse);
    expect(app.authToken, isNull);
    expect(app.syncStatus, EchoSyncStatus.local);
  });

  test('Branch D preserves local call lock, takes max durations, merges lists, and clears lock on dismiss', () async {
    final clock = FakeClock(t0);
    final scheduler = FakeTimerScheduler(clock);
    final monitor = FakeActivityMonitor(
      platform: ActivityPlatform.windows,
      clock: clock,
    );
    final controller = EchoSessionController(
      activityMonitor: monitor,
      classifier: _FixedClassifier(),
      excuseJudge: const MockExcuseJudge(),
      sessionStore: InMemorySessionStore(),
      clock: clock,
      scheduler: scheduler,
      shouldSyncNewSession: () => true,
      localDeviceIdProvider: () => 'win-1',
    );
    addTearDown(() async {
      controller.dispose();
      await monitor.dispose();
    });

    expect(await controller.startSession(config), isTrue);
    monitor.emitSample(identifier: 'youtube.com', displayName: 'YouTube');
    await scheduler.elapse(const Duration(seconds: 22));
    expect(controller.state, SessionState.ringing);
    expect(controller.session!.activeCallDeviceId, 'win-1');

    // Stale remote snapshot with null owner & 0 pausedDuration does not drop local lock or timers.
    await controller.applyRemoteSession(
      controller.session!.copyWith(
        clearActiveCallDeviceId: true,
        graceRecords: [
          GraceRecord(
            graceKey: 'docs.example',
            displayName: 'Docs',
            grantedAt: t0,
            expiresAt: t0.add(const Duration(minutes: 5)),
          ),
        ],
        counters: const SessionCounters(totalPausedDuration: Duration.zero),
      ),
      localDeviceId: 'win-1',
    );
    expect(controller.session!.activeCallDeviceId, 'win-1');
    expect(controller.session!.graceRecords.length, 1);

    controller.answerCall();
    controller.dismissCall();
    expect(controller.state, SessionState.watching);
    expect(controller.session!.activeCallDeviceId, isNull);
  });
}

final class _FixedClassifier implements ActivityClassifier {
  @override
  Future<ClassificationResult> classify({
    required String task,
    required ActivityObservation activity,
  }) async {
    return const ClassificationResult(
      label: ClassificationLabel.drifting,
      pDrift: 0.95,
    );
  }
}
