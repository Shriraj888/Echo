import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

enum EchoBadgeTone { cerulean, aqua, coral, muted, ink, mist }

/// Accessible capsule badge without decorative dots. Optional `showLiveDot`
/// and `pulse` parameters remain accepted for source compatibility.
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
        EchoWindowsColors.glassBgSoft,
        EchoWindowsColors.ink90,
        EchoWindowsColors.ink12,
      ),
      EchoBadgeTone.ink => (
        EchoWindowsColors.charcoal,
        EchoWindowsColors.btnInk,
        Colors.transparent,
      ),
      EchoBadgeTone.mist => (
        EchoWindowsColors.glassBgSoft,
        EchoWindowsColors.ink95,
        EchoWindowsColors.glassBorder,
      ),
    };

    return Semantics(
      label: label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 9 : 11,
          vertical: compact ? 3.5 : 5,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: compact ? 12 : 13.5, color: fg),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: EchoWindowsTypography.uiLabel(
                  size: compact ? 11 : 12,
                  color: fg,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
