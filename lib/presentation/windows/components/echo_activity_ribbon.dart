import 'package:material_ui/material_ui.dart';

import '../../../domain/models/session.dart';
import '../theme/echo_windows_theme.dart';
import 'echo_ribbon_chart.dart';

/// Focus-screen live session signal timeline adapted from `ActivityRibbon.tsx`
/// and `DriftSparkline.tsx` in `e:\app-echo\UI reference\extension`.
///
/// Shares the exact damped 60–120fps [EchoRibbonChart] engine used on Home,
/// with coral `65%` drift threshold guide, `invertDelta: true` (rising drift
/// reads coral/worse, falling reads aqua/better), host monogram, and `ok · drift`
/// pill readout.
class EchoActivityRibbon extends StatelessWidget {
  const EchoActivityRibbon({
    super.key,
    required this.session,
    this.height = 84,
  });

  final Session session;
  final double height;

  List<EchoRibbonPoint> _buildPoints() {
    final s = session;
    final pts = <EchoRibbonPoint>[
      EchoRibbonPoint(
        label: _clock(s.startedAt),
        value: 8,
        subtitle: 'Session started',
        unit: 'on task',
        color: EchoWindowsColors.aqua,
        isSynthetic: s.eventHistory.isEmpty,
      ),
    ];

    for (final ev in s.eventHistory) {
      final (score, tone, unit, desc) = switch (ev.toState) {
        SessionState.watching => (
          14.0,
          EchoWindowsColors.aqua,
          'on task',
          'Watching',
        ),
        SessionState.grace => (
          18.0,
          EchoWindowsColors.aqua,
          'grace',
          'Grace granted',
        ),
        SessionState.paused => (
          10.0,
          EchoWindowsColors.accent,
          'paused',
          'Paused / break',
        ),
        SessionState.suspect => (
          72.0,
          const Color(0xFFFF7E67),
          'drifting',
          'Checking drift',
        ),
        SessionState.ringing => (
          88.0,
          const Color(0xFFFF7E67),
          'calling',
          'Check-in ringing',
        ),
        SessionState.listening => (
          80.0,
          EchoWindowsColors.accent,
          'listening',
          'Listening',
        ),
        SessionState.judging => (
          76.0,
          EchoWindowsColors.accent,
          'evaluating',
          'Evaluating',
        ),
        SessionState.probing => (
          84.0,
          EchoWindowsColors.accent,
          'follow-up',
          'Follow-up probe',
        ),
        SessionState.closing => (
          94.0,
          const Color(0xFFFF7E67),
          'countdown',
          'Intervention countdown',
        ),
        SessionState.interrupted => (
          52.0,
          const Color(0xFFFF7E67),
          'interrupted',
          'Interrupted',
        ),
        _ => (
          24.0,
          EchoWindowsColors.accent,
          ev.toState.displayLabel.toLowerCase(),
          ev.toState.displayLabel,
        ),
      };
      pts.add(
        EchoRibbonPoint(
          label: _clock(ev.timestamp),
          value: score,
          subtitle: desc,
          unit: unit,
          color: tone,
        ),
      );
    }

    if (pts.length == 1) {
      final isDrift =
          s.state == SessionState.suspect || s.state == SessionState.closing;
      pts.add(
        EchoRibbonPoint(
          label: 'Now',
          value: isDrift ? 72.0 : 16.0,
          subtitle: s.currentActivity?.readableLabel ?? s.state.displayLabel,
          unit: isDrift ? 'drifting' : 'on task',
          color: isDrift ? const Color(0xFFFF7E67) : EchoWindowsColors.aqua,
        ),
      );
    }

    return pts.length > 24 ? pts.sublist(pts.length - 24) : pts;
  }

  static String _clock(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final points = _buildPoints();
    final current = session.currentActivity;
    final counters = session.counters;
    final totalObs =
        counters.onTaskCount + counters.unsureCount + counters.driftingCount;
    final hostTitle = current?.displayName ?? 'Waiting for signal';
    final initial = hostTitle.isNotEmpty
        ? String.fromCharCode(hostTitle.runes.first).toUpperCase()
        : '?';

    return EchoRibbonChart(
      points: points,
      height: height,
      thresholdValue: 65,
      thresholdColor: const Color(0xFFFFA694),
      invertDelta: true,
      autoDomain: true,
      minSpan: 40,
      ariaLabel: 'Live session signal timeline',
      readoutSize: 26,
      headerLeading: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0x24D6EEFF),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              initial,
              style: EchoWindowsTypography.uiLabel(
                size: 10,
                color: EchoWindowsColors.ink,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              hostTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EchoWindowsTypography.uiLabel(
                size: 12.5,
                color: EchoWindowsColors.ink,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (totalObs > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: counters.driftingCount > 0
                    ? EchoWindowsColors.coralSoft
                    : EchoWindowsColors.aquaSoft,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                counters.unsureCount > 0
                    ? '${counters.onTaskCount} ok   ${counters.unsureCount} unsure   ${counters.driftingCount} drift'
                    : '${counters.onTaskCount} ok   ${counters.driftingCount} drift',
                style: EchoWindowsTypography.uiLabel(
                  size: 10.5,
                  color: counters.driftingCount > 0
                      ? EchoWindowsColors.coralText
                      : EchoWindowsColors.aquaText,
                ).copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
