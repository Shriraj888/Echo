import '../../domain/models/activity_observation.dart';
import '../../domain/models/voice_profile.dart';

/// Response from `GET /api/health`.
final class BackendHealth {
  const BackendHealth({
    required this.ok,
    required this.sarvamConfigured,
  });

  final bool ok;
  final bool sarvamConfigured;

  bool get isReady => ok && sarvamConfigured;

  factory BackendHealth.fromJson(Map<String, Object?> json) {
    return BackendHealth(
      ok: json['ok'] == true,
      sarvamConfigured: json['sarvamConfigured'] == true,
    );
  }
}

/// Response from `GET /api/voice/defaults`.
final class VoiceDefaultsResponse {
  const VoiceDefaultsResponse({
    required this.model,
    required this.voices,
  });

  final String model;
  final List<DefaultVoice> voices;

  factory VoiceDefaultsResponse.fromJson(Map<String, Object?> json) {
    final rawVoices = json['voices'];
    final voices = <DefaultVoice>[];
    if (rawVoices is List) {
      for (final item in rawVoices) {
        if (item is Map) {
          voices.add(DefaultVoice.fromJson(Map<String, Object?>.from(item)));
        }
      }
    }
    return VoiceDefaultsResponse(
      model: (json['model'] as String?) ?? 'bulbul:v3',
      voices: List<DefaultVoice>.unmodifiable(voices),
    );
  }
}

/// Response from `POST /api/voice/preview`.
final class VoicePreviewResult {
  const VoicePreviewResult({
    required this.text,
    required this.audioB64,
  });

  final String text;
  final String audioB64;

  factory VoicePreviewResult.fromJson(Map<String, Object?> json) {
    return VoicePreviewResult(
      text: (json['text'] as String?) ?? '',
      audioB64: (json['audioB64'] as String?) ?? '',
    );
  }
}

/// Response from `POST /api/voice` (`201 Created`).
final class CreatedVoiceProfile {
  const CreatedVoiceProfile({
    required this.voiceId,
    this.referenceText,
    this.backgroundNoiseRemoved,
  });

  final String voiceId;
  final String? referenceText;
  final bool? backgroundNoiseRemoved;

  factory CreatedVoiceProfile.fromJson(Map<String, Object?> json) {
    return CreatedVoiceProfile(
      voiceId: (json['voiceId'] as String?) ?? '',
      referenceText: json['referenceText'] as String?,
      backgroundNoiseRemoved: json['backgroundNoiseRemoved'] as bool?,
    );
  }
}

/// Response from `POST /api/opening`.
final class OpeningReply {
  const OpeningReply({
    required this.text,
    required this.audioB64,
    required this.fallback,
  });

  final String text;
  final String audioB64;
  final bool fallback;

  factory OpeningReply.fromJson(Map<String, Object?> json) {
    return OpeningReply(
      text: (json['text'] as String?) ?? '',
      audioB64: (json['audioB64'] as String?) ?? '',
      fallback: json['fallback'] == true,
    );
  }
}

/// Adapts Echo's normalized [ActivityObservation] to the current Express
/// backend's `TabContext` schema (`docs/API_JSON_BODIES.md`).
///
/// For Android app-level observations, `host` carries the package identifier
/// and `title` carries the app display name without fabricating URLs or page
/// titles. Once the backend accepts a versioned `activity` schema, this DTO
/// can be replaced cleanly inside `data/api/`.
final class TabContextDto {
  const TabContextDto({
    required this.host,
    this.title = '',
    this.channel,
  });

  final String host;
  final String title;
  final String? channel;

  factory TabContextDto.fromObservation(ActivityObservation observation) {
    final host = _truncate(observation.identifier.trim(), 255);
    final rawTitle = observation.kind == ActivityKind.application
        ? observation.displayName
        : (observation.title ?? '');
    final title = _truncate(rawTitle.trim(), 500);
    final rawChannel = observation.channel?.trim();
    final channel = (rawChannel != null && rawChannel.isNotEmpty)
        ? _truncate(rawChannel, 200)
        : null;
    return TabContextDto(
      host: host.isEmpty ? 'unknown' : host,
      title: title,
      channel: channel,
    );
  }

  Map<String, Object?> toJson() => {
    'host': host,
    'title': title,
    if (channel != null) 'channel': channel,
  };

  static String _truncate(String value, int maxLength) {
    if (value.length <= maxLength) return value;
    return value.substring(0, maxLength);
  }
}
