import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

/// Echo brand mark using the shared logo asset copied from `E:\Echo\extension`
/// with a graceful custom-painted fallback for environments without the asset.
class EchoBrandMark extends StatelessWidget {
  const EchoBrandMark({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/windows/logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Echo',
      errorBuilder: (context, error, stackTrace) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _FallbackMarkPainter()),
        );
      },
    );
  }
}

class _FallbackMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.42;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [EchoWindowsColors.accentText, EchoWindowsColors.accentSolid],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(
      center,
      r * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.shortestSide * 0.08
        ..color = EchoWindowsColors.canvas.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
