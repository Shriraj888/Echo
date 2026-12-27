import 'package:echo/app/app.dart';
import 'package:echo/app/app_dependencies.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/presentation/windows/components/echo_horizon_background.dart';
import 'package:echo/presentation/windows/components/echo_signal_orb.dart';
import 'package:echo/presentation/windows/windows_echo_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapReducedMotion(Widget child, {Size size = const Size(1280, 720)}) {
  return MediaQuery(
    data: MediaQueryData(size: size, disableAnimations: true),
    child: child,
  );
}

void main() {
  testWidgets('Windows shell navigates across all 5 destinations and shortcuts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final deps = AppDependencies.phase1Default(
      platformOverride: ActivityPlatform.windows,
      usePersistentStorage: false,
    );
    addTearDown(deps.dispose);

    await tester.pumpWidget(_wrapReducedMotion(EchoApp(dependencies: deps)));
    await tester.pumpAndSettle();

    expect(find.byType(WindowsEchoShell), findsOneWidget);
    expect(find.byType(EchoHorizonBackground), findsOneWidget);
    expect(find.byType(EchoSignalOrb), findsWidgets);
    expect(find.byType(NavigationBar), findsNothing);

    // Focus tab + duration stepper
    await tester.tap(find.text('Focus'));
    await tester.pumpAndSettle();
    expect(find.text('What are you focusing on?'), findsOneWidget);
    await tester.tap(find.text('50m'));
    await tester.pumpAndSettle();

    // Language menu opens and shows primary + secondary groups
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Hinglish'), findsWidgets);
    expect(find.text('Bengali'), findsOneWidget);
    await tester.tap(find.text('Hinglish').first);
    await tester.pumpAndSettle();

    // Voice studio toggle
    await tester.tap(find.text('Voice'));
    await tester.pumpAndSettle();
    expect(find.text('Default Bulbul v3 voices'), findsOneWidget);
    await tester.tap(find.text('Clone my voice'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'I explicitly consent to creating a clone of my voice for Echo accountability calls.',
      ),
      findsOneWidget,
    );

    // History empty state
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No session recaps yet'), findsOneWidget);

    // Settings (no Android-only Usage Access / overlay rows)
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings & privacy'), findsOneWidget);
    expect(find.textContaining('Android Usage Access'), findsNothing);
    expect(
      find.text('Windows Chrome extension bridge (simulated)'),
      findsOneWidget,
    );

    // Ctrl+1 shortcut returns Home
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.text('Monitoring signal'), findsOneWidget);
  });

  testWidgets('Windows UI lays out cleanly across desktop breakpoints', (
    tester,
  ) async {
    final sizes = [
      const Size(880, 620),
      const Size(1024, 768),
      const Size(1280, 720),
      const Size(1600, 900),
    ];

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      final deps = AppDependencies.phase1Default(
        platformOverride: ActivityPlatform.windows,
        usePersistentStorage: false,
      );

      await tester.pumpWidget(
        _wrapReducedMotion(EchoApp(dependencies: deps), size: size),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Home at $size');

      await tester.tap(find.text('Focus'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Focus at $size');

      await tester.tap(find.text('Voice'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Voice at $size');

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Settings at $size');

      await deps.dispose();
    }
    tester.view.reset();
  });
}
