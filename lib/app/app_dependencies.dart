import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/clock.dart';
import '../core/config/session_defaults.dart';
import '../data/api/echo_api_adapters.dart';
import '../data/api/echo_api_client.dart';
import '../data/mock/mock_ai_services.dart';
import '../data/storage/in_memory_session_store.dart';
import '../data/storage/in_memory_settings_store.dart';
import '../data/storage/shared_preferences_session_store.dart';
import '../data/storage/shared_preferences_settings_store.dart';
import '../data/storage/synced_session_store.dart';
import '../domain/interfaces/activity_classifier.dart';
import '../domain/interfaces/activity_monitor.dart';
import '../domain/interfaces/audio_player_gateway.dart';
import '../domain/interfaces/excuse_judge.dart';
import '../domain/interfaces/microphone_recorder.dart';
import '../domain/interfaces/notification_gateway.dart';
import '../domain/interfaces/overlay_gateway.dart';
import '../domain/interfaces/session_store.dart';
import '../domain/interfaces/settings_store.dart';
import '../domain/models/activity_observation.dart';
import '../domain/models/language_mode.dart';
import '../domain/models/session.dart';
import '../domain/services/echo_session_controller.dart';
import '../domain/services/protected_app_policy.dart';
import '../platform/android/android_activity_monitor.dart';
import '../platform/fake/fake_activity_monitor.dart';
import '../platform/fake/no_op_audio_player_gateway.dart';
import '../platform/fake/no_op_microphone_recorder.dart';
import '../platform/fake/no_op_notification_gateway.dart';
import '../platform/fake/no_op_overlay_gateway.dart';
import '../platform/windows/windows_audio_player_gateway.dart';
import '../platform/windows/windows_bridge_controller.dart';
import '../platform/windows/windows_extension_monitor.dart';
import '../platform/windows/windows_hybrid_monitor.dart';
import '../platform/windows/windows_microphone_recorder.dart';
import '../platform/windows/windows_native_window_monitor.dart';
import '../platform/windows/windows_overlay_gateway.dart';
import '../presentation/state/app_controller.dart';

/// Composition root assembling shared services and platform-boundary adapters.
final class AppDependencies {
  AppDependencies({
    required this.defaults,
    required this.activityMonitor,
    required this.notificationGateway,
    required this.overlayGateway,
    required this.audioPlayer,
    required this.microphoneRecorder,
    required this.apiClient,
    required this.classifier,
    required this.excuseJudge,
    required this.settingsStore,
    required this.sessionStore,
    required this.sessionController,
    required this.appController,
    required this.ownsMonitorLifecycle,
    this._onDispose,
  }) : changes = Listenable.merge([appController, sessionController]);

  final SessionDefaults defaults;
  final ActivityMonitor activityMonitor;
  final NotificationGateway notificationGateway;
  final OverlayGateway overlayGateway;
  final AudioPlayerGateway audioPlayer;
  final MicrophoneRecorder microphoneRecorder;
  final EchoApiClient apiClient;
  final ActivityClassifier classifier;
  final ExcuseJudge excuseJudge;
  final SettingsStore settingsStore;
  final SessionStore sessionStore;
  final EchoSessionController sessionController;
  final AppController appController;
  final bool ownsMonitorLifecycle;
  final VoidCallback? _onDispose;
  final Listenable changes;

  factory AppDependencies.phase1Default({
    ActivityPlatform? platformOverride,
    Clock clock = const SystemClock(),
    TimerScheduler scheduler = const SystemTimerScheduler(),
    bool usePersistentStorage = true,
    bool? useNativeAndroidMonitor,
    bool? useNativeWindowsBridge,
    EchoApiClient? apiClientOverride,
  }) {
    final platform =
        platformOverride ??
        (defaultTargetPlatform == TargetPlatform.windows
            ? ActivityPlatform.windows
            : ActivityPlatform.android);
    final useAndroidNative =
        useNativeAndroidMonitor ??
        (platformOverride == null &&
            defaultTargetPlatform == TargetPlatform.android);
    final useWindowsNative =
        useNativeWindowsBridge ??
        (platformOverride == null &&
            defaultTargetPlatform == TargetPlatform.windows);

    const mockClassifier = MockActivityClassifier();
    const mockJudge = MockExcuseJudge();
    const protectedAppPolicy = ProtectedAppPolicy();

    late final AppController appController;
    late final EchoSessionController sessionController;
    late final ActivityMonitor monitor;
    late final NotificationGateway notifications;
    late final OverlayGateway overlay;
    late final AudioPlayerGateway audioPlayer;
    late final MicrophoneRecorder micRecorder;

    final apiClient =
        apiClientOverride ??
        EchoApiClient(
          baseUrlProvider: () => appController.settings.backendBaseUrl,
          apiTokenProvider: () =>
              appController.isSyncAuthPaused ? null : appController.authToken,
        );
    final liveClassifier = EchoApiActivityClassifier(
      client: apiClient,
      onError: (err) => appController.recordBackendError(err),
    );
    String? pendingOpeningAudioB64;
    String? pendingOpeningForTask;
    int pendingOpeningCallNumber = 0;
    String? lastOverlaySignature;
    String? lastNotifiedInteractionId;
    bool overlayCurrentlyVisible = false;
    int overlaySeq = 0;
    Timer? graceDismissTimer;
    SessionState? prevListenerState;
    bool verdictAudioPlayed = false;
    final liveJudge = EchoApiExcuseJudge(
      client: apiClient,
      onError: (err) => appController.recordBackendError(err),
      onOpeningAudio: (b64) {
        // `_triggerCall` calls generateOpening() while state is still
        // `suspect`, then transitions to `ringing`. Buffer and play right on
        // entering `ringing` so live opening TTS is never dropped.
        final s = sessionController.state;
        if (s == SessionState.ringing) {
          unawaited(audioPlayer.playWavBase64(b64));
        } else if (s == SessionState.suspect) {
          pendingOpeningAudioB64 = b64;
          pendingOpeningForTask = sessionController.session?.sessionId;
          pendingOpeningCallNumber =
              (sessionController.session?.callCount ?? 0) + 1;
        }
      },
      onVerdictAudio: (b64, interactionId) {
        final s = sessionController.state;
        final curId = sessionController.session?.activeInteraction?.interactionId;
        if (s == SessionState.judging && curId == interactionId) {
          verdictAudioPlayed = true;
          unawaited(audioPlayer.playWavBase64(b64));
        }
      },
    );
    final classifier = HybridActivityClassifier(
      useLive: () => appController.settings.useLiveBackend,
      live: liveClassifier,
      fallback: mockClassifier,
    );
    final judge = HybridExcuseJudge(
      useLive: () => appController.settings.useLiveBackend,
      live: liveJudge,
      fallback: mockJudge,
    );

    if (useAndroidNative) {
      final androidMonitor = AndroidActivityMonitor(
        onAppResumed: () => unawaited(appController.refreshPermissionStatus()),
        onNotificationStopRequested: () => sessionController.endSession(),
        onScreenStateChanged: (screenOn) =>
            sessionController.notifySystemLocked(!screenOn),
        onOverlayAnswer: () => sessionController.answerCall(),
        onOverlaySubmitExcuse: (text) => sessionController.submitExcuse(text),
        onOverlaySubmitAudio: (bytes) =>
            sessionController.submitAudioExcuse(bytes),
        onVoiceSampleReady: (bytes) =>
            appController.setVoiceSampleBytes(bytes),
        onOverlayDecline: () => sessionController.declineCall(),
        onOverlayDismiss: () {
          overlaySeq++;
          lastOverlaySignature = null;
          overlayCurrentlyVisible = false;
          graceDismissTimer?.cancel();
          graceDismissTimer = null;
          final s = sessionController.state;
          if (s == SessionState.listening || s == SessionState.probing) {
            sessionController.dismissCall();
            unawaited(audioPlayer.stop());
            unawaited(audioPlayer.setCallAudioFocus(false));
          } else if (s == SessionState.closing) {
            sessionController.dismissAfterReject();
            unawaited(audioPlayer.stop());
            unawaited(audioPlayer.setCallAudioFocus(false));
          } else if (s == SessionState.grace) {
            unawaited(audioPlayer.setCallAudioFocus(false));
          }
        },
        onOverlayDismissAfterReject: () =>
            sessionController.dismissAfterReject(),
      );
      androidMonitor.attach();
      monitor = androidMonitor;
      notifications = androidMonitor;
      overlay = androidMonitor;
      audioPlayer = androidMonitor;
      micRecorder = androidMonitor;
    } else if (useWindowsNative) {
      final extensionMonitor = WindowsExtensionMonitor(
        sessionStateProvider: () => sessionController.state.name,
      );
      final nativeMonitor = WindowsNativeWindowMonitor();
      final hybridMonitor = WindowsHybridMonitor(
        nativeMonitor: nativeMonitor,
        extensionMonitor: extensionMonitor,
        scheduler: scheduler,
      );
      hybridMonitor.onLockStateChanged = (locked) {
        sessionController.notifySystemLocked(locked);
      };
      hybridMonitor.attach();
      unawaited(() async {
        final initialToken = extensionMonitor.authToken;
        final persisted = await nativeMonitor.loadOrCreateBridgeToken();
        // Do not overwrite if user rotated the token while disk load ran.
        if (persisted != null &&
            persisted.length >= 32 &&
            extensionMonitor.authToken == initialToken) {
          extensionMonitor.setAuthToken(persisted);
        }
        await extensionMonitor.startServer();
        appController.refreshBridgeUi();
      }());
      monitor = hybridMonitor;
      const windowsOverlay = WindowsOverlayGateway();
      notifications = windowsOverlay;
      overlay = windowsOverlay;
      audioPlayer = const WindowsAudioPlayerGateway();
      micRecorder = const WindowsMicrophoneRecorder();
    } else {
      monitor = FakeActivityMonitor(platform: platform, clock: clock);
      notifications = const NoOpNotificationGateway();
      overlay = const NoOpOverlayGateway();
      audioPlayer =
          (platformOverride == null &&
              defaultTargetPlatform == TargetPlatform.windows)
          ? const WindowsAudioPlayerGateway()
          : const NoOpAudioPlayerGateway();
      micRecorder = const NoOpMicrophoneRecorder();
    }

    final SettingsStore settingsStore = usePersistentStorage
        ? SharedPreferencesSettingsStore()
        : InMemorySettingsStore();
    final SessionStore localSessionStore = usePersistentStorage
        ? SharedPreferencesSessionStore(
            shouldPersistRecaps: () => appController.settings.retainHistory,
          )
        : InMemorySessionStore();
    final sessionStore = SyncedSessionStore(local: localSessionStore);

    sessionController = EchoSessionController(
      activityMonitor: monitor,
      classifier: classifier,
      excuseJudge: judge,
      sessionStore: sessionStore,
      clock: clock,
      scheduler: scheduler,
      isAppExcluded: (obs) =>
          obs.kind == ActivityKind.application &&
          protectedAppPolicy.isProtected(
            obs.identifier,
            appController.settings.protectedAppRequests,
          ),
      onPromptActive: (interaction) {
        unawaited(
          notifications.showPromptNotification(
            title: 'Echo check-in · ${interaction.activity.displayName}',
            body: interaction.openingText,
          ),
        );
      },
      onPromptCleared: () {
        unawaited(notifications.cancelPromptNotification());
      },
      onStopAudio: () {
        unawaited(audioPlayer.stop());
      },
      shouldSyncNewSession: () => appController.isSyncActive,
      localDeviceIdProvider: () => appController.deviceId,
      onClaimCallLock: (snapshot) => appController.claimCallLock(snapshot),
      onInterventionTriggered: (PendingIntervention intervention) {
        if (intervention.type == InterventionType.tabClose &&
            monitor is WindowsBridgeController) {
          (monitor as WindowsBridgeController).queueCloseTab(
            intervention.activity,
          );
        }
        final message = intervention.type == InterventionType.tabClose
            ? 'Countdown finished: closing "${intervention.activity.displayName}" via Chrome extension.'
            : 'Check-in dismissed for ${intervention.activity.displayName}. Back to your task.';
        appController.setInterventionBanner(message);
      },
    );

    if (monitor is WindowsBridgeController) {
      (monitor as WindowsBridgeController).setSessionStartHandler(({
        required String task,
        required int durationMinutes,
        required String language,
      }) async {
        if (appController.authBusy) {
          return (
            ok: false,
            sessionId: null,
            error: 'Wait for account sign-in to finish before starting a session.',
          );
        }
        final mode = LanguageMode.fromApiCode(language);
        final ok = await sessionController.startSession(
          SessionConfig(
            taskDescription: task,
            plannedDuration: Duration(minutes: durationMinutes),
            languageMode: mode,
            voiceProfile: appController.settings.voiceProfile,
          ),
        );
        return (
          ok: ok,
          sessionId: ok ? sessionController.session?.sessionId : null,
          error: ok ? null : sessionController.startError,
        );
      });
    }

    // Coordinate native Android call-style overlay (falling back to a
    // high-priority notification when overlay permission is not granted).
    void overlayListener() {
      final session = sessionController.session;
      final state = sessionController.state;
      final previousState = prevListenerState;
      prevListenerState = state;
      if (state == SessionState.ringing && pendingOpeningAudioB64 != null) {
        final audio = pendingOpeningAudioB64!;
        final expectedSession = pendingOpeningForTask;
        final expectedCall = pendingOpeningCallNumber;
        pendingOpeningAudioB64 = null;
        pendingOpeningForTask = null;
        pendingOpeningCallNumber = 0;
        if ((expectedSession == null || session?.sessionId == expectedSession) &&
            (expectedCall == 0 || session?.callCount == expectedCall)) {
          unawaited(audioPlayer.playWavBase64(audio));
        }
      } else if (state != SessionState.suspect &&
          state != SessionState.ringing) {
        pendingOpeningAudioB64 = null;
        pendingOpeningForTask = null;
        pendingOpeningCallNumber = 0;
      }
      final showable =
          session != null &&
          (state == SessionState.ringing ||
              state == SessionState.listening ||
              state == SessionState.judging ||
              state == SessionState.probing ||
              state == SessionState.closing ||
              (state == SessionState.grace && overlayCurrentlyVisible));

      if (!showable) {
        final justFinishedJudgement =
            previousState == SessionState.judging &&
            (state == SessionState.grace || state == SessionState.watching);
        final keepVerdictAudio = verdictAudioPlayed && justFinishedJudgement;
        verdictAudioPlayed = false;
        graceDismissTimer?.cancel();
        graceDismissTimer = null;
        if (lastOverlaySignature != null ||
            overlayCurrentlyVisible ||
            justFinishedJudgement) {
          overlaySeq++;
          lastOverlaySignature = null;
          overlayCurrentlyVisible = false;
          unawaited(overlay.dismissOverlay());
          if (!keepVerdictAudio && state != SessionState.grace) {
            unawaited(audioPlayer.stop());
          }
          unawaited(audioPlayer.setCallAudioFocus(false));
        }
        if (state != SessionState.ringing) {
          lastNotifiedInteractionId = null;
        }
        return;
      }
      if (state != SessionState.judging) {
        verdictAudioPlayed = false;
      }

      if (state == SessionState.grace) {
        graceDismissTimer ??= Timer(const Duration(seconds: 3), () {
          graceDismissTimer = null;
          if (sessionController.state == SessionState.grace &&
              overlayCurrentlyVisible) {
            overlaySeq++;
            lastOverlaySignature = null;
            overlayCurrentlyVisible = false;
            unawaited(overlay.dismissOverlay());
            // Do NOT stop audioPlayer here so >3s acceptance TTS finishes cleanly.
            unawaited(audioPlayer.setCallAudioFocus(false));
          }
        });
      } else {
        graceDismissTimer?.cancel();
        graceDismissTimer = null;
      }

      final interaction = session.activeInteraction;
      final message = switch (state) {
        SessionState.ringing => interaction?.openingText ?? 'Quick check-in.',
        SessionState.listening =>
          interaction?.openingText ?? 'Explain what you are checking.',
        SessionState.probing =>
          interaction?.probeQuestion ??
              session.lastVerdict?.replyText ??
              'Could you clarify?',
        SessionState.judging => 'Evaluating your explanation…',
        SessionState.grace =>
          session.lastVerdict?.replyText ?? 'Excuse accepted — grace active.',
        SessionState.closing =>
          session.pendingIntervention?.type == InterventionType.tabClose
              ? (session.lastVerdict?.replyText ??
                    'No good reason found. Closing tab shortly unless you tap Emergency stop.')
              : (session.lastVerdict?.replyText ??
                    'No good reason found. Tap × 3 consecutive times to close.'),
        _ => '',
      };
      final activityLabel =
          interaction?.activity.displayName ??
          session.pendingIntervention?.activity.displayName ??
          session.currentActivity?.displayName ??
          '';
      final requiredTaps = state == SessionState.closing
          ? sessionController.defaults.rejectCloseTapsRequired
          : 1;
      final signature =
          '${session.sessionId}|${state.name}|${interaction?.interactionId ?? ''}|${interaction?.round ?? 0}|$activityLabel|${session.pendingIntervention?.type.name ?? ''}|$requiredTaps|$message';
      if (signature == lastOverlaySignature) return;
      lastOverlaySignature = signature;

      // Pause/duck background YouTube/music while the call modal requires input.
      final holdFocus =
          state == SessionState.ringing ||
          state == SessionState.listening ||
          state == SessionState.judging ||
          state == SessionState.probing ||
          state == SessionState.closing;
      unawaited(audioPlayer.setCallAudioFocus(holdFocus));

      final payload = OverlayPayload(
        state: state.name,
        voiceName: session.voiceProfile.displayName,
        task: session.taskDescription,
        activityLabel: activityLabel,
        message: message,
        requiredCloseTaps: requiredTaps,
      );

      final mySeq = ++overlaySeq;
      final signatureAtCall = signature;
      if (defaultTargetPlatform == TargetPlatform.windows &&
          (state == SessionState.ringing || state == SessionState.closing)) {
        appController.selectDestination(EchoDestination.focus);
      }
      unawaited(() async {
        final shown = await overlay.showOverlay(payload);
        // Ignore stale async results if state changed or session stopped.
        if (mySeq != overlaySeq) return;
        overlayCurrentlyVisible = shown;
        if (shown) {
          await notifications.cancelPromptNotification();
        } else {
          if (lastOverlaySignature == signatureAtCall) {
            lastOverlaySignature = null;
          }
          if (state == SessionState.ringing &&
              lastNotifiedInteractionId != interaction?.interactionId) {
            lastNotifiedInteractionId = interaction?.interactionId;
            await notifications.showPromptNotification(
              title: 'Echo check-in · $activityLabel',
              body: message,
            );
          }
        }
      }());
    }

    sessionController.addListener(overlayListener);

    appController = AppController(
      settingsStore: settingsStore,
      sessionStore: sessionStore,
      sessionController: sessionController,
      activityMonitor: monitor,
      apiClient: apiClient,
      notificationGateway: notifications,
      overlayGateway: overlay,
      audioPlayer: audioPlayer,
      microphoneRecorder: micRecorder,
      protectedAppPolicy: protectedAppPolicy,
      usePersistentAuth: usePersistentStorage,
    );

    return AppDependencies(
      defaults: SessionDefaults.baseline,
      activityMonitor: monitor,
      notificationGateway: notifications,
      overlayGateway: overlay,
      audioPlayer: audioPlayer,
      microphoneRecorder: micRecorder,
      apiClient: apiClient,
      classifier: classifier,
      excuseJudge: judge,
      settingsStore: settingsStore,
      sessionStore: sessionStore,
      sessionController: sessionController,
      appController: appController,
      ownsMonitorLifecycle: true,
      onDispose: () {
        graceDismissTimer?.cancel();
        graceDismissTimer = null;
        sessionController.removeListener(overlayListener);
      },
    );
  }

  Future<void> dispose() async {
    _onDispose?.call();
    apiClient.dispose();
    sessionController.dispose();
    appController.dispose();
    if (ownsMonitorLifecycle) {
      if (activityMonitor is FakeActivityMonitor) {
        await (activityMonitor as FakeActivityMonitor).dispose();
      } else if (activityMonitor is AndroidActivityMonitor) {
        await (activityMonitor as AndroidActivityMonitor).dispose();
      } else if (activityMonitor is WindowsBridgeController) {
        await (activityMonitor as WindowsBridgeController).dispose();
      }
    }
  }
}

/// Provides [AppDependencies] down the widget tree and rebuilds dependents
/// whenever [AppController] or [EchoSessionController] notifies.
final class EchoScope extends InheritedNotifier<Listenable> {
  EchoScope({
    super.key,
    required this.dependencies,
    required super.child,
  }) : super(notifier: dependencies.changes);

  final AppDependencies dependencies;

  static AppDependencies of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<EchoScope>();
    assert(scope != null, 'EchoScope must exist above this widget.');
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(EchoScope oldWidget) =>
      !identical(oldWidget.dependencies, dependencies) ||
      super.updateShouldNotify(oldWidget);
}
