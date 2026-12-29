import 'package:echo/app/app.dart';
import 'package:echo/app/app_dependencies.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders compact bottom navigation layout for Android', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final deps = AppDependencies.phase1Default(
      platformOverride: ActivityPlatform.android,
      usePersistentStorage: false,
    );
    addTearDown(deps.dispose);

    await tester.pumpWidget(EchoApp(dependencies: deps));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Your own voice, calling you back.'), findsOneWidget);

    await tester.tap(find.text('Focus'));
    await tester.pumpAndSettle();
    expect(find.text('What are you working on?'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Language mode'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('English (India)'));
    await tester.pumpAndSettle();
    expect(find.text('Tamil'), findsOneWidget);
    await tester.tap(find.text('Tamil'));
    await tester.pumpAndSettle();
    expect(find.text('Tamil'), findsOneWidget);

    await tester.tap(find.text('Voice'));
    await tester.pumpAndSettle();
    expect(find.text('Voice & language'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Default Bulbul v3 voices'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Default Bulbul v3 voices'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No session recaps yet'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Android Usage Access (simulated)'), findsOneWidget);
    expect(find.text('Backend base URL'), findsNothing);
    expect(find.text('Windows Settings'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Excluded apps'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Phone'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Developer mode'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Developer mode'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Backend base URL'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Backend base URL'), findsOneWidget);
  });

  testWidgets('renders Windows atmospheric UI shell for Windows desktop', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final deps = AppDependencies.phase1Default(
      platformOverride: ActivityPlatform.windows,
      usePersistentStorage: false,
    );
    addTearDown(deps.dispose);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(1280, 800),
          disableAnimations: true,
        ),
        child: EchoApp(dependencies: deps),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byTooltip('Echo'), findsOneWidget);
    expect(find.text('Focus Analytics'), findsOneWidget);
    expect(find.text('Start Now'), findsOneWidget);

    await tester.tap(find.byTooltip('Focus · Ctrl+2'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'Review Echo architecture',
    );
    await tester.ensureVisible(find.text('Start focus session'));
    await tester.tap(find.text('Start focus session'));
    await tester.pumpAndSettle();

    expect(find.text('Review Echo architecture'), findsOneWidget);
    await tester.ensureVisible(find.text('Phase 1 simulated collector'));
    expect(find.text('Phase 1 simulated collector'), findsOneWidget);

    await tester.ensureVisible(find.text('End session'));
    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();

    expect(find.text('Wrapped early.'), findsOneWidget);
  });

  testWidgets('renders celebration report screen on Android after ending session', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final deps = AppDependencies.phase1Default(
      platformOverride: ActivityPlatform.android,
      usePersistentStorage: false,
    );
    addTearDown(deps.dispose);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 800),
          disableAnimations: true,
        ),
        child: EchoApp(dependencies: deps),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Focus'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Fix python bug');
    await tester.drag(
      find.byKey(const ValueKey('setup_session_list')),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start focus session'));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const ValueKey('active_session_list')),
      const Offset(0, -350),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();

    expect(find.text('Wrapped early.'), findsOneWidget);
    expect(find.text('FOCUSED'), findsOneWidget);
    expect(find.text('PROMPTS'), findsOneWidget);
    expect(find.text('DURATION'), findsOneWidget);
    expect(find.text('GRACE & PAUSE'), findsOneWidget);
    expect(find.text('Start another'), findsOneWidget);
    expect(find.text('View history'), findsOneWidget);

    await tester.ensureVisible(find.text('Start another'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start another'));
    await tester.pumpAndSettle();
    expect(find.text('What are you working on?'), findsOneWidget);
  });
}
