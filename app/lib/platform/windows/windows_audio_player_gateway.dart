import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/interfaces/audio_player_gateway.dart';

/// Windows desktop in-memory WAV playback backed by Win32 `PlaySoundW`.
final class WindowsAudioPlayerGateway implements AudioPlayerGateway {
  const WindowsAudioPlayerGateway();

  static const MethodChannel _channel = MethodChannel('echo/windows_audio');
  static const int _maxBase64Chars = 14 * 1024 * 1024; // ~10.5 MB decoded WAV cap

  @override
  Future<bool> playWavBase64(String audioB64) async {
    final normalized = audioB64.replaceAll(RegExp(r'\s+'), '');
    if (normalized.isEmpty || normalized.length > _maxBase64Chars) return false;
    final Uint8List bytes;
    try {
      bytes = base64Decode(normalized);
    } on FormatException {
      return false;
    }
    if (bytes.isEmpty) return false;
    try {
      return await _channel.invokeMethod<bool>('playWavBytes', {
            'bytes': bytes,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<bool>('stopAudio');
    } on PlatformException {
      // Non-fatal cleanup.
    } on MissingPluginException {
      // Non-fatal outside Windows host.
    }
  }

  @override
  Future<void> setCallAudioFocus(bool active) async {
    // Windows desktop does not use Android AudioManager focus.
  }
}
