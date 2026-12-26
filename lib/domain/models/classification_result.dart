/// Classification outcome returned by Echo's backend classifier.
enum ClassificationLabel {
  onTask('on_task'),
  unsure('unsure'),
  drifting('drifting');

  const ClassificationLabel(this.wireValue);
  final String wireValue;

  static ClassificationLabel? tryParse(String? value) {
    for (final label in values) {
      if (label.wireValue == value) return label;
    }
    return null;
  }
}

final class ClassificationProbabilities {
  const ClassificationProbabilities({
    required this.onTask,
    required this.unsure,
    required this.drifting,
  });

  final double onTask;
  final double unsure;
  final double drifting;

  Map<String, double> toJson() => {
    'on_task': onTask,
    'unsure': unsure,
    'drifting': drifting,
  };

  factory ClassificationProbabilities.fromJson(Map<String, Object?> json) {
    return ClassificationProbabilities(
      onTask: (json['on_task'] as num?)?.toDouble() ?? 0,
      unsure: (json['unsure'] as num?)?.toDouble() ?? 0,
      drifting: (json['drifting'] as num?)?.toDouble() ?? 0,
    );
  }
}

final class ClassificationResult {
  const ClassificationResult({
    required this.label,
    required this.pDrift,
    this.probabilities,
    this.fallback = false,
  });

  final ClassificationLabel label;
  final double pDrift;
  final ClassificationProbabilities? probabilities;
  final bool fallback;

  factory ClassificationResult.failOpen() => const ClassificationResult(
    label: ClassificationLabel.onTask,
    pDrift: 0,
    fallback: true,
  );

  Map<String, Object?> toJson() => {
    'label': label.wireValue,
    'pDrift': pDrift,
    if (probabilities != null) 'probabilities': probabilities!.toJson(),
    if (fallback) 'fallback': fallback,
  };

  factory ClassificationResult.fromJson(Map<String, Object?> json) {
    final parsed = ClassificationLabel.tryParse(json['label'] as String?);
    return ClassificationResult(
      // Unknown labels fail open to unsure rather than triggering drift.
      label: parsed ?? ClassificationLabel.unsure,
      pDrift: (json['pDrift'] as num?)?.toDouble() ?? 0,
      probabilities: json['probabilities'] is Map<String, Object?>
          ? ClassificationProbabilities.fromJson(
              json['probabilities']! as Map<String, Object?>,
            )
          : null,
      fallback: json['fallback'] == true,
    );
  }
}
