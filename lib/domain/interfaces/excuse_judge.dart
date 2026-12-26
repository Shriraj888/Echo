import 'dart:typed_data';

import '../models/activity_observation.dart';
import '../models/excuse_verdict.dart';
import '../models/language_mode.dart';
import '../models/session.dart';
import '../models/voice_profile.dart';

/// Generates opening prompts and evaluates spoken/typed excuses.
abstract interface class ExcuseJudge {
  Future<String> generateOpening({
    required String task,
    required ActivityObservation activity,
    required int callNumber,
    required LanguageMode language,
    required VoiceProfile voiceProfile,
    required List<ExcuseHistoryItem> history,
  });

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
  });
}
