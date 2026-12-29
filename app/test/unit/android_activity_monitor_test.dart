import 'package:echo/domain/interfaces/activity_monitor.dart';
import 'package:echo/domain/interfaces/microphone_recorder.dart';
import 'package:echo/domain/interfaces/overlay_gateway.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/domain/models/permission_status.dart';
import 'package:echo/platform/android/android_activity_monitor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('echo/activity_monitor');
  const obsChannelName = 'echo/activity_events';
  const statusChannelName = 'echo/activity_status';
  const codec = StandardMethodCodec();

  late List<MethodCall> recordedCalls;
  late String permissionReply;

  Future<void> emitOnEventChannel(String name, Map<String, Object?> payload) async {
    final data = codec.encodeSuccessEnvelope(payload);
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(name, data, (_) {});
  }

  setUp(() {
    recordedCalls = <MethodCall>[];
    permissionReply = 'granted';

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      recordedCalls.add(call);
      switch (call.method) {
        case 'getPermissionStatus':
          return permissionReply;
        case 'getNotificationPermissionStatus':
          return 'denied';
        case 'requestNotificationPermission':
          return 'granted';
        case 'getOverlayPermissionStatus':
          return 'denied';
        case 'requestOverlayPermission':
          return 'granted';
        case 'showOverlayModal':
          return true;
        case 'dismissOverlayModal':
          return true;
        case 'getMicPermissionStatus':
          return 'denied';
        case 'requestMicPermission':
          return 'granted';
        case 'startRecording':
          return true;
        case 'stopRecording':
          return Uint8List.fromList(List<int>.filled(60, 7));
        case 'cancelRecording':
          return true;
        case 'isRecording':
          return false;
        case 'startMonitoring':
          return true;
        case 'stopMonitoring':
          return true;
        case 'isMonitoring':
          return true;
        case 'getInstalledApps':
          return [
            {'packageName': 'com.example.bank', 'displayName': 'Bank'},
          ];
        case 'consumePendingAction':
          return null;
        default:
          return true;
      }
    });

    for (final channel in [obsChannelName, statusChannelName]) {
      messenger.setMockMessageHandler(channel, (ByteData? message) async {
        return codec.encodeSuccessEnvelope(null);
      });
    }
  });

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(methodChannel, null);
    messenger.setMockMessageHandler(obsChannelName, null);
    messenger.setMockMessageHandler(statusChannelName, null);
  });

  test('maps permissions, commands, and installed apps via MethodChannel', () async {
    final monitor = AndroidActivityMonitor();
    addTearDown(monitor.dispose);

    expect(await monitor.getPermissionStatus(), PermissionStatus.granted);
    permissionReply = 'denied';
    expect(await monitor.getPermissionStatus(), PermissionStatus.denied);
    expect(
      await monitor.getNotificationPermissionStatus(),
      PermissionStatus.denied,
    );
    expect(
      await monitor.requestNotificationPermission(),
      PermissionStatus.granted,
    );

    await monitor.startMonitoring(
      const MonitoringOptions(
        sessionId: 's1',
        taskLabel: 'Read spec',
        pollInterval: Duration(seconds: 3),
      ),
    );
    expect(await monitor.isMonitoring, isTrue);

    final apps = await monitor.getInstalledApps();
    expect(apps, hasLength(1));
    expect(apps.single.packageName, 'com.example.bank');

    await monitor.stopMonitoring();
    expect(
      recordedCalls.any(
        (c) =>
            c.method == 'startMonitoring' &&
            (c.arguments as Map)['taskLabel'] == 'Read spec',
      ),
      isTrue,
    );
  });

  test('normalizes observation events and forwards revocation + stop status', () async {
    var stopRequested = false;
    var resumed = false;
    final monitor = AndroidActivityMonitor(
      onAppResumed: () => resumed = true,
      onNotificationStopRequested: () async => stopRequested = true,
    );
    addTearDown(monitor.dispose);

    final received = <ActivityObservation>[];
    final errors = <Object>[];
    final sub = monitor.observations.listen(
      received.add,
      onError: errors.add,
    );
    addTearDown(sub.cancel);

    await emitOnEventChannel(obsChannelName, {
      'eventId': 'android_1',
      'observedAt': '2026-12-26T12:00:00.000Z',
      'platform': 'android',
      'kind': 'application',
      'identifier': 'com.google.android.youtube',
      'displayName': 'YouTube',
      'title': null,
      'channel': null,
      'source': 'usage_stats',
      'granularity': 'application',
      'confidence': 1.0,
      'isForeground': true,
    });
    await emitOnEventChannel(statusChannelName, {'type': 'app_resumed'});
    await emitOnEventChannel(statusChannelName, {
      'type': 'notification_stop_requested',
    });
    await emitOnEventChannel(statusChannelName, {
      'type': 'permission_revoked',
      'message': 'Usage Access removed',
    });
    await Future<void>.delayed(Duration.zero);

    expect(received, hasLength(1));
    expect(received.single.granularity, ActivityGranularity.application);
    expect(received.single.title, isNull);
    expect(resumed, isTrue);
    expect(stopRequested, isTrue);
    expect(errors, hasLength(1));
    expect(errors.single.toString(), contains('Usage Access removed'));
  });

  test('bridges overlay permissions, modal payload, and 3-tap close callbacks', () async {
    var answered = false;
    var declined = false;
    var dismissedAfterReject = false;
    String? submittedExcuse;

    final monitor = AndroidActivityMonitor(
      onOverlayAnswer: () => answered = true,
      onOverlayDecline: () => declined = true,
      onOverlayDismissAfterReject: () => dismissedAfterReject = true,
      onOverlaySubmitExcuse: (text) async => submittedExcuse = text,
    );
    addTearDown(monitor.dispose);
    monitor.attach();

    expect(await monitor.getOverlayPermissionStatus(), PermissionStatus.denied);
    expect(
      await monitor.requestOverlayPermission(),
      PermissionStatus.granted,
    );
    final shown = await monitor.showOverlay(
      const OverlayPayload(
        state: 'closing',
        voiceName: 'Shubh',
        task: 'Finish docs',
        activityLabel: 'Instagram',
        message: 'No good reason found.',
        requiredCloseTaps: 3,
      ),
    );
    expect(shown, isTrue);
    expect(
      recordedCalls.any(
        (c) =>
            c.method == 'showOverlayModal' &&
            (c.arguments as Map)['requiredCloseTaps'] == 3,
      ),
      isTrue,
    );

    await emitOnEventChannel(statusChannelName, {'type': 'overlay_answer'});
    await emitOnEventChannel(statusChannelName, {
      'type': 'overlay_submit_excuse',
      'message': 'Checking work DM',
    });
    await emitOnEventChannel(statusChannelName, {'type': 'overlay_decline'});
    await emitOnEventChannel(statusChannelName, {
      'type': 'overlay_dismiss_after_reject',
    });
    await Future<void>.delayed(Duration.zero);

    expect(answered, isTrue);
    expect(submittedExcuse, 'Checking work DM');
    expect(declined, isTrue);
    expect(dismissedAfterReject, isTrue);

    await monitor.dismissOverlay();
    expect(recordedCalls.any((c) => c.method == 'dismissOverlayModal'), isTrue);

    expect(await monitor.playWavBase64('UklGRg=='), isTrue);
    await monitor.setCallAudioFocus(true);
    await monitor.stop();
    expect(recordedCalls.any((c) => c.method == 'playAudioB64'), isTrue);
    expect(recordedCalls.any((c) => c.method == 'setCallAudioFocus'), isTrue);
    expect(recordedCalls.any((c) => c.method == 'stopAudio'), isTrue);
  });

  test('bridges microphone permission, in-memory WAV capture, and audio events', () async {
    Uint8List? receivedOverlayAudio;
    Uint8List? receivedVoiceSample;
    final monitor = AndroidActivityMonitor(
      onOverlaySubmitAudio: (bytes) async => receivedOverlayAudio = bytes,
      onVoiceSampleReady: (bytes) => receivedVoiceSample = bytes,
    );
    addTearDown(monitor.dispose);
    monitor.attach();

    expect(await monitor.getMicPermissionStatus(), PermissionStatus.denied);
    expect(await monitor.requestMicPermission(), PermissionStatus.granted);
    expect(
      await monitor.startRecording(
        maxDuration: const Duration(seconds: 20),
        purpose: RecordingPurpose.voiceClone,
      ),
      isTrue,
    );
    expect(
      recordedCalls.any(
        (c) =>
            c.method == 'startRecording' &&
            (c.arguments as Map)['purpose'] == 'voice_clone' &&
            (c.arguments as Map)['maxDurationMs'] == 20000,
      ),
      isTrue,
    );
    final wav = await monitor.stopRecording();
    expect(wav, isNotNull);
    expect(wav!.length, 60);
    await monitor.cancelRecording();

    final sampleBytes = Uint8List.fromList([1, 2, 3, 4, 5]);
    await emitOnEventChannel(statusChannelName, {
      'type': 'overlay_submit_audio',
      'audioBytes': sampleBytes,
    });
    await emitOnEventChannel(statusChannelName, {
      'type': 'voice_sample_ready',
      'audioBytes': sampleBytes,
    });
    await Future<void>.delayed(Duration.zero);

    expect(receivedOverlayAudio, sampleBytes);
    expect(receivedVoiceSample, sampleBytes);
  });

  test('routes overlay_dismiss, screen state, max-duration events, and defers consumePendingAction', () async {
    var overlayDismissed = false;
    var stopRequested = false;
    var recordingMaxReached = false;
    var voiceSampleMaxReached = false;
    final screenStates = <bool>[];
    String? pendingReply = 'stop';

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      recordedCalls.add(call);
      if (call.method == 'consumePendingAction') {
        final next = pendingReply;
        pendingReply = null;
        return next;
      }
      return true;
    });

    final monitor = AndroidActivityMonitor(
      onOverlayDismiss: () => overlayDismissed = true,
      onNotificationStopRequested: () async => stopRequested = true,
      onScreenStateChanged: screenStates.add,
      onRecordingMaxReached: () => recordingMaxReached = true,
      onVoiceSampleMaxReached: () => voiceSampleMaxReached = true,
    );
    addTearDown(monitor.dispose);
    monitor.attach();
    await emitOnEventChannel(statusChannelName, {'type': 'app_resumed'});
    await Future<void>.delayed(Duration.zero);

    // Must NOT drain pending stop before consumePendingAction() is called.
    expect(stopRequested, isFalse);

    await monitor.consumePendingAction();
    expect(stopRequested, isTrue);

    await emitOnEventChannel(statusChannelName, {'type': 'overlay_dismiss'});
    await emitOnEventChannel(statusChannelName, {'type': 'screen_off'});
    await emitOnEventChannel(statusChannelName, {'type': 'screen_on'});
    await emitOnEventChannel(statusChannelName, {
      'type': 'recording_max_reached',
    });
    await emitOnEventChannel(statusChannelName, {
      'type': 'voice_sample_max_reached',
    });
    await Future<void>.delayed(Duration.zero);

    expect(overlayDismissed, isTrue);
    expect(screenStates, [false, true]);
    expect(recordingMaxReached, isTrue);
    expect(voiceSampleMaxReached, isTrue);
  });
}
