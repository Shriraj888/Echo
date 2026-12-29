import 'dart:convert';

import 'package:echo/app/app.dart';
import 'package:echo/app/app_dependencies.dart';
import 'package:echo/data/api/echo_api_client.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/domain/models/session.dart';
import 'package:echo/presentation/windows/components/echo_celebration_view.dart';
import 'package:echo/presentation/windows/components/echo_confetti_canvas.dart';
import 'package:echo/presentation/windows/components/echo_horizon_background.dart';
import 'package:echo/presentation/windows/components/echo_ribbon_chart.dart';
import 'package:echo/presentation/windows/components/echo_session_row_tile.dart';
import 'package:echo/presentation/windows/components/echo_signal_orb.dart';
import 'package:echo/presentation/windows/components/echo_trend_chart_card.dart';
import 'package:echo/presentation/windows/windows_echo_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

EchoApiClient _mockWindowsApiClient() {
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
      if (path.endsWith('/api/auth/login')) {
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
      if (path.endsWith('/api/sync/state') ||
          path.endsWith('/api/sync/settings')) {
        return http.Response(
          jsonEncode({
            'revision': 1,
            'settingsRevision': 1,
            'settings': null,
            'activeSession': null,
            'recaps': const [],
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'ok': true}), 200);
    }),
  );
}

Future<AppDependencies> _signedInWindowsDeps() async {
  final deps = AppDependencies.phase1Default(
    platformOverride: ActivityPlatform.windows,
    usePersistentStorage: false,
    apiClientOverride: _mockWindowsApiClient(),
  );
  await deps.appController.initialize();
  await deps.appController.signInAccount(
    email: 'mayur@example.com',
    password: 'password123',
  );
  return deps;
}

Widget _wrapReducedMotion(Widget child, {Size size = const Size(1280, 720)}) {
  return MediaQuery(
    data: MediaQueryData(size: size, disableAnimations: true),
    child: child,
  );
}

Future<void> _tapRail(WidgetTester tester, String label, String key) async {
  await tester.tap(find.byTooltip('$label · Ctrl+$key'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Windows shell navigates across slim rail destinations and shortcuts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final deps = await _signedInWindowsDeps();
    addTearDown(deps.dispose);

    await tester.pumpWidget(_wrapReducedMotion(EchoApp(dependencies: deps)));
    await tester.pumpAndSettle();

    expect(find.byType(WindowsEchoShell), findsOneWidget);
    expect(find.byType(EchoHorizonBackground), findsOneWidget);
    expect(find.byType(EchoSignalOrb), findsWidgets);
    expect(find.byType(EchoTrendChartCard), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Focus Analytics'), findsOneWidget);
    expect(find.text('Your recent sessions'), findsOneWidget);
    expect(find.text('Start Now'), findsOneWidget);

    // Focus tab + duration stepper
    await _tapRail(tester, 'Focus', '2');
    expect(find.text('Focus Session'), findsOneWidget);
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
    await _tapRail(tester, 'Voice', '3');
    expect(find.text('Voice Studio'), findsOneWidget);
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
    await _tapRail(tester, 'History', '4');
    expect(find.text('Session History'), findsOneWidget);
    expect(find.text('No session recaps yet'), findsOneWidget);

    // Settings (no Android-only Usage Access / overlay rows)
    await _tapRail(tester, 'Settings', '5');
    expect(find.text('Settings & Privacy'), findsOneWidget);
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
    expect(find.text('Focus Analytics'), findsOneWidget);
    expect(find.text('Focus activity'), findsOneWidget);
  });

  testWidgets('Windows Home renders populated trend chart and session rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final deps = await _signedInWindowsDeps();
    addTearDown(deps.dispose);

    final now = DateTime(2026, 12, 28, 10, 0);
    await deps.sessionStore.saveRecap(
      SessionRecap(
        sessionId: 's1',
        taskDescription: 'Draft Windows redesign specs',
        startedAt: now.subtract(const Duration(minutes: 45)),
        endedAt: now.subtract(const Duration(minutes: 20)),
        plannedDuration: const Duration(minutes: 25),
        actualDuration: const Duration(minutes: 25),
        endState: SessionState.completed,
        promptCount: 1,
        onTaskObservations: 18,
        unsureObservations: 2,
        driftingObservations: 1,
        acceptedCount: 1,
        probedCount: 0,
        rejectedCount: 0,
        totalGraceGranted: const Duration(minutes: 2),
        pauseCount: 0,
        breakUsed: false,
        interruptionDuration: Duration.zero,
        summaryMessage: 'Steady focus session.',
      ),
    );
    await deps.sessionStore.saveRecap(
      SessionRecap(
        sessionId: 's2',
        taskDescription: 'Review PR comments',
        startedAt: now.subtract(const Duration(minutes: 90)),
        endedAt: now.subtract(const Duration(minutes: 60)),
        plannedDuration: const Duration(minutes: 30),
        actualDuration: const Duration(minutes: 30),
        endState: SessionState.completed,
        promptCount: 0,
        onTaskObservations: 22,
        unsureObservations: 0,
        driftingObservations: 0,
        acceptedCount: 0,
        probedCount: 0,
        rejectedCount: 0,
        totalGraceGranted: Duration.zero,
        pauseCount: 0,
        breakUsed: false,
        interruptionDuration: Duration.zero,
        summaryMessage: 'Clean sweep.',
      ),
    );

    await tester.pumpWidget(_wrapReducedMotion(EchoApp(dependencies: deps)));
    await tester.pumpAndSettle();

    expect(find.byType(EchoSessionRowTile), findsNWidgets(2));
    expect(find.text('Draft Windows redesign specs'), findsOneWidget);
    expect(find.text('Review PR comments'), findsWidgets);
    expect(find.text('Complete 2 sessions to plot trends'), findsNothing);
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

      final deps = await _signedInWindowsDeps();

      await tester.pumpWidget(
        _wrapReducedMotion(EchoApp(dependencies: deps), size: size),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Home at $size');

      await _tapRail(tester, 'Focus', '2');
      expect(tester.takeException(), isNull, reason: 'Focus at $size');

      await _tapRail(tester, 'Voice', '3');
      expect(tester.takeException(), isNull, reason: 'Voice at $size');

      await _tapRail(tester, 'History', '4');
      expect(tester.takeException(), isNull, reason: 'History at $size');

      await _tapRail(tester, 'Settings', '5');
      expect(tester.takeException(), isNull, reason: 'Settings at $size');

      await deps.dispose();
    }
    tester.view.reset();
  });

  test('recap scoring and ribbon domain handle unsure, zero-obs, and NaN safely', () {
    final now = DateTime(2026, 12, 28, 12, 0);
    SessionRecap recap({
      required SessionState endState,
      int onTask = 0,
      int unsure = 0,
      int drifting = 0,
    }) => SessionRecap(
      sessionId: 'r',
      taskDescription: 'Test',
      startedAt: now.subtract(const Duration(minutes: 10)),
      endedAt: now,
      plannedDuration: const Duration(minutes: 10),
      actualDuration: const Duration(minutes: 10),
      endState: endState,
      promptCount: 0,
      onTaskObservations: onTask,
      unsureObservations: unsure,
      driftingObservations: drifting,
      acceptedCount: 0,
      probedCount: 0,
      rejectedCount: 0,
      totalGraceGranted: Duration.zero,
      pauseCount: 0,
      breakUsed: false,
      interruptionDuration: Duration.zero,
      summaryMessage: 'Done.',
    );

    final withUnsure = computeEchoRecapPresentation(
      recap(endState: SessionState.completed, onTask: 5, unsure: 5),
    );
    expect(withUnsure.focusPct, 50);

    final zeroObsCompleted = computeEchoRecapPresentation(
      recap(endState: SessionState.completed),
    );
    expect(zeroObsCompleted.focusPct, isNull);
    expect(zeroObsCompleted.tier, isNot(EchoCelebrationTier.lockedIn));

    final stoppedEarly = computeEchoRecapPresentation(
      recap(endState: SessionState.stopped, onTask: 10),
    );
    expect(stoppedEarly.tier, isNot(EchoCelebrationTier.lockedIn));
    expect(stoppedEarly.headline, 'Wrapped early.');

    final domain = computeEchoRibbonDomain([double.nan, double.infinity], maxValue: 0);
    expect(domain.min, 0.0);
    expect(domain.max, 100.0);
  });

  testWidgets('EchoRibbonChart survives rapid A-B-A scrubbing without duplicate keys', (
    tester,
  ) async {
    const points = [
      EchoRibbonPoint(label: 'S1', value: 80, subtitle: 'Same task'),
      EchoRibbonPoint(label: 'S2', value: 40, subtitle: 'Other task'),
      EchoRibbonPoint(label: 'S3', value: 80, subtitle: 'Same task'),
    ];
    Widget buildAt(int index) => MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(800, 400),
          disableAnimations: false,
        ),
        child: Scaffold(
          body: SizedBox(
            width: 500,
            height: 220,
            child: EchoRibbonChart(points: points, selectedIndex: index),
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildAt(0));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(buildAt(1));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(buildAt(2));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}
