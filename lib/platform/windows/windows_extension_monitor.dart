import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../domain/interfaces/activity_monitor.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/permission_status.dart';
import '../../domain/services/activity_event_mapper.dart';

/// Authenticated, loopback-only (`127.0.0.1`) HTTP bridge receiving normalized
/// browser tab observations from the Echo Chrome MV3 extension on Windows.
///
/// Security rules (`docs/02_SYSTEM_ARCHITECTURE.md`):
/// - Binds exclusively to `InternetAddress.loopbackIPv4` (never `0.0.0.0`).
/// - Rejects web origins (only missing `Origin` or `chrome-extension://`).
/// - Requires matching `X-Echo-Bridge-Token` header on every request.
/// - Enforces a 16 KB max body size and strict schema validation.
/// - Rejects `POST /bridge/event` when no user-started session is active.
final class WindowsExtensionMonitor implements ActivityMonitor {
  WindowsExtensionMonitor({
    this.port = defaultPort,
    String? authToken,
    this._sessionStateProvider,
    this.maxBodyBytes = 16 * 1024,
  }) : _authToken = authToken ?? _generateToken();

  static const int defaultPort = 45678;
  static const String tokenHeader = 'x-echo-bridge-token';

  final int port;
  final int maxBodyBytes;
  final String _authToken;
  final String Function()? _sessionStateProvider;

  HttpServer? _server;
  bool _isMonitoring = false;
  DateTime? _lastHeartbeatAt;
  String? _lastExtensionVersion;
  String? _lastError;

  final StreamController<ActivityObservation> _observations =
      StreamController<ActivityObservation>.broadcast();

  final Map<String, int> _tabIdsByEventId = <String, int>{};
  final Map<String, int> _tabIdsByHost = <String, int>{};
  final List<Map<String, Object>> _pendingCommands = <Map<String, Object>>[];

  String get authToken => _authToken;
  String get bridgeUrl => 'http://127.0.0.1:${_server?.port ?? port}';
  bool get isServerRunning => _server != null;
  DateTime? get lastHeartbeatAt => _lastHeartbeatAt;
  String? get lastExtensionVersion => _lastExtensionVersion;
  String? get lastError => _lastError;

  bool get isExtensionConnected {
    final last = _lastHeartbeatAt;
    if (last == null) return false;
    return DateTime.now().difference(last) <= const Duration(seconds: 30);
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
    return PermissionStatus.notRequired;
  }

  @override
  Future<PermissionStatus> requestPermission() async {
    await startServer();
    return PermissionStatus.notRequired;
  }

  /// Starts the loopback-only HTTP server so the Chrome extension can connect
  /// and check readiness even before a session starts.
  Future<bool> startServer() async {
    if (_server != null) return true;
    _lastError = null;
    try {
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
      _server!.listen(
        _handleRequest,
        onError: (Object error) {
          _lastError = 'Bridge server error: $error';
        },
      );
      return true;
    } on SocketException catch (err) {
      _lastError = 'Could not bind local bridge on 127.0.0.1:$port (${err.message}).';
      return false;
    }
  }

  @override
  Future<void> startMonitoring(MonitoringOptions options) async {
    await startServer();
    _pendingCommands.clear();
    _isMonitoring = true;
  }

  @override
  Future<void> stopMonitoring() async {
    _isMonitoring = false;
    _pendingCommands.clear();
  }

  /// Queues a `close_tab` command for the Chrome extension to execute after
  /// Windows' visible 10-second countdown completes.
  void queueCloseTab(ActivityObservation observation) {
    final tabId =
        _tabIdsByEventId[observation.eventId] ??
        _tabIdsByHost[observation.identifier.toLowerCase()];
    if (tabId == null) return;
    _pendingCommands.add({'type': 'close_tab', 'tabId': tabId});
  }

  Future<void> _handleRequest(HttpRequest request) async {
    try {
      // 1. Origin guard: block arbitrary web pages from probing the bridge.
      final origin = request.headers.value('origin');
      if (origin != null && !origin.startsWith('chrome-extension://')) {
        await _writeJson(request.response, HttpStatus.forbidden, {
          'ok': false,
          'error': 'Origin not allowed',
        });
        return;
      }

      // Handle CORS preflight from Chrome extension service workers cleanly.
      if (request.method == 'OPTIONS') {
        if (origin != null) {
          request.response.headers
            ..set('Access-Control-Allow-Origin', origin)
            ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
            ..set(
              'Access-Control-Allow-Headers',
              'Content-Type, X-Echo-Bridge-Token',
            );
        }
        request.response.statusCode = HttpStatus.noContent;
        await request.response.close();
        return;
      }

      if (origin != null) {
        request.response.headers.set('Access-Control-Allow-Origin', origin);
      }

      // 2. Auth token guard (constant-time compare).
      final suppliedToken = request.headers.value(tokenHeader) ?? '';
      if (!_constantTimeEquals(suppliedToken, _authToken)) {
        await _writeJson(request.response, HttpStatus.forbidden, {
          'ok': false,
          'error': 'Invalid bridge token',
        });
        return;
      }

      if (request.method == 'GET' && request.uri.path == '/bridge/status') {
        _lastHeartbeatAt = DateTime.now();
        final commands = _drainCommands();
        await _writeJson(request.response, HttpStatus.ok, {
          'ok': true,
          'sessionActive': _isMonitoring,
          'state': _sessionStateProvider?.call() ?? (_isMonitoring ? 'watching' : 'idle'),
          'commands': commands,
        });
        return;
      }

      if (request.method == 'POST' && request.uri.path == '/bridge/event') {
        if (!_isMonitoring) {
          await _writeJson(request.response, HttpStatus.conflict, {
            'ok': false,
            'error': 'No active focus session',
          });
          return;
        }

        final bodyBytes = await _readBoundedBody(request);
        if (bodyBytes == null) {
          await _writeJson(
            request.response,
            HttpStatus.requestEntityTooLarge,
            {'ok': false, 'error': 'Payload exceeds 16 KB limit'},
          );
          return;
        }

        Map<String, Object?> payload;
        try {
          final decoded = jsonDecode(utf8.decode(bodyBytes, allowMalformed: true));
          if (decoded is! Map) {
            throw const FormatException('Expected JSON object');
          }
          payload = Map<String, Object?>.from(decoded);
        } on FormatException {
          await _writeJson(request.response, HttpStatus.badRequest, {
            'ok': false,
            'error': 'Invalid JSON payload',
          });
          return;
        }

        final observation = ActivityEventMapper.fromPlatformMap(payload);
        if (observation == null ||
            observation.platform != ActivityPlatform.windows ||
            observation.source != ActivitySource.chromeExtension) {
          await _writeJson(request.response, HttpStatus.badRequest, {
            'ok': false,
            'error': 'Invalid observation schema',
          });
          return;
        }

        _lastHeartbeatAt = DateTime.now();
        _lastExtensionVersion = observation.collectorVersion;
        final tabId = payload['tabId'];
        if (tabId is int) {
          _tabIdsByEventId[observation.eventId] = tabId;
          _tabIdsByHost[observation.identifier.toLowerCase()] = tabId;
          if (_tabIdsByEventId.length > 256) {
            _tabIdsByEventId.remove(_tabIdsByEventId.keys.first);
          }
        }

        if (!_observations.isClosed) {
          _observations.add(observation);
        }

        await _writeJson(request.response, HttpStatus.ok, {
          'ok': true,
          'sessionActive': _isMonitoring,
          'commands': _drainCommands(),
        });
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

  Future<List<int>?> _readBoundedBody(HttpRequest request) async {
    final chunks = <int>[];
    await for (final chunk in request) {
      if (chunks.length + chunk.length > maxBodyBytes) {
        return null;
      }
      chunks.addAll(chunk);
    }
    return chunks;
  }

  List<Map<String, Object>> _drainCommands() {
    if (_pendingCommands.isEmpty) return const [];
    final copy = List<Map<String, Object>>.from(_pendingCommands);
    _pendingCommands.clear();
    return copy;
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
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length || a.isEmpty) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<void> dispose() async {
    _isMonitoring = false;
    _pendingCommands.clear();
    await _server?.close(force: true);
    _server = null;
    await _observations.close();
  }
}
