import 'dart:convert';
import 'dart:typed_data';

import 'package:echo/core/errors/echo_error.dart';
import 'package:echo/data/api/echo_api_adapters.dart';
import 'package:echo/data/api/echo_api_client.dart';
import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/domain/models/classification_result.dart';
import 'package:echo/domain/models/excuse_verdict.dart';
import 'package:echo/domain/models/language_mode.dart';
import 'package:echo/domain/models/session.dart';
import 'package:echo/domain/models/voice_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final sampleTime = DateTime.utc(2026, 12, 26, 12, 0, 0);

  final androidApp = ActivityObservation(
    eventId: 'e1',
    observedAt: sampleTime,
    platform: ActivityPlatform.android,
    kind: ActivityKind.application,
    identifier: 'com.google.android.youtube',
    displayName: 'YouTube',
    source: ActivitySource.usageStats,
    granularity: ActivityGranularity.application,
  );

  final windowsTab = ActivityObservation(
    eventId: 'e2',
    observedAt: sampleTime,
    platform: ActivityPlatform.windows,
    kind: ActivityKind.website,
    identifier: 'www.youtube.com',
    displayName: 'YouTube',
    title: 'Top 10 Funny Fails',
    channel: 'Comedy Central',
    source: ActivitySource.chromeExtension,
    granularity: ActivityGranularity.tab,
  );

  const bulbulVoice = VoiceProfile(
    source: VoiceSource.bulbul,
    language: LanguageMode.enIn,
    speakerId: 'shubh',
    displayName: 'Shubh',
  );

  const cloneVoice = VoiceProfile(
    source: VoiceSource.clone,
    language: LanguageMode.hinglish,
    voiceId: 'voice_abc123',
    displayName: 'My Voice',
    cloneConsentGranted: true,
  );

  group('EchoApiClient contract', () {
    test('GET /api/health and GET /api/voice/defaults parse exact schemas', () async {
      var healthCalls = 0;
      final client = EchoApiClient(
        baseUrlProvider: () => 'http://127.0.0.1:8787/',
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/health') {
            healthCalls++;
            // Simulate transient 503 on first call to confirm single GET retry.
            if (healthCalls == 1) {
              return http.Response('{"error":"busy"}', 503);
            }
            return http.Response(
              jsonEncode({
                'ok': true,
                'sarvamConfigured': true,
                'capabilities': [
                  'granularity',
                  'windowTitle',
                  'judgeFallbackFlag',
                  'cloneFallback',
                  'sttLanguageAdapt',
                  'audioValidation',
                ],
              }),
              200,
            );
          }
          if (request.url.path == '/api/voice/defaults') {
            return http.Response(
              jsonEncode({
                'model': 'bulbul:v3',
                'voices': [
                  {
                    'id': 'shubh',
                    'name': 'Shubh',
                    'gender': 'male',
                    'tone': 'Warm, balanced',
                    'default': true,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('not found', 404);
        }),
      );
      addTearDown(client.dispose);

      final health = await client.checkHealth();
      expect(healthCalls, 2);
      expect(health.ok, isTrue);
      expect(health.isReady, isTrue);
      expect(health.hasCapability('cloneFallback'), isTrue);
      expect(health.hasCapability('sttLanguageAdapt'), isTrue);

      final defaults = await client.getDefaultVoices();
      expect(defaults.model, 'bulbul:v3');
      expect(defaults.voices.single.id, 'shubh');
      expect(defaults.voices.single.isDefault, isTrue);
    });

    test('POST /api/voice/preview sends lowercased speaker and language', () async {
      late Map<String, Object?> sentBody;
      final client = EchoApiClient(
        baseUrlProvider: () => 'http://127.0.0.1:8787',
        httpClient: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/voice/preview');
          sentBody = Map<String, Object?>.from(
            jsonDecode(request.body) as Map,
          );
          return http.Response(
            jsonEncode({'text': 'Preview line', 'audioB64': 'AAAA'}),
            200,
          );
        }),
      );
      addTearDown(client.dispose);

      final preview = await client.previewVoice(
        speaker: ' Priya ',
        language: LanguageMode.hinglish,
      );
      expect(sentBody['speaker'], 'priya');
      expect(sentBody['language'], 'hinglish');
      expect(preview.text, 'Preview line');
      expect(preview.audioB64, 'AAAA');
    });

    test('POST /api/voice enforces explicit consent and DELETE handles 204/404', () async {
      final client = EchoApiClient(
        baseUrlProvider: () => 'http://127.0.0.1:8787',
        httpClient: MockClient.streaming((request, bodyStream) async {
          if (request.method == 'POST' && request.url.path == '/api/voice') {
            final bodyBytes = await bodyStream.toBytes();
            final raw = utf8.decode(bodyBytes, allowMalformed: true);
            expect(raw, contains('name="consent"'));
            expect(raw, contains('true'));
            expect(raw, contains('name="file"'));
            expect(raw.toLowerCase(), contains('content-type: audio/wav'));
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'voiceId': 'voice_new_1',
                    'referenceText': 'Hello Echo',
                    'backgroundNoiseRemoved': true,
                  }),
                ),
              ),
              201,
            );
          }
          if (request.method == 'DELETE' &&
              request.url.path == '/api/voice/voice_new_1') {
            return http.StreamedResponse(const Stream.empty(), 204);
          }
          return http.StreamedResponse(const Stream.empty(), 404);
        }),
      );
      addTearDown(client.dispose);

      await expectLater(
        () => client.createVoice(
          audioBytes: Uint8List.fromList([1, 2, 3]),
          consent: false,
        ),
        throwsA(
          isA<EchoError>().having(
            (e) => e.code,
            'code',
            EchoErrorCode.consentRequired,
          ),
        ),
      );

      final created = await client.createVoice(
        audioBytes: Uint8List.fromList([1, 2, 3, 4]),
        consent: true,
        language: LanguageMode.enIn,
        name: 'My Echo Voice',
      );
      expect(created.voiceId, 'voice_new_1');
      expect(created.backgroundNoiseRemoved, isTrue);

      await client.deleteVoice('voice_new_1');
      await expectLater(
        () => client.deleteVoice('bad id!'),
        throwsA(
          isA<EchoError>().having(
            (e) => e.code,
            'code',
            EchoErrorCode.validationError,
          ),
        ),
      );
    });

    test('POST /api/classify maps TabContext honestly for Windows and Android', () async {
      final capturedBodies = <Map<String, Object?>>[];
      final client = EchoApiClient(
        baseUrlProvider: () => 'http://127.0.0.1:8787',
        httpClient: MockClient((request) async {
          expect(request.url.path, '/api/classify');
          capturedBodies.add(
            Map<String, Object?>.from(jsonDecode(request.body) as Map),
          );
          return http.Response(
            jsonEncode({
              'label': 'drifting',
              'pDrift': 0.91,
              'probabilities': {
                'on_task': 0.04,
                'unsure': 0.05,
                'drifting': 0.91,
              },
            }),
            200,
          );
        }),
      );
      addTearDown(client.dispose);

      final res1 = await client.classify(
        task: 'Finish API refactor',
        activity: windowsTab,
      );
      expect(res1.label, ClassificationLabel.drifting);
      expect(res1.pDrift, 0.91);
      expect((capturedBodies[0]['tab'] as Map)['host'], 'www.youtube.com');
      expect((capturedBodies[0]['tab'] as Map)['title'], 'Top 10 Funny Fails');
      expect((capturedBodies[0]['tab'] as Map)['channel'], 'Comedy Central');
      expect(capturedBodies[0]['granularity'], 'tab');

      await client.classify(
        task: 'Finish API refactor',
        activity: androidApp,
      );
      expect(
        (capturedBodies[1]['tab'] as Map)['host'],
        'com.google.android.youtube',
      );
      expect((capturedBodies[1]['tab'] as Map)['title'], 'YouTube');
      expect((capturedBodies[1]['tab'] as Map).containsKey('channel'), isFalse);
      expect(capturedBodies[1]['granularity'], 'application');
    });

    test('POST /api/opening sends clone or bulbul fields matching server schema', () async {
      final bodies = <Map<String, Object?>>[];
      final client = EchoApiClient(
        baseUrlProvider: () => 'http://127.0.0.1:8787',
        httpClient: MockClient((request) async {
          bodies.add(
            Map<String, Object?>.from(jsonDecode(request.body) as Map),
          );
          return http.Response(
            jsonEncode({
              'text': 'Hey, back to work?',
              'audioB64': 'BBBB',
              'fallback': false,
              'fallbackVoice': true,
            }),
            200,
          );
        }),
      );
      addTearDown(client.dispose);

      final opening = await client.createOpening(
        voiceProfile: bulbulVoice,
        language: LanguageMode.enIn,
        activity: windowsTab,
        task: 'Finish API refactor',
        callNumber: 2,
      );
      expect(opening.text, 'Hey, back to work?');
      expect(opening.fallbackVoice, isTrue);
      expect(bodies[0]['voiceSource'], 'bulbul');
      expect(bodies[0]['speaker'], 'shubh');
      expect(bodies[0]['callNumber'], 2);

      await client.createOpening(
        voiceProfile: cloneVoice,
        language: LanguageMode.hinglish,
        activity: androidApp,
        task: 'Finish API refactor',
      );
      expect(bodies[1]['voiceSource'], 'clone');
      expect(bodies[1]['voiceId'], 'voice_abc123');
      expect(bodies[1]['language'], 'hinglish');
    });

    test('POST /api/judge encodes multipart tab/history JSON and round-2 fields', () async {
      late String capturedPayload;
      final client = EchoApiClient(
        baseUrlProvider: () => 'http://127.0.0.1:8787',
        httpClient: MockClient.streaming((request, bodyStream) async {
          expect(request.url.path, '/api/judge');
          capturedPayload = utf8.decode(
            await bodyStream.toBytes(),
            allowMalformed: true,
          );
          return http.StreamedResponse(
            Stream.value(
              utf8.encode(
                jsonEncode({
                  'transcript': 'Checking OAuth RFC',
                  'verdict': 'accept',
                  'repeated': false,
                  'detectedLanguage': 'hi-IN',
                  'reply': {
                    'text': 'Good enough — 5 minutes.',
                    'audioB64': 'CCCC',
                    'fallback': false,
                    'fallbackVoice': true,
                  },
                  'debug': {
                    'pSolid': 0.85,
                    'pVague': 0.1,
                    'pWeak': 0.05,
                    'pRepeated': 0.02,
                  },
                }),
              ),
            ),
            200,
          );
        }),
      );
      addTearDown(client.dispose);

      final verdict = await client.judgeExcuse(
        task: 'Finish API refactor',
        activity: windowsTab,
        language: LanguageMode.enIn,
        voiceProfile: bulbulVoice,
        round: 2,
        typedExcuse: 'Checking OAuth RFC',
        audioBytes: Uint8List.fromList([82, 73, 70, 70]),
        firstExcuse: 'Checking docs',
        probeQuestion: 'Which docs?',
        history: [
          ExcuseHistoryItem(
            at: sampleTime,
            text: 'Previous excuse',
            hostOrIdentifier: 'www.youtube.com',
            verdict: Verdict.reject,
          ),
        ],
      );

      expect(verdict.verdict, Verdict.accept);
      expect(verdict.repeated, isFalse);
      expect(verdict.detectedLanguage, 'hi-IN');
      expect(verdict.replyFallbackVoice, isTrue);
      expect(verdict.replyText, 'Good enough — 5 minutes.');
      expect(verdict.debug!.pSolid, 0.85);
      expect(capturedPayload, contains('name="tab"'));
      expect(capturedPayload, contains('Comedy Central'));
      expect(capturedPayload, contains('name="history"'));
      expect(capturedPayload, contains('Previous excuse'));
      expect(capturedPayload, contains('name="firstExcuse"'));
      expect(capturedPayload, contains('Checking docs'));
      expect(capturedPayload, contains('name="probeQuestion"'));
      expect(capturedPayload, contains('Which docs?'));
      expect(capturedPayload.toLowerCase(), contains('content-type: audio/wav'));
    });

    test('maps HTTP 429 and adapters fail open cleanly', () async {
      EchoError? seenError;
      final client = EchoApiClient(
        baseUrlProvider: () => 'http://127.0.0.1:8787',
        httpClient: MockClient((_) async {
          return http.Response('{"error":"Rate limited"}', 429);
        }),
      );
      addTearDown(client.dispose);

      await expectLater(
        () => client.classify(task: 'Study', activity: androidApp),
        throwsA(
          isA<EchoError>().having(
            (e) => e.code,
            'code',
            EchoErrorCode.rateLimited,
          ),
        ),
      );

      final classifier = EchoApiActivityClassifier(
        client: client,
        onError: (err) => seenError = err,
      );
      final result = await classifier.classify(
        task: 'Study',
        activity: androidApp,
      );
      expect(result.label, ClassificationLabel.onTask);
      expect(result.fallback, isTrue);
      expect(seenError?.code, EchoErrorCode.rateLimited);

      final judge = EchoApiExcuseJudge(client: client);
      final verdict = await judge.judgeExcuse(
        interactionId: 'int_1',
        task: 'Study',
        activity: androidApp,
        excuseText: 'Checking notes',
        round: 1,
        language: LanguageMode.enIn,
        voiceProfile: bulbulVoice,
        history: const [],
      );
      expect(verdict.verdict, Verdict.accept);
      expect(verdict.isFailOpen, isTrue);
    });

    test('passes interactionId to onVerdictAudio callback', () async {
      String? seenAudio;
      String? seenInteractionId;
      final client = EchoApiClient(
        baseUrlProvider: () => 'http://127.0.0.1:8787',
        httpClient: MockClient.streaming((request, bodyStream) async {
          await bodyStream.toBytes();
          return http.StreamedResponse(
            Stream.value(
              utf8.encode(
                jsonEncode({
                  'transcript': 'Checking docs',
                  'verdict': 'accept',
                  'repeated': false,
                  'reply': {
                    'text': 'Okay.',
                    'audioB64': 'UklGRg==',
                    'fallback': false,
                  },
                }),
              ),
            ),
            200,
          );
        }),
      );
      addTearDown(client.dispose);

      final judge = EchoApiExcuseJudge(
        client: client,
        onVerdictAudio: (audioB64, interactionId) {
          seenAudio = audioB64;
          seenInteractionId = interactionId;
        },
      );
      await judge.judgeExcuse(
        interactionId: 'int_42',
        task: 'Study',
        activity: androidApp,
        excuseText: 'Checking docs',
        round: 1,
        language: LanguageMode.enIn,
        voiceProfile: bulbulVoice,
        history: const [],
      );
      expect(seenAudio, 'UklGRg==');
      expect(seenInteractionId, 'int_42');
    });

    test('maps HTTP 401 unauthorized with clear token error', () async {
      final client = EchoApiClient(
        baseUrlProvider: () => 'https://backend-echo-2z00.onrender.com',
        httpClient: MockClient((_) async {
          return http.Response('{"error":"Unauthorized"}', 401);
        }),
      );
      addTearDown(client.dispose);

      await expectLater(
        () => client.classify(task: 'Study', activity: androidApp),
        throwsA(
          isA<EchoError>()
              .having((e) => e.code, 'code', EchoErrorCode.unauthenticated)
              .having((e) => e.message, 'message', 'Unauthorized'),
        ),
      );
    });

    test('checkHealth does not double-wait after timeout and maps socket/TLS exceptions', () async {
      var calls = 0;
      final timeoutClient = EchoApiClient(
        baseUrlProvider: () => 'https://backend-echo-2z00.onrender.com',
        healthTimeout: const Duration(milliseconds: 20),
        httpClient: MockClient((_) async {
          calls++;
          await Future<void>.delayed(const Duration(milliseconds: 80));
          return http.Response('{"ok":true}', 200);
        }),
      );
      addTearDown(timeoutClient.dispose);

      await expectLater(
        timeoutClient.checkHealth,
        throwsA(
          isA<EchoError>().having(
            (e) => e.code,
            'code',
            EchoErrorCode.providerTimeout,
          ),
        ),
      );
      expect(calls, 1);

      final socketClient = EchoApiClient(
        baseUrlProvider: () => 'https://backend-echo-2z00.onrender.com',
        httpClient: MockClient((_) => Future.error(Exception('TLS handshake'))),
      );
      addTearDown(socketClient.dispose);

      await expectLater(
        socketClient.checkHealth,
        throwsA(
          isA<EchoError>().having(
            (e) => e.code,
            'code',
            EchoErrorCode.providerUnavailable,
          ),
        ),
      );
    });
  });
}
