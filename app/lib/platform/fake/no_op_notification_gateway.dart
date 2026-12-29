import '../../domain/interfaces/notification_gateway.dart';
import '../../domain/models/permission_status.dart';

/// Safe no-op [NotificationGateway] for non-Android dev environments and tests.
final class NoOpNotificationGateway implements NotificationGateway {
  const NoOpNotificationGateway();

  @override
  Future<PermissionStatus> getNotificationPermissionStatus() async =>
      PermissionStatus.notRequired;

  @override
  Future<PermissionStatus> requestNotificationPermission() async =>
      PermissionStatus.notRequired;

  @override
  Future<void> showPromptNotification({
    required String title,
    required String body,
  }) async {}

  @override
  Future<void> cancelPromptNotification() async {}
}
