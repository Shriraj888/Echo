import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../app/theme.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/session.dart';
import '../state/app_controller.dart';
import '../widgets/countdown_ring.dart';
import '../widgets/echo_ui_parts.dart';
import '../widgets/section_card.dart';
import '../widgets/signal_orb.dart';
import '../widgets/status_pill.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final app = deps.appController;
    final sessionController = deps.sessionController;
    final monitor = deps.activityMonitor;
    final textTheme = Theme.of(context).textTheme;

    final session = sessionController.session;
    final lastRecap = app.history.isNotEmpty
        ? app.history.first
        : sessionController.lastRecap;
    final platformNote = monitor.platform == ActivityPlatform.android
        ? 'Observes foreground app usage only — never URLs, page titles, or app content.'
        : 'Designed to pair with the Chrome extension for browser tab context and exclusions.';

    final isWide = MediaQuery.sizeOf(context).width >= 760;
    final hasActiveSession = session != null && session.state.isActive;

    final avgRatio = app.history.isEmpty
        ? 0.0
        : app.history
                  .map(
                    (r) => r.plannedDuration.inSeconds > 0
                        ? (r.actualDuration.inSeconds /
                                  r.plannedDuration.inSeconds)
                              .clamp(0.0, 1.0)
                        : 0.0,
                  )
                  .reduce((a, b) => a + b) /
              app.history.length;
    final avgPct = (avgRatio * 100).round();

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 34 : 18,
        isWide ? 24 : 10,
        isWide ? 34 : 18,
        32,
      ),
      children: [
        // Open sky header — zero box around it (mirrors Image 2 top zone)
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.settings.onboardingCompleted ? 'Ready to focus' : 'Today',
                    style: EchoText.serif(
                      context,
                      fontSize: isWide ? 34 : 30,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your own voice, calling you back.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: EchoPalette.ink60,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            EchoProgressRing(
              progress: hasActiveSession
                  ? (session.callCount / deps.defaults.maxCallsPerSession)
                        .clamp(0.0, 1.0)
                  : avgRatio,
              color: hasActiveSession ? EchoPalette.accent : EchoPalette.aqua,
              trackColor: EchoPalette.ink20,
              size: 62,
              strokeWidth: 3.5,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    hasActiveSession
                        ? '${session.callCount}/${deps.defaults.maxCallsPerSession}'
                        : (app.history.isEmpty ? '0%' : '$avgPct%'),
                    style: EchoText.tabular(
                      const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: EchoPalette.ink,
                        height: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasActiveSession ? 'calls' : 'avg',
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: EchoPalette.ink60,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        // Airy horizontal borderless pill stats (mirrors Image 1)
        EchoPillStatStrip(
          items: [
            (
              value: '${app.settings.defaultDurationMinutes}m',
              label: 'Default',
              tone: EchoTileTone.muted,
            ),
            (
              value: app.history.length.toString().padLeft(2, '0'),
              label: 'Sessions',
              tone: EchoTileTone.muted,
            ),
            (
              value: !app.settings.useLiveBackend
                  ? 'Mock'
                  : (app.backendHealth?.isReady == true ? 'Live' : 'Offline'),
              label: 'Backend',
              tone: !app.settings.useLiveBackend
                  ? EchoTileTone.sky
                  : (app.backendHealth?.isReady == true
                        ? EchoTileTone.aqua
                        : EchoTileTone.coral),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (app.lastInterventionBanner != null) ...[
          EchoListRowCard(
            icon: Icons.notifications_active_outlined,
            title: app.lastInterventionBanner!,
            tone: EchoTileTone.coral,
            highlighted: true,
            showChevron: false,
            trailing: IconButton(
              tooltip: 'Dismiss notice',
              onPressed: () => app.setInterventionBanner(null),
              icon: const Icon(
                Icons.close,
                color: EchoPalette.coralText,
                size: 18,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        // Signature sculptural stacked mist focal card (Image 2 geometry in Echo's palette)
        if (hasActiveSession)
          EchoStackedFocusCard(
            topLeftLabel: session.state.displayLabel,
            topRightLabel:
                '${session.callCount}/${deps.defaults.maxCallsPerSession} prompts',
            eyebrow: 'Active session',
            headline: session.taskDescription,
            body: session.currentActivity != null
                ? 'Current signal: ${session.currentActivity!.readableLabel}'
                : 'Monitoring quietly until you switch away.',
            trailingBadge: EchoSignalOrb(
              size: 64,
              phase: session.state == SessionState.suspect ||
                      session.state == SessionState.judging
                  ? SignalOrbPhase.thinking
                  : SignalOrbPhase.listening,
              tone: session.state == SessionState.grace
                  ? SignalOrbTone.aqua
                  : (session.state == SessionState.closing ||
                            session.state == SessionState.interrupted
                        ? SignalOrbTone.coral
                        : SignalOrbTone.sky),
              showFrameRing: false,
            ),
            primaryLabel: 'Open active session',
            primaryIcon: Icons.open_in_new_rounded,
            onPrimary: () => app.selectDestination(EchoDestination.focus),
            footerPrefix: 'Voice',
            footerText:
                '${session.voiceProfile.displayName} · ${session.languageMode.displayName}',
          )
        else if (!app.settings.onboardingCompleted)
          EchoStackedFocusCard(
            topLeftLabel: app.settings.voiceProfile.isReady
                ? 'Voice ready'
                : 'Setup needed',
            topRightLabel: '${app.settings.defaultDurationMinutes} min',
            eyebrow: 'Echo focus',
            headline: 'Stay on the task you picked.',
            body:
                'Echo compares your current activity against your task, asks for context before intervening, and lets you pause or stop anytime.',
            noteText: platformNote,
            trailingBadge: const EchoSignalOrb(
              size: 64,
              phase: SignalOrbPhase.listening,
              tone: SignalOrbTone.sky,
              showFrameRing: false,
            ),
            primaryLabel: 'Start focus session',
            onPrimary: () {
              app.completeOnboarding();
              app.selectDestination(EchoDestination.focus);
            },
            secondaryLabel: 'Dismiss',
            onSecondary: app.completeOnboarding,
            footerPrefix: 'Voice',
            footerText:
                '${app.settings.voiceProfile.displayName} · ${app.settings.languageMode.displayName}',
            onFooterTap: () => app.selectDestination(EchoDestination.voice),
          )
        else
          EchoStackedFocusCard(
            topLeftLabel: app.monitoringPermission.allowsMonitoring
                ? 'Ready to watch'
                : app.monitoringPermission.displayLabel,
            topRightLabel: '${app.settings.defaultDurationMinutes} min',
            eyebrow: 'Next session',
            headline: 'Begin a focus session',
            body:
                'Choose a concrete task and duration. Echo only monitors while your session is active.',
            trailingBadge: const EchoSignalOrb(
              size: 64,
              phase: SignalOrbPhase.idle,
              tone: SignalOrbTone.sky,
              showFrameRing: false,
            ),
            primaryLabel: 'Configure session',
            primaryIcon: Icons.center_focus_strong_rounded,
            onPrimary: () => app.selectDestination(EchoDestination.focus),
            secondaryLabel: app.settings.voiceProfile.displayName,
            onSecondary: () => app.selectDestination(EchoDestination.voice),
            footerPrefix: 'Latest',
            footerText: lastRecap?.taskDescription ?? 'No sessions yet',
            onFooterTap: () => app.selectDestination(EchoDestination.history),
          ),
        const SizedBox(height: 24),
        // Borderless vertical-tick session overview card (Image 3 style)
        if (app.history.isNotEmpty) ...[
          SectionCard(
            borderRadius: 26,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Focus rhythm',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$avgPct%',
                      style: EchoText.tabular(
                        const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: EchoPalette.aquaText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                EchoVerticalBarChart(
                  height: 62,
                  values: [
                    for (final r in app.history.take(14).toList().reversed)
                      r.plannedDuration.inSeconds > 0
                          ? (r.actualDuration.inSeconds /
                                    r.plannedDuration.inSeconds)
                                .clamp(0.08, 1.0)
                          : 0.25,
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  lastRecap != null
                      ? 'Latest: ${lastRecap.taskDescription} · ${_formatDuration(lastRecap.actualDuration)}'
                      : 'Recent session completion trend',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: EchoPalette.ink60,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        // Clean borderless readiness rows (zero nested box clutter)
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'Readiness',
            style: textTheme.titleSmall?.copyWith(
              color: EchoPalette.ink60,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        EchoListRowCard(
          icon: monitor.platform == ActivityPlatform.android
              ? Icons.phone_android_rounded
              : Icons.desktop_windows_rounded,
          title: 'Monitoring signal',
          subtitle: monitor.signalDescription,
          tone: app.monitoringPermission.allowsMonitoring
              ? EchoTileTone.aqua
              : EchoTileTone.muted,
          trailing: StatusPill(
            label: app.monitoringPermission.displayLabel,
            icon: Icons.circle,
            tone: app.monitoringPermission.allowsMonitoring
                ? StatusTone.aqua
                : StatusTone.muted,
            showDot: true,
          ),
          onTap: () => app.selectDestination(EchoDestination.settings),
        ),
        const SizedBox(height: 10),
        EchoListRowCard(
          icon: Icons.record_voice_over_outlined,
          title: 'Voice & language',
          subtitle:
              '${app.settings.voiceProfile.displayName} · ${app.settings.languageMode.displayName}',
          tone: app.settings.voiceProfile.isReady
              ? EchoTileTone.sky
              : EchoTileTone.coral,
          trailing: StatusPill(
            label: app.settings.voiceProfile.isReady ? 'Ready' : 'Setup needed',
            icon: Icons.circle,
            tone: app.settings.voiceProfile.isReady
                ? StatusTone.aqua
                : StatusTone.coral,
            showDot: true,
          ),
          onTap: () => app.selectDestination(EchoDestination.voice),
        ),
        const SizedBox(height: 10),
        EchoListRowCard(
          icon: app.backendHealth?.isReady == true
              ? Icons.cloud_done_outlined
              : Icons.cloud_off_outlined,
          title: 'Backend status',
          subtitle: !app.settings.useLiveBackend
              ? 'Local mock mode'
              : (app.backendHealth?.isReady == true
                    ? 'Connected · Sarvam ready'
                    : (app.backendHealth?.ok == true
                          ? 'Connected · Sarvam key missing'
                          : (app.backendError ?? 'Not checked yet'))),
          tone: !app.settings.useLiveBackend
              ? EchoTileTone.muted
              : (app.backendHealth?.isReady == true
                    ? EchoTileTone.aqua
                    : EchoTileTone.coral),
          trailing: StatusPill(
            label: !app.settings.useLiveBackend
                ? 'Mock'
                : (app.backendHealth?.isReady == true ? 'Live' : 'Offline'),
            icon: Icons.circle,
            tone: !app.settings.useLiveBackend
                ? StatusTone.muted
                : (app.backendHealth?.isReady == true
                      ? StatusTone.sky
                      : StatusTone.coral),
            showDot: true,
          ),
          onTap: () => app.selectDestination(EchoDestination.settings),
        ),
      ],
    );
  }

  static String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    if (minutes > 0) return '${minutes}m ${seconds}s';
    return '${seconds}s';
  }
}
