import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Semantic tones for Echo status indicators.
enum StatusTone { sky, aqua, coral, muted }

/// Minimal status indicator matching Echo's quiet tone-text + live dot styling.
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
    final (defaultBg, defaultBorder, defaultFg) = switch (tone) {
      StatusTone.sky => (
        EchoPalette.accentSoft,
        EchoPalette.accentLine,
        EchoPalette.accentText,
      ),
      StatusTone.aqua => (
        EchoPalette.aquaSoft,
        EchoPalette.aquaLine,
        EchoPalette.aquaText,
      ),
      StatusTone.coral => (
        EchoPalette.coralSoft,
        EchoPalette.coralLine,
        EchoPalette.coralText,
      ),
      StatusTone.muted => (
        EchoPalette.glassBgSoft,
        EchoPalette.ink12,
        EchoPalette.ink60,
      ),
    };

    final fg = foregroundColor ?? defaultFg;
    final bg = backgroundColor ?? defaultBg;
    final border = backgroundColor != null
        ? fg.withValues(alpha: 0.24)
        : defaultBorder;

    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
          border: Border.all(color: border, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showDot)
              Container(
                width: 6.5,
                height: 6.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fg,
                ),
              )
            else
              Icon(icon, size: 14, color: fg),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
