import '../../core/config/session_defaults.dart';
import 'language_mode.dart';
import 'protected_app_request.dart';
import 'voice_profile.dart';

/// Persisted user preferences (never contains provider secrets or raw audio).
final class UserSettings {
  const UserSettings({
    this.defaultDurationMinutes = 25,
    this.languageMode = LanguageMode.enIn,
    this.voiceProfile = VoiceProfile.defaultFallback,
    this.backendBaseUrl = 'https://backend-echo-2z00.onrender.com',
    this.useLiveBackend = true,
    this.retainHistory = true,
    this.microphoneEnabled = true,
    this.onboardingCompleted = false,
    this.developerMode = false,
    this.protectedAppRequests = const [],
  });

  final int defaultDurationMinutes;
  final LanguageMode languageMode;
  final VoiceProfile voiceProfile;
  final String backendBaseUrl;
  final bool useLiveBackend;
  final bool retainHistory;
  final bool microphoneEnabled;
  final bool onboardingCompleted;
  final bool developerMode;
  final List<ProtectedAppRequest> protectedAppRequests;

  UserSettings copyWith({
    int? defaultDurationMinutes,
    LanguageMode? languageMode,
    VoiceProfile? voiceProfile,
    String? backendBaseUrl,
    bool? useLiveBackend,
    bool? retainHistory,
    bool? microphoneEnabled,
    bool? onboardingCompleted,
    bool? developerMode,
    List<ProtectedAppRequest>? protectedAppRequests,
  }) {
    return UserSettings(
      defaultDurationMinutes:
          defaultDurationMinutes ?? this.defaultDurationMinutes,
      languageMode: languageMode ?? this.languageMode,
      voiceProfile: voiceProfile ?? this.voiceProfile,
      backendBaseUrl: backendBaseUrl ?? this.backendBaseUrl,
      useLiveBackend: useLiveBackend ?? this.useLiveBackend,
      retainHistory: retainHistory ?? this.retainHistory,
      microphoneEnabled: microphoneEnabled ?? this.microphoneEnabled,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      developerMode: developerMode ?? this.developerMode,
      protectedAppRequests: protectedAppRequests ?? this.protectedAppRequests,
    );
  }

  Map<String, Object?> toJson() => {
    'defaultDurationMinutes': defaultDurationMinutes,
    'languageMode': languageMode.apiCode,
    'voiceProfile': voiceProfile.toJson(),
    'backendBaseUrl': backendBaseUrl,
    'useLiveBackend': useLiveBackend,
    'retainHistory': retainHistory,
    'microphoneEnabled': microphoneEnabled,
    'onboardingCompleted': onboardingCompleted,
    'developerMode': developerMode,
    'protectedAppRequests': [
      for (final request in protectedAppRequests) request.toJson(),
    ],
  };

  factory UserSettings.fromJson(
    Map<String, Object?> json, {
    SessionDefaults defaults = SessionDefaults.baseline,
  }) {
    final rawDuration =
        (json['defaultDurationMinutes'] as num?)?.toInt() ??
        defaults.defaultDurationMinutes;
    final clampedDuration = rawDuration.clamp(
      defaults.minDurationMinutes,
      defaults.maxDurationMinutes,
    );
    final language = LanguageMode.fromApiCode(json['languageMode'] as String?);
    final voiceJson = json['voiceProfile'];
    final voiceProfile = voiceJson is Map<String, Object?>
        ? VoiceProfile.fromJson(voiceJson)
        : VoiceProfile.defaultFallback.copyWith(language: language);
    final url = (json['backendBaseUrl'] as String?)?.trim();
    final requests = <ProtectedAppRequest>[];
    final rawRequests = json['protectedAppRequests'];
    if (rawRequests is List) {
      for (final item in rawRequests) {
        if (item is Map) {
          final parsed = ProtectedAppRequest.tryFromJson(
            Map<String, Object?>.from(item),
          );
          if (parsed != null) requests.add(parsed);
        }
      }
    }
    return UserSettings(
      defaultDurationMinutes: clampedDuration,
      languageMode: language,
      voiceProfile: voiceProfile,
      backendBaseUrl: (url != null && url.isNotEmpty)
          ? url
          : defaults.defaultBackendBaseUrl,
      useLiveBackend: json['useLiveBackend'] as bool? ?? true,
      retainHistory: json['retainHistory'] as bool? ?? true,
      microphoneEnabled: json['microphoneEnabled'] as bool? ?? true,
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
      developerMode: json['developerMode'] == true,
      protectedAppRequests: List<ProtectedAppRequest>.unmodifiable(requests),
    );
  }
}
