import '../../domain/interfaces/audio_player_gateway.dart';

/// No-op [AudioPlayerGateway] for platforms without native playback yet.
final class NoOpAudioPlayerGateway implements AudioPlayerGateway {
  const NoOpAudioPlayerGateway();

  @override
  Future<bool> playWavBase64(String audioB64) async => false;

  @override
  Future<void> stop() async {}

  @override
  Future<void> setCallAudioFocus(bool active) async {}
}
