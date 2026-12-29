import 'dart:typed_data';

import '../../domain/interfaces/activity_classifier.dart';
import '../../domain/interfaces/excuse_judge.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/classification_result.dart';
import '../../domain/models/excuse_verdict.dart';
import '../../domain/models/language_mode.dart';
import '../../domain/models/session.dart';
import '../../domain/models/voice_profile.dart';

/// Deterministic local classifier used before the Express backend is wired in
/// Phase 3. Honours evidence granularity by returning `unsure` for ambiguous
/// app-level observations.
final class MockActivityClassifier implements ActivityClassifier {
  const MockActivityClassifier();

  static const _clearlyDriftingTokens = <String>[
    'funny',
    'meme',
    'shorts',
    'reels',
    'game',
    'gaming',
    'netflix',
    'instagram',
    'reddit',
  ];

  static const _clearlyOnTaskTokens = <String>[
    'code',
    'studio',
    'docs',
    'documentation',
    'flutter',
    'dart',
    'terminal',
    'notion',
    'figma',
  ];

  @override
  Future<ClassificationResult> classify({
    required String task,
    required ActivityObservation activity,
  }) async {
    final haystack =
        '${activity.identifier} ${activity.displayName} ${activity.title ?? ''}'
            .toLowerCase();

    if (activity.granularity == ActivityGranularity.application &&
        (haystack.contains('youtube') || haystack.contains('chrome'))) {
      // App-level evidence alone cannot tell what video/page is open.
      return const ClassificationResult(
        label: ClassificationLabel.unsure,
        pDrift: 0.35,
        probabilities: ClassificationProbabilities(
          onTask: 0.25,
          unsure: 0.40,
          drifting: 0.35,
        ),
      );
    }

    for (final token in _clearlyDriftingTokens) {
      if (haystack.contains(token)) {
        return const ClassificationResult(
          label: ClassificationLabel.drifting,
          pDrift: 0.88,
          probabilities: ClassificationProbabilities(
            onTask: 0.05,
            unsure: 0.07,
            drifting: 0.88,
          ),
        );
      }
    }

    for (final token in _clearlyOnTaskTokens) {
      if (haystack.contains(token)) {
        return const ClassificationResult(
          label: ClassificationLabel.onTask,
          pDrift: 0.08,
          probabilities: ClassificationProbabilities(
            onTask: 0.84,
            unsure: 0.08,
            drifting: 0.08,
          ),
        );
      }
    }

    return const ClassificationResult(
      label: ClassificationLabel.unsure,
      pDrift: 0.32,
      probabilities: ClassificationProbabilities(
        onTask: 0.30,
        unsure: 0.38,
        drifting: 0.32,
      ),
    );
  }
}

/// Deterministic excuse judge for Phase 1 UI testing without live API calls.
final class MockExcuseJudge implements ExcuseJudge {
  const MockExcuseJudge();

  @override
  Future<String> generateOpening({
    required String task,
    required ActivityObservation activity,
    required int callNumber,
    required LanguageMode language,
    required VoiceProfile voiceProfile,
    required List<ExcuseHistoryItem> history,
  }) async {
    return "Hey, it's ${voiceProfile.displayName} checking in (call #$callNumber). You switched to ${activity.displayName} while working on \"$task\" — what's the reason?";
  }

  @override
  Future<ExcuseVerdict> judgeExcuse({
    required String interactionId,
    required String task,
    required ActivityObservation activity,
    required String excuseText,
    required int round,
    required LanguageMode language,
    required VoiceProfile voiceProfile,
    required List<ExcuseHistoryItem> history,
    Uint8List? audioBytes,
    String filename = 'excuse.wav',
    bool emptyRetry = false,
    String? firstExcuse,
    String? probeQuestion,
  }) async {
    final effectiveText = excuseText.trim().isNotEmpty
        ? excuseText.trim()
        : (audioBytes != null ? 'Spoken excuse (mock mode)' : '');
    final normalized = effectiveText.toLowerCase();

    final isRepeat = history.any(
      (item) => item.text.trim().toLowerCase() == normalized,
    );
    if (isRepeat && normalized.length >= 6) {
      return const ExcuseVerdict(
        transcript: '',
        verdict: Verdict.reject,
        repeated: true,
        replyText:
            "You already used that reason in this session. Let's head back to your task.",
        audioFallback: true,
      );
    }

    if (normalized.contains('tutorial') ||
        normalized.contains('reference') ||
        normalized.contains('docs') ||
        normalized.contains('research') ||
        normalized.contains('bug') ||
        normalized.contains('teammate')) {
      return ExcuseVerdict(
        transcript: excuseText.trim(),
        verdict: Verdict.accept,
        repeated: false,
        replyText:
            'Fair enough — that connects to your task. Taking a 5-minute grace window.',
        audioFallback: true,
        graceSeconds: 300,
      );
    }

    if (round == 1 && normalized.split(RegExp(r'\s+')).length <= 3) {
      return ExcuseVerdict(
        transcript: excuseText.trim(),
        verdict: Verdict.probe,
        repeated: false,
        replyText:
            'Can you be a bit more specific about how this helps with "$task"?',
        audioFallback: true,
      );
    }

    return ExcuseVerdict(
      transcript: excuseText.trim(),
      verdict: Verdict.reject,
      repeated: false,
      replyText:
          'That sounds off-task for now. Starting the gentle countdown to reset.',
      audioFallback: true,
    );
  }
}

/// Curated default voice list mirrored from `docs/API_JSON_BODIES.md` for
/// Phase 1 offline previewing before `GET /api/voice/defaults` is integrated.
const List<DefaultVoice> kPhase1DefaultVoices = [
  DefaultVoice(
    id: 'shubh',
    name: 'Shubh',
    gender: 'male',
    tone: 'Warm, balanced',
    isDefault: true,
  ),
  DefaultVoice(
    id: 'aditya',
    name: 'Aditya',
    gender: 'male',
    tone: 'Calm & clear',
  ),
  DefaultVoice(
    id: 'rahul',
    name: 'Rahul',
    gender: 'male',
    tone: 'Deep & steady',
  ),
  DefaultVoice(
    id: 'rohan',
    name: 'Rohan',
    gender: 'male',
    tone: 'Confident & crisp',
  ),
  DefaultVoice(
    id: 'priya',
    name: 'Priya',
    gender: 'female',
    tone: 'Calm & firm',
  ),
  DefaultVoice(
    id: 'ritu',
    name: 'Ritu',
    gender: 'female',
    tone: 'Clear & natural',
  ),
  DefaultVoice(
    id: 'neha',
    name: 'Neha',
    gender: 'female',
    tone: 'Warm, expressive',
  ),
  DefaultVoice(
    id: 'kavya',
    name: 'Kavya',
    gender: 'female',
    tone: 'Bright & poised',
  ),
];
