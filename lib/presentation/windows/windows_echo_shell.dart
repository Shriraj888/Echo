import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../domain/models/session.dart';
import '../state/app_controller.dart';
import 'components/echo_brand_mark.dart';
import 'components/echo_celebration_view.dart';
import 'components/echo_horizon_background.dart';
import 'components/echo_status_badge.dart';
import 'screens/windows_focus_screen.dart';
import 'screens/windows_history_screen.dart';
import 'screens/windows_home_screen.dart';
import 'screens/windows_settings_screen.dart';
import 'screens/windows_voice_screen.dart';
import 'theme/echo_windows_theme.dart';

/// Windows desktop shell with a floating vertical smoked-glass navigation
/// rail on the left over `E:\Echo\extension`'s atmospheric horizon canvas.
class WindowsEchoShell extends StatelessWidget {
  const WindowsEchoShell({super.key});

  static const List<_NavEntry> _entries = [
    _NavEntry(
      EchoDestination.home,
      'Home',
      Icons.home_outlined,
      Icons.home_rounded,
      '1',
    ),
    _NavEntry(
      EchoDestination.focus,
      'Focus',
      Icons.center_focus_weak_outlined,
      Icons.center_focus_strong_rounded,
      '2',
    ),
    _NavEntry(
      EchoDestination.voice,
      'Voice',
      Icons.graphic_eq_outlined,
      Icons.graphic_eq_rounded,
      '3',
    ),
    _NavEntry(
      EchoDestination.history,
      'History',
      Icons.history_outlined,
      Icons.history_rounded,
      '4',
    ),
    _NavEntry(
      EchoDestination.settings,
      'Settings',
      Icons.settings_outlined,
      Icons.settings_rounded,
      '5',
    ),
  ];

  EchoHorizonTone _resolveTone(
    EchoDestination dest,
    SessionState sessionState,
    SessionRecap? lastRecap,
  ) {
    if (sessionState == SessionState.grace) return EchoHorizonTone.sea;
    if (sessionState == SessionState.closing) return EchoHorizonTone.coral;
    if (dest == EchoDestination.focus && !sessionState.isActive && lastRecap != null) {
      return computeEchoRecapPresentation(lastRecap).tone;
    }
    return EchoHorizonTone.sky;
  }

  (String label, EchoBadgeTone tone, bool showDot, bool pulse) _statusBadge(
    SessionState state,
    bool bridgeConnected,
  ) {
    return switch (state) {
      SessionState.watching => ('Watching', EchoBadgeTone.cerulean, true, true),
      SessionState.suspect => ('Checking drift', EchoBadgeTone.coral, true, true),
      SessionState.ringing => ('Incoming call', EchoBadgeTone.cerulean, true, true),
      SessionState.listening => ('Listening', EchoBadgeTone.cerulean, true, true),
      SessionState.judging => ('Evaluating', EchoBadgeTone.muted, true, true),
      SessionState.probing => ('Follow-up', EchoBadgeTone.cerulean, true, true),
      SessionState.grace => ('Grace period', EchoBadgeTone.aqua, true, false),
      SessionState.closing => ('Countdown', EchoBadgeTone.coral, true, true),
      SessionState.paused => ('Paused', EchoBadgeTone.aqua, true, false),
      SessionState.interrupted => ('Interrupted', EchoBadgeTone.coral, true, false),
      _ => (
        bridgeConnected ? 'Ready · paired' : 'Ready',
        bridgeConnected ? EchoBadgeTone.aqua : EchoBadgeTone.muted,
        false,
        false,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final appController = deps.appController;
    final sessionController = deps.sessionController;

    return ListenableBuilder(
      listenable: Listenable.merge([appController, sessionController]),
      builder: (context, _) {
        final dest = appController.destination;
        final sessionState = sessionController.state;
        final tone = _resolveTone(dest, sessionState, sessionController.lastRecap);
        final (statusLabel, statusTone, showDot, pulse) = _statusBadge(
          sessionState,
          appController.isWindowsExtensionConnected,
        );

        final page = switch (dest) {
          EchoDestination.home => const WindowsHomeScreen(),
          EchoDestination.focus => const WindowsFocusScreen(),
          EchoDestination.voice => const WindowsVoiceScreen(),
          EchoDestination.history => const WindowsHistoryScreen(),
          EchoDestination.settings => const WindowsSettingsScreen(),
        };

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.digit1, control: true): () =>
                appController.selectDestination(EchoDestination.home),
            const SingleActivator(LogicalKeyboardKey.digit2, control: true): () =>
                appController.selectDestination(EchoDestination.focus),
            const SingleActivator(LogicalKeyboardKey.digit3, control: true): () =>
                appController.selectDestination(EchoDestination.voice),
            const SingleActivator(LogicalKeyboardKey.digit4, control: true): () =>
                appController.selectDestination(EchoDestination.history),
            const SingleActivator(LogicalKeyboardKey.digit5, control: true): () =>
                appController.selectDestination(EchoDestination.settings),
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              backgroundColor: EchoWindowsColors.canvas,
              body: EchoHorizonBackground(
                tone: tone,
                child: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final sidebarWidth = constraints.maxWidth >= 1040
                          ? 220.0
                          : 196.0;
                      return Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 0, 14),
                            child: SizedBox(
                              width: sidebarWidth,
                              child: _FloatingSideNav(
                                entries: _entries,
                                selected: dest,
                                onSelect: appController.selectDestination,
                                statusLabel: statusLabel,
                                statusTone: statusTone,
                                showDot: showDot,
                                pulse: pulse,
                              ),
                            ),
                          ),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: EchoWindowsMotion.reduceMotion(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 220),
                              switchInCurve: EchoWindowsMotion.easeOut,
                              child: KeyedSubtree(
                                key: ValueKey(dest),
                                child: page,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FloatingSideNav extends StatelessWidget {
  const _FloatingSideNav({
    required this.entries,
    required this.selected,
    required this.onSelect,
    required this.statusLabel,
    required this.statusTone,
    required this.showDot,
    required this.pulse,
  });

  final List<_NavEntry> entries;
  final EchoDestination selected;
  final ValueChanged<EchoDestination> onSelect;
  final String statusLabel;
  final EchoBadgeTone statusTone;
  final bool showDot;
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: EchoWindowsColors.navScrolledBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x1CFFFFFF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x6B000000),
            blurRadius: 32,
            offset: Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                const EchoBrandMark(size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Echo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: EchoWindowsTypography.displayHeading(size: 20)
                        .copyWith(letterSpacing: -0.3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: EchoWindowsColors.ink08, height: 1),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final entry in entries) ...[
                    _SideNavItem(
                      entry: entry,
                      selected: entry.destination == selected,
                      onTap: () => onSelect(entry.destination),
                    ),
                    const SizedBox(height: 4),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Divider(color: EchoWindowsColors.ink08, height: 1),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: EchoStatusBadge(
                label: statusLabel,
                tone: statusTone,
                showLiveDot: showDot,
                pulse: pulse,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideNavItem extends StatefulWidget {
  const _SideNavItem({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final _NavEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SideNavItem> createState() => _SideNavItemState();
}

class _SideNavItemState extends State<_SideNavItem> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    final selected = widget.selected;
    final foreground = selected
        ? EchoWindowsColors.ink
        : (_hovered ? EchoWindowsColors.ink90 : EchoWindowsColors.ink60);
    final iconColor = selected
        ? EchoWindowsColors.accentText
        : (_hovered ? EchoWindowsColors.ink90 : EchoWindowsColors.ink60);

    return Semantics(
      selected: selected,
      button: true,
      label: '${widget.entry.label}, shortcut Ctrl+${widget.entry.shortcutKey}',
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: reduce ? Duration.zero : EchoWindowsMotion.fast,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0x1CFFFFFF)
                  : (_hovered ? const Color(0x0FFFFFFF) : Colors.transparent),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _focused
                    ? EchoWindowsColors.accent
                    : (selected
                          ? const Color(0x26D4ECFC)
                          : Colors.transparent),
              ),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: reduce ? Duration.zero : EchoWindowsMotion.fast,
                  width: 3,
                  height: selected ? 18 : 0,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? EchoWindowsColors.accent
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Icon(
                  selected ? widget.entry.selectedIcon : widget.entry.icon,
                  size: 19,
                  color: iconColor,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    widget.entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: EchoWindowsTypography.uiLabel(
                      size: 13.5,
                      color: foreground,
                    ).copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (_hovered || _focused)
                  Text(
                    'Ctrl+${widget.entry.shortcutKey}',
                    style: EchoWindowsTypography.monoText(
                      size: 10.5,
                      color: EchoWindowsColors.ink40,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _NavEntry {
  const _NavEntry(
    this.destination,
    this.label,
    this.icon,
    this.selectedIcon,
    this.shortcutKey,
  );

  final EchoDestination destination;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String shortcutKey;
}
