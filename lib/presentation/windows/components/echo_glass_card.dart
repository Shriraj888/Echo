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

/// Adaptive smoked-glass, mist, and bento surface containers matching
/// `E:\Echo\extension` and `E:\Echo\web`.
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

  /// Enable `BackdropFilter` for floating/hero cards. Kept false by default
  /// inside dense scroll views to avoid Windows GPU overdraw stalls.
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = radius ??
        switch (variant) {
          EchoCardVariant.bento => 24.0,
          EchoCardVariant.bentoInset => 16.0,
          _ => 18.0,
        };

    final (fill, defaultBorder, highlight) = switch (variant) {
      EchoCardVariant.glass => (
        EchoWindowsColors.glassBg,
        EchoWindowsColors.glassBorder,
        EchoWindowsColors.glassHighlight,
      ),
      EchoCardVariant.glassDeep => (
        EchoWindowsColors.glassBgDeep,
        EchoWindowsColors.glassBorder,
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
        const Color(0x8FF8FCFF),
      ),
      EchoCardVariant.bento => (
        EchoWindowsColors.surfaceBento,
        EchoWindowsColors.glassBorder,
        EchoWindowsColors.glassHighlight,
      ),
      EchoCardVariant.bentoInset => (
        EchoWindowsColors.surfaceInset,
        EchoWindowsColors.ink12,
        Colors.transparent,
      ),
    };

    final borderRadius = BorderRadius.circular(effectiveRadius);

    Widget content = Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? defaultBorder),
        boxShadow: variant == EchoCardVariant.bento
            ? const [
                BoxShadow(
                  color: Color(0x47000000),
                  blurRadius: 28,
                  offset: Offset(0, 10),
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
