import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Semantic glass surface tones aligned with Echo's horizon palette.
enum SectionCardTone { standard, deep, accent, aqua, coral, mist }

/// Smoked midnight-glass surface container used across Echo screens.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.tone = SectionCardTone.standard,
    this.borderRadius = EchoPalette.radiusCard,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final SectionCardTone tone;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final (fill, border, topHighlight) = switch (tone) {
      SectionCardTone.standard => (
        EchoPalette.glassBg,
        EchoPalette.glassBorder,
        EchoPalette.glassHighlight,
      ),
      SectionCardTone.deep => (
        EchoPalette.glassBgDeep,
        EchoPalette.glassBorderStrong,
        EchoPalette.glassHighlight,
      ),
      SectionCardTone.accent => (
        const Color(0x80083056),
        EchoPalette.accentLine,
        const Color(0x38C0E4FF),
      ),
      SectionCardTone.aqua => (
        const Color(0x73082F32),
        EchoPalette.aquaLine,
        const Color(0x33A6EBE4),
      ),
      SectionCardTone.coral => (
        const Color(0x8036110C),
        EchoPalette.coralLine,
        const Color(0x2EFFB4A4),
      ),
      SectionCardTone.mist => (
        EchoPalette.mistBg,
        EchoPalette.mistBorder,
        const Color(0xB8FCFEFF),
      ),
    };

    final effectiveFill = color ?? fill;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3300060E),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: effectiveFill,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: DecoratedBox(
          decoration: BoxDecoration(
            // Subtle top inner glass specular highlight matching `--glass-highlight`
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.06, 1.0],
              colors: [
                topHighlight.withValues(alpha: topHighlight.a * 0.55),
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
