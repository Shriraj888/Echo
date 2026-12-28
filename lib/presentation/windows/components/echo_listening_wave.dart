import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

/// Standing Gaussian-enveloped wave adapted from
/// `E:\Echo\web\src\components\ListeningWave.tsx`.
class EchoListeningWave extends StatefulWidget {
  const EchoListeningWave({
    super.key,
    this.height = 56,
    this.active = true,
  });

  final double height;
  final bool active;

  @override
  State<EchoListeningWave> createState() => _EchoListeningWaveState();
}

class _EchoListeningWaveState extends State<EchoListeningWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant EchoListeningWave oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  void _sync() {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    if (widget.active && !reduce) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value * math.pi * 2 * 3;
          return CustomPaint(
            painter: _WavePainter(
              time: t,
              staticPose: !widget.active || EchoWindowsMotion.reduceMotion(context),
            ),
          );
        },
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter({required this.time, required this.staticPose});

  final double time;
  final bool staticPose;

  static const _waves = [
    (0.72, 2.2, 1.9, 0.0, Color(0xB862AEF0), 2.3),
    (0.56, 3.1, -1.45, 1.4, Color(0xAD5FC4BC), 1.9),
    (0.42, 4.0, 2.4, 2.8, Color(0xDBF2F8FC), 1.4),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final maxAmp = size.height * 0.42;

    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()
        ..color = const Color(0x24D6EEFF)
        ..strokeWidth = 1,
    );

    final cadence = staticPose
        ? 0.45
        : 0.48 + 0.34 * math.sin(time * 0.55) * math.sin(time * 0.25 + 0.8);

    const steps = 72;
    for (final w in _waves) {
      final (amp, freq, speed, phase, color, width) = w;
      final path = Path();
      for (var i = 0; i <= steps; i++) {
        final u = i / steps;
        final x = u * size.width;
        final edge = math.sin(u * math.pi);
        final env = edge * edge * edge;
        final p = u * math.pi * 2 * freq + time * speed * 0.35 + phase;
        final harmonic = math.sin(p) + 0.32 * math.sin(p * 1.7 + 0.9);
        final y = midY + harmonic * maxAmp * amp * env * cadence;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) =>
      oldDelegate.time != time || oldDelegate.staticPose != staticPose;
}

/// 7-bar reactive equalizer meter adapted from `.eq-bars` in `CallApp.tsx`.
class EchoEqBars extends StatefulWidget {
  const EchoEqBars({
    super.key,
    required this.active,
    this.color = EchoWindowsColors.accent,
  });

  final bool active;
  final Color color;

  @override
  State<EchoEqBars> createState() => _EchoEqBarsState();
}

class _EchoEqBarsState extends State<EchoEqBars>
    with SingleTickerProviderStateMixin {
  static const _weights = [0.35, 0.62, 0.9, 1.0, 0.78, 0.56, 0.38];
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant EchoEqBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  void _sync() {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    if (widget.active && !reduce) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final phase = _controller.value * math.pi * 2;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < _weights.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                  child: Container(
                    width: 4,
                    height: 28 *
                        (widget.active
                            ? (0.24 +
                                  0.76 *
                                      _weights[i] *
                                      (0.4 +
                                          0.6 *
                                              (0.5 +
                                                  0.5 *
                                                      math.sin(
                                                        phase + i * 0.85,
                                                      ))))
                            : 0.22),
                    decoration: BoxDecoration(
                      color: widget.active
                          ? widget.color.withValues(alpha: 0.9)
                          : EchoWindowsColors.ink90.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// 3-dot bouncing indicator adapted from `.thinking-dots` in `CallApp.tsx`.
class EchoThinkingDots extends StatefulWidget {
  const EchoThinkingDots({
    super.key,
    this.color = EchoWindowsColors.accent,
  });

  final Color color;

  @override
  State<EchoThinkingDots> createState() => _EchoThinkingDotsState();
}

class _EchoThinkingDotsState extends State<EchoThinkingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (EchoWindowsMotion.reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Builder(
                builder: (context) {
                  final raw = reduce
                      ? 0.5
                      : ((_controller.value - i * 0.14) % 1.0);
                  final bounce = raw < 0.5 ? math.sin(raw * math.pi * 2) : 0.0;
                  final y = -4.0 * bounce.clamp(0.0, 1.0);
                  final alpha = 0.35 + 0.65 * bounce.clamp(0.0, 1.0);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Transform.translate(
                      offset: Offset(0, y),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: widget.color.withValues(alpha: alpha),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
