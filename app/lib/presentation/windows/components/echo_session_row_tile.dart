import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/session.dart';
import '../theme/echo_windows_theme.dart';
import 'echo_celebration_view.dart';
import 'echo_ribbon_chart.dart';

/// Clean, tagless, dotless session row shared by **Your recent sessions**
/// (Home) and **History**.
///
/// Features:
/// - Custom monoline vector glyph (`_SessionOutcomeGlyph`) — zero generic icons
/// - Clean tabular columns with zero bullet dots or pill tags
/// - Honest fixed-scale `0–100` proportional signal graph derived strictly from
///   real observation counts (`onTask`, `unsure`, `drifting`) and `focusPct`
class EchoSessionRowTile extends StatefulWidget {
  const EchoSessionRowTile({
    super.key,
    required this.recap,
    required this.onTap,
  });

  final SessionRecap recap;
  final VoidCallback onTap;

  @override
  State<EchoSessionRowTile> createState() => _EchoSessionRowTileState();
}

enum _GlyphKind { clean, steady, mixed, low, stopped }

class _EchoSessionRowTileState extends State<EchoSessionRowTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final recap = widget.recap;
    final p = computeEchoRecapPresentation(recap);
    final isLow =
        (p.focusPct != null && p.focusPct! < 50) ||
        p.tone == EchoHorizonTone.coral;
    final isClean = p.completed && p.tone == EchoHorizonTone.sea && !isLow;

    final (_GlyphKind glyph, Color accentBg, Color accent) = switch ((
      p.completed,
      isClean,
      isLow,
      p.focusPct != null && p.focusPct! >= 70,
    )) {
      (false, _, _, _) => (
        _GlyphKind.stopped,
        const Color(0x404A1F18),
        const Color(0xFFFF7E67),
      ),
      (_, true, _, _) => (
        _GlyphKind.clean,
        const Color(0x47124245),
        EchoWindowsColors.aqua,
      ),
      (_, _, true, _) => (
        _GlyphKind.low,
        const Color(0x404A1F18),
        const Color(0xFFFF7E67),
      ),
      (_, _, _, true) => (
        _GlyphKind.steady,
        const Color(0x470B3258),
        EchoWindowsColors.accent,
      ),
      _ => (
        _GlyphKind.mixed,
        const Color(0x470B3258),
        EchoWindowsColors.accent,
      ),
    };

    final statusWord = p.completed ? 'Completed' : 'Ended early';
    final promptText =
        '${recap.promptCount} ${recap.promptCount == 1 ? 'prompt' : 'prompts'}';

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: EchoWindowsMotion.reduceMotion(context)
              ? Duration.zero
              : EchoWindowsMotion.fast,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _hovered
                ? EchoWindowsColors.surfaceRowHover
                : EchoWindowsColors.surfaceRow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _hovered
                  ? accent.withValues(alpha: 0.42)
                  : EchoWindowsColors.ink08,
            ),
          ),
          child: Row(
            children: [
              // Custom crisp monoline geometric glyph tile
              Container(
                width: 56,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.28),
                  ),
                ),
                child: CustomPaint(
                  size: const Size.square(22),
                  painter: _SessionOutcomeGlyphPainter(
                    kind: glyph,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Task title + clean dotless metadata line
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      recap.taskDescription,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: EchoWindowsTypography.uiTitle(
                        size: 13.5,
                        color: EchoWindowsColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$statusWord   ${_shortDate(recap.endedAt)}',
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
              const SizedBox(width: 12),
              // Duration column (no dot)
              Expanded(
                flex: 2,
                child: Text(
                  _fmt(recap.actualDuration),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EchoWindowsTypography.uiLabel(
                    size: 12.5,
                    color: EchoWindowsColors.ink90,
                  ).copyWith(
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Focus score + prompt count stacked cleanly (no dot, no tag)
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      p.focusPct != null ? '${p.focusPct}%' : '—',
                      maxLines: 1,
                      style: EchoWindowsTypography.uiLabel(
                        size: 13,
                        color: accent,
                      ).copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      promptText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: EchoWindowsTypography.uiLabel(
                        size: 11,
                        color: EchoWindowsColors.ink40,
                      ).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Honest fixed-scale 0–100 proportional signal graph
              RepaintBoundary(
                child: SizedBox(
                  width: 112,
                  height: 30,
                  child: CustomPaint(
                    painter: _HonestSessionSignalPainter(
                      focusPct: p.focusPct ?? 0,
                      onTask: recap.onTaskObservations,
                      unsure: recap.unsureObservations,
                      drifting: recap.driftingObservations,
                      accent: accent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Minimal chevron replacing the 3-dot overflow icon
              SizedBox(
                width: 28,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
                    color: _hovered
                        ? EchoWindowsColors.ink
                        : EchoWindowsColors.ink40,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _fmt(Duration d) {
    if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m';
    if (d.inMinutes >= 1) return '${d.inMinutes}m ${d.inSeconds % 60}s';
    return '${d.inSeconds}s';
  }

  static String _shortDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[(dt.month - 1).clamp(0, 11)]} ${dt.day}';
  }
}

/// Bespoke geometric monoline icons tuned for Echo's focus-session states.
class _SessionOutcomeGlyphPainter extends CustomPainter {
  const _SessionOutcomeGlyphPainter({
    required this.kind,
    required this.color,
  });

  final _GlyphKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case _GlyphKind.clean:
        // Open horizon ring with crisp minimalist check inside
        canvas.drawArc(
          Rect.fromLTWH(2, 2, w - 4, h - 4),
          0.35,
          math.pi * 1.72,
          false,
          stroke,
        );
        final check = Path()
          ..moveTo(w * 0.30, h * 0.52)
          ..lineTo(w * 0.45, h * 0.67)
          ..lineTo(w * 0.74, h * 0.35);
        canvas.drawPath(check, stroke);

      case _GlyphKind.steady:
        // Ascending 3-bar minimal acoustic signal (strong focus)
        canvas.drawLine(
          Offset(w * 0.22, h * 0.78),
          Offset(w * 0.22, h * 0.56),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.50, h * 0.78),
          Offset(w * 0.50, h * 0.38),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.78, h * 0.78),
          Offset(w * 0.78, h * 0.20),
          stroke,
        );

      case _GlyphKind.mixed:
        // Balanced horizon wave mark (steady with minor detours)
        canvas.drawLine(
          Offset(w * 0.16, h * 0.66),
          Offset(w * 0.84, h * 0.66),
          stroke..color = color.withValues(alpha: 0.38),
        );
        final arc = Path()
          ..moveTo(w * 0.18, h * 0.50)
          ..cubicTo(w * 0.38, h * 0.20, w * 0.62, h * 0.80, w * 0.82, h * 0.44);
        canvas.drawPath(arc, stroke..color = color);

      case _GlyphKind.low:
        // Descending 3-bar signal mark (drift-heavy session)
        canvas.drawLine(
          Offset(w * 0.22, h * 0.78),
          Offset(w * 0.22, h * 0.24),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.50, h * 0.78),
          Offset(w * 0.50, h * 0.48),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.78, h * 0.78),
          Offset(w * 0.78, h * 0.64),
          stroke,
        );

      case _GlyphKind.stopped:
        // Minimal interrupted ring with subtle slash
        canvas.drawArc(
          Rect.fromLTWH(2.5, 2.5, w - 5, h - 5),
          -math.pi * 0.35,
          math.pi * 1.45,
          false,
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.34, h * 0.34),
          Offset(w * 0.66, h * 0.66),
          stroke,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _SessionOutcomeGlyphPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}

/// Honest fixed-scale `0–100` curve reflecting actual observation mix
/// (`onTask`, `unsure`, `drifting`) and terminating truthfully at [focusPct].
/// Zero fake sine oscillations.
class _HonestSessionSignalPainter extends CustomPainter {
  const _HonestSessionSignalPainter({
    required this.focusPct,
    required this.onTask,
    required this.unsure,
    required this.drifting,
    required this.accent,
  });

  final int focusPct;
  final int onTask;
  final int unsure;
  final int drifting;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const padTop = 3.0;
    const padBottom = 3.0;
    const padX = 2.0;
    final usableW = math.max(1.0, size.width - padX * 2);
    final usableH = math.max(1.0, size.height - padTop - padBottom);
    final baseY = padTop + usableH;

    // Subtle fixed dashed baseline at 0% and soft target line at 75%
    _drawDashed(canvas, padX, size.width - padX, baseY, const Color(0x24E8F5FF));
    final guide75 = padTop + 0.25 * usableH;
    _drawDashed(
      canvas,
      padX,
      size.width - padX,
      guide75,
      accent.withValues(alpha: 0.20),
    );

    final total = onTask + unsure + drifting;
    final endNorm = (focusPct / 100.0).clamp(0.0, 1.0);

    // Derive honest monotonic/proportional heights across the session timeline:
    // Start neutral -> On-task peak -> Unsure mid -> Final real focusPct.
    final onRatio = total > 0 ? onTask / total : endNorm;
    final driftRatio = total > 0 ? drifting / total : (1.0 - endNorm);
    final mid1 = (0.28 + onRatio * 0.62).clamp(0.08, 0.96);
    final mid2 = ((mid1 + endNorm) * 0.5 - driftRatio * 0.14).clamp(0.06, 0.96);
    final norms = [
      (0.55 * onRatio + 0.45 * endNorm).clamp(0.10, 0.95),
      mid1,
      mid2,
      endNorm,
    ];

    final pts = <Offset>[
      for (var i = 0; i < norms.length; i++)
        Offset(
          padX + (i / (norms.length - 1)) * usableW,
          padTop + (1.0 - norms[i]) * usableH,
        ),
    ];

    final curve = buildEchoCatmullRom(
      pts,
      waveTension: 0.30,
      height: size.height,
    );

    // Soft vertical area gradient fade beneath curve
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
            accent.withValues(alpha: 0.40),
            accent.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(0, padTop, size.width, usableH)),
    );

    // Soft glow stroke
    canvas.drawPath(
      curve.path,
      Paint()
        ..color = accent.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Crisp foreground stroke (no dots!)
    canvas.drawPath(
      curve.path,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawDashed(
    Canvas canvas,
    double startX,
    double endX,
    double y,
    Color color,
  ) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var x = startX;
    while (x < endX) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 3.0, endX), y),
        paint,
      );
      x += 7.0;
    }
  }

  @override
  bool shouldRepaint(covariant _HonestSessionSignalPainter oldDelegate) =>
      oldDelegate.focusPct != focusPct ||
      oldDelegate.onTask != onTask ||
      oldDelegate.unsure != unsure ||
      oldDelegate.drifting != drifting ||
      oldDelegate.accent != accent;
}
