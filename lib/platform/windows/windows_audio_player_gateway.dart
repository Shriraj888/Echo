import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/interfaces/audio_player_gateway.dart';

/// Windows desktop in-memory WAV playback backed by Win32 `PlaySoundW`.
final class WindowsAudioPlayerGateway implements AudioPlayerGateway {
  const WindowsAudioPlayerGateway();

  static const MethodChannel _channel = MethodChannel('echo/windows_audio');

  @override
  Future<bool> playWavBase64(String audioB64) async {
    if (audioB64.trim().isEmpty) return false;
    final Uint8List bytes;
    try {
      bytes = base64Decode(audioB64);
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
