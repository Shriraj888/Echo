import '../../domain/models/activity_observation.dart';
import '../../domain/models/voice_profile.dart';

/// Response from `GET /api/health`.
final class BackendHealth {
  const BackendHealth({
    required this.ok,
    required this.sarvamConfigured,
    this.capabilities = const [],
  });

  final bool ok;
  final bool sarvamConfigured;
  final List<String> capabilities;

  bool get isReady => ok && sarvamConfigured;

  bool hasCapability(String capability) => capabilities.contains(capability);

  factory BackendHealth.fromJson(Map<String, Object?> json) {
    final rawCaps = json['capabilities'];
    final caps = <String>[];
    if (rawCaps is List) {
      for (final item in rawCaps) {
        if (item is String && item.isNotEmpty) {
          caps.add(item);
        }
      }
    }
    return BackendHealth(
      ok: json['ok'] == true,
      sarvamConfigured: json['sarvamConfigured'] == true,
      capabilities: List<String>.unmodifiable(caps),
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
    this.fallbackVoice = false,
  });

  final String text;
  final String audioB64;
  final bool fallback;
  final bool fallbackVoice;

  factory OpeningReply.fromJson(Map<String, Object?> json) {
    return OpeningReply(
      text: (json['text'] as String?) ?? '',
      audioB64: (json['audioB64'] as String?) ?? '',
      fallback: json['fallback'] == true,
      fallbackVoice: json['fallbackVoice'] == true,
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
    this.windowTitle,
  });

  final String host;
  final String title;
  final String? channel;
  final String? windowTitle;

  factory TabContextDto.fromObservation(ActivityObservation observation) {
    final host = sanitizeAndTruncate(observation.identifier, 255);
    final sanitizedWindowTitle = sanitizeAndTruncate(
      observation.title ?? '',
      256,
    );
    final rawTitle = observation.kind == ActivityKind.application
        ? observation.displayName
        : (observation.title ?? '');
    final title = sanitizeAndTruncate(rawTitle, 256);
    final rawChannel = sanitizeAndTruncate(observation.channel ?? '', 200);
    return TabContextDto(
      host: host.isEmpty ? 'unknown' : host,
      title: title,
      channel: rawChannel.isEmpty ? null : rawChannel,
      windowTitle:
          (observation.kind == ActivityKind.application &&
              sanitizedWindowTitle.isNotEmpty)
          ? sanitizedWindowTitle
          : null,
    );
  }

  Map<String, Object?> toJson() => {
    'host': host,
    'title': title,
    if (channel != null) 'channel': channel,
    if (windowTitle != null) 'windowTitle': windowTitle,
  };

  /// Strips ASCII control/bidi override characters and truncates without
  /// splitting surrogate pairs while staying within [maxUtf16Units] so JS/Zod
  /// `.max(...)` checks never reject emoji-heavy titles or excuses.
  static String sanitizeAndTruncate(String value, int maxUtf16Units) {
    final cleaned = value
        .replaceAll(
          RegExp(r'[\u0000-\u001F\u007F\u202A-\u202E\u2066-\u2069]'),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return '';
    if (cleaned.length <= maxUtf16Units) return cleaned;
    final out = StringBuffer();
    var units = 0;
    for (final rune in cleaned.runes) {
      final cost = rune > 0xFFFF ? 2 : 1;
      if (units + cost > maxUtf16Units) break;
      out.writeCharCode(rune);
      units += cost;
    }
    return out.toString().trim();
  }
}
