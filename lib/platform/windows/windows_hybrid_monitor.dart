import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/clock.dart';
import '../../domain/interfaces/activity_monitor.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/permission_status.dart';
import 'windows_bridge_controller.dart';
import 'windows_extension_monitor.dart';
import 'windows_native_window_monitor.dart';

/// Unified Windows activity monitor arbitrating between:
/// 1. Native Win32 foreground windows (`WindowsNativeWindowMonitor`)
/// 2. Paired Chrome MV3 extension tabs (`WindowsExtensionMonitor`)
///
/// Arbitration rule:
/// - Non-Chrome desktop apps, spoofed/unverified `chrome.exe`, and Incognito
///   windows emit immediately from Win32 (with Incognito titles stripped).
/// - Verified Google Chrome emits from Win32 **only** if the extension bridge
///   has not sent a fresh foreground tab observation within
///   [chromeBridgeGraceWindow] (default 2s). That prevents double-signals when
///   Bridge mode is working while closing the loophole if a user disables the
///   extension, uses a second Chrome profile, or opens `chrome://` pages.
final class WindowsHybridMonitor
    implements ActivityMonitor, WindowsBridgeController {
  WindowsHybridMonitor({
    required this.nativeMonitor,
    required this.extensionMonitor,
    this._scheduler = const SystemTimerScheduler(),
    this.chromeBridgeGraceWindow = const Duration(seconds: 2),
  });

  final WindowsNativeWindowMonitor nativeMonitor;
  final WindowsExtensionMonitor extensionMonitor;
  final TimerScheduler _scheduler;
  final Duration chromeBridgeGraceWindow;

  final StreamController<ActivityObservation> _observations =
      StreamController<ActivityObservation>.broadcast();

  void Function(bool locked)? onLockStateChanged;

  StreamSubscription<WindowsWindowEvent>? _win32Sub;
  StreamSubscription<ActivityObservation>? _extensionSub;
  ScheduledTimer? _chromeFallbackTimer;
  bool _isMonitoring = false;
  bool _locked = false;
  int _extensionSeq = 0;
  bool _attached = false;

  void attach() {
    if (_attached) return;
    _attached = true;
    nativeMonitor.attach();
    _win32Sub = nativeMonitor.windowEvents.listen(
      _onWin32Event,
      onError: (Object error) {
        if (!_observations.isClosed) {
          _observations.addError(error);
        }
      },
    );
    _extensionSub = extensionMonitor.observations.listen(_onExtensionEvent);
  }

  void _onWin32Event(WindowsWindowEvent event) {
    if (!_isMonitoring) return;
    if (event.observation == null) {
      _locked = event.isSessionLocked;
      _cancelChromeFallback();
      onLockStateChanged?.call(event.isSessionLocked);
      return;
    }
    if (event.isSessionLocked) {
      _locked = true;
      _cancelChromeFallback();
      onLockStateChanged?.call(true);
      return;
    }
    _locked = false;
    final observation = event.observation!;

    // Only defer authentic, non-private Google Chrome windows to the bridge.
    // Always schedule a fallback timer checking whether a NEW extension event
    // arrives after this Win32 switch so switching quickly to Profile 2 or
    // `chrome://` is never permanently blinded by an earlier Profile 1 event.
    if (event.isAuthenticChrome && !event.isPrivateBrowserWindow) {
      final seqAtSwitch = _extensionSeq;
      if (kDebugMode) {
        debugPrint(
          '[echo-hybrid] deferring chrome.exe for ${chromeBridgeGraceWindow.inMilliseconds}ms '
          '(seq=$seqAtSwitch title="${observation.title ?? ""}")',
        );
      }
      _cancelChromeFallback();
      _chromeFallbackTimer = _scheduler.schedule(
        chromeBridgeGraceWindow,
        () {
          if (!_isMonitoring || _locked || _extensionSeq != seqAtSwitch) {
            return;
          }
          if (kDebugMode) {
            debugPrint(
              '[echo-hybrid] chrome fallback emitted: ${observation.identifier} title="${observation.title ?? ""}"',
            );
          }
          if (!_observations.isClosed) {
            _observations.add(observation);
          }
        },
      );
      return;
    }

    _cancelChromeFallback();
    if (!_observations.isClosed) {
      _observations.add(observation);
    }
  }

  void _onExtensionEvent(ActivityObservation observation) {
    if (!_isMonitoring || _locked) return;
    _extensionSeq++;
    if (kDebugMode) {
      debugPrint(
        '[echo-hybrid] extension event #$_extensionSeq: host=${observation.identifier} title="${observation.title ?? ""}"',
      );
    }
    _cancelChromeFallback();
    if (!_observations.isClosed) {
      _observations.add(observation);
    }
  }

  void _cancelChromeFallback() {
    _chromeFallbackTimer?.cancel();
    _chromeFallbackTimer = null;
  }

  @override
  ActivityPlatform get platform => ActivityPlatform.windows;

  @override
  bool get isSimulated => false;

  @override
  String get signalDescription =>
      'Desktop apps (Win32) + Chrome tabs (authenticated loopback bridge)';

  @override
  Stream<ActivityObservation> get observations => _observations.stream;

  @override
  Future<bool> get isMonitoring async => _isMonitoring;

  @override
  Future<PermissionStatus> getPermissionStatus() async {
    return nativeMonitor.getPermissionStatus();
  }

  @override
  Future<PermissionStatus> requestPermission() async {
    await extensionMonitor.startServer();
    return nativeMonitor.requestPermission();
  }

  @override
  Future<void> startMonitoring(MonitoringOptions options) async {
    attach();
    _cancelChromeFallback();
    // Start native Win32 tracking first. Bridge bind failure degrades gracefully
    // (surfacing lastError in Settings) rather than blocking desktop tracking.
    await nativeMonitor.startMonitoring(options);
    await nativeMonitor.setActiveSession(true);
    try {
      await extensionMonitor.startMonitoring(options);
    } catch (_) {
      // extensionMonitor.lastError retains the exact bind failure message.
    }
    _isMonitoring = true;
  }

  @override
  Future<void> stopMonitoring() async {
    _isMonitoring = false;
    _cancelChromeFallback();
    await Future.wait([
      nativeMonitor.setActiveSession(false),
      nativeMonitor.stopMonitoring(),
      extensionMonitor.stopMonitoring(),
    ]);
  }

  @override
  String get bridgeUrl => extensionMonitor.bridgeUrl;

  @override
  String get authToken => extensionMonitor.authToken;

  @override
  bool get isExtensionConnected => extensionMonitor.isExtensionConnected;

  @override
  String? get lastError => extensionMonitor.lastError;

  @override
  void queueCloseTab(ActivityObservation observation) {
    extensionMonitor.queueCloseTab(observation);
  }

  @override
  void setSessionStartHandler(BridgeSessionStartHandler? handler) {
    extensionMonitor.setSessionStartHandler(handler);
  }

  @override
  void setAuthToken(String token) {
    extensionMonitor.setAuthToken(token);
  }

  @override
  Future<String?> rotateAuthToken() async {
    final rotated = await nativeMonitor.rotateBridgeToken();
    if (rotated != null && rotated.length >= 32) {
      extensionMonitor.setAuthToken(rotated);
      return rotated;
    }
    return extensionMonitor.rotateAuthToken();
  }

  @override
  Future<void> dispose() async {
    _isMonitoring = false;
    _cancelChromeFallback();
    await _win32Sub?.cancel();
    await _extensionSub?.cancel();
    await nativeMonitor.dispose();
    await extensionMonitor.dispose();
    await _observations.close();
  }
}
