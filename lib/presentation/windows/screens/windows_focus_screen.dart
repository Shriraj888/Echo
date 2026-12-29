import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../domain/interfaces/microphone_recorder.dart';
import '../../../domain/models/session.dart';
import '../../../platform/fake/fake_activity_monitor.dart';
import '../../state/app_controller.dart';
import '../components/echo_activity_ribbon.dart';
import '../components/echo_celebration_view.dart';
import '../components/echo_countdown_ring.dart';
import '../components/echo_duration_dial.dart';
import '../components/echo_glass_card.dart';
import '../components/echo_language_menu.dart';
import '../components/echo_listening_wave.dart';
import '../components/echo_pill_button.dart';
import '../components/echo_signal_orb.dart';
import '../components/echo_status_badge.dart';
import '../theme/echo_windows_theme.dart';

/// Windows Focus screen combining:
/// 1. The open "Focus Dial" setup view (`PopupApp.tsx`),
/// 2. The live active session stage with `EchoActivityRibbon`,
/// 3. The embedded call/verdict/closing stage (`CallApp.tsx`) preserving the
///    3-tap consecutive `×` dismiss gate and emergency stop, and
/// 4. The inline `EchoCelebrationView` recap on completion/stop.
class WindowsFocusScreen extends StatefulWidget {
  const WindowsFocusScreen({super.key});

  @override
  State<WindowsFocusScreen> createState() => _WindowsFocusScreenState();
}

class _WindowsFocusScreenState extends State<WindowsFocusScreen> {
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
      return _ActiveFocusStage(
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

    final durationValid =
        _selectedMinutes >= deps.defaults.minDurationMinutes &&
        _selectedMinutes <= deps.defaults.maxDurationMinutes &&
        int.tryParse(_customDurationController.text.trim()) != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          key: const ValueKey('setup_session_list'),
          padding: const EdgeInsets.fromLTRB(26, 12, 28, 32),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 44).clamp(0, double.infinity),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: EchoGlassCard(
                  variant: EchoCardVariant.bento,
                  radius: 28,
                  blur: true,
                  padding: const EdgeInsets.fromLTRB(32, 30, 32, 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'What are you focusing on?',
                            style: EchoWindowsTypography.editorialQuote(
                              size: 15,
                              color: EchoWindowsColors.ink60,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _taskController,
                            textInputAction: TextInputAction.done,
                            maxLength: 300,
                            style: EchoWindowsTypography.uiTitle(
                              size: 24,
                              color: EchoWindowsColors.ink,
                            ).copyWith(letterSpacing: -0.5),
                            cursorColor: EchoWindowsColors.accent,
                            decoration: const InputDecoration(
                              hintText: 'e.g. Review Echo architecture',
                              hintStyle: TextStyle(
                                color: Color(0x5CD2E8F6),
                                fontWeight: FontWeight.w500,
                              ),
                              counterText: '',
                              filled: false,
                              contentPadding: EdgeInsets.symmetric(vertical: 12),
                              border: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: EchoWindowsColors.ink20,
                                  width: 1.5,
                                ),
                              ),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: EchoWindowsColors.ink20,
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: EchoWindowsColors.accent,
                                  width: 1.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 30),
                        child: EchoDurationDial(
                          controller: _customDurationController,
                          minutes: _selectedMinutes,
                          presets: deps.defaults.durationPresetsMinutes,
                          minMinutes: deps.defaults.minDurationMinutes,
                          maxMinutes: deps.defaults.maxDurationMinutes,
                          onChanged: (next) {
                            setState(() {
                              if (next != null) _selectedMinutes = next;
                            });
                          },
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          EchoGlassCard(
                            variant: EchoCardVariant.bentoInset,
                            radius: 16,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.desktop_windows_rounded,
                                  size: 17,
                                  color: EchoWindowsColors.accent,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    deps.activityMonitor.isSimulated
                                        ? 'On Windows, Echo pairs with the Chrome extension for tab context. Currently using the simulated collector.'
                                        : 'Monitors foreground Windows apps and paired Chrome tabs only while active — incognito and protected sites stay excluded.',
                                    style: EchoWindowsTypography.uiLabel(
                                      size: 12,
                                      color: EchoWindowsColors.ink60,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (controller.startError != null) ...[
                            const SizedBox(height: 12),
                            EchoGlassCard(
                              variant: EchoCardVariant.glass,
                              borderColor: EchoWindowsColors.coralLine,
                              radius: 12,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 16,
                                    color: EchoWindowsColors.coralText,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      controller.startError!,
                                      style: EchoWindowsTypography.uiLabel(
                                        size: 12.5,
                                        color: EchoWindowsColors.coralText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              EchoLanguageMenu(
                                value: app.settings.languageMode,
                                onChanged: app.updateLanguage,
                                mistStyle: false,
                                compact: true,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: EchoPillButton(
                                  label: 'Start focus session',
                                  icon: Icons.play_arrow_rounded,
                                  variant: EchoButtonVariant.primary,
                                  expand: true,
                                  onPressed: durationValid
                                      ? () async {
                                          final config = SessionConfig(
                                            taskDescription:
                                                _taskController.text,
                                            plannedDuration: Duration(
                                              minutes: _selectedMinutes,
                                            ),
                                            languageMode:
                                                app.settings.languageMode,
                                            voiceProfile:
                                                app.settings.voiceProfile,
                                          );
                                          await controller.startSession(config);
                                          if (mounted) _syncTickTimer();
                                        }
                                      : null,
                                ),
                              ),
                            ],
                          ),
                          if (app.history.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _LastRecapStrip(
                              recap: app.history.first,
                              onViewHistory: () =>
                                  app.selectDestination(EchoDestination.history),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LastRecapStrip extends StatelessWidget {
  const _LastRecapStrip({
    required this.recap,
    required this.onViewHistory,
  });

  final SessionRecap recap;
  final VoidCallback onViewHistory;

  @override
  Widget build(BuildContext context) {
    final p = computeEchoRecapPresentation(recap);
    final focusLabel = p.focusPct != null ? '${p.focusPct}% focus' : 'No signal';
    return EchoGlassCard(
      variant: EchoCardVariant.mist,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Last: $focusLabel, ${recap.promptCount} ${recap.promptCount == 1 ? 'prompt' : 'prompts'}, ${p.badge}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.creamInk,
              ).copyWith(
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
          EchoPillButton(
            label: 'History',
            trailingIcon: Icons.arrow_forward_rounded,
            variant: EchoButtonVariant.mistSecondary,
            compact: true,
            onPressed: onViewHistory,
          ),
        ],
      ),
    );
  }
}

class _ActiveFocusStage extends StatelessWidget {
  const _ActiveFocusStage({
    required this.session,
    required this.excuseController,
  });

  final Session session;
  final TextEditingController excuseController;

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final controller = deps.sessionController;
    final now = controller.now();

    final elapsed = controller.elapsedAt(now);
    final rawRemaining = controller.remainingAt(now);
    final remaining = rawRemaining > Duration.zero
        ? Duration(seconds: (rawRemaining.inMilliseconds + 999) ~/ 1000)
        : Duration.zero;

    final fakeMonitor = deps.activityMonitor is FakeActivityMonitor
        ? deps.activityMonitor as FakeActivityMonitor
        : null;

    final inCallOrOutcome =
        session.state.isInCall ||
        session.state == SessionState.closing ||
        session.state == SessionState.grace;

    final (orbPhase, orbPalette, frameColor) = switch (session.state) {
      SessionState.suspect => (
        EchoOrbPhase.thinking,
        EchoWindowsColors.orbThinking,
        EchoWindowsColors.coral,
      ),
      SessionState.ringing => (
        EchoOrbPhase.listening,
        EchoWindowsColors.orbListening,
        EchoWindowsColors.accent,
      ),
      SessionState.listening => (
        EchoOrbPhase.listening,
        EchoWindowsColors.orbListening,
        EchoWindowsColors.accent,
      ),
      SessionState.probing => (
        EchoOrbPhase.speaking,
        EchoWindowsColors.orbSpeaking,
        EchoWindowsColors.accent,
      ),
      SessionState.judging => (
        EchoOrbPhase.thinking,
        EchoWindowsColors.orbThinking,
        EchoWindowsColors.aqua,
      ),
      SessionState.grace => (
        EchoOrbPhase.idle,
        EchoWindowsColors.orbAccept,
        EchoWindowsColors.aqua,
      ),
      SessionState.closing => (
        EchoOrbPhase.idle,
        EchoWindowsColors.orbReject,
        EchoWindowsColors.coral,
      ),
      SessionState.paused => (
        EchoOrbPhase.idle,
        EchoWindowsColors.orbAccept,
        EchoWindowsColors.aqua,
      ),
      SessionState.interrupted => (
        EchoOrbPhase.idle,
        EchoWindowsColors.orbReject,
        EchoWindowsColors.coral,
      ),
      _ => (
        EchoOrbPhase.listening,
        EchoWindowsColors.orbDefault,
        EchoWindowsColors.accent,
      ),
    };

    final badgeTone = switch (session.state) {
      SessionState.grace || SessionState.paused => EchoBadgeTone.aqua,
      SessionState.closing ||
      SessionState.interrupted ||
      SessionState.suspect => EchoBadgeTone.coral,
      _ => EchoBadgeTone.cerulean,
    };

    return SingleChildScrollView(
      key: const ValueKey('active_session_list'),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                children: [
                  EchoStatusBadge(
                    label: session.state.displayLabel,
                    tone: badgeTone,
                    showLiveDot: session.state != SessionState.paused,
                    pulse:
                        session.state == SessionState.watching ||
                        session.state == SessionState.ringing ||
                        session.state == SessionState.listening ||
                        session.state == SessionState.suspect ||
                        session.state == SessionState.closing,
                  ),
                  if (session.syncEnabled) ...[
                    const SizedBox(height: 6),
                    () {
                      final remoteCall =
                          session.state != SessionState.paused &&
                          deps.appController.isCallActiveOnOtherDevice;
                      final localCall =
                          deps.appController.isCallActiveOnThisDevice;
                      final syncStatus = deps.appController.syncStatus;
                      final (label, icon, tone) = remoteCall
                          ? (
                              'Call on ${deps.appController.remoteCallOwnerLabel}',
                              Icons.phone_in_talk_rounded,
                              EchoBadgeTone.coral,
                            )
                          : localCall
                          ? (
                              'Call on this device',
                              Icons.phone_in_talk_rounded,
                              EchoBadgeTone.cerulean,
                            )
                          : switch (syncStatus) {
                              EchoSyncStatus.synced => (
                                'Synced session',
                                Icons.cloud_done_outlined,
                                EchoBadgeTone.aqua,
                              ),
                              EchoSyncStatus.syncing => (
                                'Syncing…',
                                Icons.sync_rounded,
                                EchoBadgeTone.cerulean,
                              ),
                              EchoSyncStatus.offline => (
                                'Offline — local',
                                Icons.cloud_off_outlined,
                                EchoBadgeTone.coral,
                              ),
                              EchoSyncStatus.authPaused => (
                                'Auth paused',
                                Icons.lock_clock_outlined,
                                EchoBadgeTone.coral,
                              ),
                              EchoSyncStatus.local => (
                                'Local only',
                                Icons.cloud_off_outlined,
                                EchoBadgeTone.muted,
                              ),
                            };
                      return EchoStatusBadge(
                        label: label,
                        icon: icon,
                        tone: tone,
                        compact: true,
                      );
                    }(),
                  ],
                  const SizedBox(height: 12),
                  if (inCallOrOutcome) ...[
                    Text(
                      'You (3 Hours From Now)',
                      textAlign: TextAlign.center,
                      style: EchoWindowsTypography.displayHeading(size: 26),
                    ),
                    const SizedBox(height: 6),
                    if (session.activeInteraction != null ||
                        session.pendingIntervention != null ||
                        session.currentActivity != null)
                      EchoStatusBadge(
                        label:
                            session.activeInteraction?.activity.displayName ??
                            session.pendingIntervention?.activity.displayName ??
                            session.currentActivity?.displayName ??
                            '',
                        icon: Icons.public_rounded,
                        tone: EchoBadgeTone.muted,
                        compact: true,
                      ),
                    const SizedBox(height: 14),
                  ],
                  EchoSignalOrb(
                    phase: orbPhase,
                    size: session.state == SessionState.ringing ? 128 : 96,
                    color: orbPalette.$1,
                    highlight: orbPalette.$2,
                    showFrameRing: inCallOrOutcome,
                    frameColor: frameColor,
                    showPulseRings: session.state == SessionState.ringing,
                    ariaLabel: session.state.displayLabel,
                  ),
                  const SizedBox(height: 14),
                  if (!inCallOrOutcome) ...[
                    Text(
                      _formatClock(remaining),
                      style: EchoWindowsTypography.tabularNum(size: 56),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      session.taskDescription,
                      textAlign: TextAlign.center,
                      style: EchoWindowsTypography.editorialQuote(
                        size: 18,
                        color: EchoWindowsColors.ink90,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Prompts ${session.callCount}/${deps.defaults.maxCallsPerSession}',
                          style: EchoWindowsTypography.uiLabel(
                            size: 12.5,
                            color: EchoWindowsColors.ink90,
                          ).copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          'elapsed ${_formatClock(elapsed)}',
                          style: EchoWindowsTypography.uiLabel(
                            size: 12.5,
                            color: EchoWindowsColors.ink90,
                          ).copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (session.suspectUntil != null &&
                            session.state == SessionState.suspect) ...[
                          const SizedBox(width: 14),
                          Text(
                            'Dwell: ${_remainingSeconds(session.suspectUntil!, now)}s',
                            style: EchoWindowsTypography.uiLabel(
                              size: 12.5,
                              color: EchoWindowsColors.coralText,
                            ).copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
              if (session.warningMessage != null) ...[
                const SizedBox(height: 14),
                EchoGlassCard(
                  variant: EchoCardVariant.glassAccent,
                  radius: 14,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Text(
                    session.warningMessage!,
                    style: EchoWindowsTypography.uiLabel(
                      size: 12.5,
                      color: EchoWindowsColors.accentText,
                    ),
                  ),
                ),
              ],
              if (session.interruptionReason != null) ...[
                const SizedBox(height: 14),
                EchoGlassCard(
                  variant: EchoCardVariant.glass,
                  borderColor: EchoWindowsColors.coralLine,
                  radius: 14,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 17,
                        color: EchoWindowsColors.coralText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          session.interruptionReason!,
                          style: EchoWindowsTypography.uiLabel(
                            size: 12.5,
                            color: EchoWindowsColors.coralText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (inCallOrOutcome) ...[
                const SizedBox(height: 14),
                _CallInteractionCard(
                  session: session,
                  now: now,
                  excuseController: excuseController,
                ),
              ] else ...[
                const SizedBox(height: 18),
                EchoGlassCard(
                  variant: EchoCardVariant.glass,
                  radius: 18,
                  padding: const EdgeInsets.all(18),
                  child: EchoActivityRibbon(session: session, height: 78),
                ),
              ],
              const SizedBox(height: 18),
              if (session.state != SessionState.paused &&
                  deps.appController.isCallActiveOnOtherDevice) ...[
                Text(
                  'A check-in call is active on ${deps.appController.remoteCallOwnerLabel}. Pause and break are disabled until it finishes.',
                  textAlign: TextAlign.center,
                  style: EchoWindowsTypography.uiLabel(
                    size: 11.5,
                    color: EchoWindowsColors.coralText,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              // Adaptive frosted mist dock for active session controls
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  if (session.state == SessionState.paused ||
                      session.state == SessionState.interrupted)
                    EchoPillButton(
                      label: 'Resume',
                      icon: Icons.play_arrow_rounded,
                      variant: EchoButtonVariant.darkMist,
                      onPressed: controller.resume,
                    )
                  else ...[
                    EchoPillButton(
                      label: 'Pause',
                      icon: Icons.pause_rounded,
                      variant: EchoButtonVariant.mistSecondary,
                      onPressed: deps.appController.isCallActiveOnOtherDevice
                          ? null
                          : controller.pause,
                    ),
                    EchoPillButton(
                      label: session.breakUsed ? 'Break used' : '5m break',
                      icon: Icons.coffee_outlined,
                      variant: EchoButtonVariant.mistSecondary,
                      onPressed:
                          session.breakUsed ||
                              deps.appController.isCallActiveOnOtherDevice
                          ? null
                          : controller.takeBreak,
                    ),
                  ],
                  EchoPillButton(
                    label: 'End session',
                    icon: Icons.stop_circle_outlined,
                    variant: EchoButtonVariant.darkMist,
                    onPressed: controller.endSession,
                  ),
                  EchoPillButton(
                    label: 'Emergency stop',
                    icon: Icons.emergency_outlined,
                    variant: EchoButtonVariant.coralSoft,
                    onPressed: controller.emergencyStop,
                  ),
                ],
              ),
              if (fakeMonitor != null) ...[
                const SizedBox(height: 22),
                EchoGlassCard(
                  variant: EchoCardVariant.bento,
                  radius: 18,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Phase 1 simulated collector',
                        style: EchoWindowsTypography.uiTitle(size: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Emit fake windows observations to exercise the shared Dart state machine (1.5s debounce, 20s dwell).',
                        style: EchoWindowsTypography.uiLabel(
                          size: 12,
                          color: EchoWindowsColors.ink60,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          EchoPillButton(
                            label: 'Emit on-task',
                            icon: Icons.code_rounded,
                            variant: EchoButtonVariant.ghost,
                            compact: true,
                            onPressed: () => fakeMonitor.emitSample(
                              identifier: 'docs.flutter.dev',
                              displayName: 'Flutter Docs',
                              title: 'State management reference',
                            ),
                          ),
                          EchoPillButton(
                            label: 'Emit unsure',
                            icon: Icons.help_outline_rounded,
                            variant: EchoButtonVariant.ghost,
                            compact: true,
                            onPressed: () => fakeMonitor.emitSample(
                              identifier: 'example.org',
                              displayName: 'Example',
                              title: 'Overview page',
                            ),
                          ),
                          EchoPillButton(
                            label: 'Emit drifting',
                            icon: Icons.warning_amber_rounded,
                            variant: EchoButtonVariant.coralSoft,
                            compact: true,
                            onPressed: () => fakeMonitor.emitSample(
                              identifier: 'www.youtube.com',
                              displayName: 'YouTube',
                              title: 'Funny shorts compilation',
                            ),
                          ),
                          EchoPillButton(
                            label: 'Emit protected',
                            icon: Icons.shield_outlined,
                            variant: EchoButtonVariant.ghost,
                            compact: true,
                            onPressed: () => fakeMonitor.emitSample(
                              identifier: 'mail.google.com',
                              displayName: 'Protected site/app',
                              isProtected: true,
                            ),
                          ),
                          EchoPillButton(
                            label: 'Simulate interruption',
                            icon: Icons.sync_problem_rounded,
                            variant: EchoButtonVariant.ghost,
                            compact: true,
                            onPressed: () =>
                                controller.reportCollectorInterruption(
                                  'Simulated monitoring interruption during session.',
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _formatClock(Duration d) {
    final totalSeconds = d.inSeconds;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  static int _remainingSeconds(DateTime target, DateTime now) {
    final diff = target.difference(now).inSeconds;
    return diff > 0 ? diff : 0;
  }
}

class _CallInteractionCard extends StatelessWidget {
  const _CallInteractionCard({
    required this.session,
    required this.now,
    required this.excuseController,
  });

  final Session session;
  final DateTime now;
  final TextEditingController excuseController;

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final controller = deps.sessionController;
    final interaction = session.activeInteraction;

    if (session.state == SessionState.grace) {
      final activeGrace = session.latestActiveGrace(now);
      return EchoGlassCard(
        variant: EchoCardVariant.glass,
        borderColor: EchoWindowsColors.aquaLine,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const EchoStatusBadge(
              label: 'Grace period active',
              icon: Icons.check_rounded,
              tone: EchoBadgeTone.aqua,
            ),
            const SizedBox(height: 12),
            Text(
              session.lastVerdict?.replyText ?? 'Your explanation was accepted.',
              textAlign: TextAlign.center,
              style: EchoWindowsTypography.editorialQuote(size: 16.5),
            ),
            if (activeGrace != null) ...[
              const SizedBox(height: 10),
              Text(
                '${activeGrace.displayName} is covered for ${_ActiveFocusStage._remainingSeconds(activeGrace.expiresAt, now)}s.',
                style: EchoWindowsTypography.uiLabel(
                  size: 12.5,
                  color: EchoWindowsColors.aquaText,
                ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ],
        ),
      );
    }

    if (session.state == SessionState.closing &&
        session.pendingIntervention != null) {
      final pending = session.pendingIntervention!;
      final secs = _ActiveFocusStage._remainingSeconds(pending.expiresAt, now);
      final taps = controller.rejectCloseTapCount;
      final requiredTaps = controller.requiredCloseTaps;
      final remainingTaps = (requiredTaps - taps).clamp(0, requiredTaps);

      return GestureDetector(
        onTap: taps > 0 ? controller.resetRejectCloseTaps : null,
        child: EchoGlassCard(
          variant: EchoCardVariant.glass,
          borderColor: EchoWindowsColors.coralLine,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      pending.type == InterventionType.tabClose
                          ? 'Closing tab in ${secs}s'
                          : 'No good reason found',
                      style: EchoWindowsTypography.uiTitle(
                        size: 17,
                        color: EchoWindowsColors.coralText,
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
                              ? EchoWindowsColors.vermillion
                              : const Color(0x2EFFCBC0),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          taps > 0 ? '$taps' : '×',
                          style: EchoWindowsTypography.uiLabel(
                            size: 13.5,
                            color: taps > 0
                                ? Colors.white
                                : EchoWindowsColors.coralText,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              EchoCountdownRing(
                secondsLeft: secs,
                totalSeconds: deps.defaults.rejectionCountdown.inSeconds,
              ),
              const SizedBox(height: 14),
              Text(
                pending.type == InterventionType.tabClose
                    ? 'Windows extension will close "${pending.activity.displayName}" unless you click Emergency stop.'
                    : 'Echo checked in about ${pending.activity.displayName} and kept this modal open. Echo never force-closes third-party apps.',
                textAlign: TextAlign.center,
                style: EchoWindowsTypography.uiBody(
                  size: 13.5,
                  color: EchoWindowsColors.ink90,
                ),
              ),
              if (session.lastVerdict?.replyText.isNotEmpty == true) ...[
                const SizedBox(height: 10),
                Text(
                  session.lastVerdict!.replyText,
                  textAlign: TextAlign.center,
                  style: EchoWindowsTypography.editorialQuote(
                    size: 15,
                    color: EchoWindowsColors.coralText,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                taps == 0
                    ? 'Tap the small × $requiredTaps consecutive times to dismiss.'
                    : 'Tap × $remainingTaps more consecutive time${remainingTaps == 1 ? '' : 's'} to dismiss.',
                style: EchoWindowsTypography.uiLabel(
                  size: 12,
                  color: EchoWindowsColors.coralText,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }

    if (session.state == SessionState.ringing && interaction != null) {
      return EchoGlassCard(
        variant: EchoCardVariant.glass,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Incoming check-in — ${session.voiceProfile.displayName}',
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.ink60,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              interaction.openingText,
              textAlign: TextAlign.center,
              style: EchoWindowsTypography.editorialQuote(size: 17.5),
            ),
            if (session.ringEndsAt != null) ...[
              const SizedBox(height: 10),
              Text(
                'Ring timeout in ${_ActiveFocusStage._remainingSeconds(session.ringEndsAt!, now)}s',
                style: EchoWindowsTypography.uiLabel(
                  size: 12,
                  color: EchoWindowsColors.stone,
                ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                EchoPillButton(
                  label: 'Answer / Type instead',
                  icon: Icons.call_rounded,
                  variant: EchoButtonVariant.primary,
                  onPressed: controller.answerCall,
                ),
                EchoPillButton(
                  label: 'Dismiss',
                  icon: Icons.call_end_rounded,
                  variant: EchoButtonVariant.coralSoft,
                  onPressed: controller.declineCall,
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (session.state == SessionState.judging) {
      return EchoGlassCard(
        variant: EchoCardVariant.glass,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            const EchoThinkingDots(),
            const SizedBox(height: 12),
            Text(
              'Evaluating your explanation…',
              style: EchoWindowsTypography.editorialQuote(
                size: 16.5,
                color: EchoWindowsColors.ink90,
              ),
            ),
          ],
        ),
      );
    }

    if ((session.state == SessionState.listening ||
            session.state == SessionState.probing) &&
        interaction != null) {
      return _WindowsListeningCard(
        session: session,
        interaction: interaction,
        now: now,
        excuseController: excuseController,
      );
    }

    return const SizedBox.shrink();
  }
}

class _WindowsListeningCard extends StatefulWidget {
  const _WindowsListeningCard({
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
  State<_WindowsListeningCard> createState() => _WindowsListeningCardState();
}

class _WindowsListeningCardState extends State<_WindowsListeningCard> {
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
  void dispose() {
    _recordTimer?.cancel();
    if (_recording && _recorderRef != null) {
      unawaited(_recorderRef!.cancelRecording());
    }
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (_starting || _recording) return;
    setState(() => _starting = true);
    try {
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

      var permission = await recorder.getMicPermissionStatus();
      if (!mounted) return;
      if (!permission.allowsMonitoring) {
        permission = await recorder.requestMicPermission();
        await deps.appController.refreshPermissionStatus();
      }
      if (!mounted) return;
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
    final maxSeconds = deps.defaults.recordedSpeechLimit.inSeconds;
    final prompt = widget.session.state == SessionState.probing
        ? (widget.interaction.probeQuestion ??
              widget.session.lastVerdict?.replyText ??
              'Could you clarify how this supports your task?')
        : widget.interaction.openingText;

    return EchoGlassCard(
      variant: EchoCardVariant.glass,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.session.state == SessionState.probing
                ? (widget.interaction.needsRepeat
                      ? 'Didn’t catch that — try again'
                      : 'One follow-up question')
                : 'Explain what you are checking',
            textAlign: TextAlign.center,
            style: EchoWindowsTypography.uiLabel(
              size: 12,
              color: EchoWindowsColors.accentText,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: EchoWindowsColors.inputBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: EchoWindowsColors.ink12),
            ),
            child: Text(
              prompt,
              textAlign: TextAlign.center,
              style: EchoWindowsTypography.editorialQuote(size: 16),
            ),
          ),
          if (deps.microphoneRecorder.isSupported &&
              deps.appController.settings.microphoneEnabled) ...[
            const SizedBox(height: 14),
            Center(child: EchoEqBars(active: _recording)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (_recording) ...[
                  EchoPillButton(
                    label: 'Stop & submit (${_elapsedSeconds}s / ${maxSeconds}s)',
                    icon: Icons.stop_rounded,
                    variant: EchoButtonVariant.coralSolid,
                    onPressed: _stopAndSubmit,
                  ),
                  EchoPillButton(
                    label: 'Cancel',
                    variant: EchoButtonVariant.ghost,
                    onPressed: _cancelRecording,
                  ),
                ] else
                  EchoPillButton(
                    label: 'Record voice answer (max ${maxSeconds}s)',
                    icon: Icons.mic_none_rounded,
                    variant: EchoButtonVariant.ghost,
                    loading: _starting,
                    onPressed: _starting ? null : _startRecording,
                  ),
              ],
            ),
            if (_micStatus != null) ...[
              const SizedBox(height: 8),
              Text(
                _micStatus!,
                textAlign: TextAlign.center,
                style: EchoWindowsTypography.uiLabel(
                  size: 12,
                  color: EchoWindowsColors.ink60,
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
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.session.answerEndsAt != null
                      ? '${_ActiveFocusStage._remainingSeconds(widget.session.answerEndsAt!, widget.now)}s remaining'
                      : '',
                  style: EchoWindowsTypography.uiLabel(
                    size: 12,
                    color: EchoWindowsColors.stone,
                  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
              EchoPillButton(
                label: 'Submit explanation',
                icon: Icons.send_rounded,
                variant: EchoButtonVariant.primary,
                onPressed: _recording
                    ? null
                    : () async {
                        final text = widget.excuseController.text;
                        widget.excuseController.clear();
                        await controller.submitExcuse(text);
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
