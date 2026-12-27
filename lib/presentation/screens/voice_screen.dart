import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../app/theme.dart';
import '../../domain/models/language_mode.dart';
import '../../domain/models/voice_profile.dart';
import '../widgets/section_card.dart';
import '../widgets/signal_orb.dart';
import '../widgets/status_pill.dart';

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

  @override
  void dispose() {
    _recordTimer?.cancel();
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

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 16,
        isWide ? 28 : 12,
        isWide ? 32 : 16,
        28,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Voice & language',
                    style: EchoText.serif(
                      context,
                      fontSize: isWide ? 34 : 28,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pick a default Bulbul voice or enroll your own voice with explicit consent.',
                    style: textTheme.bodyLarge?.copyWith(
                      color: EchoPalette.ink60,
                    ),
                  ),
                ],
              ),
            ),
            if (isWide)
              EchoSignalOrb(
                size: 72,
                phase: app.recordingVoiceSample
                    ? SignalOrbPhase.listening
                    : SignalOrbPhase.idle,
                tone: app.recordingVoiceSample
                    ? SignalOrbTone.coral
                    : profile.source == VoiceSource.clone && profile.isReady
                    ? SignalOrbTone.aqua
                    : SignalOrbTone.sky,
              ),
          ],
        ),
        const SizedBox(height: 20),
        SectionCard(
          tone: SectionCardTone.deep,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    'Spoken language mode',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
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
              const SizedBox(height: 14),
              SizedBox(
                width: isWide ? 460 : double.infinity,
                child: SegmentedButton<LanguageMode>(
                  segments: [
                    for (final mode in LanguageMode.parityModes)
                      ButtonSegment(value: mode, label: Text(mode.displayName)),
                  ],
                  selected: {settings.languageMode},
                  onSelectionChanged: (selection) =>
                      app.updateLanguage(selection.first),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          tone: app.recordingVoiceSample
              ? SectionCardTone.coral
              : SectionCardTone.standard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Clone your voice (optional)',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Voice cloning is strictly opt-in and separate from microphone permission. Your recording stays in memory only and is cleared immediately after upload.',
                style: textTheme.bodyMedium?.copyWith(
                  color: EchoPalette.ink60,
                ),
              ),
              const SizedBox(height: 12),
              Material(
                color: EchoPalette.glassBgSoft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
                  side: BorderSide(
                    color: profile.cloneConsentGranted
                        ? EchoPalette.accentLine
                        : EchoPalette.ink12,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  value: profile.cloneConsentGranted,
                  onChanged: (value) => app.updateCloneConsent(value ?? false),
                  title: const Text(
                    'I explicitly consent to creating a clone of my voice for Echo accountability calls.',
                    style: TextStyle(fontSize: 14, color: EchoPalette.ink90),
                  ),
                  subtitle: const Text(
                    'Microphone access is requested only when you tap Record sample.',
                    style: TextStyle(fontSize: 12.5, color: EchoPalette.ink60),
                  ),
                ),
              ),
              if (profile.cloneConsentGranted) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0x52030C16),
                    borderRadius: BorderRadius.circular(EchoPalette.radiusCard),
                    border: Border.all(color: EchoPalette.ink12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Teleprompter — read naturally for 10–25 seconds',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: EchoPalette.accentText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '“Hey, it’s future me calling in. If you opened this app while working on a task, take a breath, explain why it matters, and get right back to finishing what you started.”',
                        style: EchoText.serif(
                          context,
                          fontSize: 17.5,
                          height: 1.55,
                          color: EchoPalette.ink90,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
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
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (app.recordingVoiceSample)
                      FilledButton.icon(
                        onPressed: app.stopVoiceSampleRecording,
                        style: FilledButton.styleFrom(
                          backgroundColor: EchoPalette.coralSolid,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.stop_rounded, size: 18),
                        label: Text(
                          'Stop (${_recordedSeconds}s / ${maxSeconds}s)',
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: app.uploadingVoiceClone
                            ? null
                            : app.startVoiceSampleRecording,
                        icon: const Icon(
                          Icons.mic_none_rounded,
                          size: 18,
                          color: EchoPalette.accentText,
                        ),
                        label: Text(
                          app.voiceSampleBytes != null
                              ? 'Retake sample'
                              : 'Record sample (max ${maxSeconds}s)',
                        ),
                      ),
                    if (app.voiceSampleBytes != null &&
                        !app.recordingVoiceSample) ...[
                      FilledButton.icon(
                        onPressed: app.uploadingVoiceClone
                            ? null
                            : () => app.createVoiceClone(
                                name: _voiceNameController.text.trim().isEmpty
                                    ? 'My Echo Voice'
                                    : _voiceNameController.text.trim(),
                              ),
                        icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                        label: Text(
                          app.uploadingVoiceClone
                              ? 'Creating…'
                              : 'Create voice clone',
                        ),
                      ),
                      OutlinedButton(
                        onPressed: app.discardVoiceSample,
                        child: const Text('Discard'),
                      ),
                    ],
                  ],
                ),
              ],
              if (app.voiceCloneMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  app.voiceCloneMessage!,
                  style: textTheme.bodySmall?.copyWith(
                    color: EchoPalette.accentText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (profile.voiceId != null && profile.voiceId!.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: EchoPalette.aquaSoft,
                    borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
                    border: Border.all(color: EchoPalette.aquaLine),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Active clone ID: ${profile.voiceId}',
                          style: textTheme.labelMedium?.copyWith(
                            color: EchoPalette.aquaText,
                            fontFamily: EchoPalette.monoFallback,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: app.deleteVoiceClone,
                        style: TextButton.styleFrom(
                          foregroundColor: EchoPalette.coralText,
                        ),
                        icon: const Icon(Icons.delete_outline_rounded, size: 17),
                        label: const Text('Delete voice clone'),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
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
                    : 'Showing bundled fallback catalog. Connect your Express backend in Settings to load live defaults.',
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
                const SizedBox(height: 8),
                Text(
                  'Last preview: "${app.lastPreviewText!}"',
                  style: EchoText.serif(
                    context,
                    fontSize: 14.5,
                    color: EchoPalette.accentText,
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
        side: BorderSide(
          color: selected ? EchoPalette.accentLine : EchoPalette.ink12,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20,
                color: selected ? EchoPalette.accent : EchoPalette.ink40,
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
            ],
          ),
        ),
      ),
    );
  }
}
