import 'dart:convert';
import 'dart:io';

import 'package:echo/domain/interfaces/activity_monitor.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/platform/windows/windows_extension_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late WindowsExtensionMonitor monitor;
  late HttpClient client;

  final samplePayload = <String, Object?>{
    'eventId': 'ext_1',
    'observedAt': '2026-12-26T15:00:00.000Z',
    'platform': 'windows',
    'kind': 'website',
    'identifier': 'www.youtube.com',
    'displayName': 'www.youtube.com',
    'title': 'Top 10 Funny Fails',
    'channel': 'Comedy Central',
    'source': 'chrome_extension',
    'granularity': 'tab',
    'confidence': 1.0,
    'isForeground': true,
    'tabId': 42,
    'collectorVersion': 'extension-0.2',
  };

  setUp(() async {
    monitor = WindowsExtensionMonitor(
      port: 0,
      authToken: 'test-token-123456',
      sessionStateProvider: () => 'watching',
    );
    client = HttpClient();
    expect(await monitor.startServer(), isTrue);
  });

  tearDown(() async {
    client.close(force: true);
    await monitor.dispose();
  });

  Future<HttpClientResponse> sendRequest({
    required String method,
    required String path,
    String? token,
    String? origin,
    Object? body,
  }) async {
    final uri = Uri.parse('${monitor.bridgeUrl}$path');
    final req = await client.openUrl(method, uri);
    if (token != null) req.headers.set(WindowsExtensionMonitor.tokenHeader, token);
    if (origin != null) req.headers.set('origin', origin);
    if (body != null) {
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
    }
    return req.close();
  }

  test('rejects invalid origins, missing/bad tokens, and inactive sessions', () async {
    // Arbitrary web origin rejected even with valid token.
    final badOrigin = await sendRequest(
      method: 'GET',
      path: '/bridge/status',
      token: 'test-token-123456',
      origin: 'https://evil.example',
    );
    expect(badOrigin.statusCode, HttpStatus.forbidden);
    await badOrigin.drain<void>();

    // Missing or wrong token rejected.
    final noToken = await sendRequest(method: 'GET', path: '/bridge/status');
    expect(noToken.statusCode, HttpStatus.forbidden);
    await noToken.drain<void>();

    final wrongToken = await sendRequest(
      method: 'POST',
      path: '/bridge/event',
      token: 'wrong-token',
      origin: 'chrome-extension://abcdef',
      body: samplePayload,
    );
    expect(wrongToken.statusCode, HttpStatus.forbidden);
    await wrongToken.drain<void>();

    // Valid token while no session is active returns 409 Conflict.
    final inactive = await sendRequest(
      method: 'POST',
      path: '/bridge/event',
      token: 'test-token-123456',
      origin: 'chrome-extension://abcdef',
      body: samplePayload,
    );
    expect(inactive.statusCode, HttpStatus.conflict);
    await inactive.drain<void>();
  });

  test('accepts normalized Chrome events, tracks tabId, and delivers close_tab commands', () async {
    final received = <ActivityObservation>[];
    final sub = monitor.observations.listen(received.add);
    addTearDown(sub.cancel);

    await monitor.startMonitoring(const MonitoringOptions(sessionId: 's1'));

    final resp = await sendRequest(
      method: 'POST',
      path: '/bridge/event',
      token: 'test-token-123456',
      origin: 'chrome-extension://abcdef',
      body: samplePayload,
    );
    expect(resp.statusCode, HttpStatus.ok);
    await resp.drain<void>();
    await Future<void>.delayed(Duration.zero);

    expect(received, hasLength(1));
    expect(received.single.granularity, ActivityGranularity.tab);
    expect(received.single.title, 'Top 10 Funny Fails');
    expect(monitor.isExtensionConnected, isTrue);

    monitor.queueCloseTab(received.single);
    final statusResp = await sendRequest(
      method: 'GET',
      path: '/bridge/status',
      token: 'test-token-123456',
      origin: 'chrome-extension://abcdef',
    );
    expect(statusResp.statusCode, HttpStatus.ok);
    final decoded = jsonDecode(await utf8.decoder.bind(statusResp).join()) as Map;
    expect(decoded['sessionActive'], isTrue);
    final commands = decoded['commands'] as List;
    expect(commands, hasLength(1));
    expect((commands.single as Map)['type'], 'close_tab');
    expect((commands.single as Map)['tabId'], 42);
  });

  test('rejects malformed observation schema and non-chrome source', () async {
    await monitor.startMonitoring(const MonitoringOptions(sessionId: 's1'));
    final badPayload = Map<String, Object?>.from(samplePayload)
      ..['source'] = 'usage_stats';
    final resp = await sendRequest(
      method: 'POST',
      path: '/bridge/event',
      token: 'test-token-123456',
      body: badPayload,
    );
    expect(resp.statusCode, HttpStatus.badRequest);
    await resp.drain<void>();
  });
}
