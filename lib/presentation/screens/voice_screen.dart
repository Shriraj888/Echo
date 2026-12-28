import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../app/theme.dart';
import '../../domain/models/language_mode.dart';
import '../../domain/models/voice_profile.dart';
import '../state/app_controller.dart';
import '../widgets/echo_ui_parts.dart';
import '../widgets/section_card.dart';
import '../widgets/signal_orb.dart';
import '../widgets/status_pill.dart';

/// Expressive ~12–15s conversational passages aligned with Echo's setup studio.
const Map<LanguageMode, List<String>> _kPassages = {
  LanguageMode.enIn: [
    'Hey, it’s me calling from three hours ahead. Quick question… did you actually finish what we planned, or did one more video win again? Tell me honestly how this helps our work. Otherwise, take a breath, close it, and let’s keep moving!',
    'Whoa, hold on a second. You promised yourself you’d wrap this up before checking anything else, remember? So tell me right now, what are we actually doing here? If it matters, prove it. If not, shut the tab and get back on track.',
    'Alright, be honest with me for ten seconds. Is this page helping you ship today, or are you just stalling because the hard part feels annoying? I already know the answer… close the detour, take one deep breath, and finish strong.',
  ],
  LanguageMode.hiIn: [
    'अरे, मैं तीन घंटे बाद से बोल रहा हूँ। एक सीधा सवाल… क्या वो काम सच में पूरा हुआ, या फिर बस एक वीडियो जीत गया? सच बताओ, यह कैसे मदद कर रहा है? वरना एक गहरी साँस लो, इसे बंद करो, और आगे बढ़ो!',
    'रुको ज़रा, एक सेकंड के लिए सोचो। तुमने खुद से वादा किया था कि पहले काम खत्म करोगे, याद है? तो अब साफ बताओ, यहाँ क्या चल रहा है? अगर ज़रूरी है, तो समझाओ। वरना बंद करो और काम पर वापस आओ।',
    'ठीक है, दस सेकंड के लिए बिल्कुल सच बोलो। क्या यह पेज तुम्हारे काम में मदद कर रहा है, या फिर मुश्किल हिस्से से बचने का बस एक बहाना है? जवाब मुझे पता है… इसे बंद करो और ध्यान से पूरा करो।',
  ],
  LanguageMode.hinglish: [
    'अरे यार, मैं तुम्हारा future self हूँ, three hours आगे से। Quick check… क्या वो task सच में finish हुआ, या फिर एक और video जीत गया? Honestly बताओ, ये कैसे help कर रहा है, वरना close करो और focus पे वापस आओ!',
    'रुको एक second, खुद से किया promise याद है? पहले main work खत्म करना था, फिर scrolling करनी थी। तो बताओ, अभी यहाँ actually क्या चल रहा है? Solid reason है तो explain करो, वरना बंद करो!',
    'ठीक है, दस second के लिए बिल्कुल honest हो जाओ। क्या ये page तुम्हारा goal पूरा करने में help कर रहा है, या बस hard part से बचने का एक smooth excuse है? Answer मुझे पता है… deep breath लो और finish strong!',
  ],
};

enum _VoiceStudioTab { clone, defaults }

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});

  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final TextEditingController _voiceNameController = TextEditingController(
    text: 'My Echo Voice',
  );
  Timer? _recordTimer;
  int _recordedSeconds = 0;
  int _passageIndex = 0;
  _VoiceStudioTab _tab = _VoiceStudioTab.clone;
  AppController? _appRef;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _appRef = EchoScope.of(context).appController;
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    final app = _appRef;
    if (app != null && app.recordingVoiceSample) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (app.recordingVoiceSample) {
          app.discardVoiceSample();
        }
      });
    }
    _voiceNameController.dispose();
    super.dispose();
  }

  void _syncRecordTimer(bool recording) {
    if (recording && _recordTimer == null) {
      _recordedSeconds = 0;
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordedSeconds++);
      });
    } else if (!recording && _recordTimer != null) {
      _recordTimer?.cancel();
      _recordTimer = null;
    }
  }

  void _shuffleScript(LanguageMode mode) {
    final list = _kPassages[mode] ?? _kPassages[LanguageMode.enIn]!;
    setState(() {
      _passageIndex = (_passageIndex + 1) % list.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final app = deps.appController;
    final settings = app.settings;
    final profile = settings.voiceProfile;
    final textTheme = Theme.of(context).textTheme;
    final maxSeconds = deps.defaults.recordedSpeechLimit.inSeconds;
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    _syncRecordTimer(app.recordingVoiceSample);

    final passages =
        _kPassages[settings.languageMode] ?? _kPassages[LanguageMode.enIn]!;
    final activePassage = passages[_passageIndex % passages.length];

    final hasClone = profile.voiceId != null && profile.voiceId!.isNotEmpty;
    final hasSample = app.voiceSampleBytes != null && !app.recordingVoiceSample;
    final consentDone = profile.cloneConsentGranted;
    final recordDone = hasSample || hasClone;
    final saveDone = hasClone;

    // Keep calm smooth swirling motion (`listening`) when clone is saved —
    // `speaking` drives rapid `speechRipple` distortion meant only for live TTS.
    final orbPhase = app.uploadingVoiceClone
        ? SignalOrbPhase.thinking
        : SignalOrbPhase.listening;

    final orbTone = app.recordingVoiceSample
        ? SignalOrbTone.coral
        : saveDone
        ? SignalOrbTone.aqua
        : SignalOrbTone.sky;

    final orbCaption = app.recordingVoiceSample
        ? 'Recording · ${_recordedSeconds}s / ${maxSeconds}s'
        : app.uploadingVoiceClone
        ? 'Creating your voice clone…'
        : hasSample
        ? 'Sample ready — name & save below'
        : saveDone
        ? 'Voice clone ready · ${profile.displayName}'
        : !consentDone
        ? 'Confirm consent below'
        : 'Read naturally for 10–25 seconds';

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 36 : 18,
        isWide ? 22 : 10,
        isWide ? 36 : 18,
        36,
      ),
      children: [
        // Top minimal studio header row
        Row(
          children: [
            Expanded(
              child: Text(
                'Voice & language',
                style: EchoText.display(
                  context,
                  fontSize: isWide ? 20 : 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            StatusPill(
              label: profile.displayName,
              icon: Icons.graphic_eq_rounded,
              tone: profile.isReady ? StatusTone.aqua : StatusTone.muted,
              showDot: true,
            ),
          ],
        ),
        SizedBox(height: isWide ? 26 : 18),

        // Centered cinematic hero directly over Echo's open horizon sky
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                // "Meet [future you]" with Echo's signature sky pill
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    Text(
                      'Meet',
                      style: EchoText.display(
                        context,
                        fontSize: isWide ? 40 : 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.4,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 18 : 14,
                        vertical: isWide ? 4 : 3,
                      ),
                      decoration: BoxDecoration(
                        color: EchoPalette.accent,
                        borderRadius: BorderRadius.circular(
                          EchoPalette.radiusPill,
                        ),
                      ),
                      child: Text(
                        'future you',
                        style: EchoText.display(
                          context,
                          fontSize: isWide ? 38 : 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1.3,
                          height: 1.12,
                          color: EchoPalette.accentInk,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Your own voice, calling you back. Read the passage once so Echo learns your natural tone and pauses.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: EchoPalette.ink60,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),

                // Centered mode switch: Clone my voice | Default voice
                _StudioModeSwitch(
                  selected: _tab,
                  enabled: !app.recordingVoiceSample && !app.uploadingVoiceClone,
                  onChanged: (next) => setState(() => _tab = next),
                ),
                const SizedBox(height: 16),

                // Minimal horizontal 3-step indicator (Consent > Record > Save)
                if (_tab == _VoiceStudioTab.clone) ...[
                  _StudioStepIndicator(
                    consentDone: consentDone,
                    recordDone: recordDone,
                    saveDone: saveDone,
                  ),
                  SizedBox(height: isWide ? 24 : 18),

                  // Match Focus page's framed glowing SignalOrb identically
                  EchoSignalOrb(
                    size: isWide ? 156 : 132,
                    phase: orbPhase,
                    tone: orbTone,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    orbCaption,
                    textAlign: TextAlign.center,
                    style: EchoText.tabular(
                      TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: app.recordingVoiceSample
                            ? EchoPalette.coralText
                            : saveDone
                            ? EchoPalette.aquaText
                            : EchoPalette.ink90,
                      ),
                    ),
                  ),
                  SizedBox(height: isWide ? 28 : 22),

                  // Open hairline-framed teleprompter stage directly on the horizon
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 18 : 6,
                      vertical: 22,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Color(0x33D4ECFC), width: 0.9),
                        bottom: BorderSide(
                          color: Color(0x33D4ECFC),
                          width: 0.9,
                        ),
                      ),
                    ),
                    child: Text(
                      activePassage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: EchoPalette.displayFamily,
                        fontSize: isWide ? 19 : 16.5,
                        fontWeight: FontWeight.w400,
                        height: 1.72,
                        letterSpacing: 0.15,
                        color: EchoPalette.ink95,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Bottom helper + Shuffle script pill
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            size: 14,
                            color: EchoPalette.ink60,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Audio stays in memory only — cleared after upload.',
                              style: TextStyle(
                                fontSize: 12,
                                color: EchoPalette.ink60,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Material(
                        color: const Color(0x24D6EEFF),
                        borderRadius: BorderRadius.circular(
                          EchoPalette.radiusPill,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _shuffleScript(settings.languageMode),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.shuffle_rounded,
                                  size: 15,
                                  color: EchoPalette.ink,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Shuffle script',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: EchoPalette.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Spoken language selector
                  SizedBox(
                    width: isWide ? 460 : double.infinity,
                    child: SegmentedButton<LanguageMode>(
                      segments: [
                        for (final mode in LanguageMode.parityModes)
                          ButtonSegment(
                            value: mode,
                            label: Text(mode.displayName),
                          ),
                      ],
                      selected: {settings.languageMode},
                      onSelectionChanged: (selection) {
                        app.updateLanguage(selection.first);
                        setState(() => _passageIndex = 0);
                      },
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Clean consent & record controls
                  Material(
                    color: consentDone
                        ? EchoPalette.accentSoft
                        : EchoPalette.glassBg,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: CheckboxListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      value: consentDone,
                      onChanged:
                          app.recordingVoiceSample || app.uploadingVoiceClone
                          ? null
                          : (value) => app.updateCloneConsent(value ?? false),
                      title: const Text(
                        'I explicitly consent to creating a clone of my voice for Echo accountability calls.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: EchoPalette.ink95,
                        ),
                      ),
                      subtitle: const Text(
                        'Microphone access is requested only when you tap Record sample.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: EchoPalette.ink60,
                        ),
                      ),
                    ),
                  ),

                  if (consentDone) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _voiceNameController,
                      maxLength: 100,
                      decoration: const InputDecoration(
                        labelText: 'Voice profile name',
                        hintText: 'My Echo Voice',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        if (app.recordingVoiceSample) ...[
                          const SizedBox(
                            width: 120,
                            child: EchoWaveformBars(
                              barCount: 18,
                              height: 22,
                              active: true,
                              color: EchoPalette.coral,
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: app.stopVoiceSampleRecording,
                            style: FilledButton.styleFrom(
                              backgroundColor: EchoPalette.coralSolid,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.stop_rounded, size: 19),
                            label: Text(
                              'Stop (${_recordedSeconds}s / ${maxSeconds}s)',
                            ),
                          ),
                        ] else
                          FilledButton.icon(
                            onPressed: app.uploadingVoiceClone
                                ? null
                                : app.startVoiceSampleRecording,
                            style: FilledButton.styleFrom(
                              backgroundColor: hasSample
                                  ? EchoPalette.glassBgElevated
                                  : EchoPalette.charcoal,
                              foregroundColor: hasSample
                                  ? EchoPalette.ink
                                  : EchoPalette.btnInk,
                            ),
                            icon: const Icon(Icons.mic_none_rounded, size: 19),
                            label: Text(
                              hasSample
                                  ? 'Retake sample'
                                  : 'Record sample (max ${maxSeconds}s)',
                            ),
                          ),
                        if (hasSample) ...[
                          FilledButton.icon(
                            onPressed: app.uploadingVoiceClone
                                ? null
                                : () => app.createVoiceClone(
                                    name:
                                        _voiceNameController.text.trim().isEmpty
                                        ? 'My Echo Voice'
                                        : _voiceNameController.text.trim(),
                                  ),
                            icon: const Icon(
                              Icons.cloud_upload_outlined,
                              size: 18,
                            ),
                            label: Text(
                              app.uploadingVoiceClone
                                  ? 'Creating…'
                                  : 'Create voice clone',
                            ),
                          ),
                          OutlinedButton(
                            onPressed: app.uploadingVoiceClone
                                ? null
                                : app.discardVoiceSample,
                            child: const Text('Discard'),
                          ),
                        ],
                      ],
                    ),
                  ],

                  if (app.voiceCloneMessage != null) ...[
                    const SizedBox(height: 12),
                    Builder(
                      builder: (context) {
                        final msg = app.voiceCloneMessage!;
                        final isInfo =
                            msg.startsWith('Sample captured') ||
                            msg.startsWith('Sample ready') ||
                            msg.startsWith('Creating voice clone') ||
                            msg.startsWith('Voice clone ready');
                        return Text(
                          msg,
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: isInfo
                                ? EchoPalette.accentText
                                : EchoPalette.coralText,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ],

                  if (hasClone) ...[
                    const SizedBox(height: 14),
                    EchoListRowCard(
                      icon: Icons.verified_rounded,
                      title: profile.displayName,
                      subtitle: 'ID: ${profile.voiceId}',
                      tone: EchoTileTone.aqua,
                      highlighted: true,
                      showChevron: false,
                      trailing: TextButton.icon(
                        onPressed: app.deleteVoiceClone,
                        style: TextButton.styleFrom(
                          foregroundColor: EchoPalette.coralText,
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 17,
                        ),
                        label: const Text('Delete'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                ] else ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: isWide ? 460 : double.infinity,
                    child: SegmentedButton<LanguageMode>(
                      segments: [
                        for (final mode in LanguageMode.parityModes)
                          ButtonSegment(
                            value: mode,
                            label: Text(mode.displayName),
                          ),
                      ],
                      selected: {settings.languageMode},
                      onSelectionChanged: (selection) {
                        app.updateLanguage(selection.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ],
            ),
          ),
        ),

        // Curated Default Bulbul v3 voices list
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SectionCard(
              borderRadius: 26,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Default Bulbul v3 voices',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: app.checkingBackend
                            ? null
                            : app.checkBackendConnection,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Refresh'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    app.voicesLoadedFromBackend
                        ? 'Loaded live from GET /api/voice/defaults.'
                        : 'Showing bundled fallback catalog. Connect your backend in Settings to load live defaults.',
                    style: textTheme.bodySmall?.copyWith(
                      color: EchoPalette.ink60,
                    ),
                  ),
                  if (app.backendError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      app.backendError!,
                      style: textTheme.bodySmall?.copyWith(
                        color: EchoPalette.coralText,
                      ),
                    ),
                  ],
                  if (app.lastPreviewText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Last preview: “${app.lastPreviewText!}”',
                      style: EchoText.serif(
                        context,
                        fontSize: 16,
                        color: EchoPalette.accentText,
                        italic: true,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  for (final voice in app.availableDefaultVoices) ...[
                    _VoiceOptionRow(
                      voice: voice,
                      selected:
                          profile.source == VoiceSource.bulbul &&
                          profile.speakerId == voice.id,
                      canPreview: settings.useLiveBackend,
                      onTap: () => app.selectDefaultVoice(voice),
                      onPreview: () => app.previewDefaultVoice(voice.id),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StudioModeSwitch extends StatelessWidget {
  const _StudioModeSwitch({
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final _VoiceStudioTab selected;
  final ValueChanged<_VoiceStudioTab> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0x66030C16),
        borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: _buildSegment(
              label: 'Clone my voice',
              active: selected == _VoiceStudioTab.clone,
              enabled: enabled,
              onTap: () => onChanged(_VoiceStudioTab.clone),
            ),
          ),
          Flexible(
            child: _buildSegment(
              label: 'Default voice',
              active: selected == _VoiceStudioTab.defaults,
              enabled: enabled,
              onTap: () => onChanged(_VoiceStudioTab.defaults),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegment({
    required String label,
    required bool active,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: active ? EchoPalette.charcoal : Colors.transparent,
      borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: EchoPalette.displayFamily,
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              letterSpacing: -0.15,
              color: active
                  ? EchoPalette.btnInk
                  : (enabled ? EchoPalette.ink90 : EchoPalette.ink40),
            ),
          ),
        ),
      ),
    );
  }
}

class _StudioStepIndicator extends StatelessWidget {
  const _StudioStepIndicator({
    required this.consentDone,
    required this.recordDone,
    required this.saveDone,
  });

  final bool consentDone;
  final bool recordDone;
  final bool saveDone;

  @override
  Widget build(BuildContext context) {
    final activeStep = !consentDone
        ? 0
        : !recordDone
        ? 1
        : 2;

    Widget step(String label, int idx, bool done) {
      final isActive = idx == activeStep && !done;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (done) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 13.5,
                  color: EchoPalette.aquaText,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: EchoPalette.displayFamily,
                  fontSize: 12.5,
                  fontWeight: isActive || done
                      ? FontWeight.w600
                      : FontWeight.w500,
                  color: done
                      ? EchoPalette.aquaText
                      : isActive
                      ? EchoPalette.ink
                      : EchoPalette.ink40,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Container(
            width: isActive ? 42 : 0,
            height: 2,
            decoration: BoxDecoration(
              color: EchoPalette.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        step('Consent', 0, consentDone),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Icon(
            Icons.chevron_right_rounded,
            size: 15,
            color: EchoPalette.ink40,
          ),
        ),
        step('Record', 1, recordDone),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Icon(
            Icons.chevron_right_rounded,
            size: 15,
            color: EchoPalette.ink40,
          ),
        ),
        step('Save', 2, saveDone),
      ],
    );
  }
}

class _VoiceOptionRow extends StatelessWidget {
  const _VoiceOptionRow({
    required this.voice,
    required this.selected,
    required this.canPreview,
    required this.onTap,
    required this.onPreview,
  });

  final DefaultVoice voice;
  final bool selected;
  final bool canPreview;
  final VoidCallback onTap;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? EchoPalette.accentSoft : EchoPalette.glassBgSoft,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              EchoIconTile(
                icon: selected
                    ? Icons.graphic_eq_rounded
                    : Icons.record_voice_over_outlined,
                tone: selected ? EchoTileTone.sky : EchoTileTone.muted,
                size: 40,
                borderRadius: 12,
                iconSize: 19,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      voice.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: selected ? EchoPalette.ink : EchoPalette.ink90,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${voice.tone} · ${voice.gender}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: EchoPalette.ink60,
                      ),
                    ),
                  ],
                ),
              ),
              if (canPreview)
                TextButton(
                  onPressed: onPreview,
                  child: const Text('Preview'),
                )
              else if (voice.isDefault)
                const StatusPill(
                  label: 'Default',
                  icon: Icons.star_outline_rounded,
                  tone: StatusTone.sky,
                ),
              const SizedBox(width: 2),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.chevron_right_rounded,
                size: 19,
                color: selected ? EchoPalette.accentText : EchoPalette.ink40,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
