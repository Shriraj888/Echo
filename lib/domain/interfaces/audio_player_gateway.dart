/// Platform-agnostic contract for in-memory WAV playback and call audio focus.
///
/// Audio bytes stay in memory only (never written to disk or logs).
abstract interface class AudioPlayerGateway {
  Future<bool> playWavBase64(String audioB64);
  Future<void> stop();
  Future<void> setCallAudioFocus(bool active);
}
