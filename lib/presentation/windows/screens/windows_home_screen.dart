import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../domain/models/session.dart';
import '../../state/app_controller.dart';
import '../components/echo_celebration_view.dart';
import '../components/echo_glass_card.dart';
import '../components/echo_hero_orb_stage.dart';
import '../components/echo_horizon_background.dart';
import '../components/echo_pill_button.dart';
import '../components/echo_signal_orb.dart';
import '../components/echo_status_badge.dart';
import '../theme/echo_windows_theme.dart';

/// Windows Home screen adapting `E:\Echo\web`'s editorial Hero + Bento grid
/// and `E:\Echo\extension`'s status clarity.
class WindowsHomeScreen extends StatelessWidget {
  const WindowsHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final app = deps.appController;
    final sessionController = deps.sessionController;
    final monitor = deps.activityMonitor;
    final session = sessionController.session;
    final isActive = session != null && session.state.isActive;
    final lastRecap = app.history.isNotEmpty
        ? app.history.first
        : sessionController.lastRecap;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeroBand(
                isOnboarding: !app.settings.onboardingCompleted,
                isActive: isActive,
                session: session,
                maxCalls: deps.defaults.maxCallsPerSession,
                voiceLabel: app.settings.voiceProfile.displayName,
                onStartFocus: () {
                  if (!app.settings.onboardingCompleted) {
                    app.completeOnboarding();
                  }
                  app.selectDestination(EchoDestination.focus);
                },
                onOpenVoice: () => app.selectDestination(EchoDestination.voice),
                onDismissOnboarding: app.completeOnboarding,
              ),
              if (app.lastInterventionBanner != null) ...[
                const SizedBox(height: 16),
                EchoGlassCard(
                  variant: EchoCardVariant.glassAccent,
                  radius: 16,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        color: EchoWindowsColors.accentText,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          app.lastInterventionBanner!,
                          style: EchoWindowsTypography.uiBody(
                            size: 13.5,
                            color: EchoWindowsColors.ink95,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Dismiss notice',
                        onPressed: () => app.setInterventionBanner(null),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: EchoWindowsColors.ink60,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final tiles = [
                    _ReadinessBentoTile(
                      title: 'Monitoring signal',
                      value: monitor.signalDescription,
                      icon: Icons.desktop_windows_rounded,
                      badgeLabel: app.monitoringPermission.displayLabel,
                      badgeTone: app.monitoringPermission.allowsMonitoring
                          ? EchoBadgeTone.aqua
                          : EchoBadgeTone.muted,
                    ),
                    _ReadinessBentoTile(
                      title: 'Voice & language',
                      value:
                          '${app.settings.voiceProfile.displayName} · ${app.settings.languageMode.displayName}',
                      icon: Icons.graphic_eq_rounded,
                      badgeLabel: app.settings.voiceProfile.isReady
                          ? 'Ready'
                          : 'Setup needed',
                      badgeTone: app.settings.voiceProfile.isReady
                          ? EchoBadgeTone.aqua
                          : EchoBadgeTone.cerulean,
                    ),
                    _ReadinessBentoTile(
                      title: 'Backend status',
                      value: !app.settings.useLiveBackend
                          ? 'Local mock mode'
                          : (app.backendHealth?.isReady == true
                                ? 'Connected · Sarvam ready'
                                : (app.backendHealth?.ok == true
                                      ? 'Connected · key missing'
                                      : (app.backendError ??
                                            'Not checked yet'))),
                      icon: app.backendHealth?.isReady == true
                          ? Icons.cloud_done_outlined
                          : Icons.cloud_off_outlined,
                      badgeLabel: !app.settings.useLiveBackend
                          ? 'Mock'
                          : (app.backendHealth?.isReady == true
                                ? 'Live'
                                : 'Offline'),
                      badgeTone:
                          app.settings.useLiveBackend &&
                              app.backendHealth?.isReady == true
                          ? EchoBadgeTone.aqua
                          : (!app.settings.useLiveBackend
                                ? EchoBadgeTone.cerulean
                                : EchoBadgeTone.coral),
                    ),
                  ];

                  if (constraints.maxWidth < 740) {
                    return Column(
                      children: [
                        for (var i = 0; i < tiles.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          tiles[i],
                        ],
                      ],
                    );
                  }
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < tiles.length; i++) ...[
                          if (i > 0) const SizedBox(width: 14),
                          Expanded(child: tiles[i]),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              _LatestRecapBento(
                recap: lastRecap,
                onViewHistory: () =>
                    app.selectDestination(EchoDestination.history),
                onOpenRecap: lastRecap == null
                    ? null
                    : () => _showRecapDialog(context, lastRecap),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRecapDialog(BuildContext context, SessionRecap recap) {
    final presentation = computeEchoRecapPresentation(recap);
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close recap',
      barrierColor: const Color(0xB8020810),
      pageBuilder: (dialogContext, _, _) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Material(
                color: Colors.transparent,
                child: EchoHorizonBackground(
                  tone: presentation.tone,
                  child: EchoCelebrationView(
                    recap: recap,
                    celebrate: false,
                    primaryLabel: 'Close',
                    onPrimary: () => Navigator.of(dialogContext).pop(),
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

class _HeroBand extends StatefulWidget {
  const _HeroBand({
    required this.isOnboarding,
    required this.isActive,
    required this.session,
    required this.maxCalls,
    required this.voiceLabel,
    required this.onStartFocus,
    required this.onOpenVoice,
    required this.onDismissOnboarding,
  });

  final bool isOnboarding;
  final bool isActive;
  final Session? session;
  final int maxCalls;
  final String voiceLabel;
  final VoidCallback onStartFocus;
  final VoidCallback onOpenVoice;
  final VoidCallback onDismissOnboarding;

  @override
  State<_HeroBand> createState() => _HeroBandState();
}

class _HeroBandState extends State<_HeroBand> {
  Offset _pointerOffset = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    final isActive = widget.isActive;
    final isOnboarding = widget.isOnboarding;
    final session = widget.session;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 680;
        final orbSize = constraints.maxWidth >= 920 ? 188.0 : 158.0;

        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            EchoStatusBadge(
              label: isActive
                  ? '${session!.state.displayLabel} · ${session!.callCount}/${widget.maxCalls} prompts'
                  : (isOnboarding ? 'Windows companion' : 'Ready to focus'),
              tone: isActive ? EchoBadgeTone.cerulean : EchoBadgeTone.aqua,
              showLiveDot: isActive,
              pulse: isActive,
              compact: true,
            ),
            const SizedBox(height: 16),
            Text(
              isActive
                  ? session!.taskDescription
                  : 'Your own voice,\ncalling you back.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: EchoWindowsTypography.displayHero(
                size: isActive ? 34 : 44,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isActive
                  ? (session!.currentActivity != null
                        ? 'Current signal: ${session!.currentActivity!.readableLabel}'
                        : 'Waiting for activity observations…')
                  : (isOnboarding
                        ? 'Echo compares your active window or paired Chrome tab against your chosen task, asks for context before intervening, and lets you pause or stop anytime.'
                        : 'Choose a concrete task and duration. Echo monitors only while your session is active.'),
              style: EchoWindowsTypography.uiBody(
                size: 14.5,
                color: EchoWindowsColors.ink60,
              ),
            ),
            if (isOnboarding && !isActive) ...[
              const SizedBox(height: 8),
              Text(
                'Pairs with the Chrome extension for browser tab context while keeping incognito and protected sites excluded.',
                style: EchoWindowsTypography.uiLabel(
                  size: 12,
                  color: EchoWindowsColors.stone,
                ),
              ),
            ],
            const SizedBox(height: 22),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                EchoPillButton(
                  label: isActive
                      ? 'Open active session'
                      : 'Start focus session',
                  icon: isActive
                      ? Icons.open_in_new_rounded
                      : Icons.play_arrow_rounded,
                  variant: EchoButtonVariant.primary,
                  onPressed: widget.onStartFocus,
                ),
                if (isOnboarding && !isActive)
                  EchoPillButton(
                    label: 'Dismiss',
                    variant: EchoButtonVariant.ghost,
                    onPressed: widget.onDismissOnboarding,
                  )
                else
                  EchoPillButton(
                    label: widget.voiceLabel,
                    icon: Icons.graphic_eq_rounded,
                    variant: EchoButtonVariant.ghost,
                    onPressed: widget.onOpenVoice,
                  ),
              ],
            ),
          ],
        );

        // Web hero-inspired orb stage: atmospheric bloom, drop shadow,
        // breathing float loop (y: -10, scale: 1.028), and pointer parallax.
        final orbStage = EchoHeroOrbStage(
          size: orbSize,
          phase: EchoOrbPhase.listening,
          showFrameRing: isActive,
          pointerOffset: reduce ? Offset.zero : _pointerOffset,
          ariaLabel: isActive
              ? 'Active focus listening orb'
              : 'Echo listening orb',
        );

        return MouseRegion(
          onHover: reduce
              ? null
              : (ev) {
                  final w = constraints.maxWidth <= 0
                      ? 1.0
                      : constraints.maxWidth;
                  final nx = (ev.localPosition.dx / w - 0.5).clamp(-0.5, 0.5);
                  final ny = (ev.localPosition.dy / 260.0 - 0.5).clamp(-0.5, 0.5);
                  setState(() {
                    _pointerOffset = Offset(nx * 24.0, ny * 16.0);
                  });
                },
          onExit: (_) => setState(() => _pointerOffset = Offset.zero),
          child: EchoGlassCard(
            variant: EchoCardVariant.glassDeep,
            radius: 28,
            blur: true,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: copy),
                      const SizedBox(width: 28),
                      orbStage,
                    ],
                  )
                : copy,
          ),
        );
      },
    );
  }
}

class _ReadinessBentoTile extends StatelessWidget {
  const _ReadinessBentoTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.badgeLabel,
    required this.badgeTone,
  });

  final String title;
  final String value;
  final IconData icon;
  final String badgeLabel;
  final EchoBadgeTone badgeTone;

  @override
  Widget build(BuildContext context) {
    return EchoGlassCard(
      variant: EchoCardVariant.bento,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0x1462AEF0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0x2E62AEF0)),
                ),
                child: Icon(icon, size: 17, color: EchoWindowsColors.accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: EchoWindowsTypography.uiLabel(
                    size: 12.5,
                    color: EchoWindowsColors.ink60,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: EchoWindowsTypography.uiTitle(
              size: 14.5,
              color: EchoWindowsColors.ink95,
            ),
          ),
          const SizedBox(height: 14),
          EchoStatusBadge(label: badgeLabel, tone: badgeTone, compact: true),
        ],
      ),
    );
  }
}

class _LatestRecapBento extends StatelessWidget {
  const _LatestRecapBento({
    required this.recap,
    required this.onViewHistory,
    required this.onOpenRecap,
  });

  final SessionRecap? recap;
  final VoidCallback onViewHistory;
  final VoidCallback? onOpenRecap;

  @override
  Widget build(BuildContext context) {
    return EchoGlassCard(
      variant: EchoCardVariant.mist,
      radius: 20,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Latest session recap',
                style: EchoWindowsTypography.uiTitle(
                  size: 15.5,
                  color: EchoWindowsColors.creamInk,
                ),
              ),
              const Spacer(),
              if (recap != null && onOpenRecap != null) ...[
                EchoPillButton(
                  label: 'Recap',
                  trailingIcon: Icons.arrow_forward_rounded,
                  variant: EchoButtonVariant.mistSecondary,
                  compact: true,
                  onPressed: onOpenRecap,
                ),
                const SizedBox(width: 8),
              ],
              EchoPillButton(
                label: 'View history',
                variant: EchoButtonVariant.darkMist,
                compact: true,
                onPressed: onViewHistory,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (recap == null)
            Text(
              'No sessions recorded yet. Finish a session on the Focus tab to see a calm recap here.',
              style: EchoWindowsTypography.uiBody(
                size: 13.5,
                color: EchoWindowsColors.creamInkMuted,
              ),
            )
          else ...[
            Text(
              recap!.taskDescription,
              style: EchoWindowsTypography.editorialQuote(
                size: 16.5,
                color: EchoWindowsColors.creamInk,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_fmt(recap!.actualDuration)} of ${_fmt(recap!.plannedDuration)} · '
              '${recap!.promptCount} prompt${recap!.promptCount == 1 ? '' : 's'} · '
              '${recap!.acceptedCount} accepted, ${recap!.rejectedCount} rejected',
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.creamInkMuted,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            const SizedBox(height: 6),
            Text(
              recap!.summaryMessage,
              style: EchoWindowsTypography.uiBody(
                size: 13,
                color: EchoWindowsColors.creamInkMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _fmt(Duration d) {
    if (d.inMinutes >= 1) return '${d.inMinutes}m ${d.inSeconds % 60}s';
    return '${d.inSeconds}s';
  }
}
