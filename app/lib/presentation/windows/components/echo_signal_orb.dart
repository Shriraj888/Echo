import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

enum EchoOrbPhase { idle, listening, thinking, speaking }

/// Flutter port of the React Bits `<SignalOrb />` component, backed by the
/// exact GLSL fragment shader (`shaders/windows/signal_orb.frag`) via
/// `ui.FragmentProgram` with a radial fallback while loading or in headless
/// widget tests.
class EchoSignalOrb extends StatefulWidget {
  const EchoSignalOrb({
    super.key,
    this.phase = EchoOrbPhase.thinking,
    this.level,
    this.size = 204,
    this.color = EchoWindowsColors.orbPrimaryTint,
    this.highlight = EchoWindowsColors.orbPrimaryLight,
    this.speed = 1.0,
    this.intensity = 1.0,
    this.sensitivity = 1.0,
    this.followPointer = true,
    this.paused = false,
    this.onTap,
    this.showFrameRing = false,
    this.frameColor,
    this.showPulseRings = false,
    this.ariaLabel,
  });

  final EchoOrbPhase phase;
  final double? level;
  final double size;
  final Color color;
  final Color highlight;
  final double speed;
  final double intensity;
  final double sensitivity;
  final bool followPointer;
  final bool paused;
  final VoidCallback? onTap;
  final bool showFrameRing;
  final Color? frameColor;
  final bool showPulseRings;
  final String? ariaLabel;

  @override
  State<EchoSignalOrb> createState() => _EchoSignalOrbState();
}

class _EchoSignalOrbState extends State<EchoSignalOrb>
    with SingleTickerProviderStateMixin {
  static const Map<EchoOrbPhase, double> _rates = {
    EchoOrbPhase.idle: 0.065,
    EchoOrbPhase.listening: 0.44,
    EchoOrbPhase.thinking: 0.82,
    EchoOrbPhase.speaking: 0.94,
  };

  static ui.FragmentProgram? _cachedProgram;
  static Future<ui.FragmentProgram?>? _programLoad;

  ui.FragmentShader? _shader;
  Ticker? _ticker;
  Duration? _lastElapsed;
  double _time = 0.0;
  double _pulsePhase = 0.0;
  double _velocity = 0.82;
  double _listening = 0.0;
  double _thinking = 1.0;
  double _speaking = 0.0;
  double _energy = 0.0;
  double _targetX = 0.0;
  double _targetY = 0.0;
  double _cursorX = 0.0;
  double _cursorY = 0.0;
  bool _pressed = false;
  bool _reduceMotion = false;

  EchoOrbPhase? _lastPhase;
  double? _lastLevel;

  @override
  void initState() {
    super.initState();
    _velocity = _rates[widget.phase] ?? 0.82;
    _listening = widget.phase == EchoOrbPhase.listening ? 1.0 : 0.0;
    _thinking = widget.phase == EchoOrbPhase.thinking ? 1.0 : 0.0;
    _speaking = widget.phase == EchoOrbPhase.speaking ? 1.0 : 0.0;
    _lastPhase = widget.phase;
    _lastLevel = widget.level;

    _ticker = createTicker(_onTick);
    _initShader();
  }

  Future<void> _initShader() async {
    try {
      if (_cachedProgram == null) {
        _programLoad ??= ui.FragmentProgram.fromAsset('shaders/windows/signal_orb.frag')
            .then<ui.FragmentProgram?>((p) {
              _cachedProgram = p;
              return p;
            })
            .catchError((_) => null);
        await _programLoad;
      }
      if (!mounted || _cachedProgram == null) return;
      setState(() {
        _shader = _cachedProgram!.fragmentShader();
      });
    } catch (_) {
      // Fallback CustomPainter handles environments without shader support.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = EchoWindowsMotion.reduceMotion(context);
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant EchoSignalOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phase != widget.phase ||
        oldWidget.level != widget.level ||
        oldWidget.paused != widget.paused) {
      if (_reduceMotion || widget.paused) {
        _applyBlend(dt: 0.016, still: true, freeze: false);
      }
      _syncTicker();
    }
  }

  void _syncTicker() {
    final shouldRun = !_reduceMotion && !widget.paused;
    if (shouldRun) {
      if (_ticker != null && !_ticker!.isActive) {
        _lastElapsed = null;
        _ticker!.start();
      }
    } else {
      if (_ticker != null && _ticker!.isActive) {
        _ticker!.stop();
      }
      _lastElapsed = null;
      _applyBlend(dt: 0.016, still: true, freeze: false);
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == null
        ? 0.016
        : ((elapsed - _lastElapsed!).inMicroseconds / 1000000.0).clamp(
            0.0,
            0.05,
          );
    _lastElapsed = elapsed;
    _pulsePhase = (_pulsePhase + dt / 2.3) % 1.0;

    final still = _reduceMotion || widget.paused;
    final freeze =
        widget.paused &&
        _lastPhase == widget.phase &&
        _lastLevel == widget.level;

    _applyBlend(dt: dt, still: still, freeze: freeze);
    if (mounted) setState(() {});
  }

  void _applyBlend({
    required double dt,
    required bool still,
    required bool freeze,
  }) {
    final k = still ? (freeze ? 0.0 : 1.0) : (1.0 - math.exp(-dt * 7.5));
    _lastPhase = widget.phase;
    _lastLevel = widget.level;

    final targetVel = _rates[widget.phase] ?? 0.82;
    _velocity += (targetVel - _velocity) * k;
    _listening +=
        ((widget.phase == EchoOrbPhase.listening ? 1.0 : 0.0) - _listening) * k;
    _thinking +=
        ((widget.phase == EchoOrbPhase.thinking ? 1.0 : 0.0) - _thinking) * k;
    _speaking +=
        ((widget.phase == EchoOrbPhase.speaking ? 1.0 : 0.0) - _speaking) * k;

    final speech =
        0.16 +
        0.68 * (math.sin(8.0 * _time) * math.sin(5.4 * _time + 0.72)).abs();
    final signal =
        widget.level ??
        (_speaking * speech +
            _listening * (0.24 + 0.15 * math.sin(_time * 5.0)));
    final amplitude = (signal * widget.sensitivity).clamp(0.0, 1.0);

    if (!freeze) {
      final ek = still ? 1.0 : (1.0 - math.exp(-dt * 16.0));
      _energy += (amplitude - _energy) * ek;
    }
    if (!still) {
      _time += dt * _velocity * widget.speed;
    }

    final gx = widget.followPointer && !still ? _targetX : 0.0;
    final gy = widget.followPointer && !still ? _targetY : 0.0;
    _cursorX += (gx - _cursorX) * k;
    _cursorY += (gy - _cursorY) * k;
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outerSize = widget.showPulseRings || widget.showFrameRing
        ? widget.size + 32
        : widget.size;
    final clickable = widget.onTap != null;
    final reduce = _reduceMotion;

    final orbBody = MouseRegion(
      cursor: clickable ? SystemMouseCursors.click : MouseCursor.defer,
      onHover: widget.followPointer && !reduce
          ? (ev) {
              final w = widget.size <= 0 ? 1.0 : widget.size;
              _targetX = ((ev.localPosition.dx / w) * 2.0 - 1.0).clamp(-1.0, 1.0);
              _targetY = (1.0 - (ev.localPosition.dy / w) * 2.0).clamp(-1.0, 1.0);
            }
          : null,
      onExit: widget.followPointer
          ? (_) {
              _targetX = 0.0;
              _targetY = 0.0;
            }
          : null,
      child: GestureDetector(
        onTapDown: clickable ? (_) => setState(() => _pressed = true) : null,
        onTapUp: clickable ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: clickable ? () => setState(() => _pressed = false) : null,
        onTap: widget.onTap,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // React Bits `.signal-orb__glow` active in listening state
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(widget.size * 0.14),
                  child: AnimatedOpacity(
                    opacity: widget.phase == EchoOrbPhase.listening ? 1.0 : 0.0,
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 500),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: widget.highlight.withValues(alpha: 0.72),
                            blurRadius: widget.size * 0.18,
                            spreadRadius: widget.size * 0.02,
                            offset: Offset(0, -widget.size * 0.04),
                          ),
                          BoxShadow(
                            color: widget.color.withValues(alpha: 0.78),
                            blurRadius: widget.size * 0.22,
                            spreadRadius: widget.size * 0.03,
                            offset: Offset(0, widget.size * 0.04),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedScale(
                scale: _pressed && clickable && !reduce ? 0.94 : 1.0,
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                curve: const Cubic(0.2, 0.8, 0.2, 1.0),
                child: CustomPaint(
                  size: Size.square(widget.size),
                  painter: _shader != null
                      ? _SignalOrbShaderPainter(
                          shader: _shader!,
                          time: _time,
                          tint: widget.color,
                          light: widget.highlight,
                          cursorX: _cursorX,
                          cursorY: _cursorY,
                          energy: _energy,
                          listening: _listening,
                          thinking: _thinking,
                          speaking: _speaking,
                          intensity: widget.intensity,
                        )
                      : _SignalOrbFallbackPainter(
                          tint: widget.color,
                          light: widget.highlight,
                          phase: widget.phase,
                          energy: _energy,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      button: clickable,
      image: !clickable,
      label: widget.ariaLabel ?? 'Assistant ${widget.phase.name}',
      child: SizedBox(
        width: outerSize,
        height: outerSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (widget.showPulseRings && !reduce) ...[
              _PulseRing(
                size: outerSize,
                progress: _pulsePhase,
                color: widget.frameColor ?? widget.highlight,
              ),
              _PulseRing(
                size: outerSize + 14,
                progress: (_pulsePhase + 0.5) % 1.0,
                color: (widget.frameColor ?? widget.highlight).withValues(
                  alpha: 0.45,
                ),
              ),
            ],
            if (widget.showFrameRing)
              Container(
                width: widget.size + 22,
                height: widget.size + 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x0AD6EEFF),
                  border: Border.all(
                    color: (widget.frameColor ?? widget.highlight).withValues(
                      alpha: 0.58,
                    ),
                    width: 1.5,
                  ),
                ),
              ),
            orbBody,
          ],
        ),
      ),
    );
  }
}

class _PulseRing extends StatelessWidget {
  const _PulseRing({
    required this.size,
    required this.progress,
    required this.color,
  });

  final double size;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final eased = Curves.easeOut.transform(progress);
    final scale = 0.86 + 0.42 * eased;
    final opacity = (1.0 - eased) * 0.65;
    return Transform.scale(
      scale: scale,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: opacity),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

class _SignalOrbShaderPainter extends CustomPainter {
  const _SignalOrbShaderPainter({
    required this.shader,
    required this.time,
    required this.tint,
    required this.light,
    required this.cursorX,
    required this.cursorY,
    required this.energy,
    required this.listening,
    required this.thinking,
    required this.speaking,
    required this.intensity,
  });

  final ui.FragmentShader shader;
  final double time;
  final Color tint;
  final Color light;
  final double cursorX;
  final double cursorY;
  final double energy;
  final double listening;
  final double thinking;
  final double speaking;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, time)
      ..setFloat(1, size.width)
      ..setFloat(2, size.height)
      ..setFloat(3, tint.r)
      ..setFloat(4, tint.g)
      ..setFloat(5, tint.b)
      ..setFloat(6, light.r)
      ..setFloat(7, light.g)
      ..setFloat(8, light.b)
      ..setFloat(9, cursorX)
      ..setFloat(10, cursorY)
      ..setFloat(11, energy)
      ..setFloat(12, listening)
      ..setFloat(13, thinking)
      ..setFloat(14, speaking)
      ..setFloat(15, intensity);

    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _SignalOrbShaderPainter oldDelegate) =>
      oldDelegate.time != time ||
      oldDelegate.tint != tint ||
      oldDelegate.light != light ||
      oldDelegate.cursorX != cursorX ||
      oldDelegate.cursorY != cursorY ||
      oldDelegate.energy != energy ||
      oldDelegate.listening != listening ||
      oldDelegate.thinking != thinking ||
      oldDelegate.speaking != speaking ||
      oldDelegate.intensity != intensity;
}

/// Matches the React Bits CSS fallback gradient:
/// `radial-gradient(closest-side, var(--so-high) 13%, var(--so-low) 84%, transparent 85%)`.
class _SignalOrbFallbackPainter extends CustomPainter {
  const _SignalOrbFallbackPainter({
    required this.tint,
    required this.light,
    required this.phase,
    required this.energy,
  });

  final Color tint;
  final Color light;
  final EchoOrbPhase phase;
  final double energy;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.425;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [light, tint],
          stops: const [0.15, 0.99],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
  }

  @override
  bool shouldRepaint(covariant _SignalOrbFallbackPainter oldDelegate) =>
      oldDelegate.tint != tint ||
      oldDelegate.light != light ||
      oldDelegate.phase != phase ||
      oldDelegate.energy != energy;
}
