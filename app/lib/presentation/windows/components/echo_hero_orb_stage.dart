import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';
import 'echo_signal_orb.dart';

/// Web hero-inspired orb stage reused across Home and Voice sections:
/// atmospheric radial halo, drop shadow, continuous 2.8s breathing float
/// (`y: 0 ↔ -10`, `scale: 1.0 ↔ 1.028`), and damped pointer parallax.
class EchoHeroOrbStage extends StatefulWidget {
  const EchoHeroOrbStage({
    super.key,
    required this.size,
    this.phase = EchoOrbPhase.listening,
    this.level,
    this.color = heroColor,
    this.highlight = heroHighlight,
    this.speed = 2.2,
    this.intensity = 1.0,
    this.sensitivity = 1.85,
    this.showFrameRing = false,
    this.frameColor = EchoWindowsColors.accent,
    this.pointerOffset,
    this.glowOpacity = 1.0,
    this.ariaLabel,
  });

  /// Exact web `HeroSection.tsx` listening colors (`ECHO_ORB_COLORS.listening`).
  static const Color heroColor = Color(0xFF158AE8);
  static const Color heroHighlight = Color(0xFFC4EBFF);

  final double size;
  final EchoOrbPhase phase;
  final double? level;
  final Color color;
  final Color highlight;
  final double speed;
  final double intensity;
  final double sensitivity;
  final bool showFrameRing;
  final Color frameColor;

  /// Optional externally-driven pointer parallax offset (e.g. tracking over a
  /// wider Hero card). When null, tracks hover directly over the orb stage.
  final Offset? pointerOffset;

  /// Scales the ambient radial halo behind the orb (`0.0..1.0`).
  final double glowOpacity;
  final String? ariaLabel;

  @override
  State<EchoHeroOrbStage> createState() => _EchoHeroOrbStageState();
}

class _EchoHeroOrbStageState extends State<EchoHeroOrbStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;
  Offset _localPointer = Offset.zero;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (EchoWindowsMotion.reduceMotion(context)) {
      _floatController.stop();
      _floatController.value = 0.0;
    } else if (!_floatController.isAnimating) {
      _floatController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    final stageSize = widget.size + 44;
    final effectiveOffset = reduce
        ? Offset.zero
        : (widget.pointerOffset ?? _localPointer);

    final glowScale = widget.glowOpacity.clamp(0.0, 1.0);
    final glowColor = widget.highlight.withValues(alpha: 0.34 * glowScale);

    final stage = SizedBox(
      width: stageSize,
      height: stageSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft ambient halo behind orb (.hero-parallax-glow)
          IgnorePointer(
            child: Container(
              width: stageSize,
              height: stageSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    glowColor,
                    widget.color.withValues(alpha: 0.14 * glowScale),
                    widget.color.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.45, 0.78],
                ),
              ),
            ),
          ),
          // Pointer parallax wrapper (.hero-orb-pointer)
          TweenAnimationBuilder<Offset>(
            tween: Tween(begin: Offset.zero, end: effectiveOffset),
            duration: reduce ? Duration.zero : const Duration(milliseconds: 280),
            curve: EchoWindowsMotion.easeOut,
            builder: (context, offset, child) {
              return Transform.translate(offset: offset, child: child);
            },
            // Breathing float wrapper (.hero-orb-float: y -10, scale 1.028)
            child: AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) {
                final t = reduce
                    ? 0.0
                    : Curves.easeInOutSine.transform(_floatController.value);
                final y = -10.0 * t;
                final scale = 1.0 + 0.028 * t;
                return Transform.translate(
                  offset: Offset(0, y),
                  child: Transform.scale(scale: scale, child: child),
                );
              },
              // Elevated drop shadow (.hero-orb-pure)
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x61041222), // rgba(4, 18, 34, 0.38)
                      blurRadius: 56,
                      offset: Offset(0, 28),
                      spreadRadius: -14,
                    ),
                  ],
                ),
                child: EchoSignalOrb(
                  phase: widget.phase,
                  level: widget.level,
                  size: widget.size,
                  speed: widget.speed,
                  intensity: widget.intensity,
                  sensitivity: widget.sensitivity,
                  color: widget.color,
                  highlight: widget.highlight,
                  showFrameRing: widget.showFrameRing,
                  frameColor: widget.frameColor,
                  ariaLabel: widget.ariaLabel,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.pointerOffset != null || reduce) return stage;

    return MouseRegion(
      onHover: (ev) {
        final nx = (ev.localPosition.dx / stageSize - 0.5).clamp(-0.5, 0.5);
        final ny = (ev.localPosition.dy / stageSize - 0.5).clamp(-0.5, 0.5);
        setState(() => _localPointer = Offset(nx * 20.0, ny * 14.0));
      },
      onExit: (_) => setState(() => _localPointer = Offset.zero),
      child: stage,
    );
  }
}
