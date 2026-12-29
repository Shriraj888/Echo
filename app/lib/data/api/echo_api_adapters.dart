import 'dart:typed_data';

import '../../core/errors/echo_error.dart';
import '../../domain/interfaces/activity_classifier.dart';
import '../../domain/interfaces/excuse_judge.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/classification_result.dart';
import '../../domain/models/excuse_verdict.dart';
import '../../domain/models/language_mode.dart';
import '../../domain/models/session.dart';
import '../../domain/models/voice_profile.dart';
import 'echo_api_client.dart';

/// Live [ActivityClassifier] backed by `POST /api/classify`.
///
/// Fails open on all network/provider/rate-limit errors so Echo never takes a
/// destructive action due to backend issues.
final class EchoApiActivityClassifier implements ActivityClassifier {
  const EchoApiActivityClassifier({
    required this._client,
    this._onError,
  });

  final EchoApiClient _client;
  final void Function(EchoError error)? _onError;

  @override
  Future<ClassificationResult> classify({
    required String task,
    required ActivityObservation activity,
  }) async {
    try {
      return await _client.classify(task: task, activity: activity);
    } on EchoError catch (err) {
      _onError?.call(err);
      return ClassificationResult.failOpen();
    } catch (_) {
      _onError?.call(
        const EchoError(
          code: EchoErrorCode.classificationUnavailable,
          message: 'Classifier unavailable. Failing open.',
          retryable: true,
        ),
      );
      return ClassificationResult.failOpen();
    }
  }
}

/// Live [ExcuseJudge] backed by `POST /api/opening` and `POST /api/judge`.
///
/// Fails open safely on backend failures without rejecting the user's excuse.
final class EchoApiExcuseJudge implements ExcuseJudge {
  const EchoApiExcuseJudge({
    required this._client,
    this._onError,
    this._onOpeningAudio,
    this._onVerdictAudio,
  });

  final EchoApiClient _client;
  final void Function(EchoError error)? _onError;
  final void Function(String audioB64)? _onOpeningAudio;
  final void Function(String audioB64, String interactionId)? _onVerdictAudio;

  @override
  Future<String> generateOpening({
    required String task,
    required ActivityObservation activity,
    required int callNumber,
    required LanguageMode language,
    required VoiceProfile voiceProfile,
    required List<ExcuseHistoryItem> history,
  }) async {
    try {
      final reply = await _client.createOpening(
        voiceProfile: voiceProfile,
        language: language,
        activity: activity,
        task: task,
        callNumber: callNumber,
        history: history,
      );
      if (reply.audioB64.trim().isNotEmpty) {
        _onOpeningAudio?.call(reply.audioB64);
      }
      if (reply.text.trim().isNotEmpty) return reply.text.trim();
    } on EchoError catch (err) {
      _onError?.call(err);
    } catch (_) {
      _onError?.call(
        const EchoError(
          code: EchoErrorCode.providerUnavailable,
          message: 'Could not generate a custom opening line.',
          retryable: true,
        ),
      );
    }
    return "Quick check-in (#$callNumber): you switched to ${activity.displayName} while working on \"$task\". What's the context?";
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
    try {
      final result = await _client.judgeExcuse(
        task: task,
        activity: activity,
        language: language,
        voiceProfile: voiceProfile,
        history: history,
        round: round,
        typedExcuse: audioBytes == null ? excuseText : null,
        audioBytes: audioBytes,
        filename: filename,
        emptyRetry: emptyRetry,
        firstExcuse: firstExcuse,
        probeQuestion: probeQuestion,
      );
      if (result.audioB64.trim().isNotEmpty) {
        _onVerdictAudio?.call(result.audioB64, interactionId);
      }
      return result;
    } on EchoError catch (err) {
      _onError?.call(err);
      return ExcuseVerdict.failOpen(transcript: excuseText);
    } catch (_) {
      _onError?.call(
        const EchoError(
          code: EchoErrorCode.providerUnavailable,
          message: 'Could not evaluate that explanation right now.',
          retryable: true,
        ),
      );
      return ExcuseVerdict.failOpen(transcript: excuseText);
    }
  }
}

/// Switches cleanly between the live Echo Express backend and local mock
/// services based on the user's Settings toggle.
final class HybridActivityClassifier implements ActivityClassifier {
  const HybridActivityClassifier({
    required this._useLive,
    required this._live,
    required this._fallback,
  });

  final bool Function() _useLive;
  final ActivityClassifier _live;
  final ActivityClassifier _fallback;

  @override
  Future<ClassificationResult> classify({
    required String task,
    required ActivityObservation activity,
  }) {
    return _useLive()
        ? _live.classify(task: task, activity: activity)
        : _fallback.classify(task: task, activity: activity);
  }
}

final class HybridExcuseJudge implements ExcuseJudge {
  const HybridExcuseJudge({
    required this._useLive,
    required this._live,
    required this._fallback,
  });

  final bool Function() _useLive;
  final ExcuseJudge _live;
  final ExcuseJudge _fallback;

  @override
  Future<String> generateOpening({
    required String task,
    required ActivityObservation activity,
    required int callNumber,
    required LanguageMode language,
    required VoiceProfile voiceProfile,
    required List<ExcuseHistoryItem> history,
  }) {
    return _useLive()
        ? _live.generateOpening(
            task: task,
            activity: activity,
            callNumber: callNumber,
            language: language,
            voiceProfile: voiceProfile,
            history: history,
          )
        : _fallback.generateOpening(
            task: task,
            activity: activity,
            callNumber: callNumber,
            language: language,
            voiceProfile: voiceProfile,
            history: history,
          );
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
  }) {
    return _useLive()
        ? _live.judgeExcuse(
            interactionId: interactionId,
            task: task,
            activity: activity,
            excuseText: excuseText,
            round: round,
            language: language,
            voiceProfile: voiceProfile,
            history: history,
            audioBytes: audioBytes,
            filename: filename,
            emptyRetry: emptyRetry,
            firstExcuse: firstExcuse,
            probeQuestion: probeQuestion,
          )
        : _fallback.judgeExcuse(
            interactionId: interactionId,
            task: task,
            activity: activity,
            excuseText: excuseText,
            round: round,
            language: language,
            voiceProfile: voiceProfile,
            history: history,
            audioBytes: audioBytes,
            filename: filename,
            emptyRetry: emptyRetry,
            firstExcuse: firstExcuse,
            probeQuestion: probeQuestion,
          );
  }
}
