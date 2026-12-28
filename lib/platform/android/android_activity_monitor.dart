import 'dart:async';

import 'package:flutter/services.dart';

import '../../domain/interfaces/activity_monitor.dart';
import '../../domain/interfaces/audio_player_gateway.dart';
import '../../domain/interfaces/microphone_recorder.dart';
import '../../domain/interfaces/notification_gateway.dart';
import '../../domain/interfaces/overlay_gateway.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/permission_status.dart';
import '../../domain/models/protected_app_request.dart';
import '../../domain/services/activity_event_mapper.dart';

/// Dart facade over Echo's Kotlin `UsageStatsManager` foreground-service bridge.
///
/// Consumes only normalized [ActivityObservation] maps — never exposes Android
/// `UsageEvents.Event` types to shared domain or UI code.
final class AndroidActivityMonitor
    implements
        ActivityMonitor,
        NotificationGateway,
        OverlayGateway,
        AudioPlayerGateway,
        MicrophoneRecorder {
  AndroidActivityMonitor({
    this.onAppResumed,
    this.onNotificationStopRequested,
    this.onScreenStateChanged,
    this.onOverlayAnswer,
    this.onOverlaySubmitExcuse,
    this.onOverlaySubmitAudio,
    this.onVoiceSampleReady,
    this.onOverlayDecline,
    this.onOverlayDismiss,
    this.onOverlayDismissAfterReject,
    this.onRecordingMaxReached,
    this.onVoiceSampleMaxReached,
  });

  static const MethodChannel _methodChannel = MethodChannel(
    'echo/activity_monitor',
  );
  static const EventChannel _observationChannel = EventChannel(
    'echo/activity_events',
  );
  static const EventChannel _statusChannel = EventChannel(
    'echo/activity_status',
  );

  final VoidCallback? onAppResumed;
  final Future<void> Function()? onNotificationStopRequested;
  final void Function(bool screenOn)? onScreenStateChanged;
  final VoidCallback? onOverlayAnswer;
  final Future<void> Function(String excuseText)? onOverlaySubmitExcuse;
  final Future<void> Function(Uint8List wavBytes)? onOverlaySubmitAudio;
  final void Function(Uint8List wavBytes)? onVoiceSampleReady;
  final VoidCallback? onOverlayDecline;
  final VoidCallback? onOverlayDismiss;
  final VoidCallback? onOverlayDismissAfterReject;
  final VoidCallback? onRecordingMaxReached;
  final VoidCallback? onVoiceSampleMaxReached;

  final StreamController<ActivityObservation> _observations =
      StreamController<ActivityObservation>.broadcast();
  StreamSubscription<dynamic>? _nativeObservationSub;
  StreamSubscription<dynamic>? _nativeStatusSub;
  bool _streamsAttached = false;
  bool _pendingActionReady = false;
  bool _disposed = false;

  @override
  ActivityPlatform get platform => ActivityPlatform.android;

  @override
  bool get isSimulated => false;

  @override
  String get signalDescription =>
      'Foreground app usage (Usage Access, app-level only)';

  @override
  Stream<ActivityObservation> get observations {
    _ensureStreamsAttached();
    return _observations.stream;
  }

  /// Ensures native event/status listeners are wired even before a session starts.
  ///
  /// Pending cold-start actions (such as notification "End session") are kept
  /// queued until [consumePendingAction] is called after session restoration.
  void attach() {
    _ensureStreamsAttached();
  }

  /// Drains any pending native action queued before the status stream attached.
  /// Call after `restoreInterruptedSession()` so cold-start Stop is not lost.
  Future<void> consumePendingAction() {
    _pendingActionReady = true;
    return _checkPendingAction();
  }

  @override
  Future<PermissionStatus> getPermissionStatus() async {
    try {
      final raw = await _methodChannel.invokeMethod<String>(
        'getPermissionStatus',
      );
      return _parsePermission(raw);
    } on PlatformException {
      return PermissionStatus.unknown;
    } on MissingPluginException {
      return PermissionStatus.unknown;
    }
  }

  @override
  Future<PermissionStatus> requestPermission() async {
    try {
      final raw = await _methodChannel.invokeMethod<String>('requestPermission');
      return _parsePermission(raw);
    } on PlatformException {
      return PermissionStatus.unknown;
    } on MissingPluginException {
      return PermissionStatus.unknown;
    }
  }

  @override
  Future<PermissionStatus> getNotificationPermissionStatus() async {
    try {
      final raw = await _methodChannel.invokeMethod<String>(
        'getNotificationPermissionStatus',
      );
      return _parsePermission(raw);
    } on PlatformException {
      return PermissionStatus.unknown;
    } on MissingPluginException {
      return PermissionStatus.unknown;
    }
  }

  @override
  Future<PermissionStatus> requestNotificationPermission() async {
    try {
      final raw = await _methodChannel.invokeMethod<String>(
        'requestNotificationPermission',
      );
      return _parsePermission(raw);
    } on PlatformException {
      return PermissionStatus.unknown;
    } on MissingPluginException {
      return PermissionStatus.unknown;
    }
  }

  @override
  Future<void> startMonitoring(MonitoringOptions options) async {
    _ensureStreamsAttached();
    await _methodChannel.invokeMethod<bool>('startMonitoring', {
      'sessionId': options.sessionId,
      'taskLabel': options.taskLabel,
      'pollIntervalMs': options.pollInterval.inMilliseconds,
    });
  }

  @override
  Future<void> stopMonitoring() async {
    try {
      await _methodChannel.invokeMethod<bool>('stopMonitoring');
    } on PlatformException {
      // Stopping must never trap the user inside an active session.
    } on MissingPluginException {
      // No-op in environments without the native Android host.
    }
  }

  @override
  Future<bool> get isMonitoring async {
    try {
      return await _methodChannel.invokeMethod<bool>('isMonitoring') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> showPromptNotification({
    required String title,
    required String body,
  }) async {
    try {
      await _methodChannel.invokeMethod<bool>('showPromptNotification', {
        'title': title,
        'body': body,
      });
    } on PlatformException {
      // Non-fatal: in-app UI remains fully functional.
    } on MissingPluginException {
      // Non-fatal outside Android host.
    }
  }

  @override
  Future<void> cancelPromptNotification() async {
    try {
      await _methodChannel.invokeMethod<bool>('cancelPromptNotification');
    } on PlatformException {
      // Non-fatal cleanup.
    } on MissingPluginException {
      // Non-fatal outside Android host.
    }
  }

  @override
  Future<PermissionStatus> getOverlayPermissionStatus() async {
    try {
      final raw = await _methodChannel.invokeMethod<String>(
        'getOverlayPermissionStatus',
      );
      return _parsePermission(raw);
    } on PlatformException {
      return PermissionStatus.unknown;
    } on MissingPluginException {
      return PermissionStatus.unknown;
    }
  }

  @override
  Future<PermissionStatus> requestOverlayPermission() async {
    try {
      final raw = await _methodChannel.invokeMethod<String>(
        'requestOverlayPermission',
      );
      return _parsePermission(raw);
    } on PlatformException {
      return PermissionStatus.unknown;
    } on MissingPluginException {
      return PermissionStatus.unknown;
    }
  }

  @override
  Future<bool> showOverlay(OverlayPayload payload) async {
    try {
      return await _methodChannel.invokeMethod<bool>(
            'showOverlayModal',
            payload.toMap(),
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> dismissOverlay() async {
    try {
      await _methodChannel.invokeMethod<bool>('dismissOverlayModal');
    } on PlatformException {
      // Non-fatal cleanup.
    } on MissingPluginException {
      // Non-fatal outside Android host.
    }
  }

  @override
  Future<bool> playWavBase64(String audioB64) async {
    if (audioB64.trim().isEmpty) return false;
    try {
      return await _methodChannel.invokeMethod<bool>('playAudioB64', {
            'audioB64': audioB64,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _methodChannel.invokeMethod<bool>('stopAudio');
    } on PlatformException {
      // Non-fatal cleanup.
    } on MissingPluginException {
      // Non-fatal outside Android host.
    }
  }

  @override
  Future<void> setCallAudioFocus(bool active) async {
    try {
      await _methodChannel.invokeMethod<bool>('setCallAudioFocus', {
        'active': active,
      });
    } on PlatformException {
      // Non-fatal outside Android audio manager.
    } on MissingPluginException {
      // Non-fatal outside Android host.
    }
  }

  @override
  bool get isSupported => true;

  @override
  Future<PermissionStatus> getMicPermissionStatus() async {
    try {
      final raw = await _methodChannel.invokeMethod<String>(
        'getMicPermissionStatus',
      );
      return _parsePermission(raw);
    } on PlatformException {
      return PermissionStatus.unknown;
    } on MissingPluginException {
      return PermissionStatus.unknown;
    }
  }

  @override
  Future<PermissionStatus> requestMicPermission() async {
    try {
      final raw = await _methodChannel.invokeMethod<String>(
        'requestMicPermission',
      );
      return _parsePermission(raw);
    } on PlatformException {
      return PermissionStatus.unknown;
    } on MissingPluginException {
      return PermissionStatus.unknown;
    }
  }

  @override
  Future<bool> startRecording({
    Duration maxDuration = const Duration(seconds: 29),
    RecordingPurpose purpose = RecordingPurpose.excuse,
  }) async {
    try {
      return await _methodChannel.invokeMethod<bool>('startRecording', {
            'maxDurationMs': maxDuration.inMilliseconds,
            'purpose': purpose.wireValue,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<Uint8List?> stopRecording() async {
    try {
      return await _methodChannel.invokeMethod<Uint8List>('stopRecording');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> cancelRecording() async {
    try {
      await _methodChannel.invokeMethod<bool>('cancelRecording');
    } on PlatformException {
      // Non-fatal cleanup.
    } on MissingPluginException {
      // Non-fatal outside Android host.
    }
  }

  @override
  Future<bool> get isRecording async {
    try {
      return await _methodChannel.invokeMethod<bool>('isRecording') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Lists launchable apps resolved via least-privilege `<queries>` so the
  /// protected-app request sheet can offer an app picker.
  Future<List<InstalledAppInfo>> getInstalledApps() async {
    try {
      final raw = await _methodChannel.invokeMethod<List<dynamic>>(
        'getInstalledApps',
      );
      if (raw == null) return const [];
      final apps = <InstalledAppInfo>[];
      for (final entry in raw) {
        if (entry is Map) {
          final pkg = (entry['packageName'] as String?)?.trim();
          final name = (entry['displayName'] as String?)?.trim();
          if (pkg != null && pkg.isNotEmpty && name != null && name.isNotEmpty) {
            apps.add(InstalledAppInfo(packageName: pkg, displayName: name));
          }
        }
      }
      return apps;
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  void _ensureStreamsAttached() {
    if (_streamsAttached || _disposed) return;

    final obsSub = _observationChannel.receiveBroadcastStream().listen(
      (dynamic event) {
        if (_disposed || event is! Map) return;
        final mapped = ActivityEventMapper.fromPlatformMap(
          Map<String, Object?>.from(event),
        );
        if (mapped != null) {
          _observations.add(mapped);
        }
      },
      onError: (Object error) {
        if (!_disposed) _observations.addError(error);
      },
    );

    final statusSub = _statusChannel.receiveBroadcastStream().listen(
      (dynamic event) {
        if (_disposed || event is! Map) return;
        final type = event['type'] as String?;
        final message = event['message'] as String?;
        switch (type) {
          case 'permission_revoked':
            _observations.addError(
              StateError(
                message ?? 'Usage Access was revoked during your session.',
              ),
            );
          case 'collector_error':
            _observations.addError(
              StateError(message ?? 'Android activity collector interrupted.'),
            );
          case 'notification_stop_requested':
            final callback = onNotificationStopRequested;
            if (callback != null) unawaited(callback());
          case 'app_resumed':
            onAppResumed?.call();
            if (_pendingActionReady) {
              unawaited(_checkPendingAction());
            }
          case 'screen_off':
            onScreenStateChanged?.call(false);
          case 'screen_on':
            onScreenStateChanged?.call(true);
          case 'overlay_answer':
            onOverlayAnswer?.call();
          case 'overlay_submit_excuse':
            final excuse = message?.trim() ?? '';
            if (excuse.isNotEmpty) {
              final callback = onOverlaySubmitExcuse;
              if (callback != null) unawaited(callback(excuse));
            }
          case 'overlay_submit_audio':
            final rawBytes = event['audioBytes'];
            if (rawBytes is Uint8List && rawBytes.isNotEmpty) {
              final callback = onOverlaySubmitAudio;
              if (callback != null) unawaited(callback(rawBytes));
            }
          case 'voice_sample_ready':
            final rawBytes = event['audioBytes'];
            if (rawBytes is Uint8List && rawBytes.isNotEmpty) {
              onVoiceSampleReady?.call(rawBytes);
            }
          case 'overlay_decline':
            onOverlayDecline?.call();
          case 'overlay_dismiss':
            onOverlayDismiss?.call();
          case 'overlay_dismiss_after_reject':
            onOverlayDismissAfterReject?.call();
          case 'recording_max_reached':
            onRecordingMaxReached?.call();
          case 'voice_sample_max_reached':
            onVoiceSampleMaxReached?.call();
        }
      },
    );

    _nativeObservationSub = obsSub;
    _nativeStatusSub = statusSub;
    _streamsAttached = true;
  }

  Future<void> _checkPendingAction() async {
    try {
      final pending = await _methodChannel.invokeMethod<String>(
        'consumePendingAction',
      );
      if (pending == 'stop') {
        final callback = onNotificationStopRequested;
        if (callback != null) await callback();
      }
    } on PlatformException {
      // Ignore if host cannot respond.
    } on MissingPluginException {
      // Ignore in non-Android environments.
    }
  }

  static PermissionStatus _parsePermission(String? raw) => switch (raw) {
    'granted' => PermissionStatus.granted,
    'denied' => PermissionStatus.denied,
    'permanentlyDeniedOrRestricted' =>
      PermissionStatus.permanentlyDeniedOrRestricted,
    'notRequired' => PermissionStatus.notRequired,
    _ => PermissionStatus.unknown,
  };

  Future<void> dispose() async {
    _disposed = true;
    await _nativeObservationSub?.cancel();
    await _nativeStatusSub?.cancel();
    await _observations.close();
  }
}
