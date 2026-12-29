import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/session.dart';
import '../theme/echo_windows_theme.dart';
import 'echo_confetti_canvas.dart';
import 'echo_glass_card.dart';
import 'echo_pill_button.dart';
import 'echo_signal_orb.dart';
import 'echo_status_badge.dart';

/// Computes celebration tier and horizon mood cleanly from an existing
/// [SessionRecap].
({
  EchoCelebrationTier tier,
  EchoHorizonTone tone,
  String badge,
  String headline,
  int focusPct,
  bool completed,
}) computeEchoRecapPresentation(SessionRecap recap) {
  final completed = recap.endState == SessionState.completed;
  final totalObs = recap.onTaskObservations +
      recap.unsureObservations +
      recap.driftingObservations;
  final focusPct = totalObs > 0
      ? ((recap.onTaskObservations + recap.unsureObservations) / totalObs * 100)
          .round()
          .clamp(0, 100)
      : (completed
            ? (recap.promptCount == 0 ? 100 : 92)
            : (recap.plannedDuration.inSeconds > 0
                  ? (recap.actualDuration.inSeconds /
                            recap.plannedDuration.inSeconds *
                            100)
                        .round()
                        .clamp(0, 100)
                  : 0));

  EchoCelebrationTier tier;
  if (recap.promptCount == 0 && recap.driftingObservations == 0) {
    tier = EchoCelebrationTier.lockedIn;
  } else if (recap.promptCount >= 3 || recap.rejectedCount >= 2) {
    tier = EchoCelebrationTier.turbulent;
  } else if (recap.promptCount == 0 ||
      (recap.promptCount == 1 && recap.rejectedCount == 0)) {
    tier = EchoCelebrationTier.steady;
  } else {
    tier = EchoCelebrationTier.tested;
  }

  final EchoHorizonTone tone;
  final String badge;
  final String headline;

  if (!completed) {
    tone = tier == EchoCelebrationTier.turbulent
        ? EchoHorizonTone.coral
        : (tier == EchoCelebrationTier.lockedIn
              ? EchoHorizonTone.sea
              : EchoHorizonTone.sky);
    badge = 'Ended early';
    headline = 'Wrapped early.';
  } else if (tier == EchoCelebrationTier.lockedIn) {
    tone = EchoHorizonTone.sea;
    badge = 'Clean sweep';
    headline = 'Untouched.';
  } else if (tier == EchoCelebrationTier.steady) {
    tone = EchoHorizonTone.sky;
    badge = recap.promptCount == 0 ? 'Self-corrected' : 'Steady focus';
    headline = recap.promptCount == 0 ? 'Caught yourself.' : 'Barely rattled.';
  } else if (tier == EchoCelebrationTier.tested) {
    tone = EchoHorizonTone.sky;
    badge = 'Finish line';
    headline = 'You made it through.';
  } else {
    tone = EchoHorizonTone.coral;
    badge = 'Survived';
    headline = 'Future you is exhausted.';
  }

  return (
    tier: tier,
    tone: tone,
    badge: badge,
    headline: headline,
    focusPct: focusPct,
    completed: completed,
  );
}

/// Full recap & celebration card adapted from `CelebrationView.tsx` in
/// `E:\Echo\extension\src\components`.
class EchoCelebrationView extends StatelessWidget {
  const EchoCelebrationView({
    super.key,
    required this.recap,
    required this.onPrimary,
    this.primaryLabel = 'Start another',
    this.secondaryLabel,
    this.onSecondary,
    this.celebrate = true,
  });

  final SessionRecap recap;
  final VoidCallback onPrimary;
  final String primaryLabel;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    final p = computeEchoRecapPresentation(recap);
    final (orbTint, orbLight) = switch (p.tone) {
      EchoHorizonTone.sea => EchoWindowsColors.orbAccept,
      EchoHorizonTone.coral => EchoWindowsColors.orbReject,
      EchoHorizonTone.sky => EchoWindowsColors.orbDefault,
    };
    final ringColor = switch (p.tone) {
      EchoHorizonTone.sea => EchoWindowsColors.dotSage,
      EchoHorizonTone.coral => EchoWindowsColors.coral,
      EchoHorizonTone.sky => EchoWindowsColors.dotAmber,
    };
    final badgeTone = switch (p.tone) {
      EchoHorizonTone.sea => EchoBadgeTone.aqua,
      EchoHorizonTone.coral => EchoBadgeTone.coral,
      EchoHorizonTone.sky => EchoBadgeTone.cerulean,
    };

    return Stack(
      children: [
        if (celebrate && p.completed)
          Positioned.fill(child: EchoConfettiCanvas(tier: p.tier)),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EchoStatusBadge(label: p.badge, tone: badgeTone),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: 122,
                    height: 122,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: p.focusPct / 100.0),
                          duration: EchoWindowsMotion.reduceMotion(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 900),
                          curve: EchoWindowsMotion.easeOut,
                          builder: (context, value, _) {
                            return CustomPaint(
                              size: const Size.square(122),
                              painter: _ScoreRingPainter(
                                progress: value,
                                color: ringColor,
                              ),
                            );
                          },
                        ),
                        EchoSignalOrb(
                          phase: p.tier == EchoCelebrationTier.lockedIn
                              ? EchoOrbPhase.speaking
                              : (p.tier == EchoCelebrationTier.turbulent
                                    ? EchoOrbPhase.idle
                                    : EchoOrbPhase.listening),
                          size: 86,
                          color: orbTint,
                          highlight: orbLight,
                          ariaLabel: '${p.focusPct}% focus signal',
                        ),
                        Positioned(
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: EchoWindowsColors.railBg.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: EchoWindowsColors.glassBorderStrong,
                              ),
                            ),
                            child: Text(
                              '${p.focusPct}%',
                              style: EchoWindowsTypography.uiLabel(
                                size: 12,
                                color: EchoWindowsColors.ink,
                              ).copyWith(
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    p.headline,
                    textAlign: TextAlign.center,
                    style: EchoWindowsTypography.displayHeading(size: 32),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    recap.summaryMessage,
                    textAlign: TextAlign.center,
                    style: EchoWindowsTypography.uiBody(
                      size: 13.5,
                      color: EchoWindowsColors.ink90,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '“${recap.taskDescription}”',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: EchoWindowsTypography.editorialQuote(
                      size: 14.5,
                      color: EchoWindowsColors.ink60,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _RecapStatTile(
                          label: 'FOCUSED',
                          value: '${p.focusPct}%',
                          sub: _fmt(recap.actualDuration),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RecapStatTile(
                          label: 'PROMPTS',
                          value: '${recap.promptCount}',
                          sub:
                              '${recap.acceptedCount} pass, ${recap.rejectedCount} close',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _RecapStatTile(
                          label: 'DURATION',
                          value: _fmt(recap.actualDuration),
                          sub: 'of ${_fmt(recap.plannedDuration)}',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RecapStatTile(
                          label: 'GRACE & PAUSE',
                          value: _fmt(recap.totalGraceGranted),
                          sub: recap.breakUsed
                              ? 'Break used'
                              : '${recap.pauseCount} pause${recap.pauseCount == 1 ? '' : 's'}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  EchoGlassCard(
                    variant: EchoCardVariant.mist,
                    radius: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.insights_rounded,
                          size: 16,
                          color: EchoWindowsColors.creamInk,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            recap.interruptionDuration > Duration.zero
                                ? 'Monitoring interrupted for ${_fmt(recap.interruptionDuration)}. Session ${recap.endState.displayLabel.toLowerCase()}.'
                                : 'Session ${recap.endState.displayLabel.toLowerCase()} — ${recap.onTaskObservations} on-task, ${recap.unsureObservations} unsure, ${recap.driftingObservations} drifting signals.',
                            style: EchoWindowsTypography.uiLabel(
                              size: 12,
                              color: EchoWindowsColors.creamInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      if (secondaryLabel != null && onSecondary != null) ...[
                        Expanded(
                          child: EchoPillButton(
                            label: secondaryLabel!,
                            variant: EchoButtonVariant.mistSecondary,
                            onPressed: onSecondary,
                            expand: true,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: EchoPillButton(
                          label: primaryLabel,
                          variant: EchoButtonVariant.darkMist,
                          onPressed: onPrimary,
                          expand: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _fmt(Duration d) {
    if (d.inMinutes >= 60) {
      final h = d.inHours;
      final m = d.inMinutes % 60;
      return m > 0 ? '${h}h ${m}m' : '${h}h';
    }
    if (d.inMinutes >= 1) return '${d.inMinutes}m ${d.inSeconds % 60}s';
    return '${d.inSeconds}s';
  }
}

class _RecapStatTile extends StatelessWidget {
  const _RecapStatTile({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return EchoGlassCard(
      variant: EchoCardVariant.glass,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: EchoWindowsTypography.uiLabel(
              size: 10.5,
              color: EchoWindowsColors.ink60,
            ).copyWith(letterSpacing: 0.5),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: EchoWindowsTypography.tabularNum(size: 24, color: EchoWindowsColors.ink)
                .copyWith(letterSpacing: -0.6),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: EchoWindowsTypography.uiLabel(
              size: 11.5,
              color: EchoWindowsColors.ink60,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 3.5;
    final rect = Rect.fromLTWH(
      stroke + 2,
      stroke + 2,
      size.width - (stroke + 2) * 2,
      size.height - (stroke + 2) * 2,
    );
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = const Color(0x26FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
