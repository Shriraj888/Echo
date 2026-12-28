import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/interfaces/activity_monitor.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/permission_status.dart';
import '../../domain/models/protected_app_request.dart';
import '../../domain/services/activity_event_mapper.dart';

/// Metadata-enriched foreground window event emitted by the Win32 collector.
final class WindowsWindowEvent {
  const WindowsWindowEvent({
    this.observation,
    this.isAuthenticChrome = false,
    this.isPrivateBrowserWindow = false,
    this.isSessionLocked = false,
  });

  final ActivityObservation? observation;
  final bool isAuthenticChrome;
  final bool isPrivateBrowserWindow;
  final bool isSessionLocked;
}

/// Dart facade over the native Win32 foreground-window monitor
/// (`windows/runner/window_monitor.cpp`).
final class WindowsNativeWindowMonitor implements ActivityMonitor {
  WindowsNativeWindowMonitor({
    this._methodChannel = const MethodChannel('echo/windows_activity'),
    this._eventChannel = const EventChannel('echo/windows_activity_events'),
  });

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  final StreamController<ActivityObservation> _observations =
      StreamController<ActivityObservation>.broadcast();
  final StreamController<WindowsWindowEvent> _windowEvents =
      StreamController<WindowsWindowEvent>.broadcast();

  StreamSubscription<dynamic>? _nativeSub;
  bool _isMonitoring = false;

  Stream<WindowsWindowEvent> get windowEvents => _windowEvents.stream;

  void attach() {
    if (_nativeSub != null) return;
    _nativeSub = _eventChannel.receiveBroadcastStream().listen(
      (dynamic raw) {
        if (raw is! Map) return;
        final map = Map<String, Object?>.from(raw);
        final locked = map['isSessionLocked'] == true;
        if (locked && map['eventId'] == null) {
          if (!_windowEvents.isClosed) {
            _windowEvents.add(const WindowsWindowEvent(isSessionLocked: true));
          }
          return;
        }
        if (map['isSessionLocked'] == false && map['eventId'] == null) {
          if (!_windowEvents.isClosed) {
            _windowEvents.add(const WindowsWindowEvent(isSessionLocked: false));
          }
          return;
        }
        final observation = ActivityEventMapper.fromPlatformMap(map);
        if (observation == null) return;
        final isAuthenticChrome = map['isAuthenticChrome'] == true;
        final isPrivate = map['isPrivateBrowserWindow'] == true;
        if (kDebugMode) {
          debugPrint(
            '[echo-win32] id=${observation.identifier} name="${observation.displayName}" '
            'title="${observation.title ?? ""}" chromeAuth=$isAuthenticChrome priv=$isPrivate',
          );
        }
        if (!_windowEvents.isClosed) {
          _windowEvents.add(
            WindowsWindowEvent(
              observation: observation,
              isAuthenticChrome: isAuthenticChrome,
              isPrivateBrowserWindow: isPrivate,
              isSessionLocked: map['isSessionLocked'] == true,
            ),
          );
        }
        if (!_observations.isClosed) {
          _observations.add(observation);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!_windowEvents.isClosed) {
          _windowEvents.addError(error, stackTrace);
        }
        if (!_observations.isClosed) {
          _observations.addError(error, stackTrace);
        }
      },
    );
  }

  @override
  ActivityPlatform get platform => ActivityPlatform.windows;

  @override
  bool get isSimulated => false;

  @override
  String get signalDescription =>
      'Active desktop window & sanitized title (Win32 foreground hook)';

  @override
  Stream<ActivityObservation> get observations => _observations.stream;

  @override
  Future<bool> get isMonitoring async => _isMonitoring;

  @override
  Future<PermissionStatus> getPermissionStatus() async {
    return PermissionStatus.notRequired;
  }

  @override
  Future<PermissionStatus> requestPermission() async {
    return PermissionStatus.notRequired;
  }

  @override
  Future<void> startMonitoring(MonitoringOptions options) async {
    attach();
    try {
      final ok =
          await _methodChannel.invokeMethod<bool>('startMonitoring') ?? false;
      _isMonitoring = ok;
    } on PlatformException {
      _isMonitoring = false;
      rethrow;
    } on MissingPluginException {
      _isMonitoring = false;
    }
  }

  @override
  Future<void> stopMonitoring() async {
    _isMonitoring = false;
    try {
      await _methodChannel.invokeMethod<bool>('stopMonitoring');
    } on PlatformException {
      // Non-fatal teardown.
    } on MissingPluginException {
      // Non-fatal outside Windows host.
    }
  }

  Future<List<InstalledAppInfo>> listRunningApps() async {
    try {
      final raw = await _methodChannel.invokeListMethod<dynamic>(
        'listRunningApps',
      );
      if (raw == null) return const [];
      final apps = <InstalledAppInfo>[];
      for (final entry in raw) {
        if (entry is! Map) continue;
        final pkg = entry['packageName'];
        final name = entry['displayName'];
        if (pkg is String && pkg.isNotEmpty && name is String && name.isNotEmpty) {
          apps.add(InstalledAppInfo(packageName: pkg, displayName: name));
        }
      }
      return apps;
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  Future<void> setActiveSession(bool active) async {
    try {
      await _methodChannel.invokeMethod<bool>('setActiveSession', {
        'active': active,
      });
    } on PlatformException {
      // Non-fatal UI/tray sync.
    } on MissingPluginException {
      // Non-fatal outside Windows host.
    }
  }

  Future<String?> loadOrCreateBridgeToken() async {
    try {
      return await _methodChannel.invokeMethod<String>(
        'loadOrCreateBridgeToken',
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<String?> rotateBridgeToken() async {
    try {
      return await _methodChannel.invokeMethod<String>('rotateBridgeToken');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> dispose() async {
    await stopMonitoring();
    await _nativeSub?.cancel();
    _nativeSub = null;
    await _windowEvents.close();
    await _observations.close();
  }
}
