import 'package:material_ui/material_ui.dart';

import '../app/app_dependencies.dart';
import '../presentation/screens/focus_screen.dart';
import '../presentation/screens/history_screen.dart';
import '../presentation/screens/home_screen.dart';
import '../presentation/screens/settings_screen.dart';
import '../presentation/screens/voice_screen.dart';
import '../presentation/state/app_controller.dart';
import '../presentation/widgets/status_pill.dart';

/// Responsive shell adapting between compact (`NavigationBar`), medium
/// (`NavigationRail`), and expanded (extended `NavigationRail`) layouts.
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

        final page = switch (appController.destination) {
          EchoDestination.home => const HomeScreen(),
          EchoDestination.focus => const FocusScreen(),
          EchoDestination.voice => const VoiceScreen(),
          EchoDestination.history => const HistoryScreen(),
          EchoDestination.settings => const SettingsScreen(),
        };

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isCompact = width < 600;
            final isExpanded = width >= 1024;
            final scheme = Theme.of(context).colorScheme;

            if (isCompact) {
              return Scaffold(
                appBar: AppBar(
                  title: Text(_items[currentIndex].label),
                  actions: [
                    if (sessionState.isActive)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: StatusPill(
                          label: sessionState.displayLabel,
                          icon: Icons.radio_button_checked,
                          backgroundColor: scheme.primaryContainer,
                          foregroundColor: scheme.onPrimaryContainer,
                        ),
                      ),
                  ],
                ),
                body: SafeArea(child: page),
                bottomNavigationBar: NavigationBar(
                  selectedIndex: currentIndex,
                  onDestinationSelected: (index) =>
                      appController.selectDestination(_items[index].destination),
                  destinations: [
                    for (final item in _items)
                      NavigationDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: item.label,
                      ),
                  ],
                ),
              );
            }

            return Scaffold(
              body: SafeArea(
                child: Row(
                  children: [
                    NavigationRail(
                      extended: isExpanded,
                      minExtendedWidth: 220,
                      selectedIndex: currentIndex,
                      onDestinationSelected: (index) => appController
                          .selectDestination(_items[index].destination),
                      leading: Padding(
                        padding: EdgeInsets.fromLTRB(
                          isExpanded ? 16 : 0,
                          16,
                          isExpanded ? 16 : 0,
                          20,
                        ),
                        child: isExpanded
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.waves_rounded,
                                        color: scheme.primary,
                                        size: 26,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'Echo',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  StatusPill(
                                    label: sessionState.isActive
                                        ? sessionState.displayLabel
                                        : 'Ready',
                                    icon: sessionState.isActive
                                        ? Icons.radio_button_checked
                                        : Icons.check_circle_outline,
                                    backgroundColor: sessionState.isActive
                                        ? scheme.primaryContainer
                                        : scheme.surfaceContainerHighest,
                                    foregroundColor: sessionState.isActive
                                        ? scheme.onPrimaryContainer
                                        : scheme.onSurfaceVariant,
                                  ),
                                ],
                              )
                            : Icon(
                                Icons.waves_rounded,
                                color: scheme.primary,
                                size: 28,
                              ),
                      ),
                      destinations: [
                        for (final item in _items)
                          NavigationRailDestination(
                            icon: Icon(item.icon),
                            selectedIcon: Icon(item.selectedIcon),
                            label: Text(item.label),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 960),
                          child: page,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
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
