import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

/// Echo brand mark with optional monochrome light treatment for the slim
/// floating obsidian navigation rail.
class EchoBrandMark extends StatelessWidget {
  const EchoBrandMark({
    super.key,
    this.size = 34,
    this.monochrome = false,
  });

  final double size;
  final bool monochrome;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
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
          child: CustomPaint(painter: _FallbackMarkPainter(monochrome: monochrome)),
        );
      },
    );

    if (!monochrome) return image;
    return ColorFiltered(
      colorFilter: const ColorFilter.mode(
        EchoWindowsColors.ink,
        BlendMode.srcIn,
      ),
      child: image,
    );
  }
}

class _FallbackMarkPainter extends CustomPainter {
  const _FallbackMarkPainter({required this.monochrome});

  final bool monochrome;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.42;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = (monochrome
                ? const RadialGradient(
                    colors: [Color(0xFFFFFFFF), Color(0xFFD6D3D0)],
                  )
                : const RadialGradient(
                    colors: [
                      EchoWindowsColors.accentText,
                      EchoWindowsColors.accentSolid,
                    ],
                  ))
            .createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(
      center,
      r * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.shortestSide * 0.08
        ..color = EchoWindowsColors.railBg.withValues(alpha: 0.72),
    );
  }

  @override
  bool shouldRepaint(covariant _FallbackMarkPainter oldDelegate) =>
      oldDelegate.monochrome != monochrome;
}
