import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/errors/echo_error.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/classification_result.dart';
import '../../domain/models/excuse_verdict.dart';
import '../../domain/models/language_mode.dart';
import '../../domain/models/session.dart';
import '../../domain/models/voice_profile.dart';
import 'echo_api_models.dart';
import 'echo_sync_models.dart';

/// Typed REST/multipart client for the Echo Express backend documented in
/// `docs/API_JSON_BODIES.md`.
///
/// Never embeds or transmits any Sarvam API key; never writes raw audio bytes
/// to disk or logs.
final class EchoApiClient {
  EchoApiClient({
    required this._baseUrlProvider,
    this._apiTokenProvider,
    http.Client? httpClient,
    this.healthTimeout = const Duration(seconds: 55),
    this.defaultTimeout = const Duration(seconds: 20),
    this.synthesisTimeout = const Duration(seconds: 45),
    this.judgeTimeout = const Duration(seconds: 45),
    this.maxUploadBytes = 10 * 1024 * 1024,
    this.maxResponseBytes = 16 * 1024 * 1024,
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsClient = httpClient == null;

  static final RegExp _voiceIdPattern = RegExp(r'^[a-zA-Z0-9_-]{3,128}$');

  final String Function() _baseUrlProvider;
  final String? Function()? _apiTokenProvider;
  final http.Client _httpClient;
  final bool _ownsClient;

  final Duration healthTimeout;
  final Duration defaultTimeout;
  final Duration synthesisTimeout;
  final Duration judgeTimeout;
  final int maxUploadBytes;
  final int maxResponseBytes;

  Uri _endpoint(String path) {
    final rawBase = _baseUrlProvider().trim();
    if (rawBase.isEmpty) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Backend base URL is empty.',
      );
    }
    final normalizedBase = rawBase.endsWith('/')
        ? rawBase.substring(0, rawBase.length - 1)
        : rawBase;
    final parsed = Uri.tryParse('$normalizedBase$path');
    if (parsed == null ||
        !parsed.hasScheme ||
        (parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Backend base URL must be a valid http:// or https:// URL.',
      );
    }
    final isLoopback =
        parsed.host == '127.0.0.1' ||
        parsed.host == 'localhost' ||
        parsed.host == '::1';
    if (kReleaseMode && parsed.scheme != 'https' && !isLoopback) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Release builds require HTTPS for non-loopback backend URLs.',
      );
    }
    return parsed;
  }

  Map<String, String> _authHeaders([
    Map<String, String> base = const {},
    bool includeAuth = true,
  ]) {
    if (!includeAuth) return base;
    final token = _apiTokenProvider?.call()?.trim();
    if (token == null || token.isEmpty) return base;
    return {...base, 'Authorization': 'Bearer $token'};
  }

  /// `GET /api/health` (retries once on transient failure).
  Future<BackendHealth> checkHealth() async {
    final json = await _getJsonWithRetry(
      '/api/health',
      timeout: healthTimeout,
      includeAuth: false,
    );
    return BackendHealth.fromJson(json);
  }

  /// `GET /api/voice/defaults` (retries once on transient failure).
  Future<VoiceDefaultsResponse> getDefaultVoices() async {
    final json = await _getJsonWithRetry(
      '/api/voice/defaults',
      timeout: defaultTimeout,
      includeAuth: false,
    );
    return VoiceDefaultsResponse.fromJson(json);
  }

  /// `POST /api/voice/preview`.
  Future<VoicePreviewResult> previewVoice({
    required String speaker,
    LanguageMode language = LanguageMode.enIn,
    String? text,
  }) async {
    final trimmedSpeaker = speaker.trim().toLowerCase();
    if (trimmedSpeaker.isEmpty) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Speaker ID is required to preview a voice.',
      );
    }
    final body = <String, Object?>{
      'speaker': trimmedSpeaker,
      'language': language.apiCode,
      if (text != null && text.trim().isNotEmpty)
        'text': _truncate(text.trim(), 300),
    };
    final json = await _postJson(
      '/api/voice/preview',
      body: body,
      timeout: synthesisTimeout,
    );
    return VoicePreviewResult.fromJson(json);
  }

  /// `POST /api/voice` (`multipart/form-data`).
  ///
  /// Client enforces explicit [consent] == `true` in addition to server-side
  /// validation. Audio bytes stay in memory only.
  Future<CreatedVoiceProfile> createVoice({
    required Uint8List audioBytes,
    required bool consent,
    LanguageMode language = LanguageMode.enIn,
    String? name,
    bool removeBackgroundNoise = true,
    String filename = 'voice.wav',
  }) async {
    if (!consent) {
      throw const EchoError(
        code: EchoErrorCode.consentRequired,
        message: 'Explicit voice-cloning consent is required.',
      );
    }
    if (audioBytes.isEmpty) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Voice audio file is required.',
      );
    }
    if (audioBytes.length > maxUploadBytes) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Audio file exceeds the 10 MB upload limit.',
      );
    }

    final uri = _endpoint('/api/voice');
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll(_authHeaders())
      ..fields['consent'] = 'true'
      ..fields['language'] = language.apiCode
      ..fields['removeBackgroundNoise'] = removeBackgroundNoise.toString();

    final trimmedName = name?.trim();
    if (trimmedName != null && trimmedName.isNotEmpty) {
      request.fields['name'] = _truncate(trimmedName, 100);
    }

    request.files.add(_audioUploadFile(filename, audioBytes));

    final response = await _sendMultipart(request, timeout: synthesisTimeout);
    if (response.statusCode == 201 || response.statusCode == 200) {
      return CreatedVoiceProfile.fromJson(_decodeJsonBytes(response.bodyBytes));
    }
    throw _mapHttpError(response);
  }

  /// `DELETE /api/voice/:id` (`204 No Content`).
  Future<void> deleteVoice(String voiceId) async {
    final trimmed = voiceId.trim();
    if (!_voiceIdPattern.hasMatch(trimmed)) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Invalid voice ID format.',
      );
    }

    final uri = _endpoint('/api/voice/$trimmed');
    final response = await _sendRequest(
      () => _httpClient.delete(uri, headers: _authHeaders()),
      timeout: defaultTimeout,
    );
    if (response.statusCode == 204 ||
        response.statusCode == 200 ||
        response.statusCode == 404) {
      return;
    }
    throw _mapHttpError(response);
  }

  /// `POST /api/classify`.
  Future<ClassificationResult> classify({
    required String task,
    required ActivityObservation activity,
  }) async {
    final trimmedTask = task.trim();
    if (trimmedTask.isEmpty) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Task description is required for classification.',
      );
    }
    final tab = TabContextDto.fromObservation(activity);
    final json = await _postJson(
      '/api/classify',
      body: {
        'task': _truncate(trimmedTask, 300),
        'tab': tab.toJson(),
        'granularity': activity.granularity.name,
      },
      timeout: defaultTimeout,
    );
    return ClassificationResult.fromJson(json);
  }

  /// `POST /api/opening`.
  Future<OpeningReply> createOpening({
    required VoiceProfile voiceProfile,
    required LanguageMode language,
    required ActivityObservation activity,
    required String task,
    int callNumber = 1,
    List<ExcuseHistoryItem> history = const [],
  }) async {
    final tab = TabContextDto.fromObservation(activity);
    final boundedHistory = history.length > 20
        ? history.sublist(history.length - 20)
        : history;
    final body = <String, Object?>{
      ..._voiceFields(voiceProfile),
      'language': language.apiCode,
      'tab': tab.toJson(),
      'task': _truncate(task.trim().isEmpty ? 'your task' : task.trim(), 300),
      'callNumber': callNumber.clamp(1, 100),
      'history': [
        for (final item in boundedHistory)
          {
            'at': item.at.millisecondsSinceEpoch,
            'text': _truncate(item.text, 1000),
            'host': _truncate(item.hostOrIdentifier, 255),
            'verdict': item.verdict.wireValue,
          },
      ],
    };
    final json = await _postJson(
      '/api/opening',
      body: body,
      timeout: synthesisTimeout,
    );
    return OpeningReply.fromJson(json);
  }

  /// `POST /api/judge` (`multipart/form-data` with JSON-encoded `tab` and
  /// `history` string fields).
  Future<ExcuseVerdict> judgeExcuse({
    required String task,
    required ActivityObservation activity,
    required LanguageMode language,
    required VoiceProfile voiceProfile,
    List<ExcuseHistoryItem> history = const [],
    int round = 1,
    String? typedExcuse,
    Uint8List? audioBytes,
    String filename = 'excuse.wav',
    String? firstExcuse,
    String? probeQuestion,
    bool emptyRetry = false,
  }) async {
    final trimmedTask = task.trim();
    if (trimmedTask.isEmpty) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Task description is required for excuse evaluation.',
      );
    }
    final trimmedTyped = typedExcuse?.trim() ?? '';
    if (trimmedTyped.isEmpty && (audioBytes == null || audioBytes.isEmpty)) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Either an audio recording or a typed excuse is required.',
      );
    }
    if (audioBytes != null && audioBytes.length > maxUploadBytes) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: 'Audio file exceeds the 10 MB upload limit.',
      );
    }

    final safeRound = round == 2 ? 2 : 1;
    final boundedHistory = history.length > 50
        ? history.sublist(history.length - 50)
        : history;
    final sanitizedHistory = [
      for (final item in boundedHistory)
        {
          'at': item.at.millisecondsSinceEpoch,
          'text': _truncate(item.text, 1000),
          'host': _truncate(item.hostOrIdentifier, 255),
          'verdict': item.verdict.wireValue,
        },
    ];
    final tab = TabContextDto.fromObservation(activity);

    final uri = _endpoint('/api/judge');
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll(_authHeaders())
      ..fields['task'] = _truncate(trimmedTask, 300)
      ..fields['tab'] = jsonEncode(tab.toJson())
      ..fields['history'] = jsonEncode(sanitizedHistory)
      ..fields['round'] = '$safeRound'
      ..fields['language'] = language.apiCode
      ..fields['emptyRetry'] = emptyRetry.toString();

    final voice = _voiceFields(voiceProfile);
    for (final entry in voice.entries) {
      if (entry.value != null) {
        request.fields[entry.key] = entry.value.toString();
      }
    }

    if (trimmedTyped.isNotEmpty) {
      request.fields['typedExcuse'] = _truncate(trimmedTyped, 1000);
    }
    if (safeRound == 2) {
      final first = firstExcuse?.trim();
      final probe = probeQuestion?.trim();
      if (first != null && first.isNotEmpty) {
        request.fields['firstExcuse'] = _truncate(first, 1000);
      }
      if (probe != null && probe.isNotEmpty) {
        request.fields['probeQuestion'] = _truncate(probe, 1000);
      }
    }
    if (audioBytes != null) {
      request.files.add(_audioUploadFile(filename, audioBytes));
    }

    final response = await _sendMultipart(request, timeout: judgeTimeout);
    if (response.statusCode == 200) {
      return ExcuseVerdict.fromJson(_decodeJsonBytes(response.bodyBytes));
    }
    throw _mapHttpError(response);
  }

  Map<String, Object?> _voiceFields(VoiceProfile profile) {
    if (profile.source == VoiceSource.clone) {
      final voiceId = profile.voiceId?.trim();
      if (voiceId == null || voiceId.isEmpty) {
        throw const EchoError(
          code: EchoErrorCode.validationError,
          message: "voiceId is required when voiceSource is 'clone'.",
        );
      }
      return {'voiceSource': VoiceSource.clone.wireValue, 'voiceId': voiceId};
    }

    final speaker = profile.speakerId?.trim().toLowerCase();
    if (speaker == null || speaker.isEmpty) {
      throw const EchoError(
        code: EchoErrorCode.validationError,
        message: "Bulbul speaker is required when voiceSource is 'bulbul'.",
      );
    }
    return {'voiceSource': VoiceSource.bulbul.wireValue, 'speaker': speaker};
  }

  Future<Map<String, Object?>> _getJsonWithRetry(
    String path, {
    required Duration timeout,
    bool includeAuth = true,
  }) async {
    final uri = _endpoint(path);
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await _sendRequest(
          () => _httpClient.get(
            uri,
            headers: _authHeaders(const {}, includeAuth),
          ),
          timeout: timeout,
        );
        if (response.statusCode == 200) {
          return _decodeJsonBytes(response.bodyBytes);
        }
        final mapped = _mapHttpError(response);
        if (attempt == 0 && mapped.retryable && response.statusCode >= 500) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          continue;
        }
        throw mapped;
      } on EchoError catch (err) {
        if (attempt == 0 &&
            err.retryable &&
            err.code != EchoErrorCode.rateLimited &&
            err.code != EchoErrorCode.providerTimeout) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          continue;
        }
        rethrow;
      }
    }
    throw const EchoError(
      code: EchoErrorCode.providerUnavailable,
      message: 'Backend request failed.',
      retryable: true,
    );
  }

  Future<Map<String, Object?>> _postJson(
    String path, {
    required Map<String, Object?> body,
    required Duration timeout,
    bool includeAuth = true,
  }) async {
    final uri = _endpoint(path);
    final response = await _sendRequest(
      () => _httpClient.post(
        uri,
        headers: _authHeaders(
          const {'Content-Type': 'application/json'},
          includeAuth,
        ),
        body: jsonEncode(body),
      ),
      timeout: timeout,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return _decodeJsonBytes(response.bodyBytes);
    }
    throw _mapHttpError(response);
  }

  Future<http.Response> _sendMultipart(
    http.MultipartRequest request, {
    required Duration timeout,
  }) async {
    try {
      final deadline = DateTime.now().add(timeout);
      final streamed = await _httpClient.send(request).timeout(timeout);
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        throw TimeoutException('Multipart request timed out.');
      }
      return await http.Response.fromStream(streamed).timeout(remaining);
    } on TimeoutException {
      if (kDebugMode) {
        debugPrint('[echo-api] multipart timeout ${request.url}');
      }
      throw const EchoError(
        code: EchoErrorCode.providerTimeout,
        message: 'Backend request timed out.',
        retryable: true,
      );
    } on http.ClientException catch (err) {
      if (kDebugMode) {
        debugPrint('[echo-api] multipart ClientException ${request.url}: $err');
      }
      throw const EchoError(
        code: EchoErrorCode.providerUnavailable,
        message: 'Could not reach the Echo backend.',
        retryable: true,
      );
    } on Exception catch (err) {
      if (kDebugMode) {
        debugPrint('[echo-api] multipart error ${request.url}: $err');
      }
      throw const EchoError(
        code: EchoErrorCode.providerUnavailable,
        message: 'Could not reach the Echo backend.',
        retryable: true,
      );
    }
  }

  Future<http.Response> _sendRequest(
    Future<http.Response> Function() send, {
    required Duration timeout,
  }) async {
    try {
      return await send().timeout(timeout);
    } on TimeoutException {
      if (kDebugMode) {
        debugPrint('[echo-api] request timeout');
      }
      throw const EchoError(
        code: EchoErrorCode.providerTimeout,
        message: 'Backend request timed out.',
        retryable: true,
      );
    } on http.ClientException catch (err) {
      if (kDebugMode) {
        debugPrint('[echo-api] ClientException: $err');
      }
      throw const EchoError(
        code: EchoErrorCode.providerUnavailable,
        message: 'Could not reach the Echo backend.',
        retryable: true,
      );
    } on Exception catch (err) {
      if (kDebugMode) {
        debugPrint('[echo-api] request error: $err');
      }
      throw const EchoError(
        code: EchoErrorCode.providerUnavailable,
        message: 'Could not reach the Echo backend.',
        retryable: true,
      );
    }
  }

  Map<String, Object?> _decodeJsonBytes(Uint8List bytes) {
    if (bytes.length > maxResponseBytes) {
      throw const EchoError(
        code: EchoErrorCode.internalError,
        message: 'Backend response exceeded the safety size limit.',
      );
    }
    if (bytes.isEmpty) return const {};
    final rawBody = utf8.decode(bytes, allowMalformed: true);
    if (rawBody.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map<String, Object?>) return decoded;
      if (decoded is Map) return Map<String, Object?>.from(decoded);
    } on FormatException {
      throw const EchoError(
        code: EchoErrorCode.internalError,
        message: 'Backend returned malformed JSON.',
      );
    }
    throw const EchoError(
      code: EchoErrorCode.internalError,
      message: 'Backend returned an unexpected response shape.',
    );
  }

  EchoError _mapHttpError(http.Response response) {
    String? serverMessage;
    try {
      final raw = utf8.decode(response.bodyBytes, allowMalformed: true);
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded['error'] is String) {
        serverMessage = decoded['error'] as String;
      }
    } on FormatException {
      serverMessage = null;
    }

    final status = response.statusCode;
    if (kDebugMode) {
      debugPrint(
        '[echo-api] HTTP $status ${response.request?.url.path ?? ""}: ${serverMessage ?? ""}',
      );
    }
    return switch (status) {
      400 => EchoError(
        code: (serverMessage?.toLowerCase().contains('consent') ?? false)
            ? EchoErrorCode.consentRequired
            : EchoErrorCode.validationError,
        message: serverMessage ?? 'Invalid request sent to Echo backend.',
      ),
      401 => EchoError(
        code: EchoErrorCode.unauthenticated,
        message:
            serverMessage ?? 'Unauthorized — sign in again or check ECHO_API_TOKEN.',
      ),
      403 => EchoError(
        code: EchoErrorCode.forbidden,
        message: serverMessage ?? 'Request origin was rejected by the backend.',
      ),
      404 => EchoError(
        code: EchoErrorCode.voiceNotFound,
        message: serverMessage ?? 'Requested resource was not found.',
      ),
      413 => EchoError(
        code: EchoErrorCode.validationError,
        message: serverMessage ?? 'Audio upload exceeds the 10 MB limit.',
      ),
      429 => () {
        final retryAfter = response.headers['retry-after'];
        final seconds = retryAfter != null ? int.tryParse(retryAfter.trim()) : null;
        return EchoError(
          code: EchoErrorCode.rateLimited,
          message: seconds != null && seconds > 0
              ? 'Rate limited. Please wait ${seconds}s and try again.'
              : (serverMessage ?? 'Rate limited. Please wait and try again.'),
          retryable: true,
        );
      }(),
      502 || 503 => EchoError(
        code: EchoErrorCode.providerUnavailable,
        message: serverMessage ?? 'Echo AI provider is temporarily unavailable.',
        retryable: true,
      ),
      _ => EchoError(
        code: EchoErrorCode.internalError,
        message: serverMessage ?? 'Backend returned HTTP $status.',
        retryable: status >= 500,
      ),
    };
  }

  /// `POST /api/auth/signup`.
  Future<EchoAuthResult> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final trimmedName = displayName?.trim();
    final json = await _postJson(
      '/api/auth/signup',
      body: {
        'email': email.trim(),
        'password': password,
        if (trimmedName != null && trimmedName.isNotEmpty)
          'displayName': trimmedName,
      },
      timeout: healthTimeout,
      includeAuth: false,
    );
    return EchoAuthResult.fromJson(json);
  }

  /// `POST /api/auth/login`.
  Future<EchoAuthResult> signIn({
    required String email,
    required String password,
  }) async {
    final json = await _postJson(
      '/api/auth/login',
      body: {'email': email.trim(), 'password': password},
      timeout: healthTimeout,
      includeAuth: false,
    );
    return EchoAuthResult.fromJson(json);
  }

  /// `POST /api/auth/refresh`.
  Future<EchoAuthResult> refreshAuth(String refreshToken) async {
    final json = await _postJson(
      '/api/auth/refresh',
      body: {'refreshToken': refreshToken},
      timeout: defaultTimeout,
      includeAuth: false,
    );
    return EchoAuthResult.fromJson(json);
  }

  /// `POST /api/auth/logout`.
  Future<void> signOut() async {
    final uri = _endpoint('/api/auth/logout');
    try {
      await _sendRequest(
        () => _httpClient.post(uri, headers: _authHeaders()),
        timeout: defaultTimeout,
      );
    } on EchoError {
      // Local sign-out proceeds even if network logout fails.
    }
  }

  /// `GET /api/auth/me`.
  Future<EchoAuthUser> getMe() async {
    final json = await _getJsonWithRetry('/api/auth/me', timeout: defaultTimeout);
    final raw = json['user'];
    return EchoAuthUser.fromJson(
      raw is Map ? Map<String, Object?>.from(raw) : const {},
    );
  }

  SyncStateSnapshot _parseSyncSnapshot(Uint8List bytes) {
    try {
      return SyncStateSnapshot.fromJson(_decodeJsonBytes(bytes));
    } on FormatException {
      throw const EchoError(
        code: EchoErrorCode.internalError,
        message: 'Backend returned malformed sync state.',
      );
    }
  }

  /// `GET /api/sync/state?sinceRev=<rev>&sinceSettingsRev=<sRev>`.
  Future<SyncStateSnapshot> getSyncState({
    int? sinceRev,
    int? sinceSettingsRev,
  }) async {
    final params = <String>[
      if (sinceRev != null) 'sinceRev=$sinceRev',
      if (sinceSettingsRev != null) 'sinceSettingsRev=$sinceSettingsRev',
    ];
    final query = params.isEmpty ? '' : '?${params.join('&')}';
    final uri = _endpoint('/api/sync/state$query');
    final response = await _sendRequest(
      () => _httpClient.get(uri, headers: _authHeaders()),
      timeout: defaultTimeout,
    );
    if (response.statusCode == 200) {
      return _parseSyncSnapshot(response.bodyBytes);
    }
    throw _mapHttpError(response);
  }

  /// `PUT /api/sync/settings`.
  Future<SyncStateSnapshot> putSyncSettings(
    Map<String, Object?> settings,
  ) async {
    final uri = _endpoint('/api/sync/settings');
    final response = await _sendRequest(
      () => _httpClient.put(
        uri,
        headers: _authHeaders(const {'Content-Type': 'application/json'}),
        body: jsonEncode({'settings': settings}),
      ),
      timeout: defaultTimeout,
    );
    if (response.statusCode == 200) {
      return _parseSyncSnapshot(response.bodyBytes);
    }
    throw _mapHttpError(response);
  }

  /// `PUT /api/sync/session` (returns `conflict: true` on HTTP `409`).
  Future<PutSessionResult> putSyncSession({
    required int expectedRevision,
    required Map<String, Object?>? activeSession,
    String? activeDeviceId,
    String? activeCallDeviceId,
    Duration? timeout,
  }) async {
    final uri = _endpoint('/api/sync/session');
    final response = await _sendRequest(
      () => _httpClient.put(
        uri,
        headers: _authHeaders(const {'Content-Type': 'application/json'}),
        body: jsonEncode({
          'expectedRevision': expectedRevision,
          'activeSession': activeSession,
          'activeDeviceId': activeDeviceId,
          'activeCallDeviceId': activeCallDeviceId,
        }),
      ),
      timeout: timeout ?? defaultTimeout,
    );
    if (response.statusCode == 200) {
      return PutSessionResult(
        ok: true,
        state: _parseSyncSnapshot(response.bodyBytes),
      );
    }
    if (response.statusCode == 409) {
      return PutSessionResult(
        ok: false,
        conflict: true,
        state: _parseSyncSnapshot(response.bodyBytes),
      );
    }
    throw _mapHttpError(response);
  }

  /// `GET /api/sync/recaps?limit=<n>`.
  Future<List<SessionRecap>> getSyncRecaps({int limit = 50}) async {
    final uri = _endpoint('/api/sync/recaps?limit=${limit.clamp(1, 100)}');
    final response = await _sendRequest(
      () => _httpClient.get(uri, headers: _authHeaders()),
      timeout: defaultTimeout,
    );
    if (response.statusCode != 200) {
      throw _mapHttpError(response);
    }
    final json = _decodeJsonBytes(response.bodyBytes);
    final raw = json['recaps'];
    final out = <SessionRecap>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final parsed = SessionRecap.tryFromJson(
            Map<String, Object?>.from(item),
          );
          if (parsed != null) out.add(parsed);
        }
      }
    }
    return out;
  }

  /// `POST /api/sync/recaps` (single or batch upsert).
  Future<void> postSyncRecaps(List<SessionRecap> recaps) async {
    if (recaps.isEmpty) return;
    await _postJson(
      '/api/sync/recaps',
      body: {
        'recaps': [for (final r in recaps) r.toJson()],
      },
      timeout: defaultTimeout,
    );
  }

  /// `DELETE /api/sync/recaps`.
  Future<void> deleteSyncRecaps() async {
    final uri = _endpoint('/api/sync/recaps');
    final response = await _sendRequest(
      () => _httpClient.delete(uri, headers: _authHeaders()),
      timeout: defaultTimeout,
    );
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw _mapHttpError(response);
    }
  }

  static http.MultipartFile _audioUploadFile(
    String filename,
    Uint8List audioBytes,
  ) {
    final lower = filename.trim().toLowerCase();
    final subtype = switch (lower) {
      _ when lower.endsWith('.mp3') => 'mpeg',
      _ when lower.endsWith('.m4a') || lower.endsWith('.mp4') => 'mp4',
      _ when lower.endsWith('.ogg') || lower.endsWith('.opus') => 'ogg',
      _ when lower.endsWith('.flac') => 'flac',
      _ when lower.endsWith('.webm') => 'webm',
      _ => 'wav',
    };
    return http.MultipartFile.fromBytes(
      'file',
      audioBytes,
      filename: filename,
      contentType: http.MediaType('audio', subtype),
    );
  }

  static String _truncate(String value, int maxLength) =>
      TabContextDto.sanitizeAndTruncate(value, maxLength);

  void dispose() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }
}
