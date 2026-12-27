import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Atmospheric phase states mirrored from `Echo/extension/src/components/SignalOrb.tsx`.
enum SignalOrbPhase { idle, listening, thinking, speaking }

/// Preset palettes for Echo's luminous swirling signal orb.
enum SignalOrbTone { sky, aqua, coral, subdued }

/// Custom-painted volumetric atmospheric orb honoring Echo's WebGL `SignalOrb`.
///
/// Uses smooth one-shot state transitions (so widget tests using `pumpAndSettle`
/// remain fast and deterministic) while delivering layered fluid vapor arcs,
/// Fresnel rim lighting, and crisp concentric frame rings.
class EchoSignalOrb extends StatelessWidget {
  const EchoSignalOrb({
    super.key,
    this.phase = SignalOrbPhase.idle,
    this.tone = SignalOrbTone.sky,
    this.size = 112,
    this.showFrameRing = true,
    this.semanticLabel,
  });

  final SignalOrbPhase phase;
  final SignalOrbTone tone;
  final double size;
  final bool showFrameRing;
  final String? semanticLabel;

  (Color primary, Color highlight, Color deep) _colors() => switch (tone) {
    SignalOrbTone.sky => switch (phase) {
      SignalOrbPhase.listening => (
        const Color(0xFF158AE8),
        const Color(0xFFC4EBFF),
        const Color(0xFF062647),
      ),
      SignalOrbPhase.thinking => (
        const Color(0xFF1C5E91),
        const Color(0xFF99CBE8),
        const Color(0xFF05182B),
      ),
      SignalOrbPhase.speaking => (
        const Color(0xFF2D98EE),
        const Color(0xFFD4F1FF),
        const Color(0xFF082E54),
      ),
      SignalOrbPhase.idle => (
        const Color(0xFF097FE8),
        const Color(0xFFA8DCFF),
        const Color(0xFF041C36),
      ),
    },
    SignalOrbTone.aqua => (
      const Color(0xFF2D8F8B),
      const Color(0xFFB2EBE4),
      const Color(0xFF082A2C),
    ),
    SignalOrbTone.coral => (
      const Color(0xFFC94A34),
      const Color(0xFFFFB8AA),
      const Color(0xFF2F0C08),
    ),
    SignalOrbTone.subdued => (
      const Color(0xFF4E6373),
      const Color(0xFFB8CAD6),
      const Color(0xFF111C24),
    ),
  };

  Color _ringColor() => switch (tone) {
    SignalOrbTone.sky => const Color(0x9E84CAFC),
    SignalOrbTone.aqua => const Color(0x9E8EDED6),
    SignalOrbTone.coral => const Color(0x9EFF8670),
    SignalOrbTone.subdued => const Color(0x47D6EEFF),
  };

  @override
  Widget build(BuildContext context) {
    final (primary, highlight, deep) = _colors();
    final ringColor = _ringColor();
    final phaseAngle = switch (phase) {
      SignalOrbPhase.idle => 0.15,
      SignalOrbPhase.listening => 0.65,
      SignalOrbPhase.thinking => 1.35,
      SignalOrbPhase.speaking => 2.1,
    };

    return Semantics(
      image: true,
      label: semanticLabel ?? 'Echo orb ${phase.name}',
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: phaseAngle - 0.35, end: phaseAngle),
          duration: const Duration(milliseconds: 620),
          curve: Curves.easeOutCubic,
          builder: (context, swirl, _) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // Ambient bloom halo
                Container(
                  width: size * 0.92,
                  height: size * 0.92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: primary.withValues(
                          alpha: phase == SignalOrbPhase.listening ? 0.50 : 0.32,
                        ),
                        blurRadius: size * 0.30,
                        spreadRadius: size * 0.02,
                      ),
                      BoxShadow(
                        color: highlight.withValues(alpha: 0.20),
                        blurRadius: size * 0.18,
                        offset: Offset(0, -size * 0.06),
                      ),
                    ],
                  ),
                ),
                // Outer luminous frame ring
                if (showFrameRing) ...[
                  Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ringColor.withValues(alpha: 0.28),
                        width: 1,
                      ),
                    ),
                  ),
                  Container(
                    width: size * 0.89,
                    height: size * 0.89,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0x0AD6EEFF),
                      border: Border.all(
                        color: ringColor.withValues(alpha: 0.55),
                        width: 1.3,
                      ),
                    ),
                  ),
                ],
                // Volumetric swirling orb body
                CustomPaint(
                  size: Size.square(size * (showFrameRing ? 0.74 : 0.88)),
                  painter: _SignalOrbPainter(
                    primary: primary,
                    highlight: highlight,
                    deep: deep,
                    swirl: swirl,
                    energy: switch (phase) {
                      SignalOrbPhase.idle => 0.28,
                      SignalOrbPhase.listening => 0.68,
                      SignalOrbPhase.thinking => 0.55,
                      SignalOrbPhase.speaking => 0.92,
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SignalOrbPainter extends CustomPainter {
  const _SignalOrbPainter({
    required this.primary,
    required this.highlight,
    required this.deep,
    required this.swirl,
    required this.energy,
  });

  final Color primary;
  final Color highlight;
  final Color deep;
  final double swirl;
  final double energy;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final circle = Rect.fromCircle(center: center, radius: radius);

    canvas.save();
    canvas.clipPath(Path()..addOval(circle));

    // Base deep-to-luminous spherical fill
    final basePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.34, -0.40),
        radius: 1.15,
        colors: [
          Color.lerp(highlight, Colors.white, 0.22)!,
          primary,
          deep,
        ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(circle);
    canvas.drawRect(circle, basePaint);

    // Sweeping atmospheric vapor cloud ribbons inside the sphere
    void drawRibbon({
      required double angle,
      required Offset offsetFactor,
      required double scaleW,
      required double scaleH,
      required Color color,
      required double blurSigma,
    }) {
      canvas.save();
      canvas.translate(
        center.dx + offsetFactor.dx * radius,
        center.dy + offsetFactor.dy * radius,
      );
      canvas.rotate(angle);
      final oval = Rect.fromCenter(
        center: Offset.zero,
        width: radius * scaleW,
        height: radius * scaleH,
      );
      final paint = Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);
      canvas.drawOval(oval, paint);
      canvas.restore();
    }

    final blur = math.max(3.0, radius * 0.16);
    drawRibbon(
      angle: -0.52 + math.sin(swirl) * 0.18,
      offsetFactor: Offset(-0.18, 0.12 + math.cos(swirl) * 0.06),
      scaleW: 2.1,
      scaleH: 0.72 + energy * 0.14,
      color: deep.withValues(alpha: 0.72),
      blurSigma: blur * 1.15,
    );
    drawRibbon(
      angle: -0.34 + math.sin(swirl * 1.1) * 0.22,
      offsetFactor: Offset(0.06, -0.10 - energy * 0.05),
      scaleW: 1.95,
      scaleH: 0.56 + energy * 0.12,
      color: highlight.withValues(alpha: 0.56),
      blurSigma: blur,
    );
    drawRibbon(
      angle: 0.42 + math.cos(swirl * 0.8) * 0.16,
      offsetFactor: const Offset(0.28, 0.34),
      scaleW: 1.6,
      scaleH: 0.62,
      color: primary.withValues(alpha: 0.80),
      blurSigma: blur * 0.9,
    );
    drawRibbon(
      angle: -0.68,
      offsetFactor: const Offset(-0.26, -0.34),
      scaleW: 1.05,
      scaleH: 0.48,
      color: EchoPalette.ink.withValues(alpha: 0.55),
      blurSigma: blur * 0.85,
    );

    // Subtle crisp inner horizon arc
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, radius * 0.04)
      ..color = highlight.withValues(alpha: 0.42)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.06);
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(center.dx - radius * 0.05, center.dy + radius * 0.18),
        radius: radius * 0.92,
      ),
      math.pi * 1.12,
      math.pi * 0.74,
      false,
      arcPaint,
    );

    // Soft bottom shadow & specular rim shading
    final rimPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 0.05),
        radius: 1.02,
        colors: [
          Colors.transparent,
          Colors.transparent,
          highlight.withValues(alpha: 0.58),
        ],
        stops: const [0.0, 0.78, 1.0],
      ).createShader(circle);
    canvas.drawCircle(center, radius, rimPaint);

    // Crisp outer glass edge
    canvas.drawCircle(
      center,
      radius - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = highlight.withValues(alpha: 0.45),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SignalOrbPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.highlight != highlight ||
      oldDelegate.deep != deep ||
      oldDelegate.swirl != swirl ||
      oldDelegate.energy != energy;
}
