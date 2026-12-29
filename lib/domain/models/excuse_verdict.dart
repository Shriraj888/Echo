/// Verdict returned by Echo's backend excuse evaluation route.
enum Verdict {
  accept('accept'),
  probe('probe'),
  reject('reject');

  const Verdict(this.wireValue);
  final String wireValue;

  static Verdict? tryParse(String? value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

final class ExcuseDebugScores {
  const ExcuseDebugScores({
    required this.pSolid,
    required this.pVague,
    required this.pWeak,
    required this.pRepeated,
  });

  final double pSolid;
  final double pVague;
  final double pWeak;
  final double pRepeated;

  factory ExcuseDebugScores.fromJson(Map<String, Object?> json) {
    return ExcuseDebugScores(
      pSolid: (json['pSolid'] as num?)?.toDouble() ?? 0,
      pVague: (json['pVague'] as num?)?.toDouble() ?? 0,
      pWeak: (json['pWeak'] as num?)?.toDouble() ?? 0,
      pRepeated: (json['pRepeated'] as num?)?.toDouble() ?? 0,
    );
  }
}

final class ExcuseVerdict {
  const ExcuseVerdict({
    required this.transcript,
    required this.verdict,
    required this.repeated,
    required this.replyText,
    this.audioB64 = '',
    this.audioFallback = false,
    this.replyFallbackVoice = false,
    this.detectedLanguage,
    this.needsRepeat = false,
    this.graceSeconds,
    this.debug,
    this.isFailOpen = false,
  });

  final String transcript;
  final Verdict verdict;
  final bool repeated;
  final String replyText;
  final String audioB64;
  final bool audioFallback;
  final bool replyFallbackVoice;
  final String? detectedLanguage;
  final bool needsRepeat;
  final int? graceSeconds;
  final ExcuseDebugScores? debug;

  /// True when returned locally after a network/provider error.
  final bool isFailOpen;

  factory ExcuseVerdict.failOpen({
    String transcript = '',
    String replyText =
        "Couldn't check that right now — taking a pass so you can keep moving.",
  }) {
    return ExcuseVerdict(
      transcript: transcript,
      verdict: Verdict.accept,
      repeated: false,
      replyText: replyText,
      audioFallback: true,
      isFailOpen: true,
    );
  }

  factory ExcuseVerdict.fromJson(Map<String, Object?> json) {
    final reply = json['reply'] is Map
        ? Map<String, Object?>.from(json['reply']! as Map)
        : const <String, Object?>{};
    final parsedVerdict = Verdict.tryParse(json['verdict'] as String?);
    if (parsedVerdict == null || json['fallback'] == true) {
      return ExcuseVerdict.failOpen(
        transcript: json['transcript'] as String? ?? '',
        replyText:
            (reply['text'] as String?) ??
            'Could not verify that explanation right now.',
      );
    }
    final rawGrace = (json['graceSeconds'] as num?)?.toInt();
    final rawDetected = (json['detectedLanguage'] as String?)?.trim();
    return ExcuseVerdict(
      transcript: json['transcript'] as String? ?? '',
      verdict: parsedVerdict,
      repeated: json['repeated'] == true,
      needsRepeat: json['needsRepeat'] == true,
      detectedLanguage: (rawDetected != null && rawDetected.isNotEmpty)
          ? rawDetected
          : null,
      replyText: (reply['text'] as String?) ?? '',
      audioB64: (reply['audioB64'] as String?) ?? '',
      audioFallback: reply['fallback'] == true,
      replyFallbackVoice: reply['fallbackVoice'] == true,
      graceSeconds: (rawGrace != null && rawGrace > 0) ? rawGrace : null,
      debug: json['debug'] is Map
          ? ExcuseDebugScores.fromJson(
              Map<String, Object?>.from(json['debug']! as Map),
            )
          : null,
    );
  }
}
