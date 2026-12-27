import 'package:flutter/services.dart';

import '../../domain/interfaces/microphone_recorder.dart';
import '../../domain/models/permission_status.dart';

/// Zero-disk in-memory Windows microphone capture backed by Win32 `waveIn`
/// (`windows/runner/audio_recorder.cpp`).
final class WindowsMicrophoneRecorder implements MicrophoneRecorder {
  const WindowsMicrophoneRecorder({
    this._channel = const MethodChannel('echo/windows_audio'),
  });

  final MethodChannel _channel;

  @override
  bool get isSupported => true;

  @override
  Future<PermissionStatus> getMicPermissionStatus() async {
    try {
      final raw = await _channel.invokeMethod<String>('getMicPermissionStatus');
      return _parseStatus(raw);
    } on PlatformException {
      return PermissionStatus.unknown;
    } on MissingPluginException {
      return PermissionStatus.unknown;
    }
  }

  @override
  Future<PermissionStatus> requestMicPermission() async {
    try {
      final raw = await _channel.invokeMethod<String>('requestMicPermission');
      return _parseStatus(raw);
    } on PlatformException {
      return PermissionStatus.denied;
    } on MissingPluginException {
      return PermissionStatus.unknown;
    }
  }

  @override
  Future<bool> startRecording({
    Duration maxDuration = const Duration(seconds: 29),
    RecordingPurpose purpose = RecordingPurpose.excuse,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('startRecording', {
            'maxDurationMs': maxDuration.inMilliseconds.clamp(1000, 29000),
            'purpose': purpose.wireValue,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<Uint8List?> stopRecording() async {
    try {
      final bytes = await _channel.invokeMethod<Uint8List>('stopRecording');
      if (bytes == null || bytes.length <= 44) return null;
      return bytes;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> cancelRecording() async {
    try {
      await _channel.invokeMethod<bool>('cancelRecording');
    } on PlatformException {
      // Non-fatal cleanup.
    } on MissingPluginException {
      // Non-fatal outside Windows host.
    }
  }

  @override
  Future<bool> get isRecording async {
    try {
      return await _channel.invokeMethod<bool>('isRecording') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> wasLastCaptureSilent() async {
    try {
      return await _channel.invokeMethod<bool>('wasLastCaptureSilent') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static PermissionStatus _parseStatus(String? raw) {
    return switch (raw) {
      'granted' => PermissionStatus.granted,
      'denied' => PermissionStatus.denied,
      'restricted' => PermissionStatus.permanentlyDeniedOrRestricted,
      'notRequired' => PermissionStatus.notRequired,
      _ => PermissionStatus.unknown,
    };
  }
}
