#ifndef RUNNER_SPEECH_FOLLOWER_H_
#define RUNNER_SPEECH_FOLLOWER_H_

#include <windows.h>

#include <atomic>
#include <cstdint>
#include <mutex>
#include <string>
#include <thread>

// Offline, zero-disk Windows SAPI 5 in-process speech recognizer fed directly
// from AudioRecorder's live 16 kHz mono 16-bit PCM stream (avoiding dual-mic
// contention with waveIn and Bluetooth HFP headsets).
class SpeechFollower {
 public:
  struct Snapshot {
    bool active = false;
    int32_t final_seq = 0;
    std::string final_text;
    std::string interim_text;
    std::string error;
  };

  SpeechFollower();
  ~SpeechFollower();

  // Starts live recognition for `language_code` (e.g. "en-IN", "en-US").
  // Returns true if an installed Windows recognizer is available and started.
  bool Start(const std::string& language_code);
  void Stop();

  // Pushes a live 16 kHz mono 16-bit PCM chunk from AudioRecorder::WorkerLoop.
  void PushPcm(const uint8_t* data, size_t size);

  Snapshot Poll();
  bool IsActive() const { return active_.load(); }

 private:
  class PcmInputStream;

  void WorkerLoop(std::string language_code, HANDLE stop_event);
  static std::string WideToUtf8(const wchar_t* wide);
  static const wchar_t* PickLanguageAttr(const std::string& code);

  std::mutex mutex_;
  std::thread worker_;
  HANDLE stop_event_ = nullptr;
  PcmInputStream* stream_ = nullptr;  // AddRef'd while active.
  std::atomic<bool> active_{false};
  std::atomic<bool> started_ok_{false};
  HANDLE ready_event_ = nullptr;

  int32_t final_seq_ = 0;
  std::string final_text_;
  std::string interim_text_;
  std::string error_;
};

#endif  // RUNNER_SPEECH_FOLLOWER_H_
