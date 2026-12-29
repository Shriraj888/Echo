#ifndef RUNNER_AUDIO_RECORDER_H_
#define RUNNER_AUDIO_RECORDER_H_

#include <windows.h>
#include <mmsystem.h>

#include <atomic>
#include <cstdint>
#include <functional>
#include <mutex>
#include <optional>
#include <string>
#include <thread>
#include <vector>

// Zero-disk, in-memory Win32 waveIn PCM -> WAV microphone recorder.
//
// Uses CALLBACK_EVENT + a dedicated worker thread (never CALLBACK_FUNCTION) to
// avoid waveInReset/waveInClose deadlocks. Matches EchoAudioRecorder.kt:
// 16 kHz, mono, 16-bit PCM, 44-byte RIFF/WAVE header, hard 29s cap, and
// SecureZeroMemory on teardown.
class AudioRecorder {
 public:
  static constexpr DWORD kSampleRate = 16000;
  static constexpr WORD kChannels = 1;
  static constexpr WORD kBitsPerSample = 16;
  static constexpr size_t kWavHeaderSize = 44;
  static constexpr DWORD kHardMaxDurationMs = 29000;
  static constexpr size_t kNumBuffers = 6;
  static constexpr size_t kChunkBytes = 3200;  // 100ms @ 32 KB/s for responsive live level

  struct CaptureResult {
    std::vector<uint8_t> wav_bytes;
    bool all_silence = false;
  };

  AudioRecorder();
  ~AudioRecorder();

  // Returns "granted", "denied", or "restricted".
  std::string GetMicPermissionStatus() const;
  std::string RequestMicPermission() const;

  bool StartRecording(DWORD max_duration_ms);
  std::optional<CaptureResult> StopRecording();
  void CancelRecording();
  bool IsRecording() const { return recording_.load(); }
  bool WasLastCaptureSilent() const { return last_capture_silent_.load(); }
  // Normalized live RMS amplitude (0.0..1.0) from the most recent PCM chunk.
  double GetCurrentRms() const { return current_rms_.load(); }
  // Optional read-only hook delivering live 16 kHz mono 16-bit PCM chunks.
  void SetPcmChunkCallback(
      std::function<void(const uint8_t*, size_t)> callback);

 private:
  void WorkerLoop(DWORD max_duration_ms, size_t max_pcm_bytes);
  void CleanupBuffersLocked();
  static std::vector<uint8_t> WrapPcmAsWav(const std::vector<uint8_t>& pcm);

  std::mutex state_mutex_;
  HWAVEIN wave_in_ = nullptr;
  HANDLE data_event_ = nullptr;
  HANDLE stop_event_ = nullptr;
  std::thread worker_;
  std::vector<std::vector<uint8_t>> ring_buffers_;
  std::vector<WAVEHDR> headers_;
  std::vector<uint8_t> pcm_buffer_;
  std::atomic<bool> recording_{false};
  std::atomic<bool> last_capture_silent_{false};
  std::atomic<double> current_rms_{0.0};
  std::mutex callback_mutex_;
  std::function<void(const uint8_t*, size_t)> on_pcm_chunk_;
  int16_t peak_sample_ = 0;
};

#endif  // RUNNER_AUDIO_RECORDER_H_
