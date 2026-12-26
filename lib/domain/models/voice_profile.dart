import 'language_mode.dart';

/// Voice source matching Echo's backend contract (`clone` or `bulbul`).
enum VoiceSource {
  clone('clone'),
  bulbul('bulbul');

  const VoiceSource(this.wireValue);
  final String wireValue;

  static VoiceSource fromWire(String? value) {
    return value == VoiceSource.clone.wireValue
        ? VoiceSource.clone
        : VoiceSource.bulbul;
  }
}

/// Curated default voice metadata returned by `GET /api/voice/defaults`.
final class DefaultVoice {
  const DefaultVoice({
    required this.id,
    required this.name,
    required this.gender,
    required this.tone,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String gender;
  final String tone;
  final bool isDefault;

  factory DefaultVoice.fromJson(Map<String, Object?> json) {
    return DefaultVoice(
      id: (json['id'] as String?) ?? 'shubh',
      name: (json['name'] as String?) ?? 'Shubh',
      gender: (json['gender'] as String?) ?? 'male',
      tone: (json['tone'] as String?) ?? '',
      isDefault: json['default'] == true,
    );
  }
}

/// Selected voice configuration used for a focus session.
final class VoiceProfile {
  const VoiceProfile({
    required this.source,
    required this.language,
    this.speakerId,
    this.voiceId,
    required this.displayName,
    this.cloneConsentGranted = false,
  });

  final VoiceSource source;
  final LanguageMode language;

  /// Required when [source] is [VoiceSource.bulbul].
  final String? speakerId;

  /// Required when [source] is [VoiceSource.clone].
  final String? voiceId;

  final String displayName;
  final bool cloneConsentGranted;

  bool get isReady => switch (source) {
    VoiceSource.bulbul => speakerId != null && speakerId!.trim().isNotEmpty,
    VoiceSource.clone =>
      cloneConsentGranted && voiceId != null && voiceId!.trim().isNotEmpty,
  };

  VoiceProfile copyWith({
    VoiceSource? source,
    LanguageMode? language,
    String? speakerId,
    String? voiceId,
    String? displayName,
    bool? cloneConsentGranted,
  }) {
    return VoiceProfile(
      source: source ?? this.source,
      language: language ?? this.language,
      speakerId: speakerId ?? this.speakerId,
      voiceId: voiceId ?? this.voiceId,
      displayName: displayName ?? this.displayName,
      cloneConsentGranted: cloneConsentGranted ?? this.cloneConsentGranted,
    );
  }

  Map<String, Object?> toJson() => {
    'source': source.wireValue,
    'language': language.apiCode,
    'speakerId': speakerId,
    'voiceId': voiceId,
    'displayName': displayName,
    'cloneConsentGranted': cloneConsentGranted,
  };

  factory VoiceProfile.fromJson(Map<String, Object?> json) {
    return VoiceProfile(
      source: VoiceSource.fromWire(json['source'] as String?),
      language: LanguageMode.fromApiCode(json['language'] as String?),
      speakerId: json['speakerId'] as String?,
      voiceId: json['voiceId'] as String?,
      displayName: (json['displayName'] as String?) ?? 'Shubh',
      cloneConsentGranted: json['cloneConsentGranted'] == true,
    );
  }

  static const VoiceProfile defaultFallback = VoiceProfile(
    source: VoiceSource.bulbul,
    language: LanguageMode.enIn,
    speakerId: 'shubh',
    displayName: 'Shubh',
  );
}
