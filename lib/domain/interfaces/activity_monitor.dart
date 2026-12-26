import '../models/activity_observation.dart';
import '../models/permission_status.dart';

/// Configuration passed when starting a platform activity collector.
final class MonitoringOptions {
  const MonitoringOptions({
    required this.sessionId,
    this.taskLabel = 'Focus session',
    this.pollInterval = const Duration(seconds: 3),
  });

  final String sessionId;
  final String taskLabel;
  final Duration pollInterval;
}

/// Shared contract implemented by Android, Windows, and fake dev collectors.
abstract interface class ActivityMonitor {
  Future<PermissionStatus> getPermissionStatus();
  Future<PermissionStatus> requestPermission();
  Stream<ActivityObservation> get observations;
  Future<void> startMonitoring(MonitoringOptions options);
  Future<void> stopMonitoring();
  Future<bool> get isMonitoring;

  /// Human-readable description of what this collector observes on this device.
  String get signalDescription;

  /// Platform family represented by this collector.
  ActivityPlatform get platform;

  /// Whether this collector is simulated for development/testing.
  bool get isSimulated;
}
