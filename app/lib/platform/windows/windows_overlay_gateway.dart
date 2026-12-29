import 'package:flutter/services.dart';

import '../../domain/interfaces/notification_gateway.dart';
import '../../domain/interfaces/overlay_gateway.dart';
import '../../domain/models/permission_status.dart';

/// Windows desktop check-in interruption gateway backed by Win32 window raise
/// (`HWND_TOPMOST` with `SWP_NOACTIVATE` + `FlashWindowEx`) and system-tray
/// balloon fallback (`windows/runner/window_monitor.cpp`).
///
/// Never uses focus-stealing hacks (`AttachThreadInput` / synthetic keystrokes)
/// and restores prior placement/visibility on dismissal.
final class WindowsOverlayGateway
    implements OverlayGateway, NotificationGateway {
  const WindowsOverlayGateway({
    this._channel = const MethodChannel('echo/windows_overlay'),
  });

  final MethodChannel _channel;

  @override
  Future<PermissionStatus> getOverlayPermissionStatus() async {
    return PermissionStatus.notRequired;
  }

  @override
  Future<PermissionStatus> requestOverlayPermission() async {
    return PermissionStatus.notRequired;
  }

  @override
  Future<bool> showOverlay(OverlayPayload payload) async {
    try {
      return await _channel.invokeMethod<bool>(
            'showOverlay',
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
      await _channel.invokeMethod<bool>('dismissOverlay');
    } on PlatformException {
      // Non-fatal cleanup.
    } on MissingPluginException {
      // Non-fatal outside Windows host.
    }
  }

  @override
  Future<PermissionStatus> getNotificationPermissionStatus() async {
    return PermissionStatus.notRequired;
  }

  @override
  Future<PermissionStatus> requestNotificationPermission() async {
    return PermissionStatus.notRequired;
  }

  @override
  Future<void> showPromptNotification({
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod<bool>('showNotification', {
        'title': title,
        'body': body,
      });
    } on PlatformException {
      // Non-fatal notification fallback.
    } on MissingPluginException {
      // Non-fatal outside Windows host.
    }
  }

  @override
  Future<void> cancelPromptNotification() async {
    try {
      await _channel.invokeMethod<bool>('cancelNotification');
    } on PlatformException {
      // Non-fatal cleanup.
    } on MissingPluginException {
      // Non-fatal outside Windows host.
    }
  }
}
