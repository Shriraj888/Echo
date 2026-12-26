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
import '../platform/windows/windows_extension_monitor.dart';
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
        );
    final liveClassifier = EchoApiActivityClassifier(
      client: apiClient,
      onError: (err) => appController.recordBackendError(err),
    );
    final liveJudge = EchoApiExcuseJudge(
      client: apiClient,
      onError: (err) => appController.recordBackendError(err),
      onOpeningAudio: (b64) => unawaited(audioPlayer.playWavBase64(b64)),
      onVerdictAudio: (b64) => unawaited(audioPlayer.playWavBase64(b64)),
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
        onOverlayAnswer: () => sessionController.answerCall(),
        onOverlaySubmitExcuse: (text) => sessionController.submitExcuse(text),
        onOverlaySubmitAudio: (bytes) =>
            sessionController.submitAudioExcuse(bytes),
        onVoiceSampleReady: (bytes) =>
            appController.setVoiceSampleBytes(bytes),
        onOverlayDecline: () => sessionController.declineCall(),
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
      final windowsMonitor = WindowsExtensionMonitor(
        sessionStateProvider: () => sessionController.state.name,
      );
      unawaited(windowsMonitor.startServer());
      monitor = windowsMonitor;
      notifications = const NoOpNotificationGateway();
      overlay = const NoOpOverlayGateway();
      audioPlayer = const WindowsAudioPlayerGateway();
      micRecorder = const NoOpMicrophoneRecorder();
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
    final SessionStore sessionStore = usePersistentStorage
        ? SharedPreferencesSessionStore(
            shouldPersistRecaps: () => appController.settings.retainHistory,
          )
        : InMemorySessionStore();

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
      onInterventionTriggered: (PendingIntervention intervention) {
        if (intervention.type == InterventionType.tabClose &&
            monitor is WindowsExtensionMonitor) {
          monitor.queueCloseTab(intervention.activity);
        }
        final message = intervention.type == InterventionType.tabClose
            ? 'Countdown finished: closing "${intervention.activity.displayName}" via Chrome extension.'
            : 'Check-in dismissed for ${intervention.activity.displayName}. Back to your task.';
        appController.setInterventionBanner(message);
      },
    );

    // Coordinate native Android call-style overlay (falling back to a
    // high-priority notification when overlay permission is not granted).
    String? lastOverlaySignature;
    bool overlayCurrentlyVisible = false;
    sessionController.addListener(() {
      final session = sessionController.session;
      final state = sessionController.state;
      final showable =
          session != null &&
          (state == SessionState.ringing ||
              state == SessionState.listening ||
              state == SessionState.judging ||
              state == SessionState.probing ||
              state == SessionState.closing ||
              (state == SessionState.grace && overlayCurrentlyVisible));

      if (!showable) {
        if (lastOverlaySignature != null || overlayCurrentlyVisible) {
          lastOverlaySignature = null;
          overlayCurrentlyVisible = false;
          unawaited(overlay.dismissOverlay());
          unawaited(audioPlayer.stop());
        }
        return;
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
          session.lastVerdict?.replyText ??
              'No good reason found. Tap × 3 consecutive times to close.',
        _ => '',
      };
      final signature =
          '${state.name}|${interaction?.interactionId ?? ''}|${interaction?.round ?? 0}|$message';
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

      final activityLabel =
          interaction?.activity.displayName ??
          session.pendingIntervention?.activity.displayName ??
          session.currentActivity?.displayName ??
          '';
      final payload = OverlayPayload(
        state: state.name,
        voiceName: session.voiceProfile.displayName,
        task: session.taskDescription,
        activityLabel: activityLabel,
        message: message,
        requiredCloseTaps: state == SessionState.closing
            ? SessionDefaults.baseline.rejectCloseTapsRequired
            : 1,
      );

      unawaited(() async {
        final shown = await overlay.showOverlay(payload);
        overlayCurrentlyVisible = shown;
        if (shown) {
          await notifications.cancelPromptNotification();
        } else if (state == SessionState.ringing) {
          await notifications.showPromptNotification(
            title: 'Echo check-in · $activityLabel',
            body: message,
          );
        }
      }());
    });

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
    );
  }

  Future<void> dispose() async {
    sessionController.dispose();
    appController.dispose();
    apiClient.dispose();
    if (ownsMonitorLifecycle) {
      if (activityMonitor is FakeActivityMonitor) {
        await (activityMonitor as FakeActivityMonitor).dispose();
      } else if (activityMonitor is AndroidActivityMonitor) {
        await (activityMonitor as AndroidActivityMonitor).dispose();
      } else if (activityMonitor is WindowsExtensionMonitor) {
        await (activityMonitor as WindowsExtensionMonitor).dispose();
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
