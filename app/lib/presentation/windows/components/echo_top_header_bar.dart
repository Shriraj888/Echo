import 'package:material_ui/material_ui.dart';

import '../../state/app_controller.dart';
import '../theme/echo_windows_theme.dart';

/// Clean minimal top header matching the reference dashboard ("Channel Analytics"
/// on the left + bridge indicator, quick focus trigger, and voice avatar right).
class EchoTopHeaderBar extends StatelessWidget {
  const EchoTopHeaderBar({
    super.key,
    required this.title,
    required this.app,
    required this.onQuickFocus,
    required this.onOpenVoice,
    required this.onOpenSettings,
  });

  final String title;
  final AppController app;
  final VoidCallback onQuickFocus;
  final VoidCallback onOpenVoice;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final bridgeConnected = app.isWindowsExtensionConnected;
    final voiceName = app.settings.voiceProfile.displayName.trim();
    final voiceInitial = voiceName.isNotEmpty
        ? voiceName.characters.first.toUpperCase()
        : 'E';

    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 18, 28, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EchoWindowsTypography.displayHeading(size: 27),
            ),
          ),
          // Chrome extension bridge / connection shortcut
          _HeaderIconButton(
            icon: bridgeConnected
                ? Icons.mark_email_read_outlined
                : Icons.cable_rounded,
            tooltip: bridgeConnected
                ? 'Chrome extension paired — Settings'
                : 'Chrome extension waiting — Pair in Settings',
            onTap: onOpenSettings,
          ),
          const SizedBox(width: 6),
          // Quick focus action shortcut
          _HeaderIconButton(
            icon: Icons.play_circle_outline_rounded,
            tooltip: 'Open Focus session',
            onTap: onQuickFocus,
          ),
          const SizedBox(width: 10),
          // Circular voice profile avatar (opens Voice Studio)
          Tooltip(
            message: 'Voice Studio — $voiceName',
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onOpenVoice,
                child: Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF10406C),
                        Color(0xFF061A2E),
                      ],
                    ),
                    border: Border.all(
                      color: EchoWindowsColors.accent.withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    voiceInitial,
                    style: EchoWindowsTypography.uiLabel(
                      size: 13.5,
                      color: EchoWindowsColors.accentText,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatefulWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_HeaderIconButton> createState() => _HeaderIconButtonState();
}

class _HeaderIconButtonState extends State<_HeaderIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: EchoWindowsMotion.fast,
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _hovered
                  ? EchoWindowsColors.glassBgHover
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(
              widget.icon,
              size: 20,
              color: _hovered
                  ? EchoWindowsColors.ink
                  : EchoWindowsColors.ink90,
            ),
          ),
        ),
      ),
    );
  }
}
