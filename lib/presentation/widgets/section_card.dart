import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Semantic glass surface tones aligned with Echo's horizon palette.
/// Uses borderless tonal layering instead of harsh wireframe outlines.
enum SectionCardTone { standard, deep, accent, aqua, coral, mist }

/// Sculptural, borderless smoked-glass surface container used across Echo.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.tone = SectionCardTone.standard,
    this.borderRadius = EchoPalette.radiusCard,
    this.showBorder = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final SectionCardTone tone;
  final double borderRadius;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final (fill, subtleEdge, topHighlight) = switch (tone) {
      SectionCardTone.standard => (
        EchoPalette.glassBg,
        EchoPalette.ink08,
        EchoPalette.glassHighlight,
      ),
      SectionCardTone.deep => (
        EchoPalette.glassBgDeep,
        EchoPalette.glassBorder,
        EchoPalette.glassHighlight,
      ),
      SectionCardTone.accent => (
        const Color(0x7A092B4B),
        EchoPalette.accentLine.withValues(alpha: 0.25),
        const Color(0x2EC0E4FF),
      ),
      SectionCardTone.aqua => (
        const Color(0x73082B2E),
        EchoPalette.aquaLine.withValues(alpha: 0.25),
        const Color(0x2EA6EBE4),
      ),
      SectionCardTone.coral => (
        const Color(0x7A32100B),
        EchoPalette.coralLine.withValues(alpha: 0.28),
        const Color(0x26FFB4A4),
      ),
      SectionCardTone.mist => (
        EchoPalette.mistCard,
        Colors.transparent,
        const Color(0xA6FFFFFF),
      ),
    };

    final effectiveFill = color ?? fill;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: showBorder
            ? Border.all(color: subtleEdge, width: 0.8)
            : (subtleEdge == Colors.transparent
                  ? null
                  : Border.all(color: subtleEdge, width: 0.5)),
        boxShadow: effectiveFill.a >= 0.4
            ? const [
                BoxShadow(
                  color: Color(0x2400050B),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: Material(
        color: effectiveFill,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.08, 1.0],
              colors: [
                topHighlight.withValues(alpha: topHighlight.a * 0.45),
                Colors.transparent,
                Colors.transparent,
              ],
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
