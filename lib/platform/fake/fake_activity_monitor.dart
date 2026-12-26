import 'dart:async';

import '../../core/clock.dart';
import '../../domain/interfaces/activity_monitor.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/permission_status.dart';

/// Development and test [ActivityMonitor] that emits normalized observations
/// on demand without invoking any Android or Windows platform APIs.
final class FakeActivityMonitor implements ActivityMonitor {
  FakeActivityMonitor({
    this.platform = ActivityPlatform.android,
    PermissionStatus initialPermission = PermissionStatus.granted,
    this._clock = const SystemClock(),
  }) : _permissionStatus = initialPermission;

  @override
  final ActivityPlatform platform;

  final Clock _clock;
  PermissionStatus _permissionStatus;
  bool _isMonitoring = false;
  int _eventSequence = 0;

  final StreamController<ActivityObservation> _controller =
      StreamController<ActivityObservation>.broadcast();

  @override
  bool get isSimulated => true;

  @override
  String get signalDescription => platform == ActivityPlatform.android
      ? 'Foreground app usage (simulated)'
      : 'Browser tabs & hostnames (simulated)';

  @override
  Stream<ActivityObservation> get observations => _controller.stream;

  @override
  Future<bool> get isMonitoring async => _isMonitoring;

  @override
  Future<PermissionStatus> getPermissionStatus() async => _permissionStatus;

  @override
  Future<PermissionStatus> requestPermission() async {
    _permissionStatus = PermissionStatus.granted;
    return _permissionStatus;
  }

  void setPermissionStatus(PermissionStatus status) {
    _permissionStatus = status;
  }

  @override
  Future<void> startMonitoring(MonitoringOptions options) async {
    _isMonitoring = true;
  }

  @override
  Future<void> stopMonitoring() async {
    _isMonitoring = false;
  }

  /// Emits an observation directly into the stream (useful for tests/dev UI).
  void emit(ActivityObservation observation) {
    if (_controller.isClosed) return;
    _controller.add(observation);
  }

  /// Emits a collector error to exercise fail-safe interruption handling.
  void emitError(Object error) {
    if (_controller.isClosed) return;
    _controller.addError(error);
  }

  /// Convenience builder for emitting a realistic sample observation.
  ActivityObservation emitSample({
    required String identifier,
    required String displayName,
    String? title,
    String? channel,
    bool isProtected = false,
    bool isIncognito = false,
  }) {
    _eventSequence++;
    final isWindows = platform == ActivityPlatform.windows;
    final observation = ActivityObservation(
      eventId: 'fake_${_eventSequence}_${_clock.now().millisecondsSinceEpoch}',
      observedAt: _clock.now(),
      platform: platform,
      kind: isWindows ? ActivityKind.website : ActivityKind.application,
      identifier: identifier,
      displayName: displayName,
      title: isWindows ? title : null,
      channel: isWindows ? channel : null,
      source: isWindows
          ? ActivitySource.chromeExtension
          : ActivitySource.usageStats,
      granularity: isWindows
          ? ActivityGranularity.tab
          : ActivityGranularity.application,
      confidence: 1.0,
      isProtected: isProtected,
      isIncognito: isIncognito,
      isForeground: true,
      collectorVersion: 'fake-1.0',
    );
    emit(observation);
    return observation;
  }

  Future<void> dispose() async {
    _isMonitoring = false;
    await _controller.close();
  }
}
