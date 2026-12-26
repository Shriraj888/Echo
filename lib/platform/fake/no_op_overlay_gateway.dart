import '../../domain/interfaces/overlay_gateway.dart';
import '../../domain/models/permission_status.dart';

/// Safe no-op [OverlayGateway] for Windows (uses in-app modal) and unit tests.
final class NoOpOverlayGateway implements OverlayGateway {
  const NoOpOverlayGateway();

  @override
  Future<PermissionStatus> getOverlayPermissionStatus() async =>
      PermissionStatus.notRequired;

  @override
  Future<PermissionStatus> requestOverlayPermission() async =>
      PermissionStatus.notRequired;

  @override
  Future<bool> showOverlay(OverlayPayload payload) async => false;

  @override
  Future<void> dismissOverlay() async {}
}
