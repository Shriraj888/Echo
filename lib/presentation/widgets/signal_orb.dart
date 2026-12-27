import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Atmospheric phase states mirrored from
/// `extension-echo/extension/src/components/SignalOrb.tsx`.
enum SignalOrbPhase { idle, listening, thinking, speaking }

/// Preset palettes matching `ALIBI_ORB_COLORS` in `extension-echo`.
enum SignalOrbTone { sky, aqua, coral, subdued }

const Map<SignalOrbPhase, double> _kRates = {
  SignalOrbPhase.idle: 0.065,
  SignalOrbPhase.listening: 0.44,
  SignalOrbPhase.thinking: 0.82,
  SignalOrbPhase.speaking: 0.94,
};

/// Real GPU-accelerated 3D swirling orb ported 1:1 from
/// `extension-echo/extension/src/components/SignalOrb.tsx` via Flutter's
/// `FragmentProgram` (`shaders/signal_orb.frag`).
class EchoSignalOrb extends StatefulWidget {
  const EchoSignalOrb({
    super.key,
    this.phase = SignalOrbPhase.idle,
    this.tone = SignalOrbTone.sky,
    this.size = 112,
    this.showFrameRing = true,
    this.level,
    this.speed = 1.0,
    this.intensity = 1.0,
    this.sensitivity = 1.0,
    this.followPointer = true,
    this.paused = false,
    this.semanticLabel,
  });

  final SignalOrbPhase phase;
  final SignalOrbTone tone;
  final double size;
  final bool showFrameRing;
  final double? level;
  final double speed;
  final double intensity;
  final double sensitivity;
  final bool followPointer;
  final bool paused;
  final String? semanticLabel;

  @override
  State<EchoSignalOrb> createState() => _EchoSignalOrbState();
}

class _EchoSignalOrbState extends State<EchoSignalOrb>
    with SingleTickerProviderStateMixin {
  static Future<ui.FragmentProgram>? _programFuture;
  ui.FragmentProgram? _program;
  Ticker? _ticker;

  Duration? _lastElapsed;
  double _time = 1.4;
  double _velocity = _kRates[SignalOrbPhase.idle]!;
  double _listen = 0;
  double _think = 0;
  double _speak = 0;
  double _energy = 0;

  double _targetCursorX = 0;
  double _targetCursorY = 0;
  double _cursorX = 0;
  double _cursorY = 0;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.toString().contains('TestWidgetsFlutterBinding');

  (Color tint, Color light) _palette() => switch (widget.tone) {
    SignalOrbTone.sky => switch (widget.phase) {
      SignalOrbPhase.listening => (
        const Color(0xFF158AE8),
        const Color(0xFFC4EBFF),
      ),
      SignalOrbPhase.thinking => (
        const Color(0xFF1C5E91),
        const Color(0xFF99CBE8),
      ),
      SignalOrbPhase.speaking => (
        const Color(0xFF2D98EE),
        const Color(0xFFD4F1FF),
      ),
      SignalOrbPhase.idle => (
        const Color(0xFF097FE8),
        const Color(0xFFA8DCFF),
      ),
    },
    SignalOrbTone.aqua => (const Color(0xFF2D8F8B), const Color(0xFFB2EBE4)),
    SignalOrbTone.coral => (const Color(0xFFC94A34), const Color(0xFFFFB8AA)),
    SignalOrbTone.subdued => (const Color(0xFF4E6373), const Color(0xFFB8CAD6)),
  };

  Color _ringColor() => switch (widget.tone) {
    SignalOrbTone.sky => const Color(0x9E84CAFC),
    SignalOrbTone.aqua => const Color(0x9E8EDED6),
    SignalOrbTone.coral => const Color(0x9EFF8670),
    SignalOrbTone.subdued => const Color(0x47D6EEFF),
  };

  void _snapPhaseState() {
    _velocity = _kRates[widget.phase]!;
    _listen = widget.phase == SignalOrbPhase.listening ? 1.0 : 0.0;
    _think = widget.phase == SignalOrbPhase.thinking ? 1.0 : 0.0;
    _speak = widget.phase == SignalOrbPhase.speaking ? 1.0 : 0.0;
    final speech =
        0.16 + 0.68 * (_speak * math.sin(8 * _time) * math.sin(5.4 * _time + 0.72)).abs();
    final signal = widget.level ?? (_speak * speech + _listen * 0.28);
    _energy = (signal * widget.sensitivity).clamp(0.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
    _snapPhaseState();

    // Load compiled GPU shader once across all orb instances.
    _programFuture ??= ui.FragmentProgram.fromAsset('shaders/signal_orb.frag');
    _programFuture!.then(
      (program) {
        if (mounted) setState(() => _program = program);
      },
      onError: (_) {
        // Keep graceful fallback painter when shaders aren't available.
      },
    );

    if (!_isWidgetTest) {
      _ticker = createTicker(_onTick);
      if (!widget.paused) _ticker!.start();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant EchoSignalOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isWidgetTest &&
        (oldWidget.phase != widget.phase || oldWidget.level != widget.level)) {
      _snapPhaseState();
    }
    _syncTicker();
  }

  void _syncTicker() {
    final ticker = _ticker;
    if (ticker == null) return;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final shouldRun = !widget.paused && !reduced;
    if (shouldRun && !ticker.isActive) {
      _lastElapsed = null;
      ticker.start();
    } else if (!shouldRun && ticker.isActive) {
      ticker.stop();
      _lastElapsed = null;
      if (reduced) _snapPhaseState();
    }
  }

  void _onTick(Duration elapsed) {
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    final dt = prev == null
        ? 0.016
        : ((elapsed - prev).inMicroseconds / 1e6).clamp(0.0, 0.05);
    final k = 1 - math.exp(-dt * 7.5);

    final targetVel = _kRates[widget.phase]!;
    final targetListen = widget.phase == SignalOrbPhase.listening ? 1.0 : 0.0;
    final targetThink = widget.phase == SignalOrbPhase.thinking ? 1.0 : 0.0;
    final targetSpeak = widget.phase == SignalOrbPhase.speaking ? 1.0 : 0.0;

    _velocity += (targetVel - _velocity) * k;
    _listen += (targetListen - _listen) * k;
    _think += (targetThink - _think) * k;
    _speak += (targetSpeak - _speak) * k;

    final speech =
        0.16 + 0.68 * (math.sin(8 * _time) * math.sin(5.4 * _time + 0.72)).abs();
    final signal =
        widget.level ??
        (_speak * speech + _listen * (0.24 + 0.15 * math.sin(_time * 5)));
    final amplitude = (signal * widget.sensitivity).clamp(0.0, 1.0);
    _energy += (amplitude - _energy) * (1 - math.exp(-dt * 16));
    _time += dt * _velocity * widget.speed;

    final tx = widget.followPointer ? _targetCursorX : 0.0;
    final ty = widget.followPointer ? _targetCursorY : 0.0;
    _cursorX += (tx - _cursorX) * k;
    _cursorY += (ty - _cursorY) * k;

    if (mounted) setState(() {});
  }

  void _updatePointer(Offset localPos, double size) {
    if (!widget.followPointer || size <= 0) return;
    _targetCursorX = ((localPos.dx / size) * 2 - 1).clamp(-1.0, 1.0);
    _targetCursorY = (1 - (localPos.dy / size) * 2).clamp(-1.0, 1.0);
  }

  void _clearPointer() {
    _targetCursorX = 0;
    _targetCursorY = 0;
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (tint, light) = _palette();
    final ringColor = _ringColor();
    final orbDiameter = widget.size * (widget.showFrameRing ? 0.78 : 1.0);

    return Semantics(
      image: true,
      label: widget.semanticLabel ?? 'Assistant ${widget.phase.name}',
      child: MouseRegion(
        onHover: (e) => _updatePointer(e.localPosition, widget.size),
        onExit: (_) => _clearPointer(),
        child: Listener(
          onPointerMove: (e) => _updatePointer(e.localPosition, widget.size),
          onPointerUp: (_) => _clearPointer(),
          onPointerCancel: (_) => _clearPointer(),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Listening atmospheric glow matching SignalOrb.css `.signal-orb__glow`
                if (widget.phase == SignalOrbPhase.listening)
                  IgnorePointer(
                    child: Container(
                      width: orbDiameter * 0.84,
                      height: orbDiameter * 0.84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: light.withValues(alpha: 0.42),
                            blurRadius: widget.size * 0.22,
                            spreadRadius: widget.size * 0.02,
                            offset: Offset(0, -widget.size * 0.04),
                          ),
                          BoxShadow(
                            color: tint.withValues(alpha: 0.48),
                            blurRadius: widget.size * 0.26,
                            spreadRadius: widget.size * 0.03,
                            offset: Offset(0, widget.size * 0.04),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (widget.showFrameRing) ...[
                  IgnorePointer(
                    child: Container(
                      width: widget.size,
                      height: widget.size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: ringColor.withValues(alpha: 0.26),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: Container(
                      width: widget.size * 0.90,
                      height: widget.size * 0.90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x0AD6EEFF),
                        border: Border.all(
                          color: ringColor.withValues(alpha: 0.52),
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
                RepaintBoundary(
                  child: ClipOval(
                    child: CustomPaint(
                      size: Size.square(orbDiameter),
                      isComplex: true,
                      willChange: true,
                      painter: _program != null
                          ? _SignalOrbShaderPainter(
                              program: _program!,
                              time: _time,
                              tint: tint,
                              light: light,
                              cursorX: _cursorX,
                              cursorY: _cursorY,
                              energy: _energy,
                              listen: _listen,
                              think: _think,
                              speak: _speak,
                              intensity: widget.intensity,
                            )
                          : _FallbackOrbPainter(tint: tint, light: light),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SignalOrbShaderPainter extends CustomPainter {
  const _SignalOrbShaderPainter({
    required this.program,
    required this.time,
    required this.tint,
    required this.light,
    required this.cursorX,
    required this.cursorY,
    required this.energy,
    required this.listen,
    required this.think,
    required this.speak,
    required this.intensity,
  });

  final ui.FragmentProgram program;
  final double time;
  final Color tint;
  final Color light;
  final double cursorX;
  final double cursorY;
  final double energy;
  final double listen;
  final double think;
  final double speak;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final shader = program.fragmentShader();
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
      ..setFloat(12, listen)
      ..setFloat(13, think)
      ..setFloat(14, speak)
      ..setFloat(15, intensity);

    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _SignalOrbShaderPainter old) =>
      old.time != time ||
      old.tint != tint ||
      old.light != light ||
      old.cursorX != cursorX ||
      old.cursorY != cursorY ||
      old.energy != energy ||
      old.listen != listen ||
      old.think != think ||
      old.speak != speak ||
      old.intensity != intensity;
}

class _FallbackOrbPainter extends CustomPainter {
  const _FallbackOrbPainter({required this.tint, required this.light});

  final Color tint;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide * 0.42;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.36),
          colors: [light, tint, tint.withValues(alpha: 0.45)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _FallbackOrbPainter old) =>
      old.tint != tint || old.light != light;
}
