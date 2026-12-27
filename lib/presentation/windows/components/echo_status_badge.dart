import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

enum EchoBadgeTone { cerulean, aqua, coral, muted, ink, mist }

/// Accessible capsule badge combining optional live dot/icon + label so state
/// is never communicated by color alone.
class EchoStatusBadge extends StatelessWidget {
  const EchoStatusBadge({
    super.key,
    required this.label,
    this.icon,
    this.tone = EchoBadgeTone.muted,
    this.showLiveDot = false,
    this.pulse = false,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final EchoBadgeTone tone;
  final bool showLiveDot;
  final bool pulse;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (tone) {
      EchoBadgeTone.cerulean => (
        EchoWindowsColors.accentSoft,
        EchoWindowsColors.accentText,
        EchoWindowsColors.accentLine,
      ),
      EchoBadgeTone.aqua => (
        EchoWindowsColors.aquaSoft,
        EchoWindowsColors.aquaText,
        EchoWindowsColors.aquaLine,
      ),
      EchoBadgeTone.coral => (
        EchoWindowsColors.coralSoft,
        EchoWindowsColors.coralText,
        EchoWindowsColors.coralLine,
      ),
      EchoBadgeTone.muted => (
        const Color(0x14D6EEFF),
        EchoWindowsColors.ink90,
        EchoWindowsColors.ink12,
      ),
      EchoBadgeTone.ink => (
        EchoWindowsColors.charcoal,
        EchoWindowsColors.btnInk,
        Colors.transparent,
      ),
      EchoBadgeTone.mist => (
        const Color(0x1F071926),
        EchoWindowsColors.creamInk,
        const Color(0x2E071926),
      ),
    };

    return Semantics(
      label: label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showLiveDot) ...[
              _PulsingDot(color: fg, pulse: pulse),
              const SizedBox(width: 6),
            ] else if (icon != null) ...[
              Icon(icon, size: compact ? 12 : 13.5, color: fg),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EchoWindowsTypography.uiLabel(
                size: compact ? 11 : 12,
                color: fg,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot({required this.color, required this.pulse});

  final Color color;
  final bool pulse;

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _PulsingDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pulse != widget.pulse) _sync();
  }

  void _sync() {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    if (widget.pulse && !reduce) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        final opacity = 0.4 + 0.6 * t;
        final scale = 0.8 + 0.2 * t;
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: opacity),
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}
