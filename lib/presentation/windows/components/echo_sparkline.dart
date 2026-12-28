import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

/// Compact smooth cubic-bezier sparkline painted directly on Canvas for
/// session table rows and the compact "Latest session" summary card.
class EchoSparkline extends StatelessWidget {
  const EchoSparkline({
    super.key,
    required this.values,
    this.color = EchoWindowsColors.dotAmber,
    this.strokeWidth = 1.9,
    this.width = 72,
    this.height = 24,
  });

  /// Normalized or raw numeric values (`>= 2` recommended; single/empty
  /// arrays render a graceful flat baseline wave).
  final List<double> values;
  final Color color;
  final double strokeWidth;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SparklinePainter(
          values: values,
          color: color,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.values,
    required this.color,
    required this.strokeWidth,
  });

  final List<double> values;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = values.length >= 2
        ? values
        : const [0.42, 0.55, 0.48, 0.52, 0.50];

    var minV = pts.first;
    var maxV = pts.first;
    for (final v in pts) {
      minV = math.min(minV, v);
      maxV = math.max(maxV, v);
    }
    final range = (maxV - minV).abs() < 0.001 ? 1.0 : (maxV - minV);
    final padY = strokeWidth + 1.5;
    final usableH = math.max(1.0, size.height - padY * 2);

    final offsets = <Offset>[];
    for (var i = 0; i < pts.length; i++) {
      final x = (i / (pts.length - 1)) * size.width;
      final norm = (maxV - minV).abs() < 0.001
          ? 0.5
          : ((pts[i] - minV) / range).clamp(0.0, 1.0);
      final y = padY + (1.0 - norm) * usableH;
      offsets.add(Offset(x, y));
    }

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 0; i < offsets.length - 1; i++) {
      final p0 = offsets[i];
      final p1 = offsets[i + 1];
      final cx = (p0.dx + p1.dx) * 0.5;
      path.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.values != values;
}
