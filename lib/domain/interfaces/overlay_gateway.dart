import '../models/permission_status.dart';

/// Platform-agnostic payload describing the active accountability modal.
final class OverlayPayload {
  const OverlayPayload({
    required this.state,
    required this.voiceName,
    required this.task,
    required this.activityLabel,
    required this.message,
    this.requiredCloseTaps = 1,
  });

  final String state;
  final String voiceName;
  final String task;
  final String activityLabel;
  final String message;
  final int requiredCloseTaps;

  Map<String, Object?> toMap() => {
    'state': state,
    'voiceName': voiceName,
    'task': task,
    'activityLabel': activityLabel,
    'message': message,
    'requiredCloseTaps': requiredCloseTaps,
  };
}

/// Platform contract for displaying a phone-call-style accountability modal
/// over other apps when sustained drift is detected.
abstract interface class OverlayGateway {
  Future<PermissionStatus> getOverlayPermissionStatus();
  Future<PermissionStatus> requestOverlayPermission();

  /// Shows or updates the overlay modal. Returns `false` if unavailable or
  /// permission is missing so the caller can fall back to a notification.
  Future<bool> showOverlay(OverlayPayload payload);

  Future<void> dismissOverlay();
}
