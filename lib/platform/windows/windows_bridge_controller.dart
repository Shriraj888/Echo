import '../../domain/models/activity_observation.dart';

/// Callback invoked when the Chrome extension requests starting a focus session
/// through the paired Windows desktop app.
typedef BridgeSessionStartHandler =
    Future<({bool ok, String? sessionId, String? error})> Function({
      required String task,
      required int durationMinutes,
      required String language,
    });

/// Shared interface for Windows monitoring implementations that expose the
/// loopback Chrome extension bridge (implemented by both
/// `WindowsExtensionMonitor` and `WindowsHybridMonitor`).
abstract interface class WindowsBridgeController {
  String get bridgeUrl;
  String get authToken;
  bool get isExtensionConnected;
  String? get lastError;

  void queueCloseTab(ActivityObservation observation);
  void setSessionStartHandler(BridgeSessionStartHandler? handler);
  void setAuthToken(String token);
  Future<String?> rotateAuthToken();
  Future<void> dispose();
}
