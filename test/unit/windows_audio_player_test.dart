import 'dart:convert';

import 'package:echo/platform/windows/windows_audio_player_gateway.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('echo/windows_audio');
  late List<MethodCall> calls;

  setUp(() {
    calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return true;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('decodes base64 WAV bytes in memory and forwards to echo/windows_audio', () async {
    const gateway = WindowsAudioPlayerGateway();
    final sample = Uint8List.fromList([82, 73, 70, 70]);
    final ok = await gateway.playWavBase64(base64Encode(sample));
    expect(ok, isTrue);
    expect(calls, hasLength(1));
    expect(calls.single.method, 'playWavBytes');
    expect((calls.single.arguments as Map)['bytes'], sample);

    // Invalid base64 fails cleanly without calling native channel.
    expect(await gateway.playWavBase64('!!!not-base64!!!'), isFalse);
    expect(calls, hasLength(1));

    // Whitespace-wrapped base64 decodes cleanly; oversized payload is rejected.
    final wrapped = '${base64Encode(sample).substring(0, 4)}\n${base64Encode(sample).substring(4)} ';
    expect(await gateway.playWavBase64(wrapped), isTrue);
    expect(calls, hasLength(2));
    expect(await gateway.playWavBase64('A' * (14 * 1024 * 1024 + 4)), isFalse);
    expect(calls, hasLength(2));

    await gateway.stop();
    expect(calls.last.method, 'stopAudio');
  });
}
