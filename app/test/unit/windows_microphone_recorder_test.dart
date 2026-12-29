import 'package:echo/domain/interfaces/microphone_recorder.dart';
import 'package:echo/domain/models/permission_status.dart';
import 'package:echo/platform/windows/windows_microphone_recorder.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('echo/windows_audio_mic_test');
  late List<MethodCall> calls;
  late WindowsMicrophoneRecorder recorder;

  setUp(() {
    calls = <MethodCall>[];
    recorder = const WindowsMicrophoneRecorder(channel: channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'getMicPermissionStatus' => 'granted',
            'requestMicPermission' => 'denied',
            'startRecording' => true,
            'stopRecording' => Uint8List.fromList(List<int>.filled(64, 1)),
            'cancelRecording' => true,
            'isRecording' => false,
            'wasLastCaptureSilent' => true,
            _ => null,
          };
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('maps permissions, bounded duration, WAV bytes, and silence detection', () async {
    expect(recorder.isSupported, isTrue);
    expect(await recorder.getMicPermissionStatus(), PermissionStatus.granted);
    expect(await recorder.requestMicPermission(), PermissionStatus.denied);

    final started = await recorder.startRecording(
      maxDuration: const Duration(seconds: 60),
      purpose: RecordingPurpose.voiceClone,
    );
    expect(started, isTrue);
    final startArgs = calls.last.arguments as Map;
    expect(startArgs['maxDurationMs'], 29000);
    expect(startArgs['purpose'], 'voice_clone');

    final wav = await recorder.stopRecording();
    expect(wav, isNotNull);
    expect(wav!.length, 64);
    expect(await recorder.wasLastCaptureSilent(), isTrue);

    await recorder.cancelRecording();
    expect(calls.last.method, 'cancelRecording');
  });
}
