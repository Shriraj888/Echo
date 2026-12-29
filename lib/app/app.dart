import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../domain/models/activity_observation.dart';
import '../presentation/screens/auth_screen.dart';
import '../presentation/widgets/echo_background.dart';
import '../presentation/widgets/signal_orb.dart';
import '../presentation/windows/theme/echo_windows_theme.dart';
import '../presentation/windows/windows_echo_shell.dart';
import 'app_dependencies.dart';
import 'echo_shell.dart';
import 'theme.dart';

/// Root Flutter widget shared across Android and Windows.
class EchoApp extends StatefulWidget {
  const EchoApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<EchoApp> createState() => _EchoAppState();
}

class _EchoAppState extends State<EchoApp> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.dependencies.appController.initialize());
  }

  @override
  Widget build(BuildContext context) {
    final isWindows =
        widget.dependencies.activityMonitor.platform ==
        ActivityPlatform.windows;
    final appController = widget.dependencies.appController;

    return EchoScope(
      dependencies: widget.dependencies,
      child: MaterialApp(
        title: 'Echo',
        debugShowCheckedModeBanner: false,
        theme: isWindows ? EchoWindowsTheme.dark() : EchoTheme.dark(),
        darkTheme: isWindows ? EchoWindowsTheme.dark() : EchoTheme.dark(),
        themeMode: ThemeMode.dark,
        home: ListenableBuilder(
          listenable: appController,
          builder: (context, _) {
            if (!appController.initialized) {
              return const EchoHorizonBackground(
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  body: Center(
                    child: EchoSignalOrb(
                      size: 86,
                      phase: SignalOrbPhase.listening,
                      tone: SignalOrbTone.sky,
                    ),
                  ),
                ),
              );
            }
            if (!appController.isSignedIn) {
              return const AuthScreen();
            }
            return isWindows ? const WindowsEchoShell() : const EchoShell();
          },
        ),
      ),
    );
  }
}
