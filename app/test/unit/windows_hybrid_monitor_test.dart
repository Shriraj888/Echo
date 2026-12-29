import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:echo/domain/interfaces/activity_monitor.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/platform/windows/windows_extension_monitor.dart';
import 'package:echo/platform/windows/windows_hybrid_monitor.dart';
import 'package:echo/platform/windows/windows_native_window_monitor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_clock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('echo/windows_activity_test');
  const eventChannel = EventChannel('echo/windows_activity_events_test');

  late FakeClock clock;
  late FakeTimerScheduler scheduler;
  late WindowsNativeWindowMonitor nativeMonitor;
  late WindowsExtensionMonitor extensionMonitor;
  late WindowsHybridMonitor hybridMonitor;
  late HttpClient client;
  StreamController<dynamic>? nativeEvents;

  setUp(() async {
    HttpOverrides.global = null;
    clock = FakeClock(DateTime.utc(2026, 12, 27, 10, 0, 0));
    scheduler = FakeTimerScheduler(clock);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (call) async => true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          eventChannel,
          MockStreamHandler.inline(
            onListen: (args, events) {
              nativeEvents = StreamController<dynamic>.broadcast()
                ..stream.listen(
                  events.success,
                  onError: (Object error) {
                    events.error(code: 'ERR', message: error.toString());
                  },
                );
            },
            onCancel: (args) async {
              await nativeEvents?.close();
              nativeEvents = null;
            },
          ),
        );

    nativeMonitor = WindowsNativeWindowMonitor(
      methodChannel: methodChannel,
      eventChannel: eventChannel,
    );
    extensionMonitor = WindowsExtensionMonitor(
      port: 0,
      authToken: 'hybrid-token-123456',
    );
    hybridMonitor = WindowsHybridMonitor(
      nativeMonitor: nativeMonitor,
      extensionMonitor: extensionMonitor,
      scheduler: scheduler,
      chromeBridgeGraceWindow: const Duration(seconds: 2),
    );
    client = HttpClient();
  });

  tearDown(() async {
    client.close(force: true);
    await hybridMonitor.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(eventChannel, null);
  });

  Map<String, Object?> chromeWin32Map({
    required String eventId,
    required bool isAuthentic,
    bool isPrivate = false,
    String? title = 'Instagram - Google Chrome',
  }) => {
    'eventId': eventId,
    'observedAt': '2026-12-27T10:00:00.000Z',
    'platform': 'windows',
    'kind': 'application',
    'identifier': 'chrome.exe',
    'displayName': 'Google Chrome',
    'title': ?title,
    'source': 'win32_window',
    'granularity': 'application',
    'confidence': 1.0,
    'isForeground': true,
    'isIncognito': isPrivate,
    'isAuthenticChrome': isAuthentic,
    'isPrivateBrowserWindow': isPrivate,
    'isSessionLocked': false,
  };

  Future<void> postExtensionEvent(String eventId) async {
    final req = await client.postUrl(
      Uri.parse('${extensionMonitor.bridgeUrl}/bridge/event'),
    );
    req.headers.set(WindowsExtensionMonitor.tokenHeader, 'hybrid-token-123456');
    req.headers.contentType = ContentType.json;
    req.write(
      jsonEncode({
        'eventId': eventId,
        'observedAt': '2026-12-27T10:00:01.000Z',
        'platform': 'windows',
        'kind': 'website',
        'identifier': 'instagram.com',
        'displayName': 'instagram.com',
        'title': 'Instagram',
        'source': 'chrome_extension',
        'granularity': 'tab',
        'confidence': 1.0,
        'isForeground': true,
        'tabId': 7,
      }),
    );
    final resp = await req.close();
    expect(resp.statusCode, HttpStatus.ok);
    await resp.drain<void>();
  }

  test('emits non-Chrome and spoofed chrome.exe immediately from Win32', () async {
    final seen = <ActivityObservation>[];
    final sub = hybridMonitor.observations.listen(seen.add);
    addTearDown(sub.cancel);

    await hybridMonitor.startMonitoring(const MonitoringOptions(sessionId: 's1'));

    nativeEvents!.add({
      'eventId': 'w1',
      'observedAt': '2026-12-27T10:00:00.000Z',
      'platform': 'windows',
      'kind': 'application',
      'identifier': 'discord.exe',
      'displayName': 'Discord',
      'title': '#gaming',
      'source': 'win32_window',
      'granularity': 'application',
      'isAuthenticChrome': false,
    });
    nativeEvents!.add(chromeWin32Map(eventId: 'w2', isAuthentic: false));
    await Future<void>.delayed(Duration.zero);

    expect(seen, hasLength(2));
    expect(seen[0].identifier, 'discord.exe');
    expect(seen[1].identifier, 'chrome.exe');
  });

  test('suppresses authentic Chrome when extension reports, falls back after 2s when silent', () async {
    final seen = <ActivityObservation>[];
    final sub = hybridMonitor.observations.listen(seen.add);
    addTearDown(sub.cancel);

    await hybridMonitor.startMonitoring(const MonitoringOptions(sessionId: 's1'));

    // 1. Authentic Chrome with silent extension falls back after 2s grace.
    nativeEvents!.add(chromeWin32Map(eventId: 'w_silent', isAuthentic: true));
    await Future<void>.delayed(Duration.zero);
    expect(seen, isEmpty);

    await scheduler.elapse(const Duration(seconds: 2));
    expect(seen, hasLength(1));
    expect(seen.single.source, ActivitySource.win32Window);
    expect(seen.single.title, 'Instagram - Google Chrome');

    // 2. Authentic Chrome followed by extension event cancels Win32 fallback.
    nativeEvents!.add(chromeWin32Map(eventId: 'w_bridged', isAuthentic: true));
    await Future<void>.delayed(Duration.zero);
    await postExtensionEvent('ext_1');
    await scheduler.elapse(const Duration(seconds: 3));

    expect(seen, hasLength(2));
    expect(seen.last.source, ActivitySource.chromeExtension);
    expect(seen.last.identifier, 'instagram.com');
  });

  test('private Chrome windows emit immediately with null title', () async {
    final seen = <ActivityObservation>[];
    final sub = hybridMonitor.observations.listen(seen.add);
    addTearDown(sub.cancel);

    await hybridMonitor.startMonitoring(const MonitoringOptions(sessionId: 's1'));

    nativeEvents!.add(
      chromeWin32Map(
        eventId: 'w_priv',
        isAuthentic: true,
        isPrivate: true,
        title: null,
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(seen, hasLength(1));
    expect(seen.single.isIncognito, isTrue);
    expect(seen.single.title, isNull);
  });

  test('resets locked state across restart and ignores late extension events over non-Chrome', () async {
    final seen = <ActivityObservation>[];
    final sub = hybridMonitor.observations.listen(seen.add);
    addTearDown(sub.cancel);

    await hybridMonitor.startMonitoring(const MonitoringOptions(sessionId: 's1'));
    nativeEvents!.add({'isSessionLocked': true});
    await Future<void>.delayed(Duration.zero);
    await hybridMonitor.stopMonitoring();

    await hybridMonitor.startMonitoring(const MonitoringOptions(sessionId: 's2'));
    await postExtensionEvent('ext_after_restart');
    expect(seen, hasLength(1));

    // Non-Chrome foreground blocks stale Chrome extension events.
    nativeEvents!.add({
      'eventId': 'w_discord',
      'observedAt': '2026-12-27T10:00:02.000Z',
      'platform': 'windows',
      'kind': 'application',
      'identifier': 'discord.exe',
      'displayName': 'Discord',
      'source': 'win32_window',
      'granularity': 'application',
      'isAuthenticChrome': false,
    });
    await Future<void>.delayed(Duration.zero);
    await postExtensionEvent('ext_stale');
    expect(seen, hasLength(2));
    expect(seen.last.identifier, 'discord.exe');
  });
}
