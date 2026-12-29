import 'dart:convert';

import 'package:echo/app/app.dart';
import 'package:echo/app/app_dependencies.dart';
import 'package:echo/data/api/echo_api_client.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

EchoApiClient _mockAuthApiClient() {
  return EchoApiClient(
    baseUrlProvider: () => 'https://backend-echo-2z00.onrender.com',
    httpClient: MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/api/health')) {
        return http.Response(
          jsonEncode({'ok': true, 'status': 'ok', 'sarvamConfigured': true}),
          200,
        );
      }
      if (path.endsWith('/api/voice/defaults')) {
        return http.Response(
          jsonEncode({'voices': const [], 'languages': const []}),
          200,
        );
      }
      if (path.endsWith('/api/auth/login') ||
          path.endsWith('/api/auth/signup')) {
        return http.Response(
          jsonEncode({
            'token': 'test-token',
            'refreshToken': 'test-refresh',
            'user': {
              'id': 'user-1',
              'email': 'mayur@example.com',
              'displayName': 'Mayur',
            },
          }),
          200,
        );
      }
      if (path.endsWith('/api/sync/state')) {
        return http.Response(
          jsonEncode({
            'revision': 1,
            'settingsRevision': 0,
            'settings': null,
            'activeSession': null,
            'recaps': const [],
          }),
          200,
        );
      }
      if (path.endsWith('/api/sync/settings')) {
        return http.Response(
          jsonEncode({
            'revision': 1,
            'settingsRevision': 1,
            'settings': const {},
          }),
          200,
        );
      }
      if (path.endsWith('/api/sync/session')) {
        return http.Response(jsonEncode({'ok': true, 'revision': 1}), 200);
      }
      if (path.endsWith('/api/auth/logout')) {
        return http.Response('', 204);
      }
      return http.Response(jsonEncode({'ok': true}), 200);
    }),
  );
}

Future<AppDependencies> _signedInDeps(ActivityPlatform platform) async {
  final deps = AppDependencies.phase1Default(
    platformOverride: platform,
    usePersistentStorage: false,
    apiClientOverride: _mockAuthApiClient(),
  );
  await deps.appController.initialize();
  await deps.appController.signInAccount(
    email: 'mayur@example.com',
    password: 'password123',
  );
  return deps;
}

void main() {
  testWidgets('requires login before showing shell and defaults to live backend', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final deps = AppDependencies.phase1Default(
      platformOverride: ActivityPlatform.android,
      usePersistentStorage: false,
      apiClientOverride: _mockAuthApiClient(),
    );
    addTearDown(deps.dispose);

    await tester.pumpWidget(EchoApp(dependencies: deps));
    await tester.pumpAndSettle();

    // Defaults to live backend and blocks the main shell until signed in.
    expect(deps.appController.settings.useLiveBackend, isTrue);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Welcome back.'), findsOneWidget);

    // Invalid email check.
    await tester.enterText(find.byType(TextField).first, 'bad-email');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    // Switch to Create account mode -> checks display name & 6-char rule.
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Create account.'), findsOneWidget);
    expect(find.text('Display name (optional)'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), 'mayur@example.com');
    await tester.enterText(find.byType(TextField).at(2), '123');
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Create account'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(
      find.text('Password must be at least 6 characters.'),
      findsOneWidget,
    );

    // Valid password logs in and unlocks EchoShell.
    await tester.enterText(find.byType(TextField).at(2), 'password123');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Your own voice, calling you back.'), findsOneWidget);

    // Top-bar account icon opens signed-in AuthScreen; Sign out returns to gate.
    await tester.tap(find.byTooltip('Account & sync'));
    await tester.pumpAndSettle();
    expect(find.text('Mayur'), findsOneWidget);
    expect(find.text('Synced'), findsWidgets);
    await tester.ensureVisible(find.text('Sign out'));
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Welcome back.'), findsOneWidget);
  });

  testWidgets('renders compact bottom navigation layout for Android', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final deps = await _signedInDeps(ActivityPlatform.android);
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
    expect(find.text('Mayur'), findsOneWidget);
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

    final deps = await _signedInDeps(ActivityPlatform.windows);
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

    final deps = await _signedInDeps(ActivityPlatform.android);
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
