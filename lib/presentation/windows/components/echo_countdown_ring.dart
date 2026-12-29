import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

/// Circular 96px coral countdown ring adapted from `.countdown-ring-wrap` in
/// `E:\Echo\extension\src\pages\call\CallApp.tsx`.
class EchoCountdownRing extends StatelessWidget {
  const EchoCountdownRing({
    super.key,
    required this.secondsLeft,
    this.totalSeconds = 10,
    this.size = 96,
  });

  final int secondsLeft;
  final int totalSeconds;
  final double size;

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalSeconds <= 0 ? 1 : totalSeconds;
    final progress = (secondsLeft / safeTotal).clamp(0.0, 1.0);
    return Semantics(
      label: 'Countdown: $secondsLeft seconds remaining',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                color: const Color(0x5C100808),
                shape: BoxShape.circle,
                border: Border.all(color: EchoWindowsColors.coralLine),
              ),
            ),
            CustomPaint(
              size: Size.square(size),
              painter: _CountdownPainter(progress: progress),
            ),
            Text(
              '${secondsLeft < 0 ? 0 : secondsLeft}',
              style: EchoWindowsTypography.tabularNum(
                size: size * 0.34,
                color: EchoWindowsColors.coralText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountdownPainter extends CustomPainter {
  const _CountdownPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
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
        ..color = EchoWindowsColors.ink12
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..color = EchoWindowsColors.vermillion
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CountdownPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
