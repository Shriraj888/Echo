import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../domain/interfaces/activity_monitor.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/permission_status.dart';
import '../../domain/services/activity_event_mapper.dart';
import 'windows_bridge_controller.dart';

/// Authenticated, loopback-only (`127.0.0.1`) HTTP bridge receiving normalized
/// browser tab observations from the Echo Chrome MV3 extension on Windows.
///
/// Security rules (`docs/02_SYSTEM_ARCHITECTURE.md`):
/// - Binds exclusively to `InternetAddress.loopbackIPv4` (never `0.0.0.0`).
/// - Validates `Host` header against `127.0.0.1:<port>` / `localhost:<port>`.
/// - Rejects web origins (only missing `Origin` or `chrome-extension://`, or an
///   exact pinned `allowedExtensionOrigin` when provided).
/// - Rejects duplicate `Origin`, `Host`, or token headers with `400`.
/// - Requires matching `X-Echo-Bridge-Token` header on every request.
/// - Enforces strict payload size, UTF-8 validity, rate limits, and schema.
/// - Rejects `POST /bridge/event` when no user-started session is active.
final class WindowsExtensionMonitor
    implements ActivityMonitor, WindowsBridgeController {
  WindowsExtensionMonitor({
    this.port = defaultPort,
    String? authToken,
    this.allowedExtensionOrigin,
    this._sessionStateProvider,
    this.maxBodyBytes = 16 * 1024,
    this.maxEventsPerWindow = 30,
    this.rateWindow = const Duration(seconds: 5),
    this.commandTtl = const Duration(seconds: 15),
    this.connectionTimeout = const Duration(seconds: 30),
    this.foregroundFreshness = const Duration(milliseconds: 2500),
  }) : _authToken = authToken ?? _generateToken();

  static const int defaultPort = 45678;
  static const String tokenHeader = 'x-echo-bridge-token';
  static final RegExp _hostnamePattern = RegExp(
    r'^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$',
  );

  final int port;
  final int maxBodyBytes;
  final int maxEventsPerWindow;
  final Duration rateWindow;
  final Duration commandTtl;
  final Duration connectionTimeout;
  final Duration foregroundFreshness;
  final String? allowedExtensionOrigin;
  String _authToken;
  final String Function()? _sessionStateProvider;

  HttpServer? _server;
  Future<bool>? _serverStartInFlight;
  bool _disposed = false;
  bool _isMonitoring = false;
  bool _sessionStartInFlight = false;
  int _monitorEpoch = 0;
  int _commandSeq = 0;

  // Monotonic heartbeat tracking immune to system clock rollbacks.
  final Stopwatch _monotonic = Stopwatch()..start();
  Duration? _lastHeartbeatElapsed;
  Duration? _lastForegroundEventElapsed;
  DateTime? _lastHeartbeatAt;
  String? _lastExtensionVersion;
  String? _lastError;
  BridgeSessionStartHandler? _sessionStartHandler;

  final StreamController<ActivityObservation> _observations =
      StreamController<ActivityObservation>.broadcast();

  final Map<String, ({int tabId, String host})> _tabsByEventId =
      <String, ({int tabId, String host})>{};
  final Set<String> _seenBridgeEventIds = <String>{};
  final List<String> _seenBridgeOrder = <String>[];
  final List<({String commandId, Map<String, Object> payload, Duration expiresAt})>
  _pendingCommands =
      <({String commandId, Map<String, Object> payload, Duration expiresAt})>[];
  final List<Duration> _eventTimestamps = <Duration>[];

  @override
  String get authToken => _authToken;

  @override
  void setAuthToken(String token) {
    final trimmed = token.trim();
    if (trimmed.length >= 16) {
      _authToken = trimmed;
    }
  }

  @override
  Future<String?> rotateAuthToken() async {
    _authToken = _generateToken();
    return _authToken;
  }

  @override
  String get bridgeUrl => 'http://127.0.0.1:${_server?.port ?? port}';

  bool get isServerRunning => _server != null;
  DateTime? get lastHeartbeatAt => _lastHeartbeatAt;
  String? get lastExtensionVersion => _lastExtensionVersion;

  @override
  String? get lastError => _lastError;

  @override
  bool get isExtensionConnected {
    final last = _lastHeartbeatElapsed;
    if (last == null) return false;
    return (_monotonic.elapsed - last) <= connectionTimeout;
  }

  /// True only when a valid foreground `chrome_extension` tab observation
  /// arrived very recently (used by `WindowsHybridMonitor` so incognito,
  /// secondary profiles, or dead extensions are never hidden for 30 seconds).
  bool get hasFreshForegroundEvent {
    final last = _lastForegroundEventElapsed;
    if (last == null) return false;
    return (_monotonic.elapsed - last) <= foregroundFreshness;
  }

  /// Called by `WindowsHybridMonitor` to notify when a session starts via the
  /// Chrome extension handoff endpoint.
  @override
  void setSessionStartHandler(BridgeSessionStartHandler? handler) {
    _sessionStartHandler = handler;
  }

  @override
  ActivityPlatform get platform => ActivityPlatform.windows;

  @override
  bool get isSimulated => false;

  @override
  String get signalDescription =>
      'Browser tabs & hostnames (Chrome extension bridge)';

  @override
  Stream<ActivityObservation> get observations => _observations.stream;

  @override
  Future<bool> get isMonitoring async => _isMonitoring;

  @override
  Future<PermissionStatus> getPermissionStatus() async {
    return _server != null
        ? PermissionStatus.notRequired
        : PermissionStatus.denied;
  }

  @override
  Future<PermissionStatus> requestPermission() async {
    final started = await startServer();
    return started ? PermissionStatus.notRequired : PermissionStatus.denied;
  }

  /// Starts the loopback-only HTTP server so the Chrome extension can connect
  /// and check readiness even before a session starts.
  Future<bool> startServer() {
    if (_disposed) return Future<bool>.value(false);
    if (_server != null) return Future<bool>.value(true);
    final inFlight = _serverStartInFlight;
    if (inFlight != null) return inFlight;
    final future = _bindServer();
    _serverStartInFlight = future;
    future.whenComplete(() {
      if (identical(_serverStartInFlight, future)) {
        _serverStartInFlight = null;
      }
    });
    return future;
  }

  Future<bool> _bindServer() async {
    _lastError = null;
    try {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
      if (_disposed) {
        await server.close(force: true);
        return false;
      }
      _server = server;
      server.listen(
        _handleRequest,
        onError: (Object error) {
          _lastError = 'Bridge server error: $error';
        },
      );
      return true;
    } on SocketException catch (err) {
      _lastError =
          'Could not bind local bridge on 127.0.0.1:$port (${err.message}).';
      return false;
    }
  }

  @override
  Future<void> startMonitoring(MonitoringOptions options) async {
    final epoch = ++_monitorEpoch;
    final ok = await startServer();
    if (!ok || _disposed || epoch != _monitorEpoch) {
      if (!ok) {
        throw StateError(
          _lastError ?? 'Could not bind Windows Chrome bridge server.',
        );
      }
      return;
    }
    _pendingCommands.clear();
    _tabsByEventId.clear();
    _seenBridgeEventIds.clear();
    _seenBridgeOrder.clear();
    _eventTimestamps.clear();
    _isMonitoring = true;
  }

  @override
  Future<void> stopMonitoring() async {
    _monitorEpoch++;
    _isMonitoring = false;
    _pendingCommands.clear();
    _tabsByEventId.clear();
    _seenBridgeEventIds.clear();
    _seenBridgeOrder.clear();
    _eventTimestamps.clear();
    _lastForegroundEventElapsed = null;
  }

  /// Queues a TTL-bounded `close_tab` command scoped to the exact `eventId` and
  /// `expectedHost` so the Chrome extension never closes a different tab.
  @override
  void queueCloseTab(ActivityObservation observation) {
    final entry = _tabsByEventId[observation.eventId];
    if (entry == null) return;
    _commandSeq++;
    final commandId = 'cmd_$_commandSeq';
    final expiresAtEpochMs = DateTime.now()
        .add(commandTtl)
        .millisecondsSinceEpoch;
    _pendingCommands.add((
      commandId: commandId,
      payload: {
        'commandId': commandId,
        'type': 'close_tab',
        'tabId': entry.tabId,
        'expectedHost': entry.host,
        'expiresAt': expiresAtEpochMs,
      },
      expiresAt: _monotonic.elapsed + commandTtl,
    ));
  }

  Future<void> _handleRequest(HttpRequest request) async {
    try {
      // 1. Reject duplicate security headers (prevents HttpException 500s).
      final origins = request.headers['origin'];
      final hosts = request.headers['host'];
      final tokens = request.headers[tokenHeader];
      if ((origins != null && origins.length > 1) ||
          (hosts != null && hosts.length > 1) ||
          (tokens != null && tokens.length > 1)) {
        await _writeJson(request.response, HttpStatus.badRequest, {
          'ok': false,
          'error': 'Duplicate security header',
        });
        return;
      }

      // 2. Host guard (prevents DNS rebinding attacks against loopback HTTP).
      final host = hosts?.first.trim().toLowerCase();
      final actualPort = _server?.port ?? port;
      if (host != null &&
          host != '127.0.0.1:$actualPort' &&
          host != 'localhost:$actualPort' &&
          host != '127.0.0.1' &&
          host != 'localhost') {
        await _writeJson(request.response, HttpStatus.forbidden, {
          'ok': false,
          'error': 'Host not allowed',
        });
        return;
      }

      // 3. Origin guard: block arbitrary web pages and optionally pin extension ID.
      final origin = origins?.first;
      if (origin != null) {
        final allowed = allowedExtensionOrigin != null &&
                allowedExtensionOrigin!.isNotEmpty
            ? origin == allowedExtensionOrigin
            : origin.startsWith('chrome-extension://');
        if (!allowed) {
          await _writeJson(request.response, HttpStatus.forbidden, {
            'ok': false,
            'error': 'Origin not allowed',
          });
          return;
        }
        request.response.headers
          ..set('Access-Control-Allow-Origin', origin)
          ..set('Vary', 'Origin');
      }

      // Handle CORS preflight from Chrome extension service workers cleanly.
      if (request.method == 'OPTIONS') {
        if (origin != null) {
          request.response.headers
            ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
            ..set(
              'Access-Control-Allow-Headers',
              'Content-Type, X-Echo-Bridge-Token',
            )
            ..set('Access-Control-Max-Age', '600');
        }
        request.response.statusCode = HttpStatus.noContent;
        await request.response.close();
        return;
      }

      // 4. Auth token guard (length-safe constant-time compare).
      final suppliedToken = tokens?.first ?? '';
      if (!_constantTimeEquals(suppliedToken, _authToken)) {
        await _writeJson(request.response, HttpStatus.forbidden, {
          'ok': false,
          'error': 'Invalid bridge token',
        });
        return;
      }

      if (request.method == 'GET' && request.uri.path == '/bridge/status') {
        _markHeartbeat();
        final includeCommands =
            request.uri.queryParameters['includeCommands'] == '1';
        final commands = (_isMonitoring && includeCommands)
            ? _activeCommands()
            : const [];
        await _writeJson(request.response, HttpStatus.ok, {
          'ok': true,
          'sessionActive': _isMonitoring,
          'state':
              _sessionStateProvider?.call() ??
              (_isMonitoring ? 'watching' : 'idle'),
          'commands': commands,
        });
        return;
      }

      if (request.method == 'POST' && request.uri.path == '/bridge/ack') {
        await _handleCommandAck(request);
        return;
      }

      if (request.method == 'POST' &&
          request.uri.path == '/bridge/session/start') {
        await _handleSessionStart(request);
        return;
      }

      if (request.method == 'POST' && request.uri.path == '/bridge/event') {
        await _handleBridgeEvent(request);
        return;
      }

      await _writeJson(request.response, HttpStatus.notFound, {
        'ok': false,
        'error': 'Not found',
      });
    } catch (_) {
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {
        // Ignore closed response stream.
      }
    }
  }

  Future<void> _handleCommandAck(HttpRequest request) async {
    final payload = await _readJsonObject(request);
    if (payload == null) return;
    final rawIds = payload['commandIds'];
    if (rawIds is! List) {
      await _writeJson(request.response, HttpStatus.badRequest, {
        'ok': false,
        'error': 'Expected commandIds list',
      });
      return;
    }
    final acked = <String>{
      for (final item in rawIds)
        if (item is String && item.isNotEmpty) item,
    };
    _pendingCommands.removeWhere((entry) => acked.contains(entry.commandId));
    await _writeJson(request.response, HttpStatus.ok, {'ok': true});
  }

  Future<void> _handleSessionStart(HttpRequest request) async {
    final handler = _sessionStartHandler;
    if (handler == null) {
      await _writeJson(request.response, HttpStatus.serviceUnavailable, {
        'ok': false,
        'error': 'Desktop session handoff is unavailable',
      });
      return;
    }
    if (_isMonitoring || _sessionStartInFlight) {
      await _writeJson(request.response, HttpStatus.conflict, {
        'ok': false,
        'error': 'A focus session is already active on desktop',
      });
      return;
    }
    if (!_allowEventRate()) {
      await _writeJson(request.response, HttpStatus.tooManyRequests, {
        'ok': false,
        'error': 'Too many bridge requests',
      });
      return;
    }

    _sessionStartInFlight = true;
    try {
      final payload = await _readJsonObject(request);
      if (payload == null) return;

      final task = payload['task'];
      final durationMin = payload['durationMin'];
      final language = payload['language'];
      if (task is! String || task.trim().isEmpty || task.trim().length > 300) {
        await _writeJson(request.response, HttpStatus.badRequest, {
          'ok': false,
          'error': 'Task must be a non-empty string up to 300 characters',
        });
        return;
      }
      if (durationMin is! int || durationMin < 1 || durationMin > 180) {
        await _writeJson(request.response, HttpStatus.badRequest, {
          'ok': false,
          'error': 'durationMin must be an integer between 1 and 180',
        });
        return;
      }
      const allowedLangs = {
        'en-IN',
        'hi-IN',
        'hinglish',
        'bn-IN',
        'gu-IN',
        'kn-IN',
        'ml-IN',
        'mr-IN',
        'od-IN',
        'pa-IN',
        'ta-IN',
        'te-IN',
      };
      final langCode = (language is String && allowedLangs.contains(language.trim()))
          ? language.trim()
          : 'en-IN';

      ({bool ok, String? sessionId, String? error}) res;
      try {
        res = await handler(
          task: task.trim(),
          durationMinutes: durationMin,
          language: langCode,
        ).timeout(const Duration(seconds: 15));
      } on TimeoutException {
        res = (
          ok: false,
          sessionId: null,
          error: 'Timed out starting desktop session',
        );
      }
      if (!res.ok) {
        await _writeJson(request.response, HttpStatus.conflict, {
          'ok': false,
          'error': res.error ?? 'Could not start desktop session',
        });
        return;
      }

      _markHeartbeat();
      await _writeJson(request.response, HttpStatus.ok, {
        'ok': true,
        'sessionId': res.sessionId,
        'mode': 'bridge',
        'sessionActive': true,
      });
    } finally {
      _sessionStartInFlight = false;
    }
  }

  Future<void> _handleBridgeEvent(HttpRequest request) async {
    if (!_isMonitoring) {
      await _writeJson(request.response, HttpStatus.conflict, {
        'ok': false,
        'error': 'No active focus session',
      });
      return;
    }
    if (!_allowEventRate()) {
      await _writeJson(request.response, HttpStatus.tooManyRequests, {
        'ok': false,
        'error': 'Too many bridge events',
      });
      return;
    }

    final epochAtStart = _monitorEpoch;
    final payload = await _readJsonObject(request);
    if (payload == null) return;

    // Re-check session epoch after awaiting body read so pre-pause events
    // cannot leak into a resumed session.
    if (!_isMonitoring || epochAtStart != _monitorEpoch) {
      await _writeJson(request.response, HttpStatus.conflict, {
        'ok': false,
        'error': 'Session changed while receiving event',
      });
      return;
    }

    final observation = ActivityEventMapper.fromPlatformMap(payload);
    final tabId = payload['tabId'];
    final hostValid =
        observation != null && _hostnamePattern.hasMatch(observation.identifier);
    final confidenceValid =
        observation != null &&
        (observation.confidence == null ||
            (!observation.confidence!.isNaN &&
                observation.confidence! >= 0 &&
                observation.confidence! <= 1));
    if (observation == null ||
        !hostValid ||
        !confidenceValid ||
        observation.platform != ActivityPlatform.windows ||
        observation.source != ActivitySource.chromeExtension ||
        observation.kind != ActivityKind.website ||
        (observation.granularity != ActivityGranularity.tab &&
            observation.granularity != ActivityGranularity.website) ||
        observation.isForeground != true ||
        observation.isIncognito == true ||
        observation.isProtected == true ||
        observation.eventId.length > 128 ||
        (observation.title != null && observation.title!.length > 500) ||
        (observation.channel != null && observation.channel!.length > 200) ||
        tabId is! int ||
        tabId <= 0) {
      await _writeJson(request.response, HttpStatus.badRequest, {
        'ok': false,
        'error': 'Invalid observation schema',
      });
      return;
    }

    // Reject duplicate eventIds BEFORE touching _tabsByEventId so a replay
    // cannot overwrite an existing event's tabId/expectedHost mapping.
    if (_seenBridgeEventIds.contains(observation.eventId)) {
      await _writeJson(request.response, HttpStatus.ok, {
        'ok': true,
        'duplicate': true,
        'sessionActive': _isMonitoring,
        'commands': _activeCommands(),
      });
      return;
    }
    _seenBridgeEventIds.add(observation.eventId);
    _seenBridgeOrder.add(observation.eventId);
    while (_seenBridgeOrder.length > 512) {
      final oldest = _seenBridgeOrder.removeAt(0);
      _seenBridgeEventIds.remove(oldest);
    }

    _markHeartbeat();
    _lastForegroundEventElapsed = _monotonic.elapsed;
    _lastExtensionVersion = observation.collectorVersion;
    _tabsByEventId.putIfAbsent(
      observation.eventId,
      () => (tabId: tabId, host: observation.identifier.toLowerCase()),
    );
    while (_tabsByEventId.length > 512) {
      _tabsByEventId.remove(_tabsByEventId.keys.first);
    }

    if (!_observations.isClosed) {
      _observations.add(observation);
    }

    await _writeJson(request.response, HttpStatus.ok, {
      'ok': true,
      'sessionActive': _isMonitoring,
      'commands': _activeCommands(),
    });
  }

  Future<Map<String, Object?>?> _readJsonObject(HttpRequest request) async {
    final List<int>? bodyBytes;
    try {
      bodyBytes = await _readBoundedBody(request);
    } on TimeoutException {
      request.response.persistentConnection = false;
      await _writeJson(request.response, HttpStatus.requestTimeout, {
        'ok': false,
        'error': 'Request body timed out',
      });
      return null;
    }
    if (bodyBytes == null) {
      request.response.persistentConnection = false;
      await _writeJson(request.response, HttpStatus.requestEntityTooLarge, {
        'ok': false,
        'error': 'Payload exceeds $maxBodyBytes byte limit',
      });
      return null;
    }
    try {
      final decoded = jsonDecode(utf8.decode(bodyBytes, allowMalformed: false));
      if (decoded is! Map) {
        throw const FormatException('Expected JSON object');
      }
      return Map<String, Object?>.from(decoded);
    } on FormatException {
      await _writeJson(request.response, HttpStatus.badRequest, {
        'ok': false,
        'error': 'Invalid JSON payload',
      });
      return null;
    }
  }

  bool _allowEventRate() {
    final now = _monotonic.elapsed;
    _eventTimestamps.removeWhere((ts) => (now - ts) > rateWindow);
    if (_eventTimestamps.length >= maxEventsPerWindow) {
      return false;
    }
    _eventTimestamps.add(now);
    return true;
  }

  void _markHeartbeat() {
    _lastHeartbeatElapsed = _monotonic.elapsed;
    _lastHeartbeatAt = DateTime.now();
  }

  Future<List<int>?> _readBoundedBody(HttpRequest request) async {
    final chunks = <int>[];
    final bodyStream = request.timeout(const Duration(seconds: 5));
    await for (final chunk in bodyStream) {
      if (chunks.length + chunk.length > maxBodyBytes) {
        return null;
      }
      chunks.addAll(chunk);
    }
    return chunks;
  }

  List<Map<String, Object>> _activeCommands() {
    if (_pendingCommands.isEmpty) return const [];
    final now = _monotonic.elapsed;
    _pendingCommands.removeWhere((entry) => now > entry.expiresAt);
    return [for (final entry in _pendingCommands) entry.payload];
  }

  Future<void> _writeJson(
    HttpResponse response,
    int statusCode,
    Map<String, Object?> body,
  ) async {
    response.statusCode = statusCode;
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(body));
    await response.close();
  }

  static String _generateToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.isEmpty || b.isEmpty) return false;
    final maxLen = a.length > b.length ? a.length : b.length;
    var diff = a.length ^ b.length;
    for (var i = 0; i < maxLen; i++) {
      final ca = i < a.length ? a.codeUnitAt(i) : 0;
      final cb = i < b.length ? b.codeUnitAt(i) : 0;
      diff |= ca ^ cb;
    }
    return diff == 0;
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _monitorEpoch++;
    _isMonitoring = false;
    _pendingCommands.clear();
    _tabsByEventId.clear();
    _seenBridgeEventIds.clear();
    _seenBridgeOrder.clear();
    _eventTimestamps.clear();
    _lastForegroundEventElapsed = null;
    await _server?.close(force: true);
    _server = null;
    await _observations.close();
  }
}
