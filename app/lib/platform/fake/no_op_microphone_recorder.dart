import 'dart:typed_data';

import '../../domain/interfaces/microphone_recorder.dart';
import '../../domain/models/permission_status.dart';

/// Safe fallback for platforms without native microphone capture yet (e.g.
/// Windows desktop Phase 4 typed-fallback path and unit tests).
final class NoOpMicrophoneRecorder implements MicrophoneRecorder {
  const NoOpMicrophoneRecorder();

  @override
  bool get isSupported => false;

  @override
  Future<PermissionStatus> getMicPermissionStatus() async =>
      PermissionStatus.notRequired;

  @override
  Future<PermissionStatus> requestMicPermission() async =>
      PermissionStatus.notRequired;

  @override
  Future<bool> startRecording({
    Duration maxDuration = const Duration(seconds: 29),
    RecordingPurpose purpose = RecordingPurpose.excuse,
  }) async => false;

  @override
  Future<Uint8List?> stopRecording() async => null;

  @override
  Future<void> cancelRecording() async {}

  @override
  Future<bool> get isRecording async => false;
}
