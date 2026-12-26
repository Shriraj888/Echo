import 'dart:async';

import 'package:material_ui/material_ui.dart';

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
