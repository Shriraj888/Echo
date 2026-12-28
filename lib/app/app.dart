import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../domain/models/activity_observation.dart';
import '../presentation/windows/theme/echo_windows_theme.dart';
import '../presentation/windows/windows_echo_shell.dart';
import 'app_dependencies.dart';
import 'echo_shell.dart';
import 'theme.dart';

/// Root Flutter widget shared across Android and Windows.
///
/// Windows uses the dedicated atmospheric dark desktop UI under
/// `lib/presentation/windows/`; Android remains completely unchanged.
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

    if (isWindows) {
      return EchoScope(
        dependencies: widget.dependencies,
        child: MaterialApp(
          title: 'Echo',
          debugShowCheckedModeBanner: false,
          theme: EchoWindowsTheme.dark(),
          darkTheme: EchoWindowsTheme.dark(),
          themeMode: ThemeMode.dark,
          home: const WindowsEchoShell(),
        ),
      );
    }

    return EchoScope(
      dependencies: widget.dependencies,
      child: MaterialApp(
        title: 'Echo',
        debugShowCheckedModeBanner: false,
        theme: EchoTheme.light(),
        darkTheme: EchoTheme.dark(),
        themeMode: ThemeMode.system,
        home: const EchoShell(),
      ),
    );
  }
}
