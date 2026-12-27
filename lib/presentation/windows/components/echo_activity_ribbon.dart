import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/session.dart';
import '../theme/echo_windows_theme.dart';

final class EchoRibbonPoint {
  const EchoRibbonPoint({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.tone,
  });

  /// Short timestamp or event label shown on the X-axis.
  final String label;

  /// Signal intensity on a `0..100` scale.
  final double value;

  /// Descriptive text for the selected/hovered point.
  final String subtitle;

  /// Semantic accent color for the line and active node.
  final Color tone;
}

/// Interactive curved signal timeline adapted from `ActivityRibbon.tsx` and
/// `DriftSparkline.tsx` in `E:\Echo\extension`.
///
/// Strict UI-only scope: reads exclusively from [Session.eventHistory],
/// [Session.counters], and [Session.currentActivity] without altering domain
/// controllers or emitting synthetic backend drift scores.
class EchoActivityRibbon extends StatefulWidget {
  const EchoActivityRibbon({
    super.key,
    required this.session,
    this.height = 76,
  });

  final Session session;
  final double height;

  @override
  State<EchoActivityRibbon> createState() => _EchoActivityRibbonState();
}

class _EchoActivityRibbonState extends State<EchoActivityRibbon> {
  int? _hoveredIndex;

  List<EchoRibbonPoint> _buildPoints() {
    final s = widget.session;
    final pts = <EchoRibbonPoint>[
      EchoRibbonPoint(
        label: _clock(s.startedAt),
        value: 8,
        subtitle: 'Session started',
        tone: EchoWindowsColors.aqua,
      ),
    ];

    for (final ev in s.eventHistory) {
      final (score, tone, desc) = switch (ev.toState) {
        SessionState.watching => (14.0, EchoWindowsColors.aqua, 'Watching'),
        SessionState.grace => (18.0, EchoWindowsColors.aqua, 'Grace granted'),
        SessionState.paused => (10.0, EchoWindowsColors.accent, 'Paused / break'),
        SessionState.suspect => (72.0, EchoWindowsColors.coral, 'Checking drift'),
        SessionState.ringing => (88.0, EchoWindowsColors.coral, 'Check-in ringing'),
        SessionState.listening => (80.0, EchoWindowsColors.accent, 'Listening'),
        SessionState.judging => (76.0, EchoWindowsColors.accent, 'Evaluating'),
        SessionState.probing => (84.0, EchoWindowsColors.accent, 'Follow-up probe'),
        SessionState.closing => (94.0, EchoWindowsColors.coral, 'Intervention countdown'),
        SessionState.interrupted => (50.0, EchoWindowsColors.coral, 'Interrupted'),
        _ => (24.0, EchoWindowsColors.accent, ev.toState.displayLabel),
      };
      pts.add(
        EchoRibbonPoint(
          label: _clock(ev.timestamp),
          value: score,
          subtitle: desc,
          tone: tone,
        ),
      );
    }

    if (pts.length == 1) {
      pts.add(
        EchoRibbonPoint(
          label: 'Now',
          value: s.state == SessionState.suspect ? 72.0 : 16.0,
          subtitle: s.currentActivity?.readableLabel ?? s.state.displayLabel,
          tone: s.state == SessionState.suspect || s.state == SessionState.closing
              ? EchoWindowsColors.coral
              : EchoWindowsColors.aqua,
        ),
      );
    }

    // Keep timeline crisp and readable.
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
    final activeIdx = (_hoveredIndex ?? (points.length - 1))
        .clamp(0, points.length - 1);
    final active = points[activeIdx];
    final current = widget.session.currentActivity;
    final counters = widget.session.counters;
    final totalObs =
        counters.onTaskCount + counters.unsureCount + counters.driftingCount;

    final hostTitle = current?.displayName ?? 'Waiting for signal';
    final initial = hostTitle.isNotEmpty ? hostTitle[0].toUpperCase() : '?';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0x29EBF8FF),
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
            if (totalObs > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: counters.driftingCount > 0
                      ? const Color(0x33FF7E67)
                      : const Color(0x295FC4BC),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${counters.onTaskCount} ok · ${counters.driftingCount} drift',
                  style: EchoWindowsTypography.uiLabel(
                    size: 10.5,
                    color: counters.driftingCount > 0
                        ? const Color(0xFFFFC2B6)
                        : const Color(0xFFB8EEE8),
                  ).copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              active.subtitle,
              style: EchoWindowsTypography.uiTitle(
                size: 17,
                color: EchoWindowsColors.ink,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              active.label,
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.ink60,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            const Spacer(),
            if (current != null)
              Flexible(
                child: Text(
                  current.granularity.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EchoWindowsTypography.uiLabel(
                    size: 11,
                    color: const Color(0x8FE2F2FF),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return MouseRegion(
              cursor: SystemMouseCursors.precise,
              onHover: (ev) {
                if (width <= 0 || points.length <= 1) return;
                final idx = ((ev.localPosition.dx / width) * (points.length - 1))
                    .round()
                    .clamp(0, points.length - 1);
                if (idx != _hoveredIndex) {
                  setState(() => _hoveredIndex = idx);
                }
              },
              onExit: (_) => setState(() => _hoveredIndex = null),
              child: SizedBox(
                height: widget.height,
                child: CustomPaint(
                  painter: _RibbonPainter(
                    points: points,
                    activeIndex: activeIdx,
                    accentColor: active.tone,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              points.first.label,
              style: EchoWindowsTypography.uiLabel(
                size: 10.5,
                color: const Color(0x8FE2F2FF),
              ),
            ),
            Text(
              'Session signal timeline',
              style: EchoWindowsTypography.uiLabel(
                size: 10.5,
                color: const Color(0x70E2F2FF),
              ),
            ),
            Text(
              points.last.label,
              style: EchoWindowsTypography.uiLabel(
                size: 10.5,
                color: const Color(0x8FE2F2FF),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter({
    required this.points,
    required this.activeIndex,
    required this.accentColor,
  });

  final List<EchoRibbonPoint> points;
  final int activeIndex;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    // Dashed baseline & threshold guides
    _drawDashedLine(
      canvas,
      y: size.height * 0.35,
      width: size.width,
      color: const Color(0x57FFA694),
    );
    _drawDashedLine(
      canvas,
      y: size.height * 0.85,
      width: size.width,
      color: const Color(0x29E8F5FF),
    );

    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final norm = (points[i].value / 100).clamp(0.04, 0.96);
      final y = size.height * (1.0 - norm);
      offsets.add(Offset(x, y));
    }

    final line = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 0; i < offsets.length - 1; i++) {
      final p0 = offsets[i];
      final p1 = offsets[i + 1];
      final cx = (p0.dx + p1.dx) * 0.5;
      line.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }

    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accentColor.withValues(alpha: 0.28),
            accentColor.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.3
        ..strokeCap = StrokeCap.round,
    );

    final active = offsets[activeIndex];
    // Vertical hairline
    canvas.drawLine(
      Offset(active.dx, 0),
      Offset(active.dx, size.height),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accentColor.withValues(alpha: 0),
            accentColor.withValues(alpha: 0.72),
            accentColor.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(active.dx - 1, 0, 2, size.height)),
    );

    // Halo + active dot
    canvas.drawCircle(
      active,
      10,
      Paint()..color = accentColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      active,
      4.5,
      Paint()..color = accentColor,
    );
    canvas.drawCircle(
      active,
      6.5,
      Paint()
        ..color = const Color(0xB808243E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawDashedLine(
    Canvas canvas, {
    required double y,
    required double width,
    required Color color,
  }) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var x = 0.0;
    while (x < width) {
      final end = math.min(x + 3.5, width);
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
      x += 7.5;
    }
  }

  @override
  bool shouldRepaint(covariant _RibbonPainter oldDelegate) =>
      oldDelegate.activeIndex != activeIndex ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.points != points;
}
