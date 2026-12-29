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
    // Health check without includeCommands=1 must NOT drain queued commands.
    final plainStatusResp = await sendRequest(
      method: 'GET',
      path: '/bridge/status',
      token: 'test-token-123456',
      origin: 'chrome-extension://abcdef',
    );
    expect(plainStatusResp.statusCode, HttpStatus.ok);
    final plainDecoded =
        jsonDecode(await utf8.decoder.bind(plainStatusResp).join()) as Map;
    expect(plainDecoded['commands'] as List, isEmpty);

    // Polling with includeCommands=1 returns commands until explicitly acked.
    final statusResp = await sendRequest(
      method: 'GET',
      path: '/bridge/status?includeCommands=1',
      token: 'test-token-123456',
      origin: 'chrome-extension://abcdef',
    );
    expect(statusResp.statusCode, HttpStatus.ok);
    final decoded = jsonDecode(await utf8.decoder.bind(statusResp).join()) as Map;
    expect(decoded['sessionActive'], isTrue);
    final commands = decoded['commands'] as List;
    expect(commands, hasLength(1));
    final cmd = commands.single as Map;
    expect(cmd['type'], 'close_tab');
    expect(cmd['tabId'], 42);
    expect(cmd['expectedHost'], 'www.youtube.com');
    final commandId = cmd['commandId'] as String;

    final ackResp = await sendRequest(
      method: 'POST',
      path: '/bridge/ack',
      token: 'test-token-123456',
      origin: 'chrome-extension://abcdef',
      body: {'commandIds': [commandId]},
    );
    expect(ackResp.statusCode, HttpStatus.ok);
    await ackResp.drain<void>();

    final afterAckResp = await sendRequest(
      method: 'GET',
      path: '/bridge/status?includeCommands=1',
      token: 'test-token-123456',
      origin: 'chrome-extension://abcdef',
    );
    final afterAck =
        jsonDecode(await utf8.decoder.bind(afterAckResp).join()) as Map;
    expect(afterAck['commands'] as List, isEmpty);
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

    // Spoofed application kind or incognito flag must be rejected with 400.
    final spoofedKind = Map<String, Object?>.from(samplePayload)
      ..['kind'] = 'application';
    final kindResp = await sendRequest(
      method: 'POST',
      path: '/bridge/event',
      token: 'test-token-123456',
      body: spoofedKind,
    );
    expect(kindResp.statusCode, HttpStatus.badRequest);
    await kindResp.drain<void>();

    final spoofedIncognito = Map<String, Object?>.from(samplePayload)
      ..['isIncognito'] = true;
    final incResp = await sendRequest(
      method: 'POST',
      path: '/bridge/event',
      token: 'test-token-123456',
      body: spoofedIncognito,
    );
    expect(incResp.statusCode, HttpStatus.badRequest);
    await incResp.drain<void>();
  });

  test('supports POST /bridge/session/start handoff and includes close_tab metadata', () async {
    String? receivedTask;
    int? receivedDuration;
    monitor.setSessionStartHandler(({
      required String task,
      required int durationMinutes,
      required String language,
    }) async {
      receivedTask = task;
      receivedDuration = durationMinutes;
      await monitor.startMonitoring(const MonitoringOptions(sessionId: 's_handoff'));
      return (ok: true, sessionId: 's_handoff', error: null);
    });

    final startResp = await sendRequest(
      method: 'POST',
      path: '/bridge/session/start',
      token: 'test-token-123456',
      origin: 'chrome-extension://abcdef',
      body: {'task': 'Finish Echo Slice 1', 'durationMin': 30, 'language': 'en-IN'},
    );
    expect(startResp.statusCode, HttpStatus.ok);
    final startJson = jsonDecode(await utf8.decoder.bind(startResp).join()) as Map;
    expect(startJson['sessionId'], 's_handoff');
    expect(startJson['mode'], 'bridge');
    expect(receivedTask, 'Finish Echo Slice 1');
    expect(receivedDuration, 30);

    // Duplicate handoff while active returns 409 Conflict.
    final dupResp = await sendRequest(
      method: 'POST',
      path: '/bridge/session/start',
      token: 'test-token-123456',
      body: {'task': 'Second', 'durationMin': 25, 'language': 'en-IN'},
    );
    expect(dupResp.statusCode, HttpStatus.conflict);
    await dupResp.drain<void>();
  });
}
