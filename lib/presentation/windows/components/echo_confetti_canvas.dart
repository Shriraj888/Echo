import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum EchoCelebrationTier { lockedIn, steady, tested, turbulent }

/// Subtle tiered confetti/mote celebration canvas adapted from
/// `E:\Echo\extension\src\components\CelebrationCanvas.tsx`.
class EchoConfettiCanvas extends StatefulWidget {
  const EchoConfettiCanvas({
    super.key,
    required this.tier,
    this.active = true,
  });

  final EchoCelebrationTier tier;
  final bool active;

  @override
  State<EchoConfettiCanvas> createState() => _EchoConfettiCanvasState();
}

class _EchoConfettiCanvasState extends State<EchoConfettiCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _particles = _spawn(widget.tier);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.active && !reduce && _controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<_Particle> _spawn(EchoCelebrationTier tier) {
    final rng = math.Random(101);
    final palette = switch (tier) {
      EchoCelebrationTier.lockedIn => const [
        Color(0xFF7EE6DC),
        Color(0xFFC8F7F2),
        Color(0xFF62AEF0),
        Color(0xFFF4E3A8),
        Color(0xFFF2F8FC),
        Color(0xFF43C5BC),
      ],
      EchoCelebrationTier.steady => const [
        Color(0xFF78C1FA),
        Color(0xFFD4F0FF),
        Color(0xFF88DCD4),
        Color(0xFFF2F8FC),
      ],
      EchoCelebrationTier.tested => const [
        Color(0xFF8BC8F8),
        Color(0xFFDBEEFF),
        Color(0xFFF1DFB2),
        Color(0xFF78C8C0),
      ],
      EchoCelebrationTier.turbulent => const [
        Color(0xFFF59A84),
        Color(0xFFF7C2B2),
        Color(0xFFE8785C),
      ],
    };

    final count = switch (tier) {
      EchoCelebrationTier.lockedIn => 48,
      EchoCelebrationTier.steady => 30,
      EchoCelebrationTier.tested => 20,
      EchoCelebrationTier.turbulent => 14,
    };

    return List.generate(count, (i) {
      final fromLeft = i.isEven;
      final startX = tier == EchoCelebrationTier.lockedIn
          ? (fromLeft ? 0.22 : 0.78) + (rng.nextDouble() - 0.5) * 0.08
          : 0.15 + rng.nextDouble() * 0.7;
      final startY = tier == EchoCelebrationTier.lockedIn ||
              tier == EchoCelebrationTier.steady
          ? 0.25 + rng.nextDouble() * 0.12
          : 0.1 + rng.nextDouble() * 0.6;
      return _Particle(
        x: startX,
        y: startY,
        vx: (rng.nextDouble() - 0.5) * (tier == EchoCelebrationTier.lockedIn ? 0.42 : 0.2),
        vy: -0.25 - rng.nextDouble() * 0.28,
        size: 3 + rng.nextDouble() * 4.5,
        rotation: rng.nextDouble() * math.pi * 2,
        vr: (rng.nextDouble() - 0.5) * 6,
        color: palette[rng.nextInt(palette.length)],
        isRibbon: rng.nextDouble() < 0.62,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!widget.active || reduce) return const SizedBox.shrink();

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.isCompleted) return const SizedBox.shrink();
          return CustomPaint(
            painter: _ConfettiPainter(
              particles: _particles,
              progress: _controller.value,
            ),
          );
        },
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.rotation,
    required this.vr,
    required this.color,
    required this.isRibbon,
  });

  final double x;
  final double y;
  final double vx;
  final double vy;
  final double size;
  final double rotation;
  final double vr;
  final Color color;
  final bool isRibbon;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.particles, required this.progress});

  final List<_Particle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    if (alpha <= 0) return;

    final paint = Paint();
    for (final p in particles) {
      final px = (p.x + p.vx * progress) * size.width;
      final py = (p.y + p.vy * progress + 0.55 * progress * progress) * size.height;
      paint.color = p.color.withValues(alpha: alpha * 0.9);
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(p.rotation + p.vr * progress);
      if (p.isRibbon) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size * 1.6, height: p.size * 0.72),
            const Radius.circular(1.5),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, p.size * 0.55, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
