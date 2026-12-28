import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

enum EchoCardVariant {
  glass,
  glassDeep,
  glassAccent,
  mist,
  bento,
  bentoInset,
}

/// Warm translucent taupe-glass bento surface containers with crisp specular
/// top highlights and large rounded corners matching the dashboard reference.
class EchoGlassCard extends StatelessWidget {
  const EchoGlassCard({
    super.key,
    required this.child,
    this.variant = EchoCardVariant.glass,
    this.padding = const EdgeInsets.all(20),
    this.radius,
    this.borderColor,
    this.blur = false,
  });

  final Widget child;
  final EchoCardVariant variant;
  final EdgeInsetsGeometry padding;
  final double? radius;
  final Color? borderColor;

  /// Enable `BackdropFilter` for hero/floating cards. Kept false by default
  /// inside dense scroll views to avoid Windows GPU overdraw stalls.
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = radius ??
        switch (variant) {
          EchoCardVariant.bento => 26.0,
          EchoCardVariant.glassDeep => 28.0,
          EchoCardVariant.bentoInset => 18.0,
          EchoCardVariant.mist => 22.0,
          _ => 22.0,
        };

    final (fill, defaultBorder, highlight) = switch (variant) {
      EchoCardVariant.glass => (
        EchoWindowsColors.glassBg,
        EchoWindowsColors.glassBorder,
        EchoWindowsColors.glassHighlight,
      ),
      EchoCardVariant.glassDeep => (
        EchoWindowsColors.glassBgDeep,
        EchoWindowsColors.glassBorderStrong,
        EchoWindowsColors.glassHighlight,
      ),
      EchoCardVariant.glassAccent => (
        EchoWindowsColors.glassAccentBg,
        EchoWindowsColors.accentLine,
        const Color(0x38C0E4FF),
      ),
      EchoCardVariant.mist => (
        EchoWindowsColors.mistCardBg,
        EchoWindowsColors.mistCardBorder,
        const Color(0x2EECF8FF),
      ),
      EchoCardVariant.bento => (
        EchoWindowsColors.surfaceBento,
        EchoWindowsColors.glassBorder,
        EchoWindowsColors.glassHighlight,
      ),
      EchoCardVariant.bentoInset => (
        EchoWindowsColors.surfaceInset,
        EchoWindowsColors.ink08,
        Colors.transparent,
      ),
    };

    final borderRadius = BorderRadius.circular(effectiveRadius);

    final useSheen =
        variant == EchoCardVariant.bento ||
        variant == EchoCardVariant.glassDeep ||
        variant == EchoCardVariant.glass;

    Widget content = Container(
      decoration: BoxDecoration(
        color: useSheen ? null : fill,
        gradient: useSheen
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(const Color(0x1FF0F8FF), fill),
                  fill,
                  Color.alphaBlend(const Color(0x1A04101C), fill),
                ],
                stops: const [0.0, 0.48, 1.0],
              )
            : null,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? defaultBorder),
        boxShadow:
            (variant == EchoCardVariant.bento ||
                variant == EchoCardVariant.glassDeep)
            ? const [
                BoxShadow(
                  color: Color(0x3304101C),
                  blurRadius: 30,
                  offset: Offset(0, 12),
                  spreadRadius: -10,
                ),
              ]
            : null,
      ),
      child: Stack(
        children: [
          if (highlight != Colors.transparent)
            Positioned(
              left: effectiveRadius * 0.55,
              right: effectiveRadius * 0.55,
              top: 0,
              child: IgnorePointer(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        highlight.withValues(alpha: 0),
                        highlight,
                        highlight.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Material(
            type: MaterialType.transparency,
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );

    if (blur) {
      content = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: content,
        ),
      );
    }

    return content;
  }
}
