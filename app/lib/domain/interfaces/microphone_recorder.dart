import 'dart:typed_data';

import '../models/permission_status.dart';

/// Distinguishes spoken excuse capture from explicit voice-clone enrollment.
enum RecordingPurpose {
  excuse('excuse'),
  voiceClone('voice_clone');

  const RecordingPurpose(this.wireValue);
  final String wireValue;
}

/// Platform-agnostic contract for in-memory WAV microphone capture.
///
/// Recorded bytes stay in memory only and are never uploaded until the user
/// submits them.
abstract interface class MicrophoneRecorder {
  Future<PermissionStatus> getMicPermissionStatus();
  Future<PermissionStatus> requestMicPermission();
  Future<bool> startRecording({
    Duration maxDuration = const Duration(seconds: 29),
    RecordingPurpose purpose = RecordingPurpose.excuse,
  });
  Future<Uint8List?> stopRecording();
  Future<void> cancelRecording();
  Future<bool> get isRecording;

  /// True when this platform supports live microphone capture.
  bool get isSupported;
}
