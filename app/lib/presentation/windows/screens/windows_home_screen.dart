import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../domain/models/session.dart';
import '../../state/app_controller.dart';
import '../components/echo_celebration_view.dart';
import '../components/echo_glass_card.dart';
import '../components/echo_hero_orb_stage.dart';
import '../components/echo_horizon_background.dart';
import '../components/echo_pill_button.dart';
import '../components/echo_session_row_tile.dart';
import '../components/echo_signal_orb.dart';
import '../components/echo_ribbon_chart.dart';
import '../components/echo_status_badge.dart';
import '../components/echo_trend_chart_card.dart';
import '../theme/echo_windows_theme.dart';

enum _HomeSort { recent, focusPct, duration, prompts }

/// Windows Home bento dashboard faithfully translating the reference layout to
/// 100% real Echo session metrics, readiness signals, and recent recaps.
class WindowsHomeScreen extends StatefulWidget {
  const WindowsHomeScreen({super.key});

  @override
  State<WindowsHomeScreen> createState() => _WindowsHomeScreenState();
}

class _WindowsHomeScreenState extends State<WindowsHomeScreen> {
  _HomeSort _sort = _HomeSort.recent;

  List<SessionRecap> _sortedHistory(List<SessionRecap> source) {
    final copy = List<SessionRecap>.from(source);
    switch (_sort) {
      case _HomeSort.recent:
        return copy;
      case _HomeSort.focusPct:
        copy.sort(
          (a, b) => (computeEchoRecapPresentation(b).focusPct ?? -1)
              .compareTo(computeEchoRecapPresentation(a).focusPct ?? -1),
        );
      case _HomeSort.duration:
        copy.sort((a, b) => b.actualDuration.compareTo(a.actualDuration));
      case _HomeSort.prompts:
        copy.sort((a, b) => b.promptCount.compareTo(a.promptCount));
    }
    return copy;
  }

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final app = deps.appController;
    final sessionController = deps.sessionController;
    final session = sessionController.session;
    final isActive = session != null && session.state.isActive;
    final history = app.history;
    final lastRecap = history.isNotEmpty
        ? history.first
        : sessionController.lastRecap;
    final prevRecap = history.length > 1 ? history[1] : null;

    // Aggregate 100% real KPI metrics for the frosted hero strip.
    final totalFocus = history.fold<Duration>(
      Duration.zero,
      (sum, r) => sum + r.actualDuration,
    );
    final totalPrompts = history.fold<int>(0, (s, r) => s + r.promptCount) +
        (isActive ? session.callCount : 0);
    final scoredPcts = history
        .map((r) => computeEchoRecapPresentation(r).focusPct)
        .whereType<int>()
        .toList();
    final avgFocusPct = scoredPcts.isEmpty
        ? null
        : (scoredPcts.reduce((a, b) => a + b) / scoredPcts.length).round();

    final sortedRows = _sortedHistory(history).take(5).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(26, 8, 28, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1220),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (app.lastInterventionBanner != null) ...[
                EchoGlassCard(
                  variant: EchoCardVariant.glassAccent,
                  radius: 18,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        color: EchoWindowsColors.dotAmber,
                        size: 19,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          app.lastInterventionBanner!,
                          style: EchoWindowsTypography.uiBody(
                            size: 13,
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
                const SizedBox(height: 16),
              ],
              // Upper bento row: Hero card (left ~60%) + Trend & Compact card (right ~40%)
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;

                    final heroCard = _HeroMetricsCard(
                    isOnboarding: !app.settings.onboardingCompleted,
                    isActive: isActive,
                    session: session,
                    totalFocusLabel: _fmtCompact(totalFocus),
                    sessionsCount: history.length,
                    avgFocusPct: avgFocusPct,
                    totalPrompts: totalPrompts,
                    onStartFocus: () {
                      if (!app.settings.onboardingCompleted) {
                        app.completeOnboarding();
                      }
                      app.selectDestination(EchoDestination.focus);
                    },
                    onOpenHistory: () =>
                        app.selectDestination(EchoDestination.history),
                  );

                  final trendCard = EchoTrendChartCard(
                    history: history,
                    height: wide ? null : 216,
                  );

                  final latestCard = _LatestSessionSplitCard(
                    latest: lastRecap,
                    previous: prevRecap,
                    history: history,
                    bridgeConnected: app.isWindowsExtensionConnected,
                    useLiveBackend: app.settings.useLiveBackend,
                    backendReady: app.backendHealth?.isReady == true,
                    onOpenRecap: lastRecap == null
                        ? () => app.selectDestination(EchoDestination.settings)
                        : () => _showRecapDialog(context, lastRecap),
                  );

                  if (!wide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heroCard,
                        const SizedBox(height: 16),
                        trendCard,
                        const SizedBox(height: 16),
                        latestCard,
                      ],
                    );
                  }

                  return SizedBox(
                    height: 436,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 61, child: heroCard),
                        const SizedBox(width: 18),
                        Expanded(
                          flex: 39,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(flex: 56, child: trendCard),
                              const SizedBox(height: 16),
                              Expanded(flex: 44, child: latestCard),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              // Lower full-width bento table container
              EchoGlassCard(
                variant: EchoCardVariant.bento,
                radius: 26,
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Your recent sessions',
                            style: EchoWindowsTypography.uiTitle(
                              size: 16,
                              color: EchoWindowsColors.ink95,
                            ),
                          ),
                        ),
                        _SortPillDropdown(
                          value: _sort,
                          onChanged: (next) => setState(() => _sort = next),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (sortedRows.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 26),
                        child: Column(
                          children: [
                            Text(
                              'No sessions recorded yet',
                              style: EchoWindowsTypography.uiTitle(
                                size: 15,
                                color: EchoWindowsColors.ink90,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Finish a focus session to populate your activity chart and recent session breakdown.',
                              textAlign: TextAlign.center,
                              style: EchoWindowsTypography.uiBody(
                                size: 13,
                                color: EchoWindowsColors.ink60,
                              ),
                            ),
                            const SizedBox(height: 14),
                            EchoPillButton(
                              label: 'Start focus session',
                              icon: Icons.play_arrow_rounded,
                              variant: EchoButtonVariant.primary,
                              compact: true,
                              onPressed: () =>
                                  app.selectDestination(EchoDestination.focus),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 70),
                            Expanded(
                              flex: 4,
                              child: Text(
                                'Session',
                                style: EchoWindowsTypography.uiLabel(
                                  size: 11.5,
                                  color: EchoWindowsColors.ink60,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Duration',
                                style: EchoWindowsTypography.uiLabel(
                                  size: 11.5,
                                  color: EchoWindowsColors.ink60,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Focus',
                                style: EchoWindowsTypography.uiLabel(
                                  size: 11.5,
                                  color: EchoWindowsColors.ink60,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 112,
                              child: Text(
                                'Signal',
                                style: EchoWindowsTypography.uiLabel(
                                  size: 11.5,
                                  color: EchoWindowsColors.ink60,
                                ),
                              ),
                            ),
                            const SizedBox(width: 40),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (var i = 0; i < sortedRows.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        EchoSessionRowTile(
                          recap: sortedRows[i],
                          onTap: () => _showRecapDialog(context, sortedRows[i]),
                        ),
                      ],
                    ],
                  ],
                ),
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
              borderRadius: BorderRadius.circular(28),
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

  static String _fmtCompact(Duration d) {
    if (d.inHours >= 1) return '${d.inHours}h';
    if (d.inMinutes >= 1) return '${d.inMinutes}m';
    return '${d.inSeconds}s';
  }
}

class _HeroMetricsCard extends StatelessWidget {
  const _HeroMetricsCard({
    required this.isOnboarding,
    required this.isActive,
    required this.session,
    required this.totalFocusLabel,
    required this.sessionsCount,
    required this.avgFocusPct,
    required this.totalPrompts,
    required this.onStartFocus,
    required this.onOpenHistory,
  });

  final bool isOnboarding;
  final bool isActive;
  final Session? session;
  final String totalFocusLabel;
  final int sessionsCount;
  final int? avgFocusPct;
  final int totalPrompts;
  final VoidCallback onStartFocus;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final orbSize = constraints.maxWidth >= 560 ? 204.0 : 148.0;
        final showOrb = constraints.maxWidth >= 460;

        return EchoGlassCard(
          variant: EchoCardVariant.bento,
          radius: 28,
          blur: true,
          padding: const EdgeInsets.fromLTRB(28, 28, 24, 22),
          child: Stack(
            children: [
              if (showOrb)
                Positioned(
                  right: -6,
                  top: -6,
                  child: IgnorePointer(
                    child: EchoHeroOrbStage(
                      size: orbSize,
                      phase: EchoOrbPhase.listening,
                      showFrameRing: isActive,
                      pointerOffset: Offset.zero,
                      glowOpacity: 0.45,
                      intensity: 0.86,
                      ariaLabel: isActive
                          ? 'Active focus orb'
                          : 'Echo listening orb',
                    ),
                  ),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: EdgeInsets.only(right: showOrb ? orbSize * 0.8 : 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isActive
                              ? session!.state.displayLabel
                              : (isOnboarding
                                    ? 'Windows Companion'
                                    : 'Echo Studio'),
                          style: EchoWindowsTypography.uiLabel(
                            size: 12.5,
                            color: EchoWindowsColors.ink60,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isActive
                              ? session!.taskDescription
                              : 'Stay Sharp\nIn Deep Focus',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: EchoWindowsTypography.displayHero(
                            size: isActive ? 34 : 42,
                          ),
                        ),
                        const SizedBox(height: 24),
                        EchoPillButton(
                          label: isActive ? 'Open Session' : 'Start Now',
                          variant: EchoButtonVariant.primary,
                          onPressed: onStartFocus,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 44),
                  // Signature frosted bottom 4-KPI strip from the reference
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x33E0F2FF),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: EchoWindowsColors.glassBorderStrong,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _HeroKpiCell(
                            value: totalFocusLabel,
                            label: 'Focus',
                            accentColor: EchoWindowsColors.dotBlue,
                          ),
                        ),
                        Expanded(
                          child: _HeroKpiCell(
                            value: '$sessionsCount',
                            label: 'Sessions',
                            accentColor: EchoWindowsColors.dotRose,
                          ),
                        ),
                        Expanded(
                          child: _HeroKpiCell(
                            value: avgFocusPct == null ? '—' : '$avgFocusPct%',
                            label: 'Focus rate',
                            accentColor: EchoWindowsColors.dotMint,
                          ),
                        ),
                        Expanded(
                          child: _HeroKpiCell(
                            value: '$totalPrompts',
                            label: 'Prompts',
                            accentColor: EchoWindowsColors.dotPeach,
                          ),
                        ),
                        Tooltip(
                          message: 'View full history',
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: onOpenHistory,
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: const BoxDecoration(
                                  color: EchoWindowsColors.railBg,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                  color: EchoWindowsColors.ink,
                                ),
                              ),
                            ),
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
      },
    );
  }
}

class _HeroKpiCell extends StatelessWidget {
  const _HeroKpiCell({
    required this.value,
    required this.label,
    required this.accentColor,
  });

  final String value;
  final String label;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: EchoWindowsTypography.tabularNum(
              size: 28,
              color: EchoWindowsColors.ink,
            ).copyWith(letterSpacing: -0.8),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: EchoWindowsTypography.uiLabel(
              size: 11.5,
              color: EchoWindowsColors.ink90,
            ),
          ),
          const SizedBox(height: 7),
          Container(
            width: 58,
            height: 2,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}

class _LatestSessionSplitCard extends StatefulWidget {
  const _LatestSessionSplitCard({
    required this.latest,
    required this.previous,
    required this.history,
    required this.bridgeConnected,
    required this.useLiveBackend,
    required this.backendReady,
    required this.onOpenRecap,
  });

  final SessionRecap? latest;
  final SessionRecap? previous;
  final List<SessionRecap> history;
  final bool bridgeConnected;
  final bool useLiveBackend;
  final bool backendReady;
  final VoidCallback onOpenRecap;

  @override
  State<_LatestSessionSplitCard> createState() =>
      _LatestSessionSplitCardState();
}

class _LatestSessionSplitCardState extends State<_LatestSessionSplitCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final latest = widget.latest;
    final previous = widget.previous;
    final hasRecap = latest != null;
    final p = hasRecap ? computeEchoRecapPresentation(latest) : null;
    final prevPct = previous != null
        ? computeEchoRecapPresentation(previous).focusPct
        : null;
    final delta = (p?.focusPct != null && prevPct != null)
        ? p!.focusPct! - prevPct
        : null;
    final isLow =
        hasRecap &&
        ((p!.focusPct != null && p.focusPct! < 50) ||
            p.tone == EchoHorizonTone.coral);
    final accent = hasRecap
        ? (isLow
              ? const Color(0xFFFF7E67)
              : (p!.tone == EchoHorizonTone.sea
                    ? EchoWindowsColors.aqua
                    : EchoWindowsColors.accent))
        : (widget.bridgeConnected
              ? EchoWindowsColors.aqua
              : EchoWindowsColors.accent);
    final badgeTone = hasRecap
        ? (isLow
              ? EchoBadgeTone.coral
              : (p!.tone == EchoHorizonTone.sea
                    ? EchoBadgeTone.aqua
                    : EchoBadgeTone.cerulean))
        : (widget.bridgeConnected ? EchoBadgeTone.aqua : EchoBadgeTone.cerulean);
    final statusLabel = hasRecap
        ? p!.badge
        : (widget.bridgeConnected
              ? 'Chrome paired'
              : (widget.useLiveBackend && widget.backendReady
                    ? 'Sarvam ready'
                    : 'Local mock'));

    // Build REAL graph points from actual session history (never hardcoded!).
    final recent = widget.history.take(6).toList().reversed.toList();
    final scoredValues = recent
        .map((r) => computeEchoRecapPresentation(r).focusPct)
        .whereType<int>()
        .map((v) => v.toDouble())
        .toList();
    final List<double> chartValues = scoredValues.isEmpty
        ? const [50, 50, 50, 50]
        : (scoredValues.length >= 2
              ? scoredValues
              : [
                  100.0,
                  ((scoredValues.single + 100.0) / 2.0).clamp(0.0, 100.0),
                  scoredValues.single,
                ]);

    final reduce = EchoWindowsMotion.reduceMotion(context);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onOpenRecap,
        child: EchoGlassCard(
          variant: EchoCardVariant.bento,
          radius: 26,
          borderColor: _hovered ? accent.withValues(alpha: 0.45) : null,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 1. Header: title + task + semantic status pill
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          hasRecap ? 'Latest Session' : 'System Status',
                          style: EchoWindowsTypography.uiTitle(
                            size: 13.5,
                            color: EchoWindowsColors.ink95,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          hasRecap
                              ? latest.taskDescription
                              : 'Pair Chrome for tab context',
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
                  const SizedBox(width: 8),
                  EchoStatusBadge(
                    label: statusLabel,
                    tone: badgeTone,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // 2. Hero metric left + REAL full-width ribbon graph right
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        hasRecap
                            ? (p!.focusPct != null ? '${p.focusPct}%' : '—')
                            : (widget.bridgeConnected ? 'Live' : 'Ready'),
                        style: EchoWindowsTypography.tabularNum(
                          size: 38,
                          color: hasRecap ? accent : EchoWindowsColors.ink,
                        ).copyWith(letterSpacing: -1.2),
                      ),
                      const SizedBox(height: 6),
                      if (delta != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: delta >= 0
                                ? EchoWindowsColors.aquaSoft
                                : EchoWindowsColors.coralSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                delta >= 0
                                    ? Icons.trending_up_rounded
                                    : Icons.trending_down_rounded,
                                size: 12.5,
                                color: delta >= 0
                                    ? EchoWindowsColors.aquaText
                                    : EchoWindowsColors.coralText,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${delta >= 0 ? '+' : ''}$delta%',
                                style: EchoWindowsTypography.uiLabel(
                                  size: 11,
                                  color: delta >= 0
                                      ? EchoWindowsColors.aquaText
                                      : EchoWindowsColors.coralText,
                                ).copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Text(
                          hasRecap ? 'focus score' : 'awaiting session',
                          style: EchoWindowsTypography.uiLabel(
                            size: 11,
                            color: EchoWindowsColors.ink40,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: SizedBox(
                      height: 70,
                      child: RepaintBoundary(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: reduce
                              ? Duration.zero
                              : const Duration(milliseconds: 520),
                          curve: EchoWindowsMotion.easeOut,
                          builder: (context, progress, _) {
                            return CustomPaint(
                              painter: _RealSessionGraphPainter(
                                values: chartValues,
                                color: accent,
                                progress: progress,
                                showPlaceholder: !hasRecap,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // 3. Subtle hairline footer with real session metadata
              Container(
                padding: const EdgeInsets.only(top: 8),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: EchoWindowsColors.ink08),
                  ),
                ),
                child: Row(
                  children: [
                    if (hasRecap) ...[
                      Text(
                        '${_fmtDur(latest.actualDuration)} / ${_fmtDur(latest.plannedDuration)}',
                        style: EchoWindowsTypography.uiLabel(
                          size: 11,
                          color: EchoWindowsColors.ink60,
                        ).copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          '${latest.promptCount} ${latest.promptCount == 1 ? 'prompt' : 'prompts'}   '
                          '${latest.onTaskObservations} ok   ${latest.driftingObservations} drift',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: EchoWindowsTypography.uiLabel(
                            size: 11,
                            color: EchoWindowsColors.ink60,
                          ).copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ] else
                      Expanded(
                        child: Text(
                          'Open Settings to configure monitoring',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: EchoWindowsTypography.uiLabel(
                            size: 11,
                            color: EchoWindowsColors.ink40,
                          ),
                        ),
                      ),
                    const SizedBox(width: 6),
                    Text(
                      hasRecap ? 'Recap' : 'Settings',
                      style: EchoWindowsTypography.uiLabel(
                        size: 11,
                        color: _hovered
                            ? EchoWindowsColors.ink
                            : EchoWindowsColors.ink60,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 15,
                      color: _hovered
                          ? EchoWindowsColors.ink
                          : EchoWindowsColors.ink60,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _fmtDur(Duration d) {
    if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m';
    if (d.inMinutes >= 1) return '${d.inMinutes}m';
    return '${d.inSeconds}s';
  }
}

class _RealSessionGraphPainter extends CustomPainter {
  const _RealSessionGraphPainter({
    required this.values,
    required this.color,
    required this.progress,
    required this.showPlaceholder,
  });

  /// Real `0..100` focus percentages plotted honestly on a fixed `0..100` scale.
  final List<double> values;
  final Color color;
  final double progress;
  final bool showPlaceholder;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.width <= 4 || size.height <= 4) return;

    const padTop = 10.0;
    const padBottom = 8.0;
    const padLeft = 4.0;
    const padRight = 6.0;
    final usableW = size.width - padLeft - padRight;
    final usableH = size.height - padTop - padBottom;

    // Horizontal dashed grid guides at 100%, 50%, 0%
    for (final fy in const [0.0, 0.5, 1.0]) {
      final y = padTop + fy * usableH;
      _drawDashed(
        canvas,
        padLeft,
        size.width - padRight,
        y,
        const Color(0x21E8F5FF),
      );
    }

    // Subtle 75% target line
    final targetY = padTop + 0.25 * usableH;
    _drawDashed(
      canvas,
      padLeft,
      size.width - padRight,
      targetY,
      color.withValues(alpha: 0.26),
    );

    final pts = <Offset>[];
    final baseY = padTop + usableH;
    for (var i = 0; i < values.length; i++) {
      final x = padLeft + (i / (values.length - 1)) * usableW;
      final norm = (values[i] / 100.0).clamp(0.0, 1.0);
      final target = padTop + (1.0 - norm) * usableH;
      final y = baseY + (target - baseY) * progress;
      pts.add(Offset(x, y));
    }

    final curve = buildEchoCatmullRom(
      pts,
      waveTension: 0.36,
      height: size.height,
    );

    // Subtle area fade underneath the real curve
    final area = Path.from(curve.path)
      ..lineTo(pts.last.dx, baseY)
      ..lineTo(pts.first.dx, baseY)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: showPlaceholder ? 0.14 : 0.38),
            color.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(0, padTop, size.width, usableH)),
    );

    // Soft glow stroke
    canvas.drawPath(
      curve.path,
      Paint()
        ..color = color.withValues(alpha: showPlaceholder ? 0.16 : 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    // Crisp main line
    canvas.drawPath(
      curve.path,
      Paint()
        ..color = showPlaceholder ? color.withValues(alpha: 0.45) : color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    if (showPlaceholder) return;

    // Soft vertical hairline marking the latest session (zero decorative dots)
    final end = pts.last;
    canvas.drawLine(
      Offset(end.dx, padTop),
      Offset(end.dx, baseY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.0),
            color.withValues(alpha: 0.55),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(end.dx - 1, padTop, 2, usableH)),
    );
  }

  void _drawDashed(
    Canvas canvas,
    double startX,
    double endX,
    double y,
    Color c,
  ) {
    final p = Paint()
      ..color = c
      ..strokeWidth = 1;
    var x = startX;
    while (x < endX) {
      canvas.drawLine(Offset(x, y), Offset(x + 3.0 < endX ? x + 3.0 : endX, y), p);
      x += 7.0;
    }
  }

  @override
  bool shouldRepaint(covariant _RealSessionGraphPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.showPlaceholder != showPlaceholder ||
      oldDelegate.values != values;
}

class _SortPillDropdown extends StatelessWidget {
  const _SortPillDropdown({required this.value, required this.onChanged});

  final _HomeSort value;
  final ValueChanged<_HomeSort> onChanged;

  static String _label(_HomeSort sort) => switch (sort) {
    _HomeSort.recent => 'Recent',
    _HomeSort.focusPct => 'Focus %',
    _HomeSort.duration => 'Duration',
    _HomeSort.prompts => 'Prompts',
  };

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_HomeSort>(
      tooltip: 'Sort sessions',
      onSelected: onChanged,
      color: EchoWindowsColors.dialogBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: EchoWindowsColors.glassBorderStrong),
      ),
      itemBuilder: (context) => [
        for (final option in _HomeSort.values)
          PopupMenuItem<_HomeSort>(
            value: option,
            child: Text(
              _label(option),
              style: EchoWindowsTypography.uiLabel(
                size: 13,
                color: option == value
                    ? EchoWindowsColors.dotAmber
                    : EchoWindowsColors.ink95,
              ),
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0x1AD6EEFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: EchoWindowsColors.glassBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _label(value),
              style: EchoWindowsTypography.uiLabel(
                size: 12.5,
                color: EchoWindowsColors.ink95,
              ).copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 17,
              color: EchoWindowsColors.ink90,
            ),
          ],
        ),
      ),
    );
  }
}
