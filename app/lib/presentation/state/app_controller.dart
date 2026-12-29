import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/session_defaults.dart';
import '../../core/errors/echo_error.dart';
import '../../data/api/echo_api_client.dart';
import '../../data/api/echo_api_models.dart';
import '../../data/api/echo_sync_models.dart';
import '../../data/mock/mock_ai_services.dart';
import '../../data/storage/synced_session_store.dart';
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

/// Current account/sync connectivity state for honest UI status badges.
enum EchoSyncStatus { local, syncing, synced, offline, authPaused }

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
    this.usePersistentAuth = true,
  }) {
    sessionController.addListener(_onSessionChanged);
    _bindSyncedSessionStore();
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

  static const String _authTokenKey = 'echo.auth.token.v1';
  static const String _refreshTokenKey = 'echo.auth.refresh_token.v1';
  static const String _authUserIdKey = 'echo.auth.user_id.v1';
  static const String _authEmailKey = 'echo.auth.email.v1';
  static const String _authDisplayNameKey = 'echo.auth.display_name.v1';
  static const String _deviceIdKey = 'echo.sync.device_id.v1';
  static const String _syncRevKey = 'echo.sync.revision.v1';
  static const String _syncSettingsRevKey = 'echo.sync.settings_revision.v1';
  static const String _syncModeBlockedMessage =
      'End the active focus session before switching sync mode or account.';
  static const Duration _syncPollInterval = Duration(seconds: 5);

  final bool usePersistentAuth;
  // shortcut: tokens live in SharedPreferences for zero new native plugins;
  // upgrade to flutter_secure_storage post-hackathon.
  String? _authToken;
  String? _refreshToken;
  EchoAuthUser? _authUser;
  String _deviceId = _generateDeviceId();
  int _syncRevision = 0;
  int _syncSettingsRevision = 0;
  int _authEpoch = 0;
  bool _authBusy = false;
  String? _authError;
  String? _syncMessage;
  bool _syncAuthPaused = false;
  bool _syncOffline = false;
  bool _syncInFlight = false;
  bool _pendingPull = false;
  bool _pendingForceFull = false;
  bool? _remoteHasSettings;
  int _applyingRemoteDepth = 0;
  int _pendingLocalSessionPush = 0;
  bool _pendingSessionClear = false;
  String? _locallyStoppedSessionId;
  bool _serverHasActiveSession = false;
  Future<bool>? _refreshInFlight;
  Future<void> _snapshotChain = Future<void>.value();
  Future<void> _settingsChain = Future<void>.value();
  Timer? _syncPollTimer;

  @override
  void dispose() {
    _disposed = true;
    _authEpoch++;
    _syncPollTimer?.cancel();
    _syncPollTimer = null;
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
  String? get authToken => _authToken;
  EchoAuthUser? get authUser => _authUser;
  bool get isSignedIn => _authToken != null && _authToken!.isNotEmpty && _authUser != null;
  bool get isSyncActive => isSignedIn && !_syncAuthPaused;
  bool get isSyncAuthPaused => _syncAuthPaused;
  bool get syncInFlight => _syncInFlight;
  EchoSyncStatus get syncStatus {
    if (!isSignedIn) return EchoSyncStatus.local;
    if (_syncAuthPaused) return EchoSyncStatus.authPaused;
    if (_syncOffline) return EchoSyncStatus.offline;
    if (_syncInFlight) return EchoSyncStatus.syncing;
    return EchoSyncStatus.synced;
  }
  bool get authBusy => _authBusy;
  String? get authError => _authError;
  String? get syncMessage => _syncMessage;
  int get syncRevision => _syncRevision;
  int get syncSettingsRevision => _syncSettingsRevision;
  String get deviceId => _deviceId;
  bool get isCallActiveOnOtherDevice {
    final owner = sessionController.session?.activeCallDeviceId;
    return owner != null && owner.isNotEmpty && owner != _deviceId;
  }
  bool get isCallActiveOnThisDevice {
    final session = sessionController.session;
    return session != null &&
        session.state.isInCall &&
        session.activeCallDeviceId == _deviceId;
  }
  String get remoteCallOwnerLabel {
    final owner = sessionController.session?.activeCallDeviceId ?? '';
    if (owner.startsWith('win-')) return 'another Windows device';
    if (owner.startsWith('and-')) return 'another Android device';
    return 'another device';
  }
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
    await _loadAuthState();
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
    if (isSignedIn && apiClient != null) {
      _startSyncPolling();
      unawaited(pullSyncState(forceFull: true));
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
    final originChanged =
        isSignedIn && _originOf(_settings.backendBaseUrl) != _originOf(trimmed);
    _backendHealth = null;
    _backendError = null;
    if (originChanged) {
      await _clearAuthState();
      _syncMessage = 'Backend origin changed — sign in again to sync.';
    }
    await _saveSettings(_settings.copyWith(backendBaseUrl: trimmed));
    return true;
  }

  static String _originOf(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return rawUrl.trim();
    final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);
    return '${uri.scheme.toLowerCase()}://${uri.host.toLowerCase()}:$port';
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
    notifyListenersIfAlive();
  }

  void clearAuthMessages() {
    if (_authError == null && (isSignedIn || _syncMessage == null)) return;
    _authError = null;
    if (!isSignedIn) _syncMessage = null;
    notifyListenersIfAlive();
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
    await _clearAuthState();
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
    final applyingRemote = _applyingRemoteDepth > 0;
    _settingsEpoch++;
    _settings = next;
    await settingsStore.save(next);
    notifyListenersIfAlive();
    if (!applyingRemote && isSyncActive && apiClient != null) {
      final epoch = _authEpoch;
      final nextPush = _settingsChain.then(
        (_) => _pushSettingsSafely(next, epoch),
        onError: (_) => _pushSettingsSafely(next, epoch),
      );
      _settingsChain = nextPush.catchError((_) {});
    }
  }

  void _bindSyncedSessionStore() {
    final store = sessionStore;
    if (store is! SyncedSessionStore) return;
    store.bindCallbacks(
      isCurrentSessionSynced: () => sessionController.session?.syncEnabled == true,
      currentSessionId: () => sessionController.session?.sessionId,
      onActiveSessionChanged: (session) async {
        final epoch = _authEpoch;
        if (!isSyncActive || apiClient == null || !session.syncEnabled) return;
        if (_locallyStoppedSessionId != session.sessionId) {
          _locallyStoppedSessionId = null;
          _pendingSessionClear = false;
        }
        _pendingLocalSessionPush++;
        try {
          await _pushSessionSafely(session, epoch);
        } finally {
          _pendingLocalSessionPush--;
        }
      },
      onActiveSessionCleared: (sessionId) async {
        final epoch = _authEpoch;
        if (!isSyncActive || apiClient == null) return;
        _locallyStoppedSessionId = sessionId;
        _pendingSessionClear = true;
        await _clearRemoteSessionSafely(
          epoch,
          expectedSessionId: sessionId,
        );
      },
      onRecapSaved: (recap) async {
        final epoch = _authEpoch;
        if (!isSyncActive || apiClient == null || !_settings.retainHistory) {
          return;
        }
        try {
          await _withAuthRetry(
            epoch,
            () => apiClient!.postSyncRecaps([recap]),
          );
        } on EchoError {
          // Fail open; local recap is already saved.
        }
      },
      onRecapsCleared: () async {
        final epoch = _authEpoch;
        if (!isSyncActive || apiClient == null) return;
        try {
          await _withAuthRetry(epoch, () => apiClient!.deleteSyncRecaps());
        } on EchoError {
          // Fail open; local recaps are already cleared.
        }
      },
    );
  }

  Future<bool> signUpAccount({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (sessionController.state.isActive) {
      _authError = _syncModeBlockedMessage;
      notifyListenersIfAlive();
      return false;
    }
    if (_authBusy) return false;
    final client = apiClient;
    if (client == null) {
      _authError = 'Backend client is not configured.';
      notifyListenersIfAlive();
      return false;
    }
    final epoch = _authEpoch;
    _authBusy = true;
    _authError = null;
    _syncMessage = null;
    notifyListenersIfAlive();
    try {
      final result = await client.signUp(
        email: email,
        password: password,
        displayName: displayName,
      );
      if (_disposed || epoch != _authEpoch) return false;
      if (result.needsEmailConfirmation) {
        _syncMessage =
            result.message ??
            'Account created. Confirm your email before signing in.';
        return false;
      }
      if (result.token == null ||
          result.token!.isEmpty ||
          result.user == null ||
          result.user!.id.isEmpty ||
          result.user!.email.isEmpty) {
        _authError = 'Sign-up returned no valid session user.';
        return false;
      }
      if (sessionController.state.isActive) {
        _authError = _syncModeBlockedMessage;
        return false;
      }
      await _applySignedInAuth(result);
      return true;
    } on EchoError catch (err) {
      if (!_disposed && epoch == _authEpoch) _authError = err.message;
      return false;
    } finally {
      _authBusy = false;
      notifyListenersIfAlive();
    }
  }

  Future<bool> signInAccount({
    required String email,
    required String password,
  }) async {
    if (sessionController.state.isActive) {
      _authError = _syncModeBlockedMessage;
      notifyListenersIfAlive();
      return false;
    }
    if (_authBusy) return false;
    final client = apiClient;
    if (client == null) {
      _authError = 'Backend client is not configured.';
      notifyListenersIfAlive();
      return false;
    }
    final epoch = _authEpoch;
    _authBusy = true;
    _authError = null;
    _syncMessage = null;
    notifyListenersIfAlive();
    try {
      final result = await client.signIn(email: email, password: password);
      if (_disposed || epoch != _authEpoch) return false;
      if (result.token == null ||
          result.token!.isEmpty ||
          result.user == null ||
          result.user!.id.isEmpty ||
          result.user!.email.isEmpty) {
        _authError = 'Sign-in returned no valid session user.';
        return false;
      }
      if (sessionController.state.isActive) {
        _authError = _syncModeBlockedMessage;
        return false;
      }
      await _applySignedInAuth(result);
      return true;
    } on EchoError catch (err) {
      if (!_disposed && epoch == _authEpoch) _authError = err.message;
      return false;
    } finally {
      _authBusy = false;
      notifyListenersIfAlive();
    }
  }

  Future<bool> signOutAccount() async {
    if (sessionController.state.isActive) {
      _authError = _syncModeBlockedMessage;
      notifyListenersIfAlive();
      return false;
    }
    if (_authBusy) return false;
    final client = apiClient;
    if (client != null && _authToken != null) {
      unawaited(client.signOut());
    }
    // Keep local settings and history intact when signing out.
    await _clearAuthState();
    _syncMessage = 'Signed out — working locally.';
    notifyListenersIfAlive();
    return true;
  }

  Future<void> _applySignedInAuth(EchoAuthResult result) async {
    final epoch = ++_authEpoch;
    _authToken = result.token;
    _refreshToken = result.refreshToken;
    _authUser = result.user;
    _syncRevision = 0;
    _syncSettingsRevision = 0;
    _syncAuthPaused = false;
    _syncOffline = false;
    _pendingSessionClear = false;
    _locallyStoppedSessionId = null;
    _syncMessage = 'Signed in — syncing…';
    await _persistAuthState();
    if (_disposed || epoch != _authEpoch) return;
    // One-shot local history import (respecting retainHistory) before pulling.
    if (_settings.retainHistory && _history.isNotEmpty && apiClient != null) {
      try {
        await apiClient!.postSyncRecaps(_history.take(50).toList());
      } on EchoError {
        // Non-fatal; recaps remain locally.
      }
    }
    if (_disposed || epoch != _authEpoch) return;
    _remoteHasSettings = null;
    await pullSyncState(forceFull: true);
    if (_disposed || epoch != _authEpoch) return;
    if (_remoteHasSettings == false && isSyncActive && apiClient != null) {
      await _pushSettingsSafely(_settings, epoch);
    }
    if (_disposed || epoch != _authEpoch) return;
    await _mergeRemoteRecaps(epoch);
    if (_disposed || epoch != _authEpoch) return;
    _startSyncPolling();
  }

  void _startSyncPolling() {
    _syncPollTimer?.cancel();
    if (_disposed || !isSignedIn || apiClient == null) return;
    _syncPollTimer = Timer.periodic(_syncPollInterval, (_) {
      if (_disposed || !isSignedIn) return;
      unawaited(pullSyncState());
    });
  }

  Future<T> _withAuthRetry<T>(int epoch, Future<T> Function() op) async {
    try {
      return await op();
    } on EchoError catch (err) {
      if (err.code != EchoErrorCode.unauthenticated ||
          _disposed ||
          epoch != _authEpoch) {
        rethrow;
      }
      final refreshed = await _refreshAuthSingleFlight(epoch);
      if (!refreshed || _disposed || epoch != _authEpoch) {
        if (!_disposed && epoch == _authEpoch) {
          _syncAuthPaused = true;
          _syncOffline = false;
          _syncMessage = 'Session expired — sign in again to resume sync.';
          notifyListenersIfAlive();
        }
        rethrow;
      }
      return op();
    }
  }

  Future<void> pullSyncState({bool forceFull = false}) async {
    final client = apiClient;
    if (_disposed || !isSignedIn || client == null) return;
    if (_syncInFlight) {
      _pendingPull = true;
      if (forceFull) _pendingForceFull = true;
      return;
    }
    if (_syncAuthPaused && !forceFull) return;
    final epoch = _authEpoch;
    _syncInFlight = true;
    notifyListenersIfAlive();
    try {
      final snapshot = await _withAuthRetry(
        epoch,
        () => client.getSyncState(
          sinceRev: forceFull ? null : _syncRevision,
          sinceSettingsRev: forceFull ? null : _syncSettingsRevision,
        ),
      );
      if (_disposed || epoch != _authEpoch) return;
      _syncAuthPaused = false;
      _syncOffline = false;
      await _enqueueApplySyncSnapshot(snapshot, epoch);
      if (_disposed || epoch != _authEpoch) return;
      _syncMessage = 'Synced';
    } on EchoError catch (err) {
      if (_disposed || epoch != _authEpoch) return;
      if (err.code == EchoErrorCode.unauthenticated) {
        _syncAuthPaused = true;
        _syncOffline = false;
        _syncMessage = 'Session expired — sign in again to resume sync.';
      } else {
        _syncOffline = true;
        _syncMessage = 'Offline — keeping session local until reconnected.';
      }
    } finally {
      _syncInFlight = false;
      notifyListenersIfAlive();
      if (_pendingPull && !_disposed && isSignedIn) {
        final rerunForce = _pendingForceFull;
        _pendingPull = false;
        _pendingForceFull = false;
        unawaited(pullSyncState(forceFull: rerunForce));
      }
    }
  }

  Future<bool> _refreshAuthSingleFlight(int epoch) {
    final existing = _refreshInFlight;
    if (existing != null) return existing;
    final future = _doRefreshAuth(epoch).whenComplete(() {
      _refreshInFlight = null;
    });
    _refreshInFlight = future;
    return future;
  }

  Future<bool> _doRefreshAuth(int epoch) async {
    final client = apiClient;
    final refresh = _refreshToken;
    if (_disposed ||
        epoch != _authEpoch ||
        client == null ||
        refresh == null ||
        refresh.isEmpty) {
      return false;
    }
    try {
      final next = await client.refreshAuth(refresh);
      if (_disposed || epoch != _authEpoch) return false;
      if (next.token == null ||
          next.token!.isEmpty ||
          next.user == null ||
          next.user!.id.isEmpty ||
          next.user!.email.isEmpty) {
        return false;
      }
      _authToken = next.token;
      _refreshToken = next.refreshToken ?? refresh;
      _authUser = next.user;
      _syncAuthPaused = false;
      await _persistAuthState();
      return true;
    } on EchoError {
      return false;
    }
  }

  Future<void> _enqueueApplySyncSnapshot(
    SyncStateSnapshot snapshot,
    int epoch,
  ) {
    final next = _snapshotChain.then(
      (_) => _applySyncSnapshot(snapshot, epoch),
      onError: (_) => _applySyncSnapshot(snapshot, epoch),
    );
    _snapshotChain = next.catchError((_) {});
    return next;
  }

  Future<void> _applySyncSnapshot(SyncStateSnapshot snapshot, int epoch) async {
    if (_disposed || epoch != _authEpoch) return;
    if (snapshot.revision > _syncRevision) {
      _syncRevision = snapshot.revision;
    }
    if (snapshot.settingsRevision > _syncSettingsRevision) {
      _syncSettingsRevision = snapshot.settingsRevision;
    }
    await _persistSyncRevision();
    if (_disposed || epoch != _authEpoch || snapshot.unchanged) return;
    _remoteHasSettings = snapshot.settings != null;

    if (snapshot.settings != null) {
      final remote = snapshot.settings!;
      final merged = UserSettings.fromJson({
        ..._settings.toJson(),
        if (remote.containsKey('defaultDurationMinutes'))
          'defaultDurationMinutes': remote['defaultDurationMinutes'],
        if (remote.containsKey('languageMode'))
          'languageMode': remote['languageMode'],
        if (remote.containsKey('voiceProfile'))
          'voiceProfile': remote['voiceProfile'],
        if (remote.containsKey('retainHistory'))
          'retainHistory': remote['retainHistory'],
        if (remote.containsKey('protectedAppRequests'))
          'protectedAppRequests': remote['protectedAppRequests'],
      }, defaults: defaults);
      _applyingRemoteDepth++;
      try {
        await _saveSettings(merged);
      } finally {
        _applyingRemoteDepth--;
      }
    }
    if (_disposed || epoch != _authEpoch) return;

    final store = sessionStore;
    Future<void> applySession() async {
      final remoteSession = parseSyncedSession(snapshot.activeSession);
      if (remoteSession != null) {
        if (_pendingSessionClear ||
            remoteSession.sessionId == _locallyStoppedSessionId) {
          // Do not resurrect a session that just stopped locally.
          return;
        }
        final current = sessionController.session;
        final canAcceptRemote =
            current == null || !current.state.isActive || current.syncEnabled;
        if (!canAcceptRemote) return;
        _serverHasActiveSession = true;
        final rawOwner = snapshot.activeCallDeviceId?.trim();
        final owner = (rawOwner == null || rawOwner.isEmpty) ? null : rawOwner;
        final withLock = remoteSession.copyWith(
          syncEnabled: true,
          activeCallDeviceId: owner,
          clearActiveCallDeviceId: owner == null,
        );
        await sessionController.applyRemoteSession(
          withLock,
          localDeviceId: _deviceId,
        );
      } else {
        final hadServerSession = _serverHasActiveSession;
        _serverHasActiveSession = false;
        _pendingSessionClear = false;
        _locallyStoppedSessionId = null;
        if (hadServerSession &&
            _pendingLocalSessionPush == 0 &&
            sessionController.session?.syncEnabled == true &&
            sessionController.state.isActive) {
          await sessionController.endLocalFromRemote();
        }
      }
    }

    if (store is SyncedSessionStore) {
      await store.runSuppressed(applySession);
    } else {
      await applySession();
    }
  }

  Future<void> _mergeRemoteRecaps(int epoch) async {
    final client = apiClient;
    if (_disposed || epoch != _authEpoch || !isSignedIn || client == null) {
      return;
    }
    try {
      final remote = await _withAuthRetry(
        epoch,
        () => client.getSyncRecaps(limit: 50),
      );
      if (_disposed || epoch != _authEpoch || remote.isEmpty) return;
      final store = sessionStore;
      Future<void> saveAll() async {
        for (final r in remote.reversed) {
          await sessionStore.saveRecap(r);
        }
      }

      if (store is SyncedSessionStore) {
        await store.runSuppressed(saveAll);
      } else {
        await saveAll();
      }
      if (_disposed || epoch != _authEpoch) return;
      final loaded = List<SessionRecap>.from(await sessionStore.loadRecaps())
        ..sort((a, b) => b.endedAt.compareTo(a.endedAt));
      _history = List<SessionRecap>.unmodifiable(loaded);
      notifyListenersIfAlive();
    } on EchoError {
      // Fail open; local recaps remain visible.
    }
  }

  Future<bool> claimCallLock(Session ringingSnapshot) async {
    final client = apiClient;
    final epoch = _authEpoch;
    if (!isSyncActive || client == null) return true;
    try {
      final res = await _withAuthRetry(
        epoch,
        () => client.putSyncSession(
          expectedRevision: _syncRevision,
          activeSession: ringingSnapshot.toRecoveryJson(),
          activeDeviceId: _deviceId,
          activeCallDeviceId: _deviceId,
          timeout: const Duration(seconds: 2),
        ),
      );
      if (_disposed || epoch != _authEpoch) return true;
      if (res.ok) {
        if (res.state.revision > _syncRevision) {
          _syncRevision = res.state.revision;
        }
        _serverHasActiveSession = true;
        _syncOffline = false;
        await _persistSyncRevision();
        return true;
      }
      if (res.conflict) {
        await _enqueueApplySyncSnapshot(res.state, epoch);
        if (_disposed || epoch != _authEpoch) return true;
        final owner = res.state.activeCallDeviceId;
        if (owner != null && owner.isNotEmpty && owner != _deviceId) {
          return false;
        }
        // Conflict was only a state/settings bump with no call owner -> retry once.
        if (res.state.activeSession != null && (owner == null || owner.isEmpty)) {
          final retry = await _withAuthRetry(
            epoch,
            () => client.putSyncSession(
              expectedRevision: res.state.revision,
              activeSession: ringingSnapshot.toRecoveryJson(),
              activeDeviceId: _deviceId,
              activeCallDeviceId: _deviceId,
              timeout: const Duration(seconds: 2),
            ),
          );
          if (_disposed || epoch != _authEpoch) return true;
          if (retry.ok) {
            if (retry.state.revision > _syncRevision) {
              _syncRevision = retry.state.revision;
            }
            _serverHasActiveSession = true;
            await _persistSyncRevision();
            return true;
          }
          if (retry.conflict) {
            await _enqueueApplySyncSnapshot(retry.state, epoch);
            final retryOwner = retry.state.activeCallDeviceId;
            if (retryOwner != null &&
                retryOwner.isNotEmpty &&
                retryOwner != _deviceId) {
              return false;
            }
          }
        }
        return true;
      }
      return true;
    } on EchoError {
      // Never suppress accountability calls if sync server times out or is down.
      return true;
    }
  }

  Future<void> _pushSettingsSafely(UserSettings next, int epoch) async {
    final client = apiClient;
    if (_disposed || epoch != _authEpoch || !isSyncActive || client == null) {
      return;
    }
    final payload = {
      'defaultDurationMinutes': next.defaultDurationMinutes,
      'languageMode': next.languageMode.apiCode,
      'voiceProfile': next.voiceProfile.toJson(),
      'retainHistory': next.retainHistory,
      'protectedAppRequests': [
        for (final r in next.protectedAppRequests) r.toJson(),
      ],
    };
    try {
      final snap = await _withAuthRetry(
        epoch,
        () => client.putSyncSettings(payload),
      );
      if (_disposed || epoch != _authEpoch) return;
      if (snap.revision > _syncRevision) _syncRevision = snap.revision;
      if (snap.settingsRevision > _syncSettingsRevision) {
        _syncSettingsRevision = snap.settingsRevision;
      }
      _syncOffline = false;
      await _persistSyncRevision();
    } on EchoError catch (err) {
      if (_disposed || epoch != _authEpoch) return;
      if (err.code != EchoErrorCode.unauthenticated) {
        _syncOffline = true;
        _syncMessage = 'Offline — keeping settings local until reconnected.';
        notifyListenersIfAlive();
      }
    }
  }

  Future<void> _pushSessionSafely(Session session, int epoch) async {
    final client = apiClient;
    if (_disposed || epoch != _authEpoch || !isSyncActive || client == null) {
      return;
    }
    try {
      final res = await _withAuthRetry(
        epoch,
        () => client.putSyncSession(
          expectedRevision: _syncRevision,
          activeSession: session.toRecoveryJson(),
          activeDeviceId: _deviceId,
          activeCallDeviceId: session.activeCallDeviceId,
        ),
      );
      if (_disposed || epoch != _authEpoch) return;
      if (res.ok) {
        if (res.state.revision > _syncRevision) {
          _syncRevision = res.state.revision;
        }
        _serverHasActiveSession = true;
        _syncOffline = false;
        await _persistSyncRevision();
      } else if (res.conflict) {
        await _enqueueApplySyncSnapshot(res.state, epoch);
      }
    } on EchoError catch (err) {
      if (_disposed || epoch != _authEpoch) return;
      if (err.code != EchoErrorCode.unauthenticated) {
        _syncOffline = true;
        _syncMessage = 'Offline — keeping session local until reconnected.';
        notifyListenersIfAlive();
      }
    }
  }

  Future<void> _clearRemoteSessionSafely(
    int epoch, {
    String? expectedSessionId,
  }) async {
    final client = apiClient;
    if (_disposed || epoch != _authEpoch || !isSyncActive || client == null) {
      return;
    }
    try {
      final res = await _withAuthRetry(
        epoch,
        () => client.putSyncSession(
          expectedRevision: _syncRevision,
          activeSession: null,
        ),
      );
      if (_disposed || epoch != _authEpoch) return;
      if (res.ok) {
        if (res.state.revision > _syncRevision) {
          _syncRevision = res.state.revision;
        }
        _serverHasActiveSession = false;
        _pendingSessionClear = false;
        _locallyStoppedSessionId = null;
        _syncOffline = false;
        await _persistSyncRevision();
      } else if (res.conflict) {
        if (res.state.revision > _syncRevision) {
          _syncRevision = res.state.revision;
        }
        final conflictSession = parseSyncedSession(res.state.activeSession);
        if (conflictSession == null) {
          _serverHasActiveSession = false;
          _pendingSessionClear = false;
          _locallyStoppedSessionId = null;
          await _persistSyncRevision();
          return;
        }
        // Retry clearing instead of resurrecting the locally stopped session.
        if (expectedSessionId == null ||
            conflictSession.sessionId == expectedSessionId) {
          final retry = await _withAuthRetry(
            epoch,
            () => client.putSyncSession(
              expectedRevision: res.state.revision,
              activeSession: null,
            ),
          );
          if (_disposed || epoch != _authEpoch) return;
          if (retry.ok || parseSyncedSession(retry.state.activeSession) == null) {
            if (retry.state.revision > _syncRevision) {
              _syncRevision = retry.state.revision;
            }
            _serverHasActiveSession = false;
            _pendingSessionClear = false;
            _locallyStoppedSessionId = null;
            await _persistSyncRevision();
          }
          return;
        }
        await _enqueueApplySyncSnapshot(res.state, epoch);
      }
    } on EchoError catch (err) {
      if (_disposed || epoch != _authEpoch) return;
      if (err.code != EchoErrorCode.unauthenticated) {
        _syncOffline = true;
        _syncMessage = 'Offline — session ended locally.';
        notifyListenersIfAlive();
      }
    }
  }

  Future<void> _loadAuthState() async {
    if (!usePersistentAuth) return;
    final prefs = await SharedPreferences.getInstance();
    var savedDevice = prefs.getString(_deviceIdKey)?.trim();
    if (savedDevice == null || savedDevice.isEmpty) {
      savedDevice = _generateDeviceId();
      await prefs.setString(_deviceIdKey, savedDevice);
    }
    _deviceId = savedDevice;
    _syncRevision = prefs.getInt(_syncRevKey) ?? 0;
    _syncSettingsRevision = prefs.getInt(_syncSettingsRevKey) ?? 0;
    final tok = prefs.getString(_authTokenKey)?.trim();
    final uid = prefs.getString(_authUserIdKey)?.trim();
    final email = prefs.getString(_authEmailKey)?.trim();
    if (tok != null &&
        tok.isNotEmpty &&
        uid != null &&
        uid.isNotEmpty &&
        email != null &&
        email.isNotEmpty) {
      _authToken = tok;
      _refreshToken = prefs.getString(_refreshTokenKey)?.trim();
      final rawDisplay = prefs.getString(_authDisplayNameKey)?.trim();
      _authUser = EchoAuthUser(
        id: uid,
        email: email,
        displayName: (rawDisplay == null || rawDisplay.isEmpty)
            ? null
            : rawDisplay,
      );
      _syncMessage = 'Sync ready';
    }
  }

  Future<void> _persistAuthState() async {
    if (!usePersistentAuth) return;
    final prefs = await SharedPreferences.getInstance();
    if (_authToken != null) {
      await prefs.setString(_authTokenKey, _authToken!);
    }
    if (_refreshToken != null) {
      await prefs.setString(_refreshTokenKey, _refreshToken!);
    } else {
      await prefs.remove(_refreshTokenKey);
    }
    if (_authUser != null) {
      await prefs.setString(_authUserIdKey, _authUser!.id);
      await prefs.setString(_authEmailKey, _authUser!.email);
      if (_authUser!.displayName != null) {
        await prefs.setString(_authDisplayNameKey, _authUser!.displayName!);
      } else {
        await prefs.remove(_authDisplayNameKey);
      }
    }
    await prefs.setInt(_syncRevKey, _syncRevision);
    await prefs.setInt(_syncSettingsRevKey, _syncSettingsRevision);
  }

  Future<void> _persistSyncRevision() async {
    if (!usePersistentAuth) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_syncRevKey, _syncRevision);
    await prefs.setInt(_syncSettingsRevKey, _syncSettingsRevision);
  }

  Future<void> _clearAuthState() async {
    _authEpoch++;
    _syncPollTimer?.cancel();
    _syncPollTimer = null;
    _authToken = null;
    _refreshToken = null;
    _authUser = null;
    _authError = null;
    _syncRevision = 0;
    _syncSettingsRevision = 0;
    _syncAuthPaused = false;
    _syncOffline = false;
    _pendingPull = false;
    _pendingForceFull = false;
    _remoteHasSettings = null;
    _pendingSessionClear = false;
    _locallyStoppedSessionId = null;
    _serverHasActiveSession = false;
    if (!usePersistentAuth) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_authTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_authUserIdKey);
    await prefs.remove(_authEmailKey);
    await prefs.remove(_authDisplayNameKey);
    await prefs.remove(_syncRevKey);
    await prefs.remove(_syncSettingsRevKey);
  }

  static String _generateDeviceId() {
    final rnd = Random.secure();
    final hex = List<int>.generate(8, (_) => rnd.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final prefix = defaultTargetPlatform == TargetPlatform.windows
        ? 'win'
        : 'and';
    return '$prefix-$hex';
  }
}
