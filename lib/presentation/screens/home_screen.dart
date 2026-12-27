import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../app/theme.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/session.dart';
import '../state/app_controller.dart';
import '../widgets/countdown_ring.dart';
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

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 16,
        isWide ? 28 : 12,
        isWide ? 32 : 16,
        28,
      ),
      children: [
        if (!app.settings.onboardingCompleted) ...[
          _HeroOnboardingCard(
            platformNote: platformNote,
            isWide: isWide,
            onStart: () {
              app.completeOnboarding();
              app.selectDestination(EchoDestination.focus);
            },
            onDismiss: app.completeOnboarding,
          ),
          const SizedBox(height: 18),
        ] else ...[
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ready to focus',
                      style: EchoText.serif(
                        context,
                        fontSize: isWide ? 34 : 28,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your own voice, calling you back.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: EchoPalette.ink60,
                      ),
                    ),
                  ],
                ),
              ),
              if (isWide)
                const EchoSignalOrb(
                  size: 74,
                  phase: SignalOrbPhase.idle,
                  tone: SignalOrbTone.sky,
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        if (app.lastInterventionBanner != null) ...[
          SectionCard(
            tone: SectionCardTone.coral,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                const Icon(
                  Icons.notifications_active_outlined,
                  color: EchoPalette.coralText,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    app.lastInterventionBanner!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: EchoPalette.coralText,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss notice',
                  onPressed: () => app.setInterventionBanner(null),
                  icon: const Icon(
                    Icons.close,
                    color: EchoPalette.coralText,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (hasActiveSession) ...[
          _ActiveSessionHeroCard(
            session: session,
            maxCalls: deps.defaults.maxCallsPerSession,
            onOpen: () => app.selectDestination(EchoDestination.focus),
          ),
          const SizedBox(height: 18),
        ] else ...[
          SectionCard(
            tone: SectionCardTone.deep,
            padding: EdgeInsets.all(isWide ? 24 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const StatusPill(
                      label: 'Idle',
                      icon: Icons.circle_outlined,
                      tone: StatusTone.muted,
                      showDot: true,
                    ),
                    const Spacer(),
                    Text(
                      app.settings.languageMode.displayName,
                      style: textTheme.labelMedium?.copyWith(
                        color: EchoPalette.ink60,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Begin a focus session',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose a concrete task and duration. Echo only monitors while your session is active.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: EchoPalette.ink60,
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () =>
                          app.selectDestination(EchoDestination.focus),
                      icon: const Icon(
                        Icons.center_focus_strong_rounded,
                        size: 18,
                      ),
                      label: const Text('Configure session'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          app.selectDestination(EchoDestination.voice),
                      icon: const Icon(Icons.graphic_eq_rounded, size: 18),
                      label: Text(app.settings.voiceProfile.displayName),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final tiles = [
              _SummaryTile(
                title: 'Monitoring signal',
                value: monitor.signalDescription,
                icon: monitor.platform == ActivityPlatform.android
                    ? Icons.phone_android_rounded
                    : Icons.desktop_windows_rounded,
                pillLabel: app.monitoringPermission.displayLabel,
                tone: app.monitoringPermission.allowsMonitoring
                    ? StatusTone.aqua
                    : StatusTone.muted,
              ),
              _SummaryTile(
                title: 'Voice & language',
                value:
                    '${app.settings.voiceProfile.displayName} · ${app.settings.languageMode.displayName}',
                icon: Icons.record_voice_over_outlined,
                pillLabel: app.settings.voiceProfile.isReady
                    ? 'Ready'
                    : 'Setup needed',
                tone: app.settings.voiceProfile.isReady
                    ? StatusTone.aqua
                    : StatusTone.coral,
              ),
              _SummaryTile(
                title: 'Backend status',
                value: !app.settings.useLiveBackend
                    ? 'Local mock mode'
                    : (app.backendHealth?.isReady == true
                          ? 'Connected · Sarvam ready'
                          : (app.backendHealth?.ok == true
                                ? 'Connected · Sarvam key missing'
                                : (app.backendError ?? 'Not checked yet'))),
                icon: app.backendHealth?.isReady == true
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_off_outlined,
                pillLabel: !app.settings.useLiveBackend
                    ? 'Mock'
                    : (app.backendHealth?.isReady == true
                          ? 'Live'
                          : 'Offline'),
                tone: !app.settings.useLiveBackend
                    ? StatusTone.muted
                    : (app.backendHealth?.isReady == true
                          ? StatusTone.sky
                          : StatusTone.coral),
              ),
            ];

            if (constraints.maxWidth >= 700) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: tiles[0]),
                  const SizedBox(width: 14),
                  Expanded(child: tiles[1]),
                  const SizedBox(width: 14),
                  Expanded(child: tiles[2]),
                ],
              );
            }

            return Column(
              children: [
                tiles[0],
                const SizedBox(height: 12),
                tiles[1],
                const SizedBox(height: 12),
                tiles[2],
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        _LatestRecapCard(
          recap: lastRecap,
          onViewHistory: () => app.selectDestination(EchoDestination.history),
        ),
      ],
    );
  }
}

class _HeroOnboardingCard extends StatelessWidget {
  const _HeroOnboardingCard({
    required this.platformNote,
    required this.isWide,
    required this.onStart,
    required this.onDismiss,
  });

  final String platformNote;
  final bool isWide;
  final VoidCallback onStart;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StatusPill(
          label: 'Voice accountability',
          icon: Icons.waves_rounded,
          tone: StatusTone.sky,
          showDot: true,
        ),
        const SizedBox(height: 14),
        Text(
          'Your own voice, calling you back.',
          style: EchoText.serif(
            context,
            fontSize: isWide ? 36 : 29,
            height: 1.12,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Echo compares your current activity against the task you chose, asks for context before intervening, and lets you pause or stop anytime.',
          style: textTheme.bodyMedium?.copyWith(
            color: EchoPalette.ink60,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.shield_outlined,
              size: 15,
              color: EchoPalette.aquaText,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                platformNote,
                style: textTheme.bodySmall?.copyWith(
                  color: EchoPalette.ink60,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded, size: 19),
              label: const Text('Start focus session'),
            ),
            OutlinedButton(
              onPressed: onDismiss,
              child: const Text('Dismiss'),
            ),
          ],
        ),
      ],
    );

    return SectionCard(
      tone: SectionCardTone.accent,
      borderRadius: EchoPalette.radiusPanel,
      padding: EdgeInsets.all(isWide ? 28 : 22),
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: copy),
                const SizedBox(width: 28),
                const EchoSignalOrb(
                  size: 156,
                  phase: SignalOrbPhase.listening,
                  tone: SignalOrbTone.sky,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 18),
                    child: EchoSignalOrb(
                      size: 112,
                      phase: SignalOrbPhase.listening,
                      tone: SignalOrbTone.sky,
                    ),
                  ),
                ),
                copy,
              ],
            ),
    );
  }
}

class _ActiveSessionHeroCard extends StatelessWidget {
  const _ActiveSessionHeroCard({
    required this.session,
    required this.maxCalls,
    required this.onOpen,
  });

  final Session session;
  final int maxCalls;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (tone, orbTone, orbPhase) = switch (session.state) {
      SessionState.grace => (
        SectionCardTone.aqua,
        SignalOrbTone.aqua,
        SignalOrbPhase.speaking,
      ),
      SessionState.closing || SessionState.interrupted => (
        SectionCardTone.coral,
        SignalOrbTone.coral,
        SignalOrbPhase.idle,
      ),
      SessionState.suspect || SessionState.judging => (
        SectionCardTone.accent,
        SignalOrbTone.sky,
        SignalOrbPhase.thinking,
      ),
      _ => (
        SectionCardTone.accent,
        SignalOrbTone.sky,
        SignalOrbPhase.listening,
      ),
    };

    return SectionCard(
      tone: tone,
      borderRadius: EchoPalette.radiusPanel,
      padding: const EdgeInsets.all(22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          EchoSignalOrb(
            size: 72,
            phase: orbPhase,
            tone: orbTone,
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusPill(
                      label: session.state.displayLabel,
                      icon: Icons.radio_button_checked,
                      tone: switch (orbTone) {
                        SignalOrbTone.aqua => StatusTone.aqua,
                        SignalOrbTone.coral => StatusTone.coral,
                        _ => StatusTone.sky,
                      },
                      showDot: true,
                    ),
                    Text(
                      '${session.callCount}/$maxCalls prompts',
                      style: EchoText.tabular(
                        textTheme.labelMedium!.copyWith(
                          color: EchoPalette.ink60,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  session.taskDescription,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  session.currentActivity != null
                      ? 'Current signal: ${session.currentActivity!.readableLabel}'
                      : 'Waiting for activity observations…',
                  style: textTheme.bodySmall?.copyWith(
                    color: EchoPalette.ink60,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: const Text('Open active session'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.pillLabel,
    required this.tone,
  });

  final String title;
  final String value;
  final IconData icon;
  final String pillLabel;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final iconColor = switch (tone) {
      StatusTone.aqua => EchoPalette.aquaText,
      StatusTone.coral => EchoPalette.coralText,
      StatusTone.sky => EchoPalette.accentText,
      StatusTone.muted => EchoPalette.ink60,
    };

    return SectionCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: EchoPalette.glassBgSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: EchoPalette.ink12),
                ),
                child: Icon(icon, size: 17, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.labelLarge?.copyWith(
                    color: EchoPalette.ink60,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: EchoPalette.ink95,
            ),
          ),
          const SizedBox(height: 12),
          StatusPill(
            label: pillLabel,
            icon: Icons.circle,
            tone: tone,
            showDot: true,
          ),
        ],
      ),
    );
  }
}

class _LatestRecapCard extends StatelessWidget {
  const _LatestRecapCard({
    required this.recap,
    required this.onViewHistory,
  });

  final SessionRecap? recap;
  final VoidCallback onViewHistory;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (recap == null) {
      return SectionCard(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: EchoPalette.glassBgSoft,
                border: Border.all(color: EchoPalette.ink12),
              ),
              child: const Icon(
                Icons.history_rounded,
                size: 21,
                color: EchoPalette.accentText,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Latest session recap',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'No sessions recorded yet. Finish a session on the Focus tab to see a calm recap here.',
                    style: textTheme.bodySmall?.copyWith(
                      color: EchoPalette.ink60,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final item = recap!;
    final ratio = item.plannedDuration.inSeconds > 0
        ? (item.actualDuration.inSeconds / item.plannedDuration.inSeconds)
              .clamp(0.0, 1.0)
        : 0.0;
    final pct = (ratio * 100).round();
    final ringColor = item.endState == SessionState.completed
        ? EchoPalette.aqua
        : EchoPalette.accent;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Latest session recap',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onViewHistory,
                child: const Text('View history'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              EchoProgressRing(
                progress: ratio,
                color: ringColor,
                size: 62,
                strokeWidth: 4,
                fillColor: EchoPalette.glassBgSoft,
                child: Text(
                  '$pct%',
                  style: EchoText.tabular(
                    const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: EchoPalette.ink,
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
                      item.taskDescription,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_formatDuration(item.actualDuration)} of ${_formatDuration(item.plannedDuration)} · '
                      '${item.promptCount} prompt${item.promptCount == 1 ? '' : 's'} · '
                      '${item.acceptedCount} accepted, ${item.rejectedCount} rejected',
                      style: EchoText.tabular(
                        textTheme.bodySmall!.copyWith(
                          color: EchoPalette.ink60,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.summaryMessage,
                      style: textTheme.bodyMedium?.copyWith(
                        color: EchoPalette.ink60,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    if (minutes > 0) return '${minutes}m ${seconds}s';
    return '${seconds}s';
  }
}
