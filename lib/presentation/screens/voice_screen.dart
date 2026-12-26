import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../domain/models/language_mode.dart';
import '../../domain/models/voice_profile.dart';
import '../widgets/section_card.dart';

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
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final maxSeconds = deps.defaults.recordedSpeechLimit.inSeconds;

    _syncRecordTimer(app.recordingVoiceSample);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Voice & language',
          style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Pick a default Bulbul voice or enroll your own voice with explicit consent.',
          style: textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Spoken language mode',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<LanguageMode>(
                segments: [
                  for (final mode in LanguageMode.parityModes)
                    ButtonSegment(value: mode, label: Text(mode.displayName)),
                ],
                selected: {settings.languageMode},
                onSelectionChanged: (selection) =>
                    app.updateLanguage(selection.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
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
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: profile.cloneConsentGranted,
                onChanged: (value) => app.updateCloneConsent(value ?? false),
                title: const Text(
                  'I explicitly consent to creating a clone of my voice for Echo accountability calls.',
                ),
                subtitle: const Text(
                  'Microphone access is requested only when you tap Record sample.',
                ),
              ),
              if (profile.cloneConsentGranted) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Teleprompter — read naturally for 10–25 seconds:\n'
                    '“Hey, it’s future me calling in. If you opened this app while working on a task, take a breath, explain why it matters, and get right back to finishing what you started.”',
                    style: textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _voiceNameController,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Voice profile name',
                    hintText: 'My Echo Voice',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (app.recordingVoiceSample)
                      FilledButton.icon(
                        onPressed: app.stopVoiceSampleRecording,
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.error,
                          foregroundColor: scheme.onError,
                        ),
                        icon: const Icon(Icons.stop_rounded),
                        label: Text('Stop (${_recordedSeconds}s / ${maxSeconds}s)'),
                      )
                    else
                      FilledButton.tonalIcon(
                        onPressed: app.uploadingVoiceClone
                            ? null
                            : app.startVoiceSampleRecording,
                        icon: const Icon(Icons.mic_none_rounded),
                        label: Text(
                          app.voiceSampleBytes != null
                              ? 'Retake sample'
                              : 'Record sample (max ${maxSeconds}s)',
                        ),
                      ),
                    if (app.voiceSampleBytes != null && !app.recordingVoiceSample) ...[
                      FilledButton.icon(
                        onPressed: app.uploadingVoiceClone
                            ? null
                            : () => app.createVoiceClone(
                                name: _voiceNameController.text.trim().isEmpty
                                    ? 'My Echo Voice'
                                    : _voiceNameController.text.trim(),
                              ),
                        icon: const Icon(Icons.cloud_upload_outlined),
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
                const SizedBox(height: 10),
                Text(
                  app.voiceCloneMessage!,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (profile.voiceId != null && profile.voiceId!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Active clone ID: ${profile.voiceId}',
                  style: textTheme.labelMedium?.copyWith(color: scheme.primary),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: app.deleteVoiceClone,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete voice clone'),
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
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (app.backendError != null) ...[
                const SizedBox(height: 8),
                Text(
                  app.backendError!,
                  style: textTheme.bodySmall?.copyWith(color: scheme.error),
                ),
              ],
              if (app.lastPreviewText != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Last preview: "${app.lastPreviewText!}"',
                  style: textTheme.bodySmall?.copyWith(color: scheme.primary),
                ),
              ],
              const SizedBox(height: 12),
              for (final voice in app.availableDefaultVoices) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  leading: Icon(
                    profile.source == VoiceSource.bulbul &&
                            profile.speakerId == voice.id
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color:
                        profile.source == VoiceSource.bulbul &&
                            profile.speakerId == voice.id
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  title: Text(voice.name),
                  subtitle: Text('${voice.tone} · ${voice.gender}'),
                  trailing: settings.useLiveBackend
                      ? TextButton(
                          onPressed: () => app.previewDefaultVoice(voice.id),
                          child: const Text('Preview'),
                        )
                      : (voice.isDefault ? const Text('Default') : null),
                  selected:
                      profile.source == VoiceSource.bulbul &&
                      profile.speakerId == voice.id,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () => app.selectDefaultVoice(voice),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
