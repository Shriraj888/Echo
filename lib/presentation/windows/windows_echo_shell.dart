import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../domain/models/session.dart';
import '../state/app_controller.dart';
import 'components/echo_brand_mark.dart';
import 'components/echo_celebration_view.dart';
import 'components/echo_horizon_background.dart';
import 'components/echo_top_header_bar.dart';
import 'screens/windows_focus_screen.dart';
import 'screens/windows_history_screen.dart';
import 'screens/windows_home_screen.dart';
import 'screens/windows_settings_screen.dart';
import 'screens/windows_voice_screen.dart';
import 'theme/echo_windows_theme.dart';

/// Windows desktop shell featuring a slim 70px floating obsidian icon rail
/// on the left, a clean bold top header bar, and warm matte taupe-glass content
/// over [EchoHorizonBackground].
class WindowsEchoShell extends StatelessWidget {
  const WindowsEchoShell({super.key});

  static const List<_NavEntry> _primaryEntries = [
    _NavEntry(
      EchoDestination.home,
      'Home',
      Icons.insert_chart_outlined_rounded,
      Icons.insert_chart_rounded,
      '1',
    ),
    _NavEntry(
      EchoDestination.focus,
      'Focus',
      Icons.article_outlined,
      Icons.article_rounded,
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
      Icons.insights_outlined,
      Icons.insights_rounded,
      '4',
    ),
  ];

  static const _NavEntry _settingsEntry = _NavEntry(
    EchoDestination.settings,
    'Settings',
    Icons.settings_outlined,
    Icons.settings_rounded,
    '5',
  );

  EchoHorizonTone _resolveTone(
    EchoDestination dest,
    SessionState sessionState,
    SessionRecap? lastRecap,
  ) {
    if (sessionState == SessionState.grace) return EchoHorizonTone.sea;
    if (sessionState == SessionState.closing) return EchoHorizonTone.coral;
    if (dest == EchoDestination.focus &&
        !sessionState.isActive &&
        lastRecap != null) {
      return computeEchoRecapPresentation(lastRecap).tone;
    }
    return EchoHorizonTone.sky;
  }

  String _pageTitle(EchoDestination dest) => switch (dest) {
    EchoDestination.home => 'Focus Analytics',
    EchoDestination.focus => 'Focus Session',
    EchoDestination.voice => 'Voice Studio',
    EchoDestination.history => 'Session History',
    EchoDestination.settings => 'Settings & Privacy',
  };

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
        final tone = _resolveTone(
          dest,
          sessionState,
          sessionController.lastRecap,
        );

        final hasAlert =
            appController.lastInterventionBanner != null ||
            sessionState == SessionState.suspect ||
            sessionState == SessionState.closing ||
            sessionState == SessionState.interrupted ||
            (appController.settings.useLiveBackend &&
                appController.backendError != null);

        final page = switch (dest) {
          EchoDestination.home => const WindowsHomeScreen(),
          EchoDestination.focus => const WindowsFocusScreen(),
          EchoDestination.voice => const WindowsVoiceScreen(),
          EchoDestination.history => const WindowsHistoryScreen(),
          EchoDestination.settings => const WindowsSettingsScreen(),
        };

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.digit1, control: true):
                () => appController.selectDestination(EchoDestination.home),
            const SingleActivator(LogicalKeyboardKey.digit2, control: true):
                () => appController.selectDestination(EchoDestination.focus),
            const SingleActivator(LogicalKeyboardKey.digit3, control: true):
                () => appController.selectDestination(EchoDestination.voice),
            const SingleActivator(LogicalKeyboardKey.digit4, control: true):
                () => appController.selectDestination(EchoDestination.history),
            const SingleActivator(LogicalKeyboardKey.digit5, control: true):
                () => appController.selectDestination(EchoDestination.settings),
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              backgroundColor: EchoWindowsColors.canvas,
              body: EchoHorizonBackground(
                tone: tone,
                child: SafeArea(
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
                        child: _SlimObsidianRail(
                          primaryEntries: _primaryEntries,
                          settingsEntry: _settingsEntry,
                          selected: dest,
                          hasAlert: hasAlert,
                          alertTooltip: hasAlert
                              ? (appController.lastInterventionBanner ??
                                    appController.backendError ??
                                    'Session status: ${sessionState.displayLabel}')
                              : 'No active alerts — ${sessionState.displayLabel}',
                          onSelect: appController.selectDestination,
                          onBellTap: () {
                            if (appController.lastInterventionBanner != null) {
                              appController.selectDestination(
                                EchoDestination.home,
                              );
                            } else if (sessionState.isActive) {
                              appController.selectDestination(
                                EchoDestination.focus,
                              );
                            } else if (appController.backendError != null) {
                              appController.selectDestination(
                                EchoDestination.settings,
                              );
                            } else {
                              appController.selectDestination(
                                EchoDestination.home,
                              );
                            }
                          },
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            EchoTopHeaderBar(
                              title: _pageTitle(dest),
                              app: appController,
                              onQuickFocus: () =>
                                  appController.selectDestination(
                                    EchoDestination.focus,
                                  ),
                              onOpenVoice: () =>
                                  appController.selectDestination(
                                    EchoDestination.voice,
                                  ),
                              onOpenSettings: () =>
                                  appController.selectDestination(
                                    EchoDestination.settings,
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
                        ),
                      ),
                    ],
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

class _SlimObsidianRail extends StatelessWidget {
  const _SlimObsidianRail({
    required this.primaryEntries,
    required this.settingsEntry,
    required this.selected,
    required this.hasAlert,
    required this.alertTooltip,
    required this.onSelect,
    required this.onBellTap,
  });

  final List<_NavEntry> primaryEntries;
  final _NavEntry settingsEntry;
  final EchoDestination selected;
  final bool hasAlert;
  final String alertTooltip;
  final ValueChanged<EchoDestination> onSelect;
  final VoidCallback onBellTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      decoration: BoxDecoration(
        color: EchoWindowsColors.railBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: EchoWindowsColors.railBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x6B000000),
            blurRadius: 32,
            offset: Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          Tooltip(
            message: 'Echo',
            child: GestureDetector(
              onTap: () => onSelect(EchoDestination.home),
              child: const MouseRegion(
                cursor: SystemMouseCursors.click,
                child: EchoBrandMark(size: 32, monochrome: true),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in primaryEntries) ...[
                    _RailIconButton(
                      entry: entry,
                      selected: entry.destination == selected,
                      onTap: () => onSelect(entry.destination),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Notification bell with indicator dot (matches reference bottom rail)
          Tooltip(
            message: alertTooltip,
            child: Semantics(
              button: true,
              label: hasAlert ? 'Notifications, attention needed' : 'Notifications',
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onBellTap,
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      hasAlert
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_none_rounded,
                      size: 22,
                      color: hasAlert
                          ? EchoWindowsColors.coralText
                          : EchoWindowsColors.ink90,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          _RailIconButton(
            entry: settingsEntry,
            selected: settingsEntry.destination == selected,
            onTap: () => onSelect(settingsEntry.destination),
          ),
        ],
      ),
    );
  }
}

class _RailIconButton extends StatefulWidget {
  const _RailIconButton({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final _NavEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_RailIconButton> createState() => _RailIconButtonState();
}

class _RailIconButtonState extends State<_RailIconButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    final selected = widget.selected;
    final bg = selected
        ? EchoWindowsColors.railActiveBg
        : (_hovered ? const Color(0x1AD6EEFF) : Colors.transparent);
    final iconColor = selected
        ? EchoWindowsColors.ink
        : (_hovered ? EchoWindowsColors.ink95 : EchoWindowsColors.ink60);

    return Tooltip(
      message: '${widget.entry.label} · Ctrl+${widget.entry.shortcutKey}',
      child: Semantics(
        selected: selected,
        button: true,
        label: widget.entry.label,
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
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _focused
                      ? EchoWindowsColors.accent
                      : (selected
                            ? EchoWindowsColors.accentLine
                            : Colors.transparent),
                ),
              ),
              child: Icon(
                selected ? widget.entry.selectedIcon : widget.entry.icon,
                size: 21,
                color: iconColor,
              ),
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
