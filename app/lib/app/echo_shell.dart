import 'package:material_ui/material_ui.dart';

import '../app/app_dependencies.dart';
import '../domain/models/session.dart';
import '../presentation/screens/auth_screen.dart';
import '../presentation/screens/focus_screen.dart';
import '../presentation/screens/history_screen.dart';
import '../presentation/screens/home_screen.dart';
import '../presentation/screens/settings_screen.dart';
import '../presentation/screens/voice_screen.dart';
import '../presentation/state/app_controller.dart';
import '../presentation/widgets/echo_background.dart';
import '../presentation/widgets/echo_logo.dart';
import '../presentation/widgets/status_pill.dart';
import 'theme.dart';

/// Responsive shell adapting between compact (`NavigationBar`), medium
/// (`NavigationRail`), and expanded (extended `NavigationRail`) layouts over
/// Echo's atmospheric horizon mesh background.
class EchoShell extends StatelessWidget {
  const EchoShell({super.key});

  static const List<_DestinationItem> _items = [
    _DestinationItem(
      destination: EchoDestination.home,
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    _DestinationItem(
      destination: EchoDestination.focus,
      label: 'Focus',
      icon: Icons.center_focus_weak_outlined,
      selectedIcon: Icons.center_focus_strong_rounded,
    ),
    _DestinationItem(
      destination: EchoDestination.voice,
      label: 'Voice',
      icon: Icons.graphic_eq_outlined,
      selectedIcon: Icons.graphic_eq_rounded,
    ),
    _DestinationItem(
      destination: EchoDestination.history,
      label: 'History',
      icon: Icons.history_outlined,
      selectedIcon: Icons.history_rounded,
    ),
    _DestinationItem(
      destination: EchoDestination.settings,
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
    ),
  ];

  static EchoMood _moodFor(SessionState state) => switch (state) {
    SessionState.grace => EchoMood.sea,
    SessionState.closing || SessionState.interrupted => EchoMood.coral,
    _ => EchoMood.sky,
  };

  static StatusTone _statusToneFor(SessionState state) => switch (state) {
    SessionState.grace => StatusTone.aqua,
    SessionState.closing || SessionState.interrupted => StatusTone.coral,
    SessionState.watching ||
    SessionState.ringing ||
    SessionState.listening ||
    SessionState.judging ||
    SessionState.probing ||
    SessionState.suspect => StatusTone.sky,
    _ => StatusTone.muted,
  };

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final appController = deps.appController;
    final sessionController = deps.sessionController;

    return ListenableBuilder(
      listenable: Listenable.merge([appController, sessionController]),
      builder: (context, _) {
        final selectedIndex = _items.indexWhere(
          (item) => item.destination == appController.destination,
        );
        final currentIndex = selectedIndex >= 0 ? selectedIndex : 0;
        final sessionState = sessionController.state;
        final mood = _moodFor(sessionState);

        final page = switch (appController.destination) {
          EchoDestination.home => const HomeScreen(),
          EchoDestination.focus => const FocusScreen(),
          EchoDestination.voice => const VoiceScreen(),
          EchoDestination.history => const HistoryScreen(),
          EchoDestination.settings => const SettingsScreen(),
        };

        return EchoHorizonBackground(
          mood: mood,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final isCompact = width < 600;
              final isExpanded = width >= 1024;

              if (isCompact) {
                return Scaffold(
                  backgroundColor: Colors.transparent,
                  appBar: AppBar(
                    titleSpacing: 16,
                    title: Row(
                      children: [
                        const EchoLogoMark(size: 28),
                        const SizedBox(width: 10),
                        Text(
                          _items[currentIndex].label,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: EchoPalette.ink,
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      if (sessionState.isActive)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: StatusPill(
                            label: sessionState.displayLabel,
                            icon: Icons.radio_button_checked,
                            tone: _statusToneFor(sessionState),
                            showDot: true,
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _CompactAccountButton(app: appController),
                      ),
                    ],
                  ),
                  body: SafeArea(bottom: false, child: page),
                  // Sweeping curved dark obsidian dock inspired by reference UI
                  bottomNavigationBar: Container(
                    decoration: const BoxDecoration(
                      color: Color(0xF5030910),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x66000408),
                          blurRadius: 26,
                          offset: Offset(0, -8),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: NavigationBar(
                      selectedIndex: currentIndex,
                      onDestinationSelected: (index) => appController
                          .selectDestination(_items[index].destination),
                      destinations: [
                        for (final item in _items)
                          NavigationDestination(
                            icon: Icon(item.icon),
                            selectedIcon: Icon(item.selectedIcon),
                            label: item.label,
                          ),
                      ],
                    ),
                  ),
                );
              }

              return Scaffold(
                backgroundColor: Colors.transparent,
                body: SafeArea(
                  child: Row(
                    children: [
                      NavigationRail(
                        extended: isExpanded,
                        minWidth: 78,
                        minExtendedWidth: 236,
                        groupAlignment: -0.92,
                        selectedIndex: currentIndex,
                        onDestinationSelected: (index) => appController
                            .selectDestination(_items[index].destination),
                        leading: Padding(
                          padding: EdgeInsets.fromLTRB(
                            isExpanded ? 18 : 0,
                            22,
                            isExpanded ? 18 : 0,
                            24,
                          ),
                          child: isExpanded
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Row(
                                      children: [
                                        EchoLogoMark(size: 32),
                                        SizedBox(width: 11),
                                        Text(
                                          'Echo',
                                          style: TextStyle(
                                            fontFamily:
                                                EchoPalette.displayFamily,
                                            fontSize: 21,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -0.8,
                                            color: EchoPalette.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    StatusPill(
                                      label: sessionState.isActive
                                          ? sessionState.displayLabel
                                          : 'Ready',
                                      icon: sessionState.isActive
                                          ? Icons.radio_button_checked
                                          : Icons.check_circle_outline,
                                      tone: sessionState.isActive
                                          ? _statusToneFor(sessionState)
                                          : StatusTone.aqua,
                                      showDot: true,
                                    ),
                                  ],
                                )
                              : const EchoLogoMark(size: 30),
                        ),
                        destinations: [
                          for (final item in _items)
                            NavigationRailDestination(
                              padding: const EdgeInsets.symmetric(
                                vertical: 3,
                              ),
                              icon: Icon(item.icon),
                              selectedIcon: Icon(item.selectedIcon),
                              label: Text(item.label),
                            ),
                        ],
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1000),
                            child: page,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

final class _DestinationItem {
  const _DestinationItem({
    required this.destination,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final EchoDestination destination;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _CompactAccountButton extends StatelessWidget {
  const _CompactAccountButton({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final status = app.syncStatus;
    final dotColor = switch (status) {
      EchoSyncStatus.synced => EchoPalette.aqua,
      EchoSyncStatus.authPaused || EchoSyncStatus.offline => EchoPalette.coral,
      EchoSyncStatus.syncing => EchoPalette.accent,
      EchoSyncStatus.local => null,
    };

    return IconButton(
      tooltip: 'Account & sync',
      onPressed: () => openEchoAuthScreen(context),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            app.isSignedIn
                ? Icons.account_circle_rounded
                : Icons.account_circle_outlined,
            color: app.isSignedIn ? EchoPalette.ink : EchoPalette.ink60,
            size: 24,
          ),
          if (dotColor != null)
            Positioned(
              right: -1,
              top: -1,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
