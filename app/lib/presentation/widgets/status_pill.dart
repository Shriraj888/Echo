import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Semantic tones for Echo status indicators.
enum StatusTone { sky, aqua, coral, muted }

/// Borderless soft tonal status indicator with live dot or compact icon.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.tone = StatusTone.sky,
    this.showDot = false,
  });

  final String label;
  final IconData icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final StatusTone tone;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final (defaultBg, defaultFg) = switch (tone) {
      StatusTone.sky => (EchoPalette.accentSoft, EchoPalette.accentText),
      StatusTone.aqua => (EchoPalette.aquaSoft, EchoPalette.aquaText),
      StatusTone.coral => (EchoPalette.coralSoft, EchoPalette.coralText),
      StatusTone.muted => (EchoPalette.glassBgSoft, EchoPalette.ink60),
    };

    final fg = foregroundColor ?? defaultFg;
    final bg = backgroundColor ?? defaultBg;

    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showDot)
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fg,
                ),
              )
            else
              Icon(icon, size: 13.5, color: fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: EchoPalette.displayFamily,
                  color: fg,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.05,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
