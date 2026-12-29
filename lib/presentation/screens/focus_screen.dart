import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../app/theme.dart';
import '../../domain/interfaces/microphone_recorder.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/language_mode.dart';
import '../../domain/models/session.dart';
import '../../platform/fake/fake_activity_monitor.dart';
import '../state/app_controller.dart';
import '../widgets/countdown_ring.dart';
import '../widgets/echo_ui_parts.dart';
import '../widgets/section_card.dart';
import '../widgets/signal_orb.dart';
import '../widgets/status_pill.dart';
import '../windows/components/echo_activity_ribbon.dart';
import '../windows/components/echo_celebration_view.dart';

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
  bool _startingSession = false;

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

  void _stepMinutes(int delta, int minVal, int maxVal) {
    final next = (_selectedMinutes + delta).clamp(minVal, maxVal);
    setState(() {
      _selectedMinutes = next;
      _customDurationController.text = '$next';
    });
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
    final isWide = MediaQuery.sizeOf(context).width >= 760;
    _syncTickTimer();

    if (session != null && session.state.isActive) {
      return _ActiveSessionView(
        session: session,
        excuseController: _excuseController,
      );
    }

    if (controller.lastRecap != null) {
      return EchoCelebrationView(
        recap: controller.lastRecap!,
        celebrate: true,
        primaryLabel: 'Start another',
        onPrimary: controller.dismissRecap,
        secondaryLabel: 'View history',
        onSecondary: () {
          controller.dismissRecap();
          app.selectDestination(EchoDestination.history);
        },
      );
    }

    final minM = deps.defaults.minDurationMinutes;
    final maxM = deps.defaults.maxDurationMinutes;

    return ListView(
      key: const ValueKey('setup_session_list'),
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 16,
        isWide ? 20 : 12,
        isWide ? 32 : 16,
        24,
      ),
      children: [
        Text(
          'Focus session',
          style: EchoText.serif(
            context,
            fontSize: isWide ? 32 : 29,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Set a clear task and duration. Echo monitors only after you start.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: EchoPalette.ink60,
          ),
        ),
        const SizedBox(height: 14),
        // Primary setup panel — open & borderless (no nested box around Duration!)
        SectionCard(
          tone: SectionCardTone.deep,
          borderRadius: 28,
          padding: EdgeInsets.all(isWide ? 24 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What are you working on?',
                style: EchoText.display(
                  context,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _taskController,
                textInputAction: TextInputAction.done,
                style: const TextStyle(
                  fontFamily: EchoPalette.displayFamily,
                  fontSize: 15.5,
                  color: EchoPalette.ink,
                ),
                decoration: const InputDecoration(
                  hintText: 'e.g. Build Echo session engine tests',
                  labelText: 'Task description',
                ),
                maxLength: 300,
              ),
              const SizedBox(height: 14),
              // Open floating dial directly inside sheet (zero inner wireframe box!)
              Column(
                children: [
                  Text(
                    'Duration',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: EchoPalette.ink60,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _DialStepButton(
                        icon: Icons.remove_rounded,
                        tooltip: 'Decrease duration by 5 minutes',
                        onPressed: () => _stepMinutes(-5, minM, maxM),
                      ),
                      SizedBox(width: isWide ? 24 : 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$_selectedMinutes',
                            style: EchoText.numeral(
                              fontSize: isWide ? 62 : 56,
                              fontWeight: FontWeight.w300,
                              letterSpacing: -2.8,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'min',
                            style: TextStyle(
                              fontFamily: EchoPalette.displayFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: EchoPalette.ink60,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(width: isWide ? 24 : 14),
                      _DialStepButton(
                        icon: Icons.add_rounded,
                        tooltip: 'Increase duration by 5 minutes',
                        onPressed: () => _stepMinutes(5, minM, maxM),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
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
                    width: 196,
                    child: TextField(
                      controller: _customDurationController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textAlign: TextAlign.center,
                      style: EchoText.tabular(
                        const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: EchoPalette.ink,
                        ),
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: 'Custom ($minM–$maxM min)',
                        suffixText: 'min',
                      ),
                      onChanged: (raw) {
                        final parsed = int.tryParse(raw.trim());
                        if (parsed != null) {
                          final clamped = parsed.clamp(minM, maxM);
                          setState(() => _selectedMinutes = clamped);
                          if (clamped != parsed) {
                            final text = '$clamped';
                            _customDurationController.value = TextEditingValue(
                              text: text,
                              selection: TextSelection.collapsed(
                                offset: text.length,
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Language mode',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: EchoPalette.ink60,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: isWide ? 460 : double.infinity,
                child: SegmentedButton<LanguageMode>(
                  segments: [
                    for (final mode in LanguageMode.parityModes)
                      ButtonSegment(value: mode, label: Text(mode.displayName)),
                  ],
                  selected: {app.settings.languageMode},
                  onSelectionChanged: (selection) {
                    app.updateLanguage(selection.first);
                  },
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    deps.activityMonitor.platform == ActivityPlatform.android
                        ? Icons.phone_android_rounded
                        : Icons.desktop_windows_rounded,
                    size: 16,
                    color: EchoPalette.accentText,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      deps.activityMonitor.platform == ActivityPlatform.android
                          ? (deps.activityMonitor.isSimulated
                                ? 'On Android, Echo monitors foreground app usage (not browser URLs or screen contents). Currently using the simulated collector.'
                                : 'On Android, Echo monitors foreground app usage via Usage Access during active sessions — never browser URLs or screen contents.')
                          : (deps.activityMonitor.isSimulated
                                ? 'On Windows, Echo is designed to receive browser tab context from the Chrome extension. Currently using the simulated collector.'
                                : 'On Windows, Echo receives active browser tab context from the paired Chrome extension (incognito and protected sites stay excluded).'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: EchoPalette.ink60,
                      ),
                    ),
                  ),
                ],
              ),
              if (controller.startError != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: EchoPalette.coralSoft,
                    borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
                    border: Border.all(color: EchoPalette.coralLine),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: EchoPalette.coralText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          controller.startError!,
                          style: const TextStyle(
                            color: EchoPalette.coralText,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: isWide ? null : double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      _startingSession ||
                          controller.state == SessionState.preparing
                      ? null
                      : () async {
                          setState(() => _startingSession = true);
                          try {
                            final config = SessionConfig(
                              taskDescription: _taskController.text,
                              plannedDuration: Duration(
                                minutes: _selectedMinutes,
                              ),
                              languageMode: app.settings.languageMode,
                              voiceProfile: app.settings.voiceProfile,
                            );
                            await controller.startSession(config);
                            if (mounted) _syncTickTimer();
                          } finally {
                            if (mounted) {
                              setState(() => _startingSession = false);
                            }
                          }
                        },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(220, 48),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text('Start focus session'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DialStepButton extends StatelessWidget {
  const _DialStepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: EchoPalette.glassBgSoft,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 22, color: EchoPalette.ink),
          ),
        ),
      ),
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
    final textTheme = Theme.of(context).textTheme;
    final now = controller.now();
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    final elapsed = controller.elapsedAt(now);
    final rawRemaining = controller.remainingAt(now);
    final remaining = rawRemaining > Duration.zero
        ? Duration(seconds: (rawRemaining.inMilliseconds + 999) ~/ 1000)
        : Duration.zero;
    final progress = session.plannedDuration.inMilliseconds > 0
        ? (elapsed.inMilliseconds / session.plannedDuration.inMilliseconds)
              .clamp(0.0, 1.0)
        : 0.0;

    final fakeMonitor = deps.activityMonitor is FakeActivityMonitor
        ? deps.activityMonitor as FakeActivityMonitor
        : null;

    final (cardTone, orbTone, orbPhase, statusTone) = switch (session.state) {
      SessionState.grace => (
        SectionCardTone.aqua,
        SignalOrbTone.aqua,
        SignalOrbPhase.listening,
        StatusTone.aqua,
      ),
      SessionState.closing || SessionState.interrupted => (
        SectionCardTone.coral,
        SignalOrbTone.coral,
        SignalOrbPhase.idle,
        StatusTone.coral,
      ),
      SessionState.paused => (
        SectionCardTone.standard,
        SignalOrbTone.subdued,
        SignalOrbPhase.idle,
        StatusTone.muted,
      ),
      SessionState.suspect || SessionState.judging => (
        SectionCardTone.accent,
        SignalOrbTone.sky,
        SignalOrbPhase.thinking,
        StatusTone.sky,
      ),
      SessionState.ringing ||
      SessionState.listening ||
      SessionState.probing => (
        SectionCardTone.accent,
        SignalOrbTone.sky,
        SignalOrbPhase.listening,
        StatusTone.sky,
      ),
      _ => (
        SectionCardTone.deep,
        SignalOrbTone.sky,
        SignalOrbPhase.listening,
        StatusTone.sky,
      ),
    };

    return ListView(
      key: const ValueKey('active_session_list'),
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 16,
        isWide ? 28 : 12,
        isWide ? 32 : 16,
        28,
      ),
      children: [
        SectionCard(
          tone: cardTone,
          borderRadius: EchoPalette.radiusPanel,
          padding: EdgeInsets.all(isWide ? 30 : 22),
          child: Column(
            children: [
              Row(
                children: [
                  StatusPill(
                    label: session.state.displayLabel,
                    icon: _stateIcon(session.state),
                    tone: statusTone,
                    showDot: true,
                  ),
                  const Spacer(),
                  Text(
                    'Prompts ${session.callCount}/${deps.defaults.maxCallsPerSession}',
                    style: EchoText.tabular(
                      textTheme.labelLarge!.copyWith(
                        color: EchoPalette.ink60,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              EchoSignalOrb(
                size: isWide ? 156 : 132,
                phase: orbPhase,
                tone: orbTone,
              ),
              const SizedBox(height: 18),
              Text(
                _formatClock(remaining),
                style: EchoText.numeral(
                  fontSize: isWide ? 62 : 52,
                  fontWeight: FontWeight.w300,
                  letterSpacing: -2.6,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                session.taskDescription,
                textAlign: TextAlign.center,
                style: EchoText.serif(
                  context,
                  fontSize: isWide ? 22 : 19,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  EchoMetaChip(
                    icon: Icons.timer_outlined,
                    label: 'Elapsed ${_formatClock(elapsed)}',
                  ),
                  EchoMetaChip(
                    icon: Icons.graphic_eq_rounded,
                    label: session.voiceProfile.displayName,
                    tone: EchoTileTone.sky,
                  ),
                  if (session.syncEnabled)
                    () {
                      final remoteCall =
                          session.state != SessionState.paused &&
                          deps.appController.isCallActiveOnOtherDevice;
                      final localCall =
                          deps.appController.isCallActiveOnThisDevice;
                      final syncStatus = deps.appController.syncStatus;
                      final (icon, label, tone) = remoteCall
                          ? (
                              Icons.phone_in_talk_rounded,
                              'Call on ${deps.appController.remoteCallOwnerLabel}',
                              EchoTileTone.coral,
                            )
                          : localCall
                          ? (
                              Icons.phone_in_talk_rounded,
                              'Call on this device',
                              EchoTileTone.sky,
                            )
                          : switch (syncStatus) {
                              EchoSyncStatus.synced => (
                                Icons.cloud_done_outlined,
                                'Synced',
                                EchoTileTone.aqua,
                              ),
                              EchoSyncStatus.syncing => (
                                Icons.sync_rounded,
                                'Syncing…',
                                EchoTileTone.sky,
                              ),
                              EchoSyncStatus.offline => (
                                Icons.cloud_off_outlined,
                                'Offline — local',
                                EchoTileTone.coral,
                              ),
                              EchoSyncStatus.authPaused => (
                                Icons.lock_clock_outlined,
                                'Auth paused',
                                EchoTileTone.coral,
                              ),
                              EchoSyncStatus.local => (
                                Icons.cloud_off_outlined,
                                'Local only',
                                EchoTileTone.muted,
                              ),
                            };
                      return EchoMetaChip(icon: icon, label: label, tone: tone);
                    }(),
                ],
              ),
              if (session.suspectUntil != null &&
                  session.state == SessionState.suspect) ...[
                const SizedBox(height: 12),
                Text(
                  'Dwell timer: ${_remainingSeconds(session.suspectUntil!, now)}s before check-in',
                  style: EchoText.tabular(
                    textTheme.labelLarge!.copyWith(
                      color: EchoPalette.accentText,
                    ),
                  ),
                ),
              ],
              if (session.warningMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  session.warningMessage!,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: EchoPalette.aquaText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (session.interruptionReason != null) ...[
                const SizedBox(height: 12),
                Text(
                  session.interruptionReason!,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: EchoPalette.coralText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (!session.state.isInCall &&
                  session.state != SessionState.closing) ...[
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  decoration: BoxDecoration(
                    color: const Color(0x47020A12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: EchoActivityRibbon(session: session, height: 84),
                ),
              ],
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: EchoPalette.ink20,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    switch (statusTone) {
                      StatusTone.aqua => EchoPalette.aqua,
                      StatusTone.coral => EchoPalette.coral,
                      _ => EchoPalette.accent,
                    },
                  ),
                ),
              ),
              if (session.state != SessionState.paused &&
                  deps.appController.isCallActiveOnOtherDevice) ...[
                const SizedBox(height: 10),
                Text(
                  'A check-in call is active on ${deps.appController.remoteCallOwnerLabel}. Pause and break are disabled until it finishes.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: EchoPalette.coralText,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (session.state == SessionState.paused ||
                      session.state == SessionState.interrupted)
                    FilledButton.icon(
                      onPressed: controller.resume,
                      icon: const Icon(Icons.play_arrow_rounded, size: 19),
                      label: const Text('Resume'),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: deps.appController.isCallActiveOnOtherDevice
                          ? null
                          : controller.pause,
                      icon: const Icon(Icons.pause_rounded, size: 19),
                      label: const Text('Pause'),
                    ),
                  OutlinedButton.icon(
                    onPressed:
                        session.breakUsed ||
                            session.state == SessionState.paused ||
                            session.state == SessionState.interrupted ||
                            deps.appController.isCallActiveOnOtherDevice
                        ? null
                        : controller.takeBreak,
                    icon: const Icon(Icons.coffee_outlined, size: 18),
                    label: Text(session.breakUsed ? 'Break used' : '5m break'),
                  ),
                  FilledButton.icon(
                    onPressed: controller.endSession,
                    style: FilledButton.styleFrom(
                      backgroundColor: EchoPalette.coralSoft,
                      foregroundColor: EchoPalette.coralText,
                    ),
                    icon: const Icon(Icons.stop_rounded, size: 18),
                    label: const Text('End session'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: controller.emergencyStop,
                style: TextButton.styleFrom(
                  foregroundColor: EchoPalette.coralText,
                ),
                icon: const Icon(Icons.emergency_outlined, size: 17),
                label: const Text('Emergency stop'),
              ),
            ],
          ),
        ),
        if (session.state.isInCall ||
            session.state == SessionState.closing ||
            session.state == SessionState.grace) ...[
          const SizedBox(height: 18),
          _InteractionCard(
            session: session,
            now: now,
            excuseController: excuseController,
          ),
        ],
        if (fakeMonitor != null) ...[
          const SizedBox(height: 18),
          SectionCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Phase 1 simulated collector',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: EchoPalette.ink90,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Emit fake ${fakeMonitor.platform.name} observations to exercise the shared Dart state machine (1.5s debounce, 20s dwell).',
                  style: textTheme.bodySmall?.copyWith(
                    color: EchoPalette.ink60,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(
                        Icons.code_rounded,
                        size: 16,
                        color: EchoPalette.aquaText,
                      ),
                      label: const Text('Emit on-task'),
                      onPressed: () => fakeMonitor.emitSample(
                        identifier:
                            fakeMonitor.platform == ActivityPlatform.android
                            ? 'com.google.android.studio'
                            : 'docs.flutter.dev',
                        displayName:
                            fakeMonitor.platform == ActivityPlatform.android
                            ? 'Android Studio'
                            : 'Flutter Docs',
                        title: 'State management reference',
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(
                        Icons.help_outline_rounded,
                        size: 16,
                        color: EchoPalette.accentText,
                      ),
                      label: const Text('Emit unsure'),
                      onPressed: () => fakeMonitor.emitSample(
                        identifier:
                            fakeMonitor.platform == ActivityPlatform.android
                            ? 'com.google.android.youtube'
                            : 'example.org',
                        displayName:
                            fakeMonitor.platform == ActivityPlatform.android
                            ? 'YouTube'
                            : 'Example',
                        title: 'Overview page',
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: EchoPalette.coralText,
                      ),
                      label: const Text('Emit drifting'),
                      onPressed: () => fakeMonitor.emitSample(
                        identifier:
                            fakeMonitor.platform == ActivityPlatform.android
                            ? 'com.instagram.android'
                            : 'www.youtube.com',
                        displayName:
                            fakeMonitor.platform == ActivityPlatform.android
                            ? 'Instagram'
                            : 'YouTube',
                        title: 'Funny shorts compilation',
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(
                        Icons.shield_outlined,
                        size: 16,
                        color: EchoPalette.ink60,
                      ),
                      label: const Text('Emit protected'),
                      onPressed: () => fakeMonitor.emitSample(
                        identifier:
                            fakeMonitor.platform == ActivityPlatform.android
                            ? 'com.example.bank'
                            : 'mail.google.com',
                        displayName: 'Protected site/app',
                        isProtected: true,
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(
                        Icons.sync_problem_rounded,
                        size: 16,
                        color: EchoPalette.coralText,
                      ),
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
    final textTheme = Theme.of(context).textTheme;
    final interaction = session.activeInteraction;

    if (session.state == SessionState.grace) {
      final activeGrace = session.latestActiveGrace(now);
      return SectionCard(
        tone: SectionCardTone.aqua,
        borderRadius: EchoPalette.radiusPanel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StatusPill(
              label: 'Grace period active',
              icon: Icons.verified_outlined,
              tone: StatusTone.aqua,
              showDot: true,
            ),
            const SizedBox(height: 12),
            Text(
              session.lastVerdict?.replyText ??
                  'Your explanation was accepted.',
              style: EchoText.serif(context, fontSize: 18, height: 1.45),
            ),
            if (activeGrace != null) ...[
              const SizedBox(height: 10),
              Text(
                '${activeGrace.displayName} is covered for ${_ActiveSessionView._remainingSeconds(activeGrace.expiresAt, now)}s.',
                style: EchoText.tabular(
                  textTheme.labelLarge!.copyWith(color: EchoPalette.aquaText),
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (session.state == SessionState.closing &&
        session.pendingIntervention != null) {
      final pending = session.pendingIntervention!;
      final isTabClose = pending.type == InterventionType.tabClose;
      final secs = _ActiveSessionView._remainingSeconds(pending.expiresAt, now);
      final taps = controller.rejectCloseTapCount;
      final requiredTaps = controller.requiredCloseTaps;
      final remainingTaps = (requiredTaps - taps).clamp(0, requiredTaps);

      return GestureDetector(
        onTap: taps > 0 ? controller.resetRejectCloseTaps : null,
        child: SectionCard(
          tone: SectionCardTone.coral,
          borderRadius: EchoPalette.radiusPanel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EchoProgressRing(
                    progress: isTabClose
                        ? (secs / 10).clamp(0.0, 1.0)
                        : (requiredTaps > 0
                              ? (taps / requiredTaps).clamp(0.0, 1.0)
                              : 0.0),
                    color: EchoPalette.coralSolid,
                    size: 64,
                    strokeWidth: 4,
                    fillColor: const Color(0x66100808),
                    borderColor: EchoPalette.coralLine,
                    child: Text(
                      isTabClose ? '$secs' : '$taps/$requiredTaps',
                      style: EchoText.tabular(
                        TextStyle(
                          fontSize: isTabClose ? 22 : 16,
                          fontWeight: FontWeight.w700,
                          color: EchoPalette.coralText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pending.type == InterventionType.tabClose
                              ? 'Closing tab in ${secs}s'
                              : 'No good reason found',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: EchoPalette.coralText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          pending.type == InterventionType.tabClose
                              ? 'Windows extension will close "${pending.activity.displayName}" unless you tap Emergency stop.'
                              : 'Echo checked in about ${pending.activity.displayName} and kept this modal open. Echo never force-closes third-party apps.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: EchoPalette.coralText.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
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
                              ? EchoPalette.coralSolid
                              : const Color(0x28FFCBC0),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: EchoPalette.coralLine),
                        ),
                        child: Text(
                          taps > 0 ? '$taps' : '×',
                          style: textTheme.labelLarge?.copyWith(
                            color: taps > 0
                                ? Colors.white
                                : EchoPalette.coralText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (session.lastVerdict?.replyText.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                Text(
                  session.lastVerdict!.replyText,
                  style: EchoText.serif(
                    context,
                    fontSize: 16,
                    color: EchoPalette.coralText,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                taps == 0
                    ? 'Tap the small × $requiredTaps consecutive times to dismiss.'
                    : 'Tap × $remainingTaps more consecutive time${remainingTaps == 1 ? '' : 's'} to dismiss.',
                style: textTheme.labelMedium?.copyWith(
                  color: EchoPalette.coralText,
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
        tone: SectionCardTone.accent,
        borderRadius: EchoPalette.radiusPanel,
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Row(
              children: [
                const StatusPill(
                  label: 'Incoming check-in',
                  icon: Icons.ring_volume_rounded,
                  tone: StatusTone.sky,
                  showDot: true,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Decline check-in',
                  onPressed: controller.declineCall,
                  style: IconButton.styleFrom(
                    backgroundColor: EchoPalette.glassBgSoft,
                    foregroundColor: EchoPalette.ink90,
                    minimumSize: const Size(36, 36),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const EchoSignalOrb(
              size: 104,
              phase: SignalOrbPhase.listening,
              tone: SignalOrbTone.sky,
            ),
            const SizedBox(height: 10),
            const SizedBox(
              width: 140,
              child: EchoWaveformBars(
                barCount: 22,
                height: 22,
                active: true,
                color: EchoPalette.accent,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              session.voiceProfile.displayName,
              textAlign: TextAlign.center,
              style: EchoText.display(
                context,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                EchoMetaChip(
                  icon: Icons.flag_outlined,
                  label: 'Task: ${session.taskDescription}',
                ),
                EchoMetaChip(
                  icon: Icons.sensors_rounded,
                  label: 'Opened: ${interaction.activity.readableLabel}',
                  tone: EchoTileTone.sky,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0x59020A12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                interaction.openingText,
                textAlign: TextAlign.center,
                style: EchoText.serif(context, fontSize: 17, height: 1.45),
              ),
            ),
            if (session.ringEndsAt != null) ...[
              const SizedBox(height: 10),
              Text(
                'Ring timeout in ${_ActiveSessionView._remainingSeconds(session.ringEndsAt!, now)}s',
                style: EchoText.tabular(
                  textTheme.labelMedium!.copyWith(color: EchoPalette.ink60),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: controller.answerCall,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: const Color(0xFFEEF6FB),
                  foregroundColor: const Color(0xFF061826),
                ),
                child: const Text('Answer & explain'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: controller.declineCall,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                ),
                child: const Text('Decline'),
              ),
            ),
          ],
        ),
      );
    }

    if (session.state == SessionState.judging) {
      return const SectionCard(
        tone: SectionCardTone.accent,
        child: Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: EchoPalette.accent,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Text(
                'Evaluating your explanation…',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: EchoPalette.ink90,
                ),
              ),
            ),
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
  bool _starting = false;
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
  void didUpdateWidget(covariant _ListeningCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.interaction.interactionId !=
        widget.interaction.interactionId) {
      _recordTimer?.cancel();
      _recordTimer = null;
      if (_recording && _recorderRef != null) {
        unawaited(_recorderRef!.cancelRecording());
      }
      _recording = false;
      _elapsedSeconds = 0;
      _micStatus = null;
    }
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
    if (_starting || _recording) return;
    final deps = EchoScope.of(context);
    if (!deps.appController.settings.microphoneEnabled) {
      setState(() {
        _micStatus =
            'Microphone is turned off in Settings — type your explanation below.';
      });
      return;
    }
    final recorder = deps.microphoneRecorder;
    final maxDuration = deps.defaults.recordedSpeechLimit;
    final maxSeconds = maxDuration.inSeconds;

    setState(() => _starting = true);
    try {
      var permission = await recorder.getMicPermissionStatus();
      if (!mounted) return;
      if (!permission.allowsMonitoring) {
        permission = await recorder.requestMicPermission();
        if (!mounted) return;
        await deps.appController.refreshPermissionStatus();
        if (!mounted) return;
      }
      if (!permission.allowsMonitoring) {
        setState(() {
          _micStatus = 'Microphone denied — type your explanation below.';
        });
        return;
      }
      await deps.audioPlayer.stop();
      if (!mounted) return;
      final started = await recorder.startRecording(
        maxDuration: maxDuration,
        purpose: RecordingPurpose.excuse,
      );
      if (!mounted) {
        if (started) {
          unawaited(recorder.cancelRecording());
        }
        return;
      }
      if (!started) {
        setState(() {
          _micStatus =
              'Could not start microphone — type your explanation below.';
        });
        return;
      }
      setState(() {
        _recording = true;
        _elapsedSeconds = 0;
        _micStatus = 'Recording in memory (never saved to disk)…';
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || !_recording || _elapsedSeconds >= maxSeconds) {
          timer.cancel();
          return;
        }
        setState(
          () => _elapsedSeconds = (_elapsedSeconds + 1).clamp(0, maxSeconds),
        );
      });
    } finally {
      if (mounted) {
        setState(() => _starting = false);
      }
    }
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
    final textTheme = Theme.of(context).textTheme;
    final maxSeconds = deps.defaults.recordedSpeechLimit.inSeconds;
    final prompt = widget.session.state == SessionState.probing
        ? (widget.interaction.probeQuestion ??
              widget.session.lastVerdict?.replyText ??
              'Could you clarify how this supports your task?')
        : widget.interaction.openingText;

    return SectionCard(
      tone: SectionCardTone.accent,
      borderRadius: EchoPalette.radiusPanel,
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
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0x59020A12),
              borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
            ),
            child: Text(
              prompt,
              style: EchoText.serif(context, fontSize: 17, height: 1.48),
            ),
          ),
          if (deps.microphoneRecorder.isSupported &&
              deps.appController.settings.microphoneEnabled) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (_recording) ...[
                  const SizedBox(
                    width: 110,
                    child: EchoWaveformBars(
                      barCount: 18,
                      height: 22,
                      active: true,
                      color: EchoPalette.coral,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _stopAndSubmit,
                    style: FilledButton.styleFrom(
                      backgroundColor: EchoPalette.coralSolid,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.stop_rounded, size: 18),
                    label: Text(
                      'Stop & submit (${_elapsedSeconds}s / ${maxSeconds}s)',
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _cancelRecording,
                    child: const Text('Cancel'),
                  ),
                ] else
                  OutlinedButton.icon(
                    onPressed: _starting ? null : _startRecording,
                    icon: const Icon(
                      Icons.mic_none_rounded,
                      size: 18,
                      color: EchoPalette.accentText,
                    ),
                    label: Text('Record voice answer (max ${maxSeconds}s)'),
                  ),
              ],
            ),
            if (_micStatus != null) ...[
              const SizedBox(height: 8),
              Text(
                _micStatus!,
                style: textTheme.bodySmall?.copyWith(
                  color: EchoPalette.ink60,
                ),
              ),
            ],
          ],
          const SizedBox(height: 14),
          TextField(
            controller: widget.excuseController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Typed explanation',
              hintText: 'Always available if you prefer typing.',
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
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
                icon: const Icon(Icons.send_rounded, size: 17),
                label: const Text('Submit explanation'),
              ),
              if (widget.session.answerEndsAt != null)
                Text(
                  '${_ActiveSessionView._remainingSeconds(widget.session.answerEndsAt!, widget.now)}s remaining',
                  style: EchoText.tabular(
                    textTheme.labelMedium!.copyWith(
                      color: EchoPalette.ink60,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
