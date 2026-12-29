import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../domain/interfaces/audio_player_gateway.dart';
import '../../../domain/models/user_settings.dart';
import '../../../domain/models/voice_profile.dart';
import '../../state/app_controller.dart';
import '../components/echo_dialog.dart';
import '../components/echo_glass_card.dart';
import '../components/echo_hero_orb_stage.dart';
import '../components/echo_language_menu.dart';
import '../components/echo_pill_button.dart';
import '../components/echo_segmented_control.dart';
import '../components/echo_signal_orb.dart';
import '../components/echo_status_badge.dart';
import '../components/echo_word_follower.dart';
import '../components/echo_speech_matcher.dart';
import '../theme/echo_windows_theme.dart';

/// Windows Voice Studio adapting `E:\Echo\extension\src\pages\setup\SetupApp.tsx`.
class WindowsVoiceScreen extends StatefulWidget {
  const WindowsVoiceScreen({super.key});

  @override
  State<WindowsVoiceScreen> createState() => _WindowsVoiceScreenState();
}

class _WindowsVoiceScreenState extends State<WindowsVoiceScreen> {
  final TextEditingController _voiceNameController = TextEditingController(
    text: 'My Echo Voice',
  );
  VoiceSource _mode = VoiceSource.bulbul;
  bool _modeInitialized = false;
  bool _privacyOpen = false;
  AppController? _appControllerRef;
  AudioPlayerGateway? _audioPlayerRef;
  Timer? _recordTimer;
  int _recordedSeconds = 0;

  // Real-time word-verification follower backed by Windows SAPI 5 in-process
  // speech recognition (fed from AudioRecorder's live PCM stream). Falls back
  // honestly to adaptive noise-floor VAD if no speech pack is installed.
  static const MethodChannel _audioChannel = MethodChannel('echo/windows_audio');
  static const double _minSpeechRms = 0.011;
  static const double _noiseMultiplier = 2.6;
  static const int _speechHangoverMs = 200;
  static const int _finishTailMs = 650;
  static const double _guidedWordsPerSec = 2.6;
  static const int _wordTickMs = 60;
  int _passageIndex = 0;
  int _wordIndex = 0;
  int _tokenCursor = 0;
  int _finalizedCursor = 0;
  int _lastFinalSeq = 0;
  String _lastHeardText = '';
  bool _speechModeActive = false;
  bool _speechInitAttempted = false;
  double _wordProgress = 0.0;
  double _noiseFloor = 0.004;
  double _liveMicLevel = 0.0;
  bool _isSpeaking = false;
  bool _finishingSample = false;
  int _lastSpeechAtMs = 0;
  bool _pollingMic = false;
  Timer? _wordTimer;
  Timer? _finishTailTimer;
  final Stopwatch _wordTickClock = Stopwatch();
  final Stopwatch _sessionSpeechClock = Stopwatch();

  // Voice preview state driving SetupApp.tsx-faithful orb reactions.
  String? _loadingPreviewSpeaker;
  String? _previewingSpeaker;
  double? _previewLevel;
  Timer? _previewTimer;
  final Stopwatch _previewClock = Stopwatch();
  List<double> _previewEnvelope = const [];
  Duration _previewDuration = Duration.zero;
  static const int _envelopeBinMs = 32;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final deps = EchoScope.of(context);
    final app = deps.appController;
    _appControllerRef = app;
    _audioPlayerRef = deps.audioPlayer;
    if (!_modeInitialized) {
      final profile = app.settings.voiceProfile;
      _mode = profile.source == VoiceSource.clone || profile.cloneConsentGranted
          ? VoiceSource.clone
          : VoiceSource.bulbul;
      _modeInitialized = true;
    }
  }

  @override
  void dispose() {
    final wasRecording =
        _recordTimer != null || _speechInitAttempted || _speechModeActive;
    _recordTimer?.cancel();
    _wordTimer?.cancel();
    _finishTailTimer?.cancel();
    _wordTickClock.stop();
    _sessionSpeechClock.stop();
    _previewTimer?.cancel();
    _previewClock.stop();
    if (wasRecording) {
      unawaited(_stopNativeSpeechFollower());
    }
    if (_previewingSpeaker != null) {
      unawaited(_audioPlayerRef?.stop());
    }
    final app = _appControllerRef;
    if (app != null && app.cancelVoiceSampleRecordingSilently()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        app.notifyListenersIfAlive();
      });
    }
    _voiceNameController.dispose();
    super.dispose();
  }

  void _stopPreview({bool stopAudio = false}) {
    _previewTimer?.cancel();
    _previewTimer = null;
    _previewClock
      ..stop()
      ..reset();
    if (stopAudio && mounted) {
      unawaited(EchoScope.of(context).audioPlayer.stop());
    }
    if (mounted) {
      setState(() {
        _previewingSpeaker = null;
        _previewLevel = null;
        _previewEnvelope = const [];
        _previewDuration = Duration.zero;
      });
    }
  }

  Future<void> _handlePreviewVoice(AppController app, DefaultVoice voice) async {
    if (_previewingSpeaker == voice.id) {
      _stopPreview(stopAudio: true);
      return;
    }
    _stopPreview(stopAudio: true);
    setState(() => _loadingPreviewSpeaker = voice.id);

    final result = await app.previewDefaultVoice(voice.id);
    if (!mounted) return;
    setState(() {
      if (_loadingPreviewSpeaker == voice.id) {
        _loadingPreviewSpeaker = null;
      }
    });
    if (result == null || result.audioB64.trim().isEmpty) return;

    final parsed = _parseWavEnvelope(result.audioB64);
    if (parsed.duration <= Duration.zero) return;

    _previewEnvelope = parsed.envelope;
    _previewDuration = parsed.duration;
    _previewClock
      ..reset()
      ..start();

    setState(() {
      _previewingSpeaker = voice.id;
      _previewLevel = parsed.envelope.isNotEmpty ? parsed.envelope.first : null;
    });

    _previewTimer = Timer.periodic(
      const Duration(milliseconds: _envelopeBinMs),
      (_) {
        if (!mounted || _previewingSpeaker != voice.id) {
          _previewTimer?.cancel();
          return;
        }
        final elapsed = _previewClock.elapsed;
        if (elapsed >= _previewDuration) {
          _stopPreview();
          return;
        }
        if (_previewEnvelope.isNotEmpty) {
          final idx = (elapsed.inMilliseconds ~/ _envelopeBinMs).clamp(
            0,
            _previewEnvelope.length - 1,
          );
          setState(() => _previewLevel = _previewEnvelope[idx]);
        }
      },
    );
  }

  /// Extracts playback duration and normalized ~32ms RMS amplitude envelope
  /// from a standard PCM WAV base64 string (read-only, zero audio written).
  static ({Duration duration, List<double> envelope}) _parseWavEnvelope(
    String audioB64,
  ) {
    try {
      final bytes = base64Decode(audioB64);
      if (bytes.length < 44) {
        return (duration: Duration.zero, envelope: const []);
      }
      final bd = ByteData.sublistView(bytes);
      final channels = bd.getUint16(22, Endian.little);
      final sampleRate = bd.getUint32(24, Endian.little);
      final byteRate = bd.getUint32(28, Endian.little);
      final bitsPerSample = bd.getUint16(34, Endian.little);
      if (channels == 0 || sampleRate == 0 || byteRate == 0) {
        return (duration: Duration.zero, envelope: const []);
      }

      // Scan RIFF chunks to locate the PCM `data` chunk accurately.
      var offset = 12;
      var dataStart = 44;
      var dataSize = bytes.length - 44;
      while (offset + 8 <= bytes.length) {
        final id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
        final chunkSize = bd.getUint32(offset + 4, Endian.little);
        if (id == 'data') {
          dataStart = offset + 8;
          dataSize = math.min(chunkSize, bytes.length - dataStart);
          break;
        }
        offset += 8 + chunkSize + (chunkSize.isOdd ? 1 : 0);
      }

      final durationMs = (dataSize * 1000 / byteRate).round();
      final duration = Duration(milliseconds: durationMs);
      if (bitsPerSample != 16 || dataSize <= 0) {
        return (duration: duration, envelope: const []);
      }

      final bytesPerFrame = 2 * channels;
      final framesPerBin = math.max(
        1,
        (sampleRate * _envelopeBinMs / 1000).round(),
      );
      final envelope = <double>[];
      var frameOffset = dataStart;
      final dataEnd = dataStart + dataSize;
      while (frameOffset + bytesPerFrame <= dataEnd) {
        var sumSq = 0.0;
        var count = 0;
        for (var i = 0; i < framesPerBin && frameOffset + bytesPerFrame <= dataEnd; i++) {
          final sample = bd.getInt16(frameOffset, Endian.little) / 32768.0;
          sumSq += sample * sample;
          count++;
          frameOffset += bytesPerFrame;
        }
        final rms = count > 0 ? math.sqrt(sumSq / count) : 0.0;
        envelope.add((rms * 3.4).clamp(0.0, 1.0));
      }
      return (duration: duration, envelope: envelope);
    } on FormatException {
      return (duration: Duration.zero, envelope: const []);
    } on RangeError {
      return (duration: Duration.zero, envelope: const []);
    }
  }

  void _syncRecordTimer(AppController app, List<String> passageWords) {
    final recording = app.recordingVoiceSample;
    final wordMeta = echoBuildWordMeta(passageWords);
    if (recording && _recordTimer == null) {
      _recordedSeconds = 0;
      _wordIndex = 0;
      _tokenCursor = 0;
      _finalizedCursor = 0;
      _lastFinalSeq = 0;
      _lastHeardText = '';
      _speechModeActive = false;
      _speechInitAttempted = false;
      _wordProgress = 0.0;
      _noiseFloor = 0.004;
      _liveMicLevel = 0.0;
      _isSpeaking = false;
      _finishingSample = false;
      _lastSpeechAtMs = -_speechHangoverMs;
      _finishTailTimer?.cancel();
      _finishTailTimer = null;
      _wordTickClock
        ..reset()
        ..start();
      _sessionSpeechClock
        ..reset()
        ..start();
      unawaited(_startNativeSpeechFollower(app.settings.languageMode.apiCode));
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordedSeconds++);
      });
      _wordTimer?.cancel();
      _wordTimer = Timer.periodic(
        const Duration(milliseconds: _wordTickMs),
        (_) => unawaited(_pollMicAndAdvance(app, wordMeta)),
      );
    } else if (!recording && _recordTimer != null) {
      _recordTimer?.cancel();
      _recordTimer = null;
      _wordTimer?.cancel();
      _wordTimer = null;
      _finishTailTimer?.cancel();
      _finishTailTimer = null;
      _wordTickClock
        ..stop()
        ..reset();
      _sessionSpeechClock
        ..stop()
        ..reset();
      _liveMicLevel = 0.0;
      _isSpeaking = false;
      _finishingSample = false;
      _speechModeActive = false;
      _speechInitAttempted = false;
      unawaited(_stopNativeSpeechFollower());
    }
  }

  Future<void> _startNativeSpeechFollower(String apiCode) async {
    if (_speechInitAttempted) return;
    _speechInitAttempted = true;
    try {
      final started =
          await _audioChannel.invokeMethod<bool>('startSpeechFollower', {
            'language': apiCode,
          }) ??
          false;
      if (mounted) {
        setState(() => _speechModeActive = started);
      }
    } on PlatformException {
      if (mounted) setState(() => _speechModeActive = false);
    } on MissingPluginException {
      if (mounted) setState(() => _speechModeActive = false);
    }
  }

  Future<void> _stopNativeSpeechFollower() async {
    try {
      await _audioChannel.invokeMethod<bool>('stopSpeechFollower');
    } on PlatformException {
      // Non-fatal cleanup.
    } on MissingPluginException {
      // Non-fatal outside Windows host.
    }
  }

  /// Polls live Win32 SAPI speech transcripts and PCM RMS amplitude.
  /// - When SAPI is active (English installed), words advance **strictly**
  ///   when the user actually speaks and matches the expected passage words.
  /// - Only when no Windows speech recognizer is installed for the selected
  ///   language does it fall back to adaptive noise-floor VAD.
  Future<void> _pollMicAndAdvance(
    AppController app,
    ({List<String> tokens, List<int> wordEndTokenIndex}) wordMeta,
  ) async {
    final totalTokens = wordMeta.tokens.length;
    if (_pollingMic || _finishingSample || !mounted || totalTokens <= 0) return;
    _pollingMic = true;
    try {
      final raw = await _audioChannel.invokeMethod<double>('getCurrentLevel');
      final rms = (raw ?? 0.0).clamp(0.0, 1.0);
      final dtSec = (_wordTickClock.elapsedMicroseconds / 1000000.0).clamp(
        0.0,
        0.1,
      );
      _wordTickClock
        ..reset()
        ..start();

      if (!mounted || _finishingSample) return;

      final threshold = math.max(_minSpeechRms, _noiseFloor * _noiseMultiplier);
      final nowMs = _sessionSpeechClock.elapsedMilliseconds;
      final aboveThreshold = rms > threshold;

      if (aboveThreshold) {
        _lastSpeechAtMs = nowMs;
      } else {
        final rate = rms < _noiseFloor ? 0.18 : 0.03;
        _noiseFloor = (_noiseFloor + (rms - _noiseFloor) * rate).clamp(
          0.001,
          0.035,
        );
      }

      final speaking =
          aboveThreshold || (nowMs - _lastSpeechAtMs) <= _speechHangoverMs;
      final scaledLevel =
          ((rms - _noiseFloor * 0.8) / math.max(0.06, threshold * 3.5)).clamp(
            0.0,
            1.0,
          );

      var changed =
          speaking != _isSpeaking || (scaledLevel - _liveMicLevel).abs() > 0.02;
      _isSpeaking = speaking;
      _liveMicLevel = scaledLevel;

      if (_speechModeActive) {
        final snap = await _audioChannel.invokeMapMethod<String, Object?>(
          'pollSpeechFollower',
        );
        if (!mounted || _finishingSample) return;
        if (snap != null) {
          final active = snap['active'] == true;
          if (!active) {
            _speechModeActive = false;
            changed = true;
          } else {
            final finalSeq = (snap['finalSeq'] as num?)?.toInt() ?? 0;
            final finalText = (snap['finalText'] as String?) ?? '';
            final interimText = (snap['interimText'] as String?) ?? '';

            // 1. Commit newly finalized recognition phrase once.
            if (finalSeq > _lastFinalSeq) {
              _lastFinalSeq = finalSeq;
              final finalTokens = echoTokenizeText(finalText);
              _finalizedCursor = echoAdvanceReadingCursor(
                wordMeta.tokens,
                finalTokens,
                _finalizedCursor,
              );
            }

            // 2. Match interim hypothesis against expected tokens starting
            // from _finalizedCursor (exact port of SetupApp.tsx!).
            final interimTokens = echoTokenizeText(interimText);
            final liveCursor = echoAdvanceReadingCursor(
              wordMeta.tokens,
              interimTokens,
              _finalizedCursor,
            );

            final heard = interimText.isNotEmpty ? interimText : finalText;
            if (heard != _lastHeardText) {
              _lastHeardText = heard;
              changed = true;
            }

            final nextCursor = math.max(
              _tokenCursor,
              math.max(_finalizedCursor, liveCursor),
            );
            if (nextCursor > _tokenCursor) {
              _tokenCursor = nextCursor;
              _wordIndex = echoTokenCursorToWordIndex(
                nextCursor,
                wordMeta.wordEndTokenIndex,
              );
              changed = true;
            }

            if (_tokenCursor >= totalTokens && !_finishingSample) {
              _finishingSample = true;
              changed = true;
              _finishTailTimer = Timer(
                const Duration(milliseconds: _finishTailMs),
                () {
                  if (mounted && app.recordingVoiceSample) {
                    unawaited(app.stopVoiceSampleRecording());
                  }
                },
              );
            }
          }
        }
      } else if (speaking) {
        // Fallback VAD only when no Windows speech recognizer is available.
        _wordProgress += dtSec * _guidedWordsPerSec;
        final nextCursor = _wordProgress.floor().clamp(0, totalTokens);
        if (nextCursor > _tokenCursor) {
          _tokenCursor = nextCursor;
          _wordIndex = echoTokenCursorToWordIndex(
            nextCursor,
            wordMeta.wordEndTokenIndex,
          );
          changed = true;
        }
        if (_tokenCursor >= totalTokens && !_finishingSample) {
          _finishingSample = true;
          changed = true;
          _finishTailTimer = Timer(
            const Duration(milliseconds: _finishTailMs),
            () {
              if (mounted && app.recordingVoiceSample) {
                unawaited(app.stopVoiceSampleRecording());
              }
            },
          );
        }
      }

      if (changed) setState(() {});
    } on PlatformException {
      // No-op outside Windows host.
    } on MissingPluginException {
      // No-op in headless widget tests.
    } finally {
      _pollingMic = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final app = deps.appController;
    final settings = app.settings;
    final profile = settings.voiceProfile;
    final maxSeconds = deps.defaults.recordedSpeechLimit.inSeconds;
    final passageWords = echoPassageWords(settings.languageMode, _passageIndex);
    final wordsLeft = (passageWords.length - _wordIndex).clamp(
      0,
      passageWords.length,
    );

    _syncRecordTimer(app, passageWords);

    // Exact SetupApp.tsx orb state machine synced to voice actions.
    final timeWarning =
        app.recordingVoiceSample && _recordedSeconds >= (maxSeconds - 5);
    final selectedDefaultVoice = app.availableDefaultVoices
        .where((v) => v.id == profile.speakerId)
        .firstOrNull;
    final defaultVoiceSaved =
        profile.source == VoiceSource.bulbul && profile.isReady;
    final cloneActive =
        profile.voiceId != null && profile.voiceId!.isNotEmpty;

    final (
      orbPhase,
      orbPalette,
      orbIntensity,
      orbSensitivity,
      orbSpeed,
      orbLevel,
      orbLabel,
      orbToneColor,
    ) = switch (_mode) {
      VoiceSource.bulbul when _loadingPreviewSpeaker != null => (
        EchoOrbPhase.thinking,
        EchoWindowsColors.orbThinking,
        1.0,
        1.0,
        1.0,
        null as double?,
        'Loading ${app.availableDefaultVoices.where((v) => v.id == _loadingPreviewSpeaker).firstOrNull?.name ?? 'voice'}…',
        EchoWindowsColors.accentText,
      ),
      VoiceSource.bulbul when _previewingSpeaker != null => (
        EchoOrbPhase.speaking,
        EchoWindowsColors.orbSpeaking,
        1.06,
        1.6,
        1.4,
        _previewLevel,
        'Previewing ${app.availableDefaultVoices.where((v) => v.id == _previewingSpeaker).firstOrNull?.name ?? 'voice'}',
        EchoWindowsColors.accentText,
      ),
      VoiceSource.bulbul => (
        EchoOrbPhase.idle,
        defaultVoiceSaved
            ? EchoWindowsColors.orbAccept
            : const (EchoHeroOrbStage.heroColor, EchoHeroOrbStage.heroHighlight),
        defaultVoiceSaved ? 1.08 : 1.0,
        1.0,
        2.2,
        null,
        defaultVoiceSaved
            ? '${selectedDefaultVoice?.name ?? profile.displayName} saved — ready to use'
            : '${selectedDefaultVoice?.name ?? profile.displayName} selected — preview or save',
        defaultVoiceSaved
            ? EchoWindowsColors.aquaText
            : EchoWindowsColors.ink60,
      ),
      VoiceSource.clone when app.uploadingVoiceClone => (
        EchoOrbPhase.thinking,
        EchoWindowsColors.orbThinking,
        1.0,
        1.0,
        1.1,
        null,
        'Cloning voice…',
        EchoWindowsColors.accentText,
      ),
      VoiceSource.clone when _finishingSample => (
        EchoOrbPhase.thinking,
        EchoWindowsColors.orbThinking,
        1.0,
        1.0,
        1.1,
        null,
        'Wrapping up…',
        EchoWindowsColors.accentText,
      ),
      VoiceSource.clone when app.recordingVoiceSample => (
        EchoOrbPhase.listening,
        const (EchoHeroOrbStage.heroColor, EchoHeroOrbStage.heroHighlight),
        1.05,
        1.35,
        1.6,
        _liveMicLevel,
        timeWarning
            ? 'Finish line — ${(maxSeconds - _recordedSeconds).clamp(0, maxSeconds)}s left'
            : (_wordIndex == 0
                  ? (_isSpeaking ? 'Following your voice' : 'Start reading')
                  : '$wordsLeft ${wordsLeft == 1 ? 'word' : 'words'} left'),
        timeWarning
            ? EchoWindowsColors.coralText
            : EchoWindowsColors.accentText,
      ),
      VoiceSource.clone when cloneActive => (
        EchoOrbPhase.idle,
        EchoWindowsColors.orbAccept,
        1.08,
        1.0,
        2.2,
        null,
        'Voice clone active — ready to use',
        EchoWindowsColors.aquaText,
      ),
      VoiceSource.clone when app.voiceSampleBytes != null => (
        EchoOrbPhase.idle,
        const (EchoHeroOrbStage.heroColor, EchoHeroOrbStage.heroHighlight),
        1.0,
        1.0,
        2.2,
        null,
        'Sample ready — create clone',
        EchoWindowsColors.ink60,
      ),
      VoiceSource.clone => (
        EchoOrbPhase.idle,
        const (EchoHeroOrbStage.heroColor, EchoHeroOrbStage.heroHighlight),
        1.0,
        1.0,
        2.2,
        null,
        profile.cloneConsentGranted
            ? 'Ready when you are'
            : 'Confirm consent below',
        EchoWindowsColors.ink60,
      ),
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Editorial Hero ("Meet [future you]")
              Column(
                children: [
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: EchoWindowsTypography.displayHero(size: 40),
                      children: [
                        const TextSpan(text: 'Meet '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: EchoWindowsColors.dotAmber,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'future you',
                              style: EchoWindowsTypography.displayHero(
                                size: 36,
                                color: EchoWindowsColors.accentInk,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: Text(
                      _mode == VoiceSource.bulbul
                          ? 'Skip recording and pick a built-in Sarvam Bulbul voice to call you back.'
                          : 'Your own voice, calling you back. Read the passage once so Echo learns your natural tone and pauses.',
                      textAlign: TextAlign.center,
                      style: EchoWindowsTypography.editorialQuote(
                        size: 16,
                        color: EchoWindowsColors.ink60,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  EchoSegmentedControl<VoiceSource>(
                    width: 320,
                    enabled: !app.recordingVoiceSample && !app.uploadingVoiceClone,
                    selected: _mode,
                    segments: const [
                      (VoiceSource.clone, 'Clone my voice'),
                      (VoiceSource.bulbul, 'Default voice'),
                    ],
                    onChanged: (next) {
                      if (_mode != next) _stopPreview(stopAudio: true);
                      setState(() => _mode = next);
                    },
                  ),
                  const SizedBox(height: 16),
                  _StepTrail(
                    mode: _mode,
                    consentDone: profile.cloneConsentGranted,
                    sampleDone: app.voiceSampleBytes != null ||
                        (profile.voiceId?.isNotEmpty ?? false),
                    savedDone: profile.isReady,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              // Open Hero Orb Stage (shared with Home, voice-reactive per SetupApp.tsx)
              Column(
                children: [
                  EchoHeroOrbStage(
                    phase: orbPhase,
                    level: orbLevel,
                    size: 148,
                    speed: orbSpeed,
                    intensity: orbIntensity,
                    sensitivity: orbSensitivity,
                    color: orbPalette.$1,
                    highlight: orbPalette.$2,
                    ariaLabel: orbLabel,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    orbLabel,
                    style: EchoWindowsTypography.uiLabel(
                      size: 12.5,
                      color: orbToneColor,
                    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (_mode == VoiceSource.bulbul)
                _buildBulbulCatalog(context, app)
              else
                _buildCloneStudio(context, app, maxSeconds, passageWords),
              if (app.backendError != null) ...[
                const SizedBox(height: 12),
                EchoGlassCard(
                  variant: EchoCardVariant.glass,
                  borderColor: EchoWindowsColors.coralLine,
                  radius: 12,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Text(
                    app.backendError!,
                    style: EchoWindowsTypography.uiLabel(
                      size: 12.5,
                      color: EchoWindowsColors.coralText,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBulbulCatalog(BuildContext context, AppController app) {
    final settings = app.settings;
    final profile = settings.voiceProfile;
    final voices = app.availableDefaultVoices;

    final rows = <Widget>[];
    for (var i = 0; i < voices.length; i += 2) {
      final left = voices[i];
      final right = i + 1 < voices.length ? voices[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
          child: Row(
            children: [
              Expanded(child: _buildVoiceCard(app, profile, settings, left)),
              const SizedBox(width: 10),
              Expanded(
                child: right != null
                    ? _buildVoiceCard(app, profile, settings, right)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: const BoxDecoration(
            border: Border.symmetric(
              horizontal: BorderSide(color: Color(0x1FFFFFFF)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Default Bulbul v3 voices',
                      style: EchoWindowsTypography.uiTitle(size: 15),
                    ),
                  ),
                  EchoPillButton(
                    label: app.checkingBackend ? 'Refreshing…' : 'Refresh',
                    icon: Icons.refresh_rounded,
                    variant: EchoButtonVariant.ghost,
                    compact: true,
                    onPressed: app.checkingBackend
                        ? null
                        : app.checkBackendConnection,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                app.voicesLoadedFromBackend
                    ? 'Loaded live from GET /api/voice/defaults.'
                    : 'Showing bundled fallback catalog. Connect your Express backend in Settings to load live defaults.',
                style: EchoWindowsTypography.uiLabel(
                  size: 12,
                  color: EchoWindowsColors.ink60,
                ),
              ),
              if (app.lastPreviewText != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Last preview: "${app.lastPreviewText!}"',
                  style: EchoWindowsTypography.uiLabel(
                    size: 12,
                    color: EchoWindowsColors.accentText,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ...rows,
            ],
          ),
        ),
        const SizedBox(height: 16),
        EchoGlassCard(
          variant: EchoCardVariant.mist,
          radius: 14,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 16,
                color: EchoWindowsColors.creamInk,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No voice sample leaves your device when using a default Bulbul voice.',
                  style: EchoWindowsTypography.uiLabel(
                    size: 12,
                    color: EchoWindowsColors.creamInk,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              EchoLanguageMenu(
                value: settings.languageMode,
                onChanged: app.updateLanguage,
                mistStyle: true,
                compact: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVoiceCard(
    AppController app,
    VoiceProfile profile,
    UserSettings settings,
    DefaultVoice voice,
  ) {
    final isSelected =
        profile.source == VoiceSource.bulbul && profile.speakerId == voice.id;
    final isLoading = _loadingPreviewSpeaker == voice.id;
    final isPlaying = _previewingSpeaker == voice.id;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => app.selectDefaultVoice(voice),
        child: AnimatedContainer(
          duration: EchoWindowsMotion.fast,
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: BoxDecoration(
            color: isSelected
                ? EchoWindowsColors.accentSoft
                : EchoWindowsColors.surfaceRow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? EchoWindowsColors.accentLine
                  : EchoWindowsColors.ink12,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          voice.name,
                          style: EchoWindowsTypography.uiTitle(size: 14),
                        ),
                        if (voice.isDefault) ...[
                          const SizedBox(width: 6),
                          const EchoStatusBadge(
                            label: 'Default',
                            tone: EchoBadgeTone.cerulean,
                            compact: true,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${voice.gender}, ${voice.tone}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: EchoWindowsTypography.uiLabel(
                        size: 11.5,
                        color: EchoWindowsColors.ink60,
                      ),
                    ),
                  ],
                ),
              ),
              if (settings.useLiveBackend)
                IconButton(
                  tooltip: isPlaying
                      ? 'Stop ${voice.name} preview'
                      : 'Preview ${voice.name}',
                  onPressed: isLoading
                      ? null
                      : () => unawaited(_handlePreviewVoice(app, voice)),
                  style: IconButton.styleFrom(
                    backgroundColor: isPlaying
                        ? EchoWindowsColors.dotAmber
                        : const Color(0x1FFFFFFF),
                    side: BorderSide(
                      color: isPlaying
                          ? EchoWindowsColors.dotAmber
                          : EchoWindowsColors.glassBorder,
                    ),
                  ),
                  icon: isLoading
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: EchoWindowsColors.ink95,
                          ),
                        )
                      : Icon(
                          isPlaying
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                          size: 18,
                          color: isPlaying
                              ? EchoWindowsColors.accentInk
                              : EchoWindowsColors.ink95,
                        ),
                )
              else
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: isSelected
                      ? EchoWindowsColors.accent
                      : EchoWindowsColors.ink40,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCloneStudio(
    BuildContext context,
    AppController app,
    int maxSeconds,
    List<String> passageWords,
  ) {
    final profile = app.settings.voiceProfile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Editorial word-follower teleprompter adapted from SetupApp.tsx
        EchoWordFollower(
          words: passageWords,
          wordIndex: _wordIndex,
          isRecording: app.recordingVoiceSample,
          hasSample:
              app.voiceSampleBytes != null ||
              (profile.voiceId?.isNotEmpty ?? false),
          isSpeaking: _isSpeaking,
          micLevel: _liveMicLevel,
          speechVerificationActive: _speechModeActive,
          lastHeardText: _lastHeardText,
          onShuffle: () => setState(() {
            _passageIndex++;
            _wordIndex = 0;
            _tokenCursor = 0;
            _finalizedCursor = 0;
            _lastHeardText = '';
            _wordProgress = 0.0;
          }),
        ),
        const SizedBox(height: 16),
        if (profile.cloneConsentGranted) ...[
          TextField(
            controller: _voiceNameController,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Voice profile name',
              hintText: 'My Echo Voice',
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (app.voiceCloneMessage != null) ...[
          EchoGlassCard(
            variant: EchoCardVariant.glassAccent,
            radius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              app.voiceCloneMessage!,
              style: EchoWindowsTypography.uiLabel(
                size: 12.5,
                color: EchoWindowsColors.accentText,
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (profile.voiceId != null && profile.voiceId!.isNotEmpty) ...[
          EchoGlassCard(
            variant: EchoCardVariant.glass,
            radius: 14,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const EchoStatusBadge(
                  label: 'Clone active',
                  tone: EchoBadgeTone.aqua,
                  compact: true,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SelectableText(
                    profile.voiceId!,
                    style: EchoWindowsTypography.monoText(
                      size: 12,
                      color: EchoWindowsColors.ink60,
                    ),
                  ),
                ),
                EchoPillButton(
                  label: 'Delete clone',
                  icon: Icons.delete_outline_rounded,
                  variant: EchoButtonVariant.coralSoft,
                  compact: true,
                  onPressed: () async {
                    final ok = await showEchoConfirmDialog(
                      context,
                      title: 'Delete cloned voice?',
                      message:
                          'This permanently removes your cloned voice from Sarvam and resets Echo to a default Bulbul voice.',
                      confirmLabel: 'Delete clone',
                      destructive: true,
                    );
                    if (ok == true) {
                      await app.deleteVoiceClone();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        // Adaptive frosted mist consent block (`set2-consent-block`)
        EchoGlassCard(
          variant: EchoCardVariant.mist,
          radius: 16,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => app.updateCloneConsent(!profile.cloneConsentGranted),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Checkbox(
                        value: profile.cloneConsentGranted,
                        activeColor: EchoWindowsColors.charcoal,
                        checkColor: EchoWindowsColors.btnInk,
                        side: const BorderSide(
                          color: EchoWindowsColors.ink60,
                          width: 1.5,
                        ),
                        onChanged: (v) => app.updateCloneConsent(v ?? false),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'I explicitly consent to creating a clone of my voice for Echo accountability calls.',
                          style: EchoWindowsTypography.uiLabel(
                            size: 13,
                            color: EchoWindowsColors.creamInk,
                          ).copyWith(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(color: EchoWindowsColors.creamInkLine, height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    size: 14,
                    color: EchoWindowsColors.creamInkMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Recording stays in memory only and is cleared after upload.',
                      style: EchoWindowsTypography.uiLabel(
                        size: 12,
                        color: EchoWindowsColors.creamInkMuted,
                      ),
                    ),
                  ),
                  EchoPillButton(
                    label: _privacyOpen ? 'Hide details' : 'Details',
                    variant: EchoButtonVariant.mistSecondary,
                    compact: true,
                    onPressed: () =>
                        setState(() => _privacyOpen = !_privacyOpen),
                  ),
                ],
              ),
              if (_privacyOpen) ...[
                const SizedBox(height: 8),
                Text(
                  'Microphone access is requested only when you click Record sample. No raw audio is saved to disk on this PC.',
                  style: EchoWindowsTypography.uiBody(
                    size: 12,
                    color: EchoWindowsColors.creamInkMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            EchoLanguageMenu(
              value: app.settings.languageMode,
              onChanged: app.updateLanguage,
              enabled: !app.recordingVoiceSample,
              mistStyle: true,
              compact: true,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (app.recordingVoiceSample)
                  EchoPillButton(
                    label: 'Stop (${_recordedSeconds}s / ${maxSeconds}s)',
                    icon: Icons.stop_rounded,
                    variant: EchoButtonVariant.coralSolid,
                    onPressed: app.stopVoiceSampleRecording,
                  )
                else
                  EchoPillButton(
                    label: app.voiceSampleBytes != null
                        ? 'Retake sample'
                        : 'Record sample (max ${maxSeconds}s)',
                    icon: Icons.mic_none_rounded,
                    variant: app.voiceSampleBytes != null
                        ? EchoButtonVariant.mistSecondary
                        : EchoButtonVariant.darkMist,
                    onPressed:
                        !profile.cloneConsentGranted || app.uploadingVoiceClone
                        ? null
                        : app.startVoiceSampleRecording,
                  ),
                if (app.voiceSampleBytes != null && !app.recordingVoiceSample) ...[
                  EchoPillButton(
                    label: app.uploadingVoiceClone
                        ? 'Creating…'
                        : 'Create voice clone',
                    icon: Icons.cloud_upload_outlined,
                    variant: EchoButtonVariant.darkMist,
                    loading: app.uploadingVoiceClone,
                    onPressed: app.uploadingVoiceClone
                        ? null
                        : () => app.createVoiceClone(
                            name: _voiceNameController.text.trim().isEmpty
                                ? 'My Echo Voice'
                                : _voiceNameController.text.trim(),
                          ),
                  ),
                  EchoPillButton(
                    label: 'Discard',
                    variant: EchoButtonVariant.mistSecondary,
                    onPressed: app.discardVoiceSample,
                  ),
                ],
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _StepTrail extends StatelessWidget {
  const _StepTrail({
    required this.mode,
    required this.consentDone,
    required this.sampleDone,
    required this.savedDone,
  });

  final VoiceSource mode;
  final bool consentDone;
  final bool sampleDone;
  final bool savedDone;

  @override
  Widget build(BuildContext context) {
    final steps = mode == VoiceSource.bulbul
        ? [('Pick voice', true, false), ('Save', savedDone, !savedDone)]
        : [
            ('Consent', consentDone, !consentDone),
            ('Record', sampleDone, consentDone && !sampleDone),
            ('Save', savedDone, consentDone && sampleDone && !savedDone),
          ];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 14,
                color: EchoWindowsColors.ink40,
              ),
            ),
          Container(
            padding: const EdgeInsets.only(bottom: 2),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: steps[i].$3
                      ? EchoWindowsColors.accent
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (steps[i].$2) ...[
                  const Icon(
                    Icons.check_rounded,
                    size: 13,
                    color: EchoWindowsColors.aquaText,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  steps[i].$1,
                  style: EchoWindowsTypography.uiLabel(
                    size: 12.5,
                    color: steps[i].$2
                        ? EchoWindowsColors.aquaText
                        : (steps[i].$3
                              ? EchoWindowsColors.ink
                              : EchoWindowsColors.ink40),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
