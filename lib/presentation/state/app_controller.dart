import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/config/session_defaults.dart';
import '../../core/errors/echo_error.dart';
import '../../data/api/echo_api_client.dart';
import '../../data/api/echo_api_models.dart';
import '../../data/mock/mock_ai_services.dart';
import '../../domain/interfaces/activity_monitor.dart';
import '../../domain/interfaces/audio_player_gateway.dart';
import '../../domain/interfaces/microphone_recorder.dart';
import '../../domain/interfaces/notification_gateway.dart';
import '../../domain/interfaces/overlay_gateway.dart';
import '../../domain/interfaces/session_store.dart';
import '../../domain/interfaces/settings_store.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/language_mode.dart';
import '../../domain/models/permission_status.dart';
import '../../domain/models/protected_app_request.dart';
import '../../domain/models/session.dart';
import '../../domain/models/user_settings.dart';
import '../../domain/models/voice_profile.dart';
import '../../domain/services/echo_session_controller.dart';
import '../../domain/services/protected_app_policy.dart';
import '../../platform/android/android_activity_monitor.dart';
import '../../platform/fake/no_op_audio_player_gateway.dart';
import '../../platform/fake/no_op_microphone_recorder.dart';
import '../../platform/fake/no_op_notification_gateway.dart';
import '../../platform/fake/no_op_overlay_gateway.dart';
import '../../platform/windows/windows_bridge_controller.dart';
import '../../platform/windows/windows_hybrid_monitor.dart';
import '../../platform/windows/windows_microphone_recorder.dart';

/// Top-level adaptive navigation destinations (`docs/06_UI_UX_SPECIFICATION.md`).
enum EchoDestination { home, focus, voice, history, settings }

/// Coordinates app-level state: navigation, preferences, readiness checks,
/// and completed session history.
final class AppController extends ChangeNotifier {
  AppController({
    required this.settingsStore,
    required this.sessionStore,
    required this.sessionController,
    required this.activityMonitor,
    this.apiClient,
    this.notificationGateway = const NoOpNotificationGateway(),
    this.overlayGateway = const NoOpOverlayGateway(),
    this.audioPlayer = const NoOpAudioPlayerGateway(),
    this.microphoneRecorder = const NoOpMicrophoneRecorder(),
    this.protectedAppPolicy = const ProtectedAppPolicy(),
    this.defaults = SessionDefaults.baseline,
  }) {
    sessionController.addListener(_onSessionChanged);
  }

  SessionState _lastObservedSessionState = SessionState.idle;

  void _onSessionChanged() {
    final next = sessionController.state;
    if (next != _lastObservedSessionState) {
      _lastObservedSessionState = next;
      if (next.isTerminal) {
        unawaited(refreshHistory());
      }
    }
  }

  bool _disposed = false;
  bool _startingVoiceSample = false;
  bool _deletingVoiceClone = false;
  int _voiceSampleEpoch = 0;
  int _settingsEpoch = 0;

  @override
  void dispose() {
    _disposed = true;
    sessionController.removeListener(_onSessionChanged);
    super.dispose();
  }

  final SettingsStore settingsStore;
  final SessionStore sessionStore;
  final EchoSessionController sessionController;
  final ActivityMonitor activityMonitor;
  final EchoApiClient? apiClient;
  final NotificationGateway notificationGateway;
  final OverlayGateway overlayGateway;
  final AudioPlayerGateway audioPlayer;
  final MicrophoneRecorder microphoneRecorder;
  final ProtectedAppPolicy protectedAppPolicy;
  final SessionDefaults defaults;

  EchoDestination _destination = EchoDestination.home;
  UserSettings _settings = const UserSettings();
  List<SessionRecap> _history = const [];
  PermissionStatus _monitoringPermission = PermissionStatus.unknown;
  PermissionStatus _notificationPermission = PermissionStatus.unknown;
  PermissionStatus _overlayPermission = PermissionStatus.unknown;
  PermissionStatus _micPermission = PermissionStatus.unknown;
  bool _initialized = false;
  String? _lastInterventionBanner;

  BackendHealth? _backendHealth;
  bool _checkingBackend = false;
  String? _backendError;
  bool _voicesLoadedFromBackend = false;
  List<DefaultVoice> _availableDefaultVoices = kPhase1DefaultVoices;
  String? _lastPreviewText;

  bool _recordingVoiceSample = false;
  Uint8List? _voiceSampleBytes;
  bool _uploadingVoiceClone = false;
  String? _voiceCloneMessage;

  EchoDestination get destination => _destination;
  UserSettings get settings => _settings;
  List<SessionRecap> get history => _history;
  PermissionStatus get monitoringPermission => _monitoringPermission;
  PermissionStatus get notificationPermission => _notificationPermission;
  PermissionStatus get overlayPermission => _overlayPermission;
  PermissionStatus get micPermission => _micPermission;
  bool get recordingVoiceSample => _recordingVoiceSample;
  Uint8List? get voiceSampleBytes => _voiceSampleBytes;
  bool get uploadingVoiceClone => _uploadingVoiceClone;
  String? get voiceCloneMessage => _voiceCloneMessage;
  bool get initialized => _initialized;
  String? get lastInterventionBanner => _lastInterventionBanner;
  BackendHealth? get backendHealth => _backendHealth;
  bool get checkingBackend => _checkingBackend;
  String? get backendError => _backendError;
  bool get voicesLoadedFromBackend => _voicesLoadedFromBackend;
  List<DefaultVoice> get availableDefaultVoices => _availableDefaultVoices;
  String? get lastPreviewText => _lastPreviewText;
  List<ProtectedAppRequest> get builtInProtectedApps {
    final isWindows = activityMonitor.platform == ActivityPlatform.windows;
    final seen = <String>{};
    return [
      for (final entry in ProtectedAppPolicy.builtInEssentials)
        if (entry.packageName.toLowerCase().endsWith('.exe') == isWindows &&
            seen.add(entry.displayName.toLowerCase()))
          entry,
    ];
  }

  String? get windowsBridgeUrl => activityMonitor is WindowsBridgeController
      ? (activityMonitor as WindowsBridgeController).bridgeUrl
      : null;

  String? get windowsBridgeToken => activityMonitor is WindowsBridgeController
      ? (activityMonitor as WindowsBridgeController).authToken
      : null;

  bool get isWindowsExtensionConnected =>
      activityMonitor is WindowsBridgeController &&
      (activityMonitor as WindowsBridgeController).isExtensionConnected;

  String? get windowsBridgeError => activityMonitor is WindowsBridgeController
      ? (activityMonitor as WindowsBridgeController).lastError
      : null;

  void refreshBridgeUi() {
    notifyListeners();
  }

  Future<String?> rotateWindowsBridgeToken() async {
    final monitor = activityMonitor;
    if (monitor is! WindowsBridgeController) return null;
    final next = await (monitor as WindowsBridgeController).rotateAuthToken();
    notifyListeners();
    return next;
  }

  Future<void> initialize() async {
    _settings = await settingsStore.load();
    _history = await sessionStore.loadRecaps();
    _monitoringPermission = await activityMonitor.getPermissionStatus();
    _notificationPermission = await notificationGateway
        .getNotificationPermissionStatus();
    _overlayPermission = await overlayGateway.getOverlayPermissionStatus();
    _micPermission = await microphoneRecorder.getMicPermissionStatus();
    await sessionController.restoreInterruptedSession();
    if (activityMonitor is AndroidActivityMonitor) {
      await (activityMonitor as AndroidActivityMonitor).consumePendingAction();
    }
    _initialized = true;
    notifyListeners();
    if (_settings.useLiveBackend && apiClient != null) {
      unawaited(checkBackendConnection());
    }
  }

  void selectDestination(EchoDestination next) {
    if (_destination == next) return;
    _destination = next;
    notifyListeners();
  }

  Future<void> refreshHistory() async {
    _history = await sessionStore.loadRecaps();
    notifyListeners();
  }

  Future<void> refreshPermissionStatus() async {
    _monitoringPermission = await activityMonitor.getPermissionStatus();
    _notificationPermission = await notificationGateway
        .getNotificationPermissionStatus();
    _overlayPermission = await overlayGateway.getOverlayPermissionStatus();
    _micPermission = await microphoneRecorder.getMicPermissionStatus();
    notifyListeners();
  }

  Future<void> requestMicPermission() async {
    _micPermission = await microphoneRecorder.requestMicPermission();
    notifyListeners();
  }

  Future<void> updateMicrophoneEnabled(bool enabled) async {
    if (!enabled) {
      cancelVoiceSampleRecordingSilently();
      await _saveSettings(_settings.copyWith(microphoneEnabled: false));
      return;
    }
    if (!microphoneRecorder.isSupported) return;
    if (!_micPermission.allowsMonitoring) {
      _micPermission = await microphoneRecorder.requestMicPermission();
    }
    await _saveSettings(
      _settings.copyWith(microphoneEnabled: _micPermission.allowsMonitoring),
    );
  }

  void setVoiceSampleBytes(Uint8List bytes) {
    _recordingVoiceSample = false;
    if (bytes.length <= 44) {
      _voiceSampleBytes = null;
      _voiceCloneMessage =
          'No audio captured — try speaking clearly closer to the mic.';
    } else {
      _voiceSampleBytes = bytes;
      _voiceCloneMessage =
          'Sample captured (${(bytes.length / 1024).round()} KB in memory). Ready to create clone.';
    }
    notifyListeners();
  }

  Future<bool> startVoiceSampleRecording() async {
    if (_startingVoiceSample || _recordingVoiceSample) return false;
    _startingVoiceSample = true;
    final epoch = ++_voiceSampleEpoch;
    _voiceCloneMessage = null;
    try {
      if (!microphoneRecorder.isSupported) {
        _voiceCloneMessage =
            'Microphone capture is not available on this device.';
        notifyListenersIfAlive();
        return false;
      }
      if (!_settings.microphoneEnabled) {
        _voiceCloneMessage = 'Microphone access is turned off in Settings.';
        notifyListenersIfAlive();
        return false;
      }
      var status = await microphoneRecorder.getMicPermissionStatus();
      if (_disposed || epoch != _voiceSampleEpoch) return false;
      if (!status.allowsMonitoring) {
        status = await microphoneRecorder.requestMicPermission();
        _micPermission = status;
        if (_disposed || epoch != _voiceSampleEpoch) return false;
      }
      if (!status.allowsMonitoring) {
        _voiceCloneMessage =
            'Grant Microphone permission to record a voice-clone sample.';
        notifyListenersIfAlive();
        return false;
      }
      final started = await microphoneRecorder.startRecording(
        maxDuration: defaults.recordedSpeechLimit,
        purpose: RecordingPurpose.voiceClone,
      );
      if (_disposed || epoch != _voiceSampleEpoch) {
        if (started) unawaited(microphoneRecorder.cancelRecording());
        return false;
      }
      _recordingVoiceSample = started;
      if (!started) {
        _voiceCloneMessage = 'Could not start microphone recording.';
      }
      notifyListenersIfAlive();
      return started;
    } finally {
      if (epoch == _voiceSampleEpoch) {
        _startingVoiceSample = false;
      }
    }
  }

  Future<void> stopVoiceSampleRecording() async {
    final epoch = ++_voiceSampleEpoch;
    _startingVoiceSample = false;
    _recordingVoiceSample = false;
    final bytes = await microphoneRecorder.stopRecording();
    if (_disposed || epoch != _voiceSampleEpoch) return;
    if (bytes != null && bytes.length > 44) {
      final silent =
          microphoneRecorder is WindowsMicrophoneRecorder &&
          await (microphoneRecorder as WindowsMicrophoneRecorder)
              .wasLastCaptureSilent();
      if (_disposed || epoch != _voiceSampleEpoch) return;
      _voiceSampleBytes = silent ? null : bytes;
      _voiceCloneMessage = silent
          ? 'Only silence was captured. Check Windows microphone privacy/mute settings and try again.'
          : 'Sample ready (${(bytes.length / 1024).round()} KB in memory, never saved to disk).';
    } else if (_voiceSampleBytes == null) {
      _voiceCloneMessage =
          'No audio captured — try speaking clearly closer to the mic.';
    }
    notifyListenersIfAlive();
  }

  void discardVoiceSample() {
    _voiceSampleEpoch++;
    _startingVoiceSample = false;
    _voiceSampleBytes = null;
    _voiceCloneMessage = null;
    if (_recordingVoiceSample) {
      _recordingVoiceSample = false;
      unawaited(microphoneRecorder.cancelRecording());
    }
    notifyListenersIfAlive();
  }

  /// Cancels an active voice-sample capture without notifying synchronously,
  /// making it safe to call from a widget's `dispose()`.
  bool cancelVoiceSampleRecordingSilently() {
    _voiceSampleEpoch++;
    if (!_recordingVoiceSample && !_startingVoiceSample) return false;
    final wasRecording = _recordingVoiceSample;
    _recordingVoiceSample = false;
    _startingVoiceSample = false;
    if (wasRecording) {
      unawaited(microphoneRecorder.cancelRecording());
    }
    return true;
  }

  void notifyListenersIfAlive() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<bool> createVoiceClone({String name = 'My Echo Voice'}) async {
    if (_uploadingVoiceClone || _recordingVoiceSample || _startingVoiceSample) {
      return false;
    }
    final client = apiClient;
    final sample = _voiceSampleBytes;
    if (!_settings.voiceProfile.cloneConsentGranted) {
      _voiceCloneMessage =
          'Check the explicit consent box before creating a voice clone.';
      notifyListenersIfAlive();
      return false;
    }
    if (sample == null || sample.isEmpty) {
      _voiceCloneMessage = 'Record a short voice sample first.';
      notifyListenersIfAlive();
      return false;
    }
    if (client == null || !_settings.useLiveBackend) {
      _voiceCloneMessage =
          'Enable Use live Echo backend in Settings before creating a clone.';
      notifyListenersIfAlive();
      return false;
    }

    final settingsEpoch = _settingsEpoch;
    _uploadingVoiceClone = true;
    _backendError = null;
    _voiceCloneMessage = 'Creating voice clone…';
    notifyListenersIfAlive();
    try {
      final created = await client.createVoice(
        audioBytes: sample,
        consent: true,
        language: _settings.languageMode,
        name: name,
      );
      final voiceId = created.voiceId.trim();
      if (voiceId.isEmpty) {
        _voiceCloneMessage =
            'Backend did not return a valid voice ID. Please try again.';
        return false;
      }
      _voiceSampleBytes = null;
      if (_disposed ||
          _settingsEpoch != settingsEpoch ||
          !_settings.voiceProfile.cloneConsentGranted) {
        return false;
      }
      await _saveSettings(
        _settings.copyWith(
          voiceProfile: VoiceProfile(
            source: VoiceSource.clone,
            language: _settings.languageMode,
            voiceId: voiceId,
            displayName: name,
            cloneConsentGranted: true,
          ),
        ),
      );
      _voiceCloneMessage = 'Voice clone ready (audio sample cleared from memory).';
      return true;
    } on EchoError catch (err) {
      _backendError = err.message;
      _voiceCloneMessage = err.message;
      return false;
    } finally {
      _uploadingVoiceClone = false;
      notifyListenersIfAlive();
    }
  }

  Future<void> requestMonitoringPermission() async {
    _monitoringPermission = await activityMonitor.requestPermission();
    notifyListeners();
  }

  Future<void> requestNotificationPermission() async {
    _notificationPermission = await notificationGateway
        .requestNotificationPermission();
    notifyListeners();
  }

  Future<void> requestOverlayPermission() async {
    _overlayPermission = await overlayGateway.requestOverlayPermission();
    notifyListeners();
  }

  Future<List<InstalledAppInfo>> loadInstalledApps() async {
    final monitor = activityMonitor;
    if (monitor is AndroidActivityMonitor) {
      return monitor.getInstalledApps();
    }
    if (monitor is WindowsHybridMonitor) {
      return monitor.nativeMonitor.listRunningApps();
    }
    return const [];
  }

  /// Submits a user request to exclude an app from monitoring.
  ///
  /// Requests go through [ProtectedAppPolicy] so entertainment apps cannot be
  /// silently whitelisted and mid-session approvals are blocked.
  Future<ProtectedAppRequest> submitProtectedAppRequest({
    required String packageName,
    required String displayName,
    required String reason,
  }) async {
    final evaluated = protectedAppPolicy.evaluateRequest(
      packageName: packageName,
      displayName: displayName,
      reason: reason,
      requestedAt: sessionController.now(),
      isSessionActive: sessionController.state.isActive,
    );
    final updated = [
      evaluated,
      for (final existing in _settings.protectedAppRequests)
        if (existing.packageName.toLowerCase() !=
            evaluated.packageName.toLowerCase())
          existing,
    ];
    await _saveSettings(_settings.copyWith(protectedAppRequests: updated));
    return evaluated;
  }

  Future<void> removeProtectedAppRequest(String packageName) async {
    final lower = packageName.trim().toLowerCase();
    final updated = [
      for (final existing in _settings.protectedAppRequests)
        if (existing.packageName.toLowerCase() != lower) existing,
    ];
    await _saveSettings(_settings.copyWith(protectedAppRequests: updated));
  }

  Future<void> updateDefaultDuration(int minutes) async {
    final clamped = minutes.clamp(
      defaults.minDurationMinutes,
      defaults.maxDurationMinutes,
    );
    await _saveSettings(_settings.copyWith(defaultDurationMinutes: clamped));
  }

  Future<void> updateLanguage(LanguageMode mode) async {
    final updatedVoice = _settings.voiceProfile.copyWith(language: mode);
    await _saveSettings(
      _settings.copyWith(languageMode: mode, voiceProfile: updatedVoice),
    );
  }

  Future<void> selectDefaultVoice(DefaultVoice voice) async {
    final profile = VoiceProfile(
      source: VoiceSource.bulbul,
      language: _settings.languageMode,
      speakerId: voice.id,
      displayName: voice.name,
      cloneConsentGranted: false,
    );
    await _saveSettings(_settings.copyWith(voiceProfile: profile));
  }

  Future<void> updateCloneConsent(bool granted) async {
    final current = _settings.voiceProfile;
    final next = granted
        ? current.copyWith(
            source: VoiceSource.clone,
            cloneConsentGranted: true,
            displayName: 'Your voice (setup pending)',
          )
        : VoiceProfile.defaultFallback.copyWith(
            language: _settings.languageMode,
          );
    await _saveSettings(_settings.copyWith(voiceProfile: next));
  }

  Future<void> updateRetainHistory(bool retain) async {
    await _saveSettings(_settings.copyWith(retainHistory: retain));
  }

  Future<void> updateDeveloperMode(bool enabled) async {
    await _saveSettings(_settings.copyWith(developerMode: enabled));
  }

  Future<bool> updateBackendBaseUrl(String rawUrl) async {
    if (sessionController.state.isActive) {
      _backendError =
          'End the active focus session before changing the backend URL.';
      notifyListenersIfAlive();
      return false;
    }
    final trimmed = rawUrl.trim();
    final parsed = Uri.tryParse(trimmed);
    if (trimmed.isEmpty ||
        parsed == null ||
        !parsed.hasScheme ||
        (parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      _backendError = 'Enter a valid http:// or https:// backend URL.';
      notifyListenersIfAlive();
      return false;
    }
    final isLoopback =
        parsed.host == '127.0.0.1' ||
        parsed.host == 'localhost' ||
        parsed.host == '::1';
    if (kReleaseMode && parsed.scheme != 'https' && !isLoopback) {
      _backendError =
          'Release builds require HTTPS for non-loopback backend URLs.';
      notifyListenersIfAlive();
      return false;
    }
    _backendHealth = null;
    _backendError = null;
    await _saveSettings(_settings.copyWith(backendBaseUrl: trimmed));
    return true;
  }

  Future<void> updateUseLiveBackend(bool enabled) async {
    if (sessionController.state.isActive) {
      _backendError =
          'End the active focus session before switching live/mock mode.';
      notifyListeners();
      return;
    }
    _backendError = null;
    await _saveSettings(_settings.copyWith(useLiveBackend: enabled));
    if (enabled) {
      await checkBackendConnection();
    }
  }

  void recordBackendError(EchoError error) {
    _backendError = error.message;
    notifyListeners();
  }

  Future<void> checkBackendConnection() async {
    final client = apiClient;
    if (client == null) return;
    _checkingBackend = true;
    _backendError = null;
    notifyListeners();

    try {
      final health = await client.checkHealth();
      _backendHealth = health;
      if (health.ok) {
        try {
          final defaults = await client.getDefaultVoices();
          if (defaults.voices.isNotEmpty) {
            _availableDefaultVoices = defaults.voices;
            _voicesLoadedFromBackend = true;
          }
        } on EchoError {
          // Keep cached/fallback voices if defaults route fails transiently.
        }
      }
    } on EchoError catch (err) {
      _backendHealth = null;
      _backendError = err.message;
    } finally {
      _checkingBackend = false;
      notifyListeners();
    }
  }

  Future<VoicePreviewResult?> previewDefaultVoice(String speaker) async {
    if (sessionController.state.isInCall ||
        sessionController.state == SessionState.closing) {
      _backendError = 'Finish the active check-in before previewing voices.';
      notifyListeners();
      return null;
    }
    final client = apiClient;
    if (client == null) {
      _backendError = 'Backend client is not configured.';
      notifyListeners();
      return null;
    }
    _backendError = null;
    notifyListeners();
    try {
      final result = await client.previewVoice(
        speaker: speaker,
        language: _settings.languageMode,
      );
      _lastPreviewText = result.text;
      if (result.audioB64.trim().isNotEmpty) {
        unawaited(audioPlayer.playWavBase64(result.audioB64));
      }
      notifyListeners();
      return result;
    } on EchoError catch (err) {
      _backendError = err.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteVoiceClone() async {
    if (_deletingVoiceClone || sessionController.state.isActive) {
      return false;
    }
    final client = apiClient;
    final voiceId = _settings.voiceProfile.voiceId;
    if (client == null || voiceId == null || voiceId.isEmpty) {
      return false;
    }
    _deletingVoiceClone = true;
    _backendError = null;
    try {
      await client.deleteVoice(voiceId);
      if (_disposed || _settings.voiceProfile.voiceId != voiceId) return false;
      await _saveSettings(
        _settings.copyWith(
          voiceProfile: VoiceProfile.defaultFallback.copyWith(
            language: _settings.languageMode,
          ),
        ),
      );
      return true;
    } on EchoError catch (err) {
      _backendError = err.message;
      notifyListenersIfAlive();
      return false;
    } finally {
      _deletingVoiceClone = false;
    }
  }

  Future<void> completeOnboarding() async {
    await _saveSettings(_settings.copyWith(onboardingCompleted: true));
  }

  void setInterventionBanner(String? message) {
    _lastInterventionBanner = message;
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await sessionStore.clearRecaps();
    sessionController.clearSessionHistory();
    _history = const [];
    notifyListeners();
  }

  Future<void> clearAllLocalData() async {
    _settingsEpoch++;
    _voiceSampleEpoch++;
    _startingVoiceSample = false;
    _voiceSampleBytes = null;
    _voiceCloneMessage = null;
    _backendHealth = null;
    _backendError = null;
    _voicesLoadedFromBackend = false;
    if (_recordingVoiceSample) {
      _recordingVoiceSample = false;
      unawaited(microphoneRecorder.cancelRecording());
    }
    unawaited(audioPlayer.stop());
    if (sessionController.state.isActive) {
      await sessionController.endSession();
    }
    await sessionStore.clearRecaps();
    await sessionStore.clearActiveSession();
    await settingsStore.clear();
    sessionController.clearSessionHistory();
    _settings = await settingsStore.load();
    _history = const [];
    _lastInterventionBanner = null;
    notifyListenersIfAlive();
  }

  Future<void> _saveSettings(UserSettings next) async {
    _settingsEpoch++;
    _settings = next;
    await settingsStore.save(next);
    notifyListenersIfAlive();
  }
}
