import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../domain/interfaces/microphone_recorder.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/language_mode.dart';
import '../../domain/models/session.dart';
import '../../platform/fake/fake_activity_monitor.dart';
import '../state/app_controller.dart';
import '../widgets/section_card.dart';
import '../widgets/status_pill.dart';

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  final TextEditingController _taskController = TextEditingController();
  final TextEditingController _customDurationController =
      TextEditingController();
  final TextEditingController _excuseController = TextEditingController();

  int _selectedMinutes = 25;
  Timer? _displayTick;
  bool _durationSynced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_durationSynced) {
      final deps = EchoScope.of(context);
      _selectedMinutes = deps.appController.settings.defaultDurationMinutes;
      _customDurationController.text = '$_selectedMinutes';
      _durationSynced = true;
    }
    _syncTickTimer();
  }

  void _syncTickTimer() {
    final active = EchoScope.of(context).sessionController.state.isActive;
    if (active && _displayTick == null) {
      _displayTick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!active && _displayTick != null) {
      _displayTick?.cancel();
      _displayTick = null;
    }
  }

  @override
  void dispose() {
    _displayTick?.cancel();
    _taskController.dispose();
    _customDurationController.dispose();
    _excuseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final app = deps.appController;
    final controller = deps.sessionController;
    final session = controller.session;
    _syncTickTimer();

    if (session != null && session.state.isActive) {
      return _ActiveSessionView(
        session: session,
        excuseController: _excuseController,
      );
    }

    return ListView(
      key: const ValueKey('setup_session_list'),
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Focus session',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Set a clear task and duration. Echo monitors only after you start.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        if (controller.lastRecap != null) ...[
          _RecapBanner(recap: controller.lastRecap!),
          const SizedBox(height: 16),
        ],
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What are you working on?',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _taskController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  hintText: 'e.g. Build Echo session engine tests',
                  labelText: 'Task description',
                ),
                maxLength: 300,
              ),
              const SizedBox(height: 16),
              Text(
                'Duration',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final preset in deps.defaults.durationPresetsMinutes)
                    ChoiceChip(
                      label: Text('$preset min'),
                      selected: _selectedMinutes == preset,
                      onSelected: (_) {
                        setState(() {
                          _selectedMinutes = preset;
                          _customDurationController.text = '$preset';
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 220,
                child: TextField(
                  controller: _customDurationController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText:
                        'Custom (${deps.defaults.minDurationMinutes}–${deps.defaults.maxDurationMinutes} min)',
                    suffixText: 'min',
                  ),
                  onChanged: (raw) {
                    final parsed = int.tryParse(raw.trim());
                    if (parsed != null) {
                      setState(() => _selectedMinutes = parsed);
                    }
                  },
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Language mode',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              SegmentedButton<LanguageMode>(
                segments: [
                  for (final mode in LanguageMode.parityModes)
                    ButtonSegment(value: mode, label: Text(mode.displayName)),
                ],
                selected: {app.settings.languageMode},
                onSelectionChanged: (selection) {
                  app.updateLanguage(selection.first);
                },
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      deps.activityMonitor.platform == ActivityPlatform.android
                          ? Icons.phone_android_rounded
                          : Icons.desktop_windows_rounded,
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        deps.activityMonitor.platform ==
                                ActivityPlatform.android
                            ? (deps.activityMonitor.isSimulated
                                  ? 'On Android, Echo monitors foreground app usage (not browser URLs or screen contents). Currently using the simulated collector.'
                                  : 'On Android, Echo monitors foreground app usage via Usage Access during active sessions — never browser URLs or screen contents.')
                            : (deps.activityMonitor.isSimulated
                                  ? 'On Windows, Echo is designed to receive browser tab context from the Chrome extension. Currently using the simulated collector.'
                                  : 'On Windows, Echo receives active browser tab context from the paired Chrome extension (incognito and protected sites stay excluded).'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              if (controller.startError != null) ...[
                const SizedBox(height: 14),
                Text(
                  controller.startError!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () async {
                  final config = SessionConfig(
                    taskDescription: _taskController.text,
                    plannedDuration: Duration(minutes: _selectedMinutes),
                    languageMode: app.settings.languageMode,
                    voiceProfile: app.settings.voiceProfile,
                  );
                  await controller.startSession(config);
                  if (mounted) _syncTickTimer();
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Start focus session'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActiveSessionView extends StatelessWidget {
  const _ActiveSessionView({
    required this.session,
    required this.excuseController,
  });

  final Session session;
  final TextEditingController excuseController;

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final controller = deps.sessionController;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = controller.now();

    final remaining = session.endsAt.isAfter(now)
        ? session.endsAt.difference(now)
        : Duration.zero;
    final elapsed = now.isAfter(session.startedAt)
        ? now.difference(session.startedAt)
        : Duration.zero;

    final fakeMonitor = deps.activityMonitor is FakeActivityMonitor
        ? deps.activityMonitor as FakeActivityMonitor
        : null;

    return ListView(
      key: const ValueKey('active_session_list'),
      padding: const EdgeInsets.all(24),
      children: [
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusPill(
                    label: session.state.displayLabel,
                    icon: _stateIcon(session.state),
                    backgroundColor: session.state == SessionState.interrupted
                        ? scheme.errorContainer
                        : scheme.primaryContainer,
                    foregroundColor: session.state == SessionState.interrupted
                        ? scheme.onErrorContainer
                        : scheme.onPrimaryContainer,
                  ),
                  const Spacer(),
                  Text(
                    'Prompts ${session.callCount}/${deps.defaults.maxCallsPerSession}',
                    style: textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                session.taskDescription,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    _formatClock(remaining),
                    style: textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'elapsed ${_formatClock(elapsed)}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                session.currentActivity != null
                    ? 'Current signal (${session.currentActivity!.granularity.name}): ${session.currentActivity!.readableLabel}'
                    : 'Waiting for first activity observation…',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (session.suspectUntil != null &&
                  session.state == SessionState.suspect) ...[
                const SizedBox(height: 8),
                Text(
                  'Dwell timer: ${_remainingSeconds(session.suspectUntil!, now)}s before check-in',
                  style: textTheme.labelLarge?.copyWith(color: scheme.primary),
                ),
              ],
              if (session.warningMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  session.warningMessage!,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (session.interruptionReason != null) ...[
                const SizedBox(height: 10),
                Text(
                  session.interruptionReason!,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  if (session.state == SessionState.paused ||
                      session.state == SessionState.interrupted)
                    FilledButton.icon(
                      onPressed: controller.resume,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Resume'),
                    )
                  else ...[
                    OutlinedButton.icon(
                      onPressed: controller.pause,
                      icon: const Icon(Icons.pause_rounded),
                      label: const Text('Pause'),
                    ),
                    OutlinedButton.icon(
                      onPressed: session.breakUsed ? null : controller.takeBreak,
                      icon: const Icon(Icons.coffee_outlined),
                      label: Text(
                        session.breakUsed ? 'Break used' : '5m break',
                      ),
                    ),
                  ],
                  OutlinedButton.icon(
                    onPressed: controller.endSession,
                    icon: const Icon(Icons.stop_circle_outlined),
                    label: const Text('End session'),
                  ),
                  TextButton.icon(
                    onPressed: controller.emergencyStop,
                    style: TextButton.styleFrom(foregroundColor: scheme.error),
                    icon: const Icon(Icons.emergency_outlined),
                    label: const Text('Emergency stop'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (session.state.isInCall ||
            session.state == SessionState.closing ||
            session.state == SessionState.grace) ...[
          const SizedBox(height: 16),
          _InteractionCard(
            session: session,
            now: now,
            excuseController: excuseController,
          ),
        ],
        if (fakeMonitor != null) ...[
          const SizedBox(height: 16),
          SectionCard(
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Phase 1 simulated collector',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Emit fake ${fakeMonitor.platform.name} observations to exercise the shared Dart state machine (1.5s debounce, 20s dwell).',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.code_rounded, size: 18),
                      label: const Text('Emit on-task'),
                      onPressed: () => fakeMonitor.emitSample(
                        identifier: fakeMonitor.platform == ActivityPlatform.android
                            ? 'com.google.android.studio'
                            : 'docs.flutter.dev',
                        displayName: fakeMonitor.platform == ActivityPlatform.android
                            ? 'Android Studio'
                            : 'Flutter Docs',
                        title: 'State management reference',
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.help_outline_rounded, size: 18),
                      label: const Text('Emit unsure'),
                      onPressed: () => fakeMonitor.emitSample(
                        identifier: fakeMonitor.platform == ActivityPlatform.android
                            ? 'com.google.android.youtube'
                            : 'example.org',
                        displayName: fakeMonitor.platform == ActivityPlatform.android
                            ? 'YouTube'
                            : 'Example',
                        title: 'Overview page',
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.warning_amber_rounded, size: 18),
                      label: const Text('Emit drifting'),
                      onPressed: () => fakeMonitor.emitSample(
                        identifier: fakeMonitor.platform == ActivityPlatform.android
                            ? 'com.instagram.android'
                            : 'www.youtube.com',
                        displayName: fakeMonitor.platform == ActivityPlatform.android
                            ? 'Instagram'
                            : 'YouTube',
                        title: 'Funny shorts compilation',
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.shield_outlined, size: 18),
                      label: const Text('Emit protected'),
                      onPressed: () => fakeMonitor.emitSample(
                        identifier: fakeMonitor.platform == ActivityPlatform.android
                            ? 'com.example.bank'
                            : 'mail.google.com',
                        displayName: 'Protected site/app',
                        isProtected: true,
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.sync_problem_rounded, size: 18),
                      label: const Text('Simulate interruption'),
                      onPressed: () => controller.reportCollectorInterruption(
                        'Simulated Usage Access revocation during session.',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static IconData _stateIcon(SessionState state) => switch (state) {
    SessionState.watching => Icons.visibility_outlined,
    SessionState.suspect => Icons.hourglass_top_rounded,
    SessionState.ringing => Icons.ring_volume_rounded,
    SessionState.listening => Icons.mic_none_rounded,
    SessionState.judging => Icons.psychology_outlined,
    SessionState.probing => Icons.question_answer_outlined,
    SessionState.grace => Icons.verified_outlined,
    SessionState.closing => Icons.timer_outlined,
    SessionState.paused => Icons.pause_circle_outline,
    SessionState.interrupted => Icons.error_outline_rounded,
    _ => Icons.radio_button_checked,
  };

  static String _formatClock(Duration d) {
    final totalSeconds = d.inSeconds;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  static int _remainingSeconds(DateTime target, DateTime now) {
    final diff = target.difference(now).inSeconds;
    return diff > 0 ? diff : 0;
  }
}

class _InteractionCard extends StatelessWidget {
  const _InteractionCard({
    required this.session,
    required this.now,
    required this.excuseController,
  });

  final Session session;
  final DateTime now;
  final TextEditingController excuseController;

  @override
  Widget build(BuildContext context) {
    final controller = EchoScope.of(context).sessionController;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final interaction = session.activeInteraction;

    if (session.state == SessionState.grace) {
      final activeGrace = session.latestActiveGrace(now);
      return SectionCard(
        color: scheme.primaryContainer.withValues(alpha: 0.4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Grace period active',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              session.lastVerdict?.replyText ??
                  'Your explanation was accepted.',
              style: textTheme.bodyMedium,
            ),
            if (activeGrace != null) ...[
              const SizedBox(height: 8),
              Text(
                '${activeGrace.displayName} is covered for ${_ActiveSessionView._remainingSeconds(activeGrace.expiresAt, now)}s.',
                style: textTheme.labelLarge?.copyWith(color: scheme.primary),
              ),
            ],
          ],
        ),
      );
    }

    if (session.state == SessionState.closing &&
        session.pendingIntervention != null) {
      final pending = session.pendingIntervention!;
      final secs = _ActiveSessionView._remainingSeconds(pending.expiresAt, now);
      final taps = controller.rejectCloseTapCount;
      final requiredTaps = controller.requiredCloseTaps;
      final remainingTaps = (requiredTaps - taps).clamp(0, requiredTaps);

      return GestureDetector(
        onTap: taps > 0 ? controller.resetRejectCloseTaps : null,
        child: SectionCard(
          color: scheme.errorContainer.withValues(alpha: 0.55),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      pending.type == InterventionType.tabClose
                          ? 'Closing tab in ${secs}s'
                          : 'No good reason found',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: taps > 0
                        ? 'Close prompt, $taps of $requiredTaps consecutive taps'
                        : 'Close prompt, tap $requiredTaps consecutive times',
                    child: InkWell(
                      onTap: controller.tapCloseRejectedModal,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: taps > 0
                              ? scheme.error
                              : scheme.onErrorContainer.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          taps > 0 ? '$taps' : '×',
                          style: textTheme.labelLarge?.copyWith(
                            color: taps > 0
                                ? scheme.onError
                                : scheme.onErrorContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                pending.type == InterventionType.tabClose
                    ? 'Windows extension will close "${pending.activity.displayName}" unless you tap Emergency stop.'
                    : 'Echo checked in about ${pending.activity.displayName} and kept this modal open. Echo never force-closes third-party apps.',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onErrorContainer,
                ),
              ),
              if (session.lastVerdict?.replyText.isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Text(
                  session.lastVerdict!.replyText,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onErrorContainer,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                taps == 0
                    ? 'Tap the small × $requiredTaps consecutive times to dismiss.'
                    : 'Tap × $remainingTaps more consecutive time${remainingTaps == 1 ? '' : 's'} to dismiss.',
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (session.state == SessionState.ringing && interaction != null) {
      return SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Incoming check-in · ${session.voiceProfile.displayName}',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(interaction.openingText, style: textTheme.bodyLarge),
            if (session.ringEndsAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Ring timeout in ${_ActiveSessionView._remainingSeconds(session.ringEndsAt!, now)}s',
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: controller.answerCall,
                  icon: const Icon(Icons.keyboard_alt_outlined),
                  label: const Text('Answer / Type instead'),
                ),
                OutlinedButton(
                  onPressed: controller.declineCall,
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (session.state == SessionState.judging) {
      return const SectionCard(
        child: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Expanded(child: Text('Evaluating your explanation…')),
          ],
        ),
      );
    }

    if ((session.state == SessionState.listening ||
            session.state == SessionState.probing) &&
        interaction != null) {
      return _ListeningCard(
        session: session,
        interaction: interaction,
        now: now,
        excuseController: excuseController,
      );
    }

    return const SizedBox.shrink();
  }
}

class _ListeningCard extends StatefulWidget {
  const _ListeningCard({
    required this.session,
    required this.interaction,
    required this.now,
    required this.excuseController,
  });

  final Session session;
  final ActiveInteraction interaction;
  final DateTime now;
  final TextEditingController excuseController;

  @override
  State<_ListeningCard> createState() => _ListeningCardState();
}

class _ListeningCardState extends State<_ListeningCard> {
  bool _recording = false;
  int _elapsedSeconds = 0;
  Timer? _recordTimer;
  String? _micStatus;
  MicrophoneRecorder? _recorderRef;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _recorderRef = EchoScope.of(context).microphoneRecorder;
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    if (_recording && _recorderRef != null) {
      unawaited(_recorderRef!.cancelRecording());
    }
    super.dispose();
  }

  Future<void> _startRecording() async {
    final deps = EchoScope.of(context);
    final recorder = deps.microphoneRecorder;
    final maxDuration = deps.defaults.recordedSpeechLimit;

    var permission = await recorder.getMicPermissionStatus();
    if (!permission.allowsMonitoring) {
      permission = await recorder.requestMicPermission();
      await deps.appController.refreshPermissionStatus();
    }
    if (!permission.allowsMonitoring) {
      if (mounted) {
        setState(() {
          _micStatus = 'Microphone denied — type your explanation below.';
        });
      }
      return;
    }
    await deps.audioPlayer.stop();
    final started = await recorder.startRecording(
      maxDuration: maxDuration,
      purpose: RecordingPurpose.excuse,
    );
    if (!mounted) return;
    if (!started) {
      setState(() {
        _micStatus = 'Could not start microphone — type your explanation below.';
      });
      return;
    }
    setState(() {
      _recording = true;
      _elapsedSeconds = 0;
      _micStatus = 'Recording in memory (never saved to disk)…';
    });
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_recording) return;
      setState(() => _elapsedSeconds++);
    });
  }

  Future<void> _stopAndSubmit() async {
    final deps = EchoScope.of(context);
    _recordTimer?.cancel();
    _recordTimer = null;
    final bytes = await deps.microphoneRecorder.stopRecording();
    if (!mounted) return;
    setState(() {
      _recording = false;
      _micStatus = null;
    });
    if (bytes != null && bytes.length > 44) {
      await deps.sessionController.submitAudioExcuse(bytes);
    } else {
      setState(() {
        _micStatus = 'No audio captured — try again or type below.';
      });
    }
  }

  Future<void> _cancelRecording() async {
    final deps = EchoScope.of(context);
    _recordTimer?.cancel();
    _recordTimer = null;
    await deps.microphoneRecorder.cancelRecording();
    if (!mounted) return;
    setState(() {
      _recording = false;
      _micStatus = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final controller = deps.sessionController;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final maxSeconds = deps.defaults.recordedSpeechLimit.inSeconds;
    final prompt = widget.session.state == SessionState.probing
        ? (widget.interaction.probeQuestion ??
              widget.session.lastVerdict?.replyText ??
              'Could you clarify how this supports your task?')
        : widget.interaction.openingText;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.session.state == SessionState.probing
                ? (widget.interaction.needsRepeat
                      ? 'Didn’t catch that — try again'
                      : 'One follow-up question')
                : 'Explain what you are checking',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(prompt, style: textTheme.bodyLarge),
          if (deps.microphoneRecorder.isSupported) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (_recording) ...[
                  FilledButton.icon(
                    onPressed: _stopAndSubmit,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.error,
                      foregroundColor: scheme.onError,
                    ),
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(
                      'Stop & submit (${_elapsedSeconds}s / ${maxSeconds}s)',
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _cancelRecording,
                    child: const Text('Cancel'),
                  ),
                ] else
                  FilledButton.tonalIcon(
                    onPressed: _startRecording,
                    icon: const Icon(Icons.mic_none_rounded),
                    label: Text('Record voice answer (max ${maxSeconds}s)'),
                  ),
              ],
            ),
            if (_micStatus != null) ...[
              const SizedBox(height: 6),
              Text(
                _micStatus!,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
          const SizedBox(height: 12),
          TextField(
            controller: widget.excuseController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Typed explanation',
              hintText: 'Always available if you prefer typing.',
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _recording
                    ? null
                    : () async {
                        final text = widget.excuseController.text;
                        widget.excuseController.clear();
                        await controller.submitExcuse(text);
                      },
                icon: const Icon(Icons.send_rounded),
                label: const Text('Submit explanation'),
              ),
              Text(
                widget.session.answerEndsAt != null
                    ? '${_ActiveSessionView._remainingSeconds(widget.session.answerEndsAt!, widget.now)}s remaining'
                    : '',
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecapBanner extends StatelessWidget {
  const _RecapBanner({required this.recap});

  final SessionRecap recap;

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SectionCard(
      color: scheme.primaryContainer.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Session ${recap.endState.displayLabel.toLowerCase()}',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Dismiss recap',
                onPressed: deps.sessionController.dismissRecap,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          Text(recap.summaryMessage),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () =>
                deps.appController.selectDestination(EchoDestination.history),
            child: const Text('Open history'),
          ),
        ],
      ),
    );
  }
}
