import '../models/permission_status.dart';

/// Platform-agnostic contract for accountability check-in notifications.
///
/// Phase 2 implements this on Android with a high-priority notification channel
/// (`echo_accountability_prompt`); future releases can swap in richer call UI.
abstract interface class NotificationGateway {
  Future<PermissionStatus> getNotificationPermissionStatus();
  Future<PermissionStatus> requestNotificationPermission();
  Future<void> showPromptNotification({
    required String title,
    required String body,
  });
  Future<void> cancelPromptNotification();
}
