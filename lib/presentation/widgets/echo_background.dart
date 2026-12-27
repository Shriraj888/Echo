import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Atmospheric background moods mirroring `--sky-fade`, `--sea-fade`, and
/// `--coral-fade` from Echo web & extension.
enum EchoMood { sky, sea, coral }

/// Full-bleed atmospheric horizon mesh background that sits behind Echo's
/// smoked glass surfaces across desktop and mobile.
class EchoHorizonBackground extends StatelessWidget {
  const EchoHorizonBackground({
    super.key,
    required this.child,
    this.mood = EchoMood.sky,
  });

  final Widget child;
  final EchoMood mood;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: EchoPalette.canvas),
        AnimatedContainer(
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: switch (mood) {
              EchoMood.sky => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.14, 0.30, 0.48, 0.65, 0.80, 0.92, 1.0],
                colors: [
                  Color(0xFF05090D),
                  Color(0xFF041320),
                  Color(0xFF052746),
                  Color(0xFF0C497E),
                  Color(0xFF1F669E),
                  Color(0xFF3E89BF),
                  Color(0xFF6BAAD0),
                  Color(0xFF9EC5D8),
                ],
              ),
              EchoMood.sea => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.18, 0.38, 0.60, 0.82, 1.0],
                colors: [
                  Color(0xFF04080B),
                  Color(0xFF061E22),
                  Color(0xFF0C3A3D),
                  Color(0xFF1E6E6C),
                  Color(0xFF4CA5A0),
                  Color(0xFF98CEC9),
                ],
              ),
              EchoMood.coral => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.18, 0.38, 0.60, 0.82, 1.0],
                colors: [
                  Color(0xFF040608),
                  Color(0xFF1A0908),
                  Color(0xFF421711),
                  Color(0xFF7B3124),
                  Color(0xFFB86350),
                  Color(0xFFDDA190),
                ],
              ),
            },
          ),
        ),
        // Luminous center horizon glow & misty bottom corner blooms
        IgnorePointer(
          child: CustomPaint(
            painter: _HorizonBloomPainter(mood: mood),
            size: Size.infinite,
          ),
        ),
        // Soft readability veil over the upper workspace so smoked glass cards
        // keep crisp legibility across desktop and mobile heights.
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.45, 0.78, 1.0],
                colors: [
                  Color(0x5202060A),
                  Color(0x2E030D17),
                  Color(0x14030D17),
                  Color(0x29040C14),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _HorizonBloomPainter extends CustomPainter {
  const _HorizonBloomPainter({required this.mood});

  final EchoMood mood;

  @override
  void paint(Canvas canvas, Size size) {
    final centerGlow = switch (mood) {
      EchoMood.sky => const Color(0x523894D0),
      EchoMood.sea => const Color(0x4D2C928E),
      EchoMood.coral => const Color(0x4DA43622),
    };
    final leftMist = switch (mood) {
      EchoMood.sky => const Color(0x3DD8E4EA),
      EchoMood.sea => const Color(0x38C6EAE6),
      EchoMood.coral => const Color(0x38F2CFC4),
    };
    final rightAqua = switch (mood) {
      EchoMood.sky => const Color(0x389BD2DE),
      EchoMood.sea => const Color(0x407ECAC4),
      EchoMood.coral => const Color(0x38E2866E),
    };

    void drawBloom(Offset center, double radius, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    drawBloom(
      Offset(size.width * 0.56, size.height * 0.52),
      size.shortestSide * 0.85,
      centerGlow,
    );
    drawBloom(
      Offset(size.width * 0.14, size.height * 0.96),
      size.shortestSide * 0.72,
      leftMist,
    );
    drawBloom(
      Offset(size.width * 0.86, size.height * 0.94),
      size.shortestSide * 0.72,
      rightAqua,
    );
    // Subtle deep upper corner vignettes
    drawBloom(
      Offset(size.width * 0.04, size.height * 0.04),
      size.shortestSide * 0.55,
      const Color(0x8802060A),
    );
    drawBloom(
      Offset(size.width * 0.96, size.height * 0.04),
      size.shortestSide * 0.55,
      const Color(0x8802060A),
    );
  }

  @override
  bool shouldRepaint(covariant _HorizonBloomPainter oldDelegate) =>
      oldDelegate.mood != mood;
}
