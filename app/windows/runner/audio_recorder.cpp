#include "audio_recorder.h"

#include <shellapi.h>

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>

namespace {

bool IsConsentStoreValueDenied(const wchar_t* subkey) {
  HKEY key = nullptr;
  if (RegOpenKeyExW(HKEY_CURRENT_USER, subkey, 0, KEY_READ, &key) !=
      ERROR_SUCCESS) {
    return false;
  }
  wchar_t value[64]{};
  DWORD size = sizeof(value);
  DWORD type = 0;
  const LONG status = RegQueryValueExW(key, L"Value", nullptr, &type,
                                       reinterpret_cast<LPBYTE>(value), &size);
  RegCloseKey(key);
  if (status != ERROR_SUCCESS || type != REG_SZ) return false;
  return _wcsicmp(value, L"Deny") == 0;
}

}  // namespace

AudioRecorder::AudioRecorder() = default;

AudioRecorder::~AudioRecorder() {
  CancelRecording();
}

std::string AudioRecorder::GetMicPermissionStatus() const {
  if (IsConsentStoreValueDenied(
          L"SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\CapabilityAccessManager\\ConsentStore\\microphone") ||
      IsConsentStoreValueDenied(
          L"SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\CapabilityAccessManager\\ConsentStore\\microphone\\NonPackaged")) {
    return "denied";
  }
  if (waveInGetNumDevs() == 0) {
    return "restricted";
  }
  return "granted";
}

std::string AudioRecorder::RequestMicPermission() const {
  const std::string status = GetMicPermissionStatus();
  if (status == "denied") {
    ShellExecuteW(nullptr, L"open", L"ms-settings:privacy-microphone", nullptr,
                  nullptr, SW_SHOWNORMAL);
  }
  return status;
}

bool AudioRecorder::StartRecording(DWORD max_duration_ms) {
  const DWORD bounded_ms =
      std::clamp<DWORD>(max_duration_ms, 1000, kHardMaxDurationMs);
  const size_t max_pcm_bytes = std::max<size_t>(
      kSampleRate * (kBitsPerSample / 8),
      static_cast<size_t>((static_cast<uint64_t>(kSampleRate) * kChannels *
                           (kBitsPerSample / 8) * bounded_ms) /
                          1000));

  if (GetMicPermissionStatus() != "granted") return false;

  std::thread stale_worker;
  {
    std::lock_guard<std::mutex> lock(state_mutex_);
    if (recording_.load()) return true;
    // If a prior capture auto-stopped on cap, steal the joinable worker handle
    // and join outside state_mutex_ before touching wave_in_ or ring_buffers_.
    if (worker_.joinable()) {
      stale_worker = std::move(worker_);
    }
  }
  if (stale_worker.joinable()) {
    if (stop_event_) SetEvent(stop_event_);
    stale_worker.join();
  }

  std::lock_guard<std::mutex> lock(state_mutex_);
  if (recording_.load()) return true;
  CleanupBuffersLocked();
  if (!pcm_buffer_.empty()) {
    SecureZeroMemory(pcm_buffer_.data(), pcm_buffer_.size());
    pcm_buffer_.clear();
  }

  WAVEFORMATEX wfx{};
  wfx.wFormatTag = WAVE_FORMAT_PCM;
  wfx.nChannels = kChannels;
  wfx.nSamplesPerSec = kSampleRate;
  wfx.wBitsPerSample = kBitsPerSample;
  wfx.nBlockAlign = static_cast<WORD>(kChannels * (kBitsPerSample / 8));
  wfx.nAvgBytesPerSec = kSampleRate * wfx.nBlockAlign;
  wfx.cbSize = 0;

  data_event_ = CreateEventW(nullptr, FALSE, FALSE, nullptr);
  stop_event_ = CreateEventW(nullptr, TRUE, FALSE, nullptr);
  if (!data_event_ || !stop_event_) {
    if (data_event_) {
      CloseHandle(data_event_);
      data_event_ = nullptr;
    }
    if (stop_event_) {
      CloseHandle(stop_event_);
      stop_event_ = nullptr;
    }
    return false;
  }

  const MMRESULT open_res =
      waveInOpen(&wave_in_, WAVE_MAPPER, &wfx,
                 reinterpret_cast<DWORD_PTR>(data_event_), 0, CALLBACK_EVENT);
  if (open_res != MMSYSERR_NOERROR || !wave_in_) {
    wave_in_ = nullptr;
    CloseHandle(data_event_);
    CloseHandle(stop_event_);
    data_event_ = nullptr;
    stop_event_ = nullptr;
    return false;
  }

  pcm_buffer_.clear();
  // Pre-reserve full cap so reallocations never leave raw PCM copies on heap.
  pcm_buffer_.reserve(max_pcm_bytes);
  peak_sample_ = 0;
  current_rms_.store(0.0);
  last_capture_silent_.store(false);

  ring_buffers_.assign(kNumBuffers, std::vector<uint8_t>(kChunkBytes, 0));
  headers_.assign(kNumBuffers, WAVEHDR{});

  for (size_t i = 0; i < kNumBuffers; ++i) {
    headers_[i].lpData = reinterpret_cast<LPSTR>(ring_buffers_[i].data());
    headers_[i].dwBufferLength = static_cast<DWORD>(ring_buffers_[i].size());
    if (waveInPrepareHeader(wave_in_, &headers_[i], sizeof(WAVEHDR)) !=
            MMSYSERR_NOERROR ||
        waveInAddBuffer(wave_in_, &headers_[i], sizeof(WAVEHDR)) !=
            MMSYSERR_NOERROR) {
      CleanupBuffersLocked();
      return false;
    }
  }

  recording_.store(true);
  if (waveInStart(wave_in_) != MMSYSERR_NOERROR) {
    recording_.store(false);
    CleanupBuffersLocked();
    return false;
  }

  worker_ = std::thread(&AudioRecorder::WorkerLoop, this, bounded_ms,
                        max_pcm_bytes);
  return true;
}

void AudioRecorder::SetPcmChunkCallback(
    std::function<void(const uint8_t*, size_t)> callback) {
  std::lock_guard<std::mutex> lock(callback_mutex_);
  on_pcm_chunk_ = std::move(callback);
}

void AudioRecorder::WorkerLoop(DWORD max_duration_ms, size_t max_pcm_bytes) {
  const ULONGLONG start_tick = GetTickCount64();
  HANDLE wait_handles[2] = {stop_event_, data_event_};

  while (recording_.load()) {
    const DWORD wait_res = WaitForMultipleObjects(2, wait_handles, FALSE, 100);
    if (wait_res == WAIT_OBJECT_0 || !recording_.load()) break;

    {
      std::lock_guard<std::mutex> lock(state_mutex_);
      if (!wave_in_) break;
      for (size_t i = 0; i < headers_.size(); ++i) {
        WAVEHDR& hdr = headers_[i];
        if ((hdr.dwFlags & WHDR_DONE) == 0) continue;

        if (hdr.dwBytesRecorded > 0 && pcm_buffer_.size() < max_pcm_bytes) {
          const size_t remaining = max_pcm_bytes - pcm_buffer_.size();
          const size_t to_copy =
              std::min<size_t>(hdr.dwBytesRecorded, remaining);
          const size_t old_size = pcm_buffer_.size();
          pcm_buffer_.resize(old_size + to_copy);
          std::memcpy(pcm_buffer_.data() + old_size, hdr.lpData, to_copy);

          // Track peak & live RMS PCM amplitude for silence checks and
          // real-time voice-activity UI feedback.
          const int16_t* samples =
              reinterpret_cast<const int16_t*>(hdr.lpData);
          const size_t sample_count = to_copy / sizeof(int16_t);
          double sum_sq = 0.0;
          for (size_t s = 0; s < sample_count; ++s) {
            const double norm = static_cast<double>(samples[s]) / 32768.0;
            sum_sq += norm * norm;
            const int32_t amp = std::abs(static_cast<int32_t>(samples[s]));
            if (amp > peak_sample_) {
              peak_sample_ =
                  static_cast<int16_t>(std::min<int32_t>(amp, 32767));
            }
          }
          if (sample_count > 0) {
            current_rms_.store(std::sqrt(sum_sq / static_cast<double>(sample_count)));
          }
          // Deliver live PCM copy to optional in-process speech follower.
          std::function<void(const uint8_t*, size_t)> cb;
          {
            std::lock_guard<std::mutex> cb_lock(callback_mutex_);
            cb = on_pcm_chunk_;
          }
          if (cb) {
            cb(reinterpret_cast<const uint8_t*>(hdr.lpData), to_copy);
          }
        }

        if (recording_.load() && pcm_buffer_.size() < max_pcm_bytes) {
          hdr.dwBytesRecorded = 0;
          if (waveInAddBuffer(wave_in_, &hdr, sizeof(WAVEHDR)) !=
              MMSYSERR_NOERROR) {
            recording_.store(false);
            break;
          }
        }
      }
      if (pcm_buffer_.size() >= max_pcm_bytes) {
        recording_.store(false);
        if (wave_in_) waveInStop(wave_in_);
        break;
      }
    }

    if ((GetTickCount64() - start_tick) >= max_duration_ms) {
      recording_.store(false);
      std::lock_guard<std::mutex> lock(state_mutex_);
      if (wave_in_) waveInStop(wave_in_);
      break;
    }
  }
}

std::optional<AudioRecorder::CaptureResult> AudioRecorder::StopRecording() {
  const bool was_recording = recording_.exchange(false);
  if (stop_event_) {
    SetEvent(stop_event_);
  }
  if (worker_.joinable()) {
    worker_.join();
  }

  std::lock_guard<std::mutex> lock(state_mutex_);
  if (!was_recording && pcm_buffer_.empty() && !wave_in_) {
    return std::nullopt;
  }

  if (wave_in_) {
    const size_t hard_cap =
        static_cast<size_t>(kSampleRate) * kChannels * (kBitsPerSample / 8) *
        (kHardMaxDurationMs / 1000);
    waveInStop(wave_in_);
    waveInReset(wave_in_);
    // Capture any trailing samples completed during waveInReset (clamped &
    // included in peak_sample_ scan).
    for (auto& hdr : headers_) {
      if ((hdr.dwFlags & WHDR_DONE) != 0 && hdr.dwBytesRecorded > 0 &&
          pcm_buffer_.size() < hard_cap) {
        const size_t to_copy =
            std::min<size_t>(hdr.dwBytesRecorded, hard_cap - pcm_buffer_.size());
        const size_t old_size = pcm_buffer_.size();
        pcm_buffer_.resize(old_size + to_copy);
        std::memcpy(pcm_buffer_.data() + old_size, hdr.lpData, to_copy);
        const int16_t* samples = reinterpret_cast<const int16_t*>(hdr.lpData);
        const size_t sample_count = to_copy / sizeof(int16_t);
        for (size_t s = 0; s < sample_count; ++s) {
          const int32_t amp = std::abs(static_cast<int32_t>(samples[s]));
          if (amp > peak_sample_) {
            peak_sample_ = static_cast<int16_t>(std::min<int32_t>(amp, 32767));
          }
        }
      }
    }
    CleanupBuffersLocked();
  }

  if (pcm_buffer_.empty()) {
    last_capture_silent_.store(true);
    return std::nullopt;
  }

  const bool silent = pcm_buffer_.size() >= kSampleRate * 2 && peak_sample_ < 8;
  last_capture_silent_.store(silent);
  CaptureResult out;
  out.wav_bytes = WrapPcmAsWav(pcm_buffer_);
  out.all_silence = silent;

  SecureZeroMemory(pcm_buffer_.data(), pcm_buffer_.size());
  pcm_buffer_.clear();
  peak_sample_ = 0;
  current_rms_.store(0.0);
  return out;
}

void AudioRecorder::CancelRecording() {
  recording_.store(false);
  if (stop_event_) {
    SetEvent(stop_event_);
  }
  if (worker_.joinable()) {
    worker_.join();
  }

  std::lock_guard<std::mutex> lock(state_mutex_);
  CleanupBuffersLocked();
  if (!pcm_buffer_.empty()) {
    SecureZeroMemory(pcm_buffer_.data(), pcm_buffer_.size());
    pcm_buffer_.clear();
  }
  peak_sample_ = 0;
  current_rms_.store(0.0);
}

void AudioRecorder::CleanupBuffersLocked() {
  if (wave_in_) {
    waveInReset(wave_in_);
    for (auto& hdr : headers_) {
      if ((hdr.dwFlags & WHDR_PREPARED) != 0) {
        waveInUnprepareHeader(wave_in_, &hdr, sizeof(WAVEHDR));
      }
    }
    waveInClose(wave_in_);
    wave_in_ = nullptr;
  }
  for (auto& buf : ring_buffers_) {
    if (!buf.empty()) {
      SecureZeroMemory(buf.data(), buf.size());
    }
  }
  ring_buffers_.clear();
  headers_.clear();
  if (data_event_) {
    CloseHandle(data_event_);
    data_event_ = nullptr;
  }
  if (stop_event_) {
    CloseHandle(stop_event_);
    stop_event_ = nullptr;
  }
}

std::vector<uint8_t> AudioRecorder::WrapPcmAsWav(
    const std::vector<uint8_t>& pcm) {
  const uint32_t data_size = static_cast<uint32_t>(pcm.size());
  const uint32_t riff_size = data_size + 36;
  const uint32_t fmt_size = 16;
  const uint16_t audio_format = 1;  // PCM
  const uint16_t channels = kChannels;
  const uint32_t sample_rate = kSampleRate;
  const uint16_t block_align =
      static_cast<uint16_t>(kChannels * (kBitsPerSample / 8));
  const uint32_t byte_rate = sample_rate * block_align;
  const uint16_t bits_per_sample = kBitsPerSample;

  std::vector<uint8_t> wav(kWavHeaderSize + pcm.size());
  uint8_t* p = wav.data();
  std::memcpy(p, "RIFF", 4);
  std::memcpy(p + 4, &riff_size, 4);
  std::memcpy(p + 8, "WAVE", 4);
  std::memcpy(p + 12, "fmt ", 4);
  std::memcpy(p + 16, &fmt_size, 4);
  std::memcpy(p + 20, &audio_format, 2);
  std::memcpy(p + 22, &channels, 2);
  std::memcpy(p + 24, &sample_rate, 4);
  std::memcpy(p + 28, &byte_rate, 4);
  std::memcpy(p + 32, &block_align, 2);
  std::memcpy(p + 34, &bits_per_sample, 2);
  std::memcpy(p + 36, "data", 4);
  std::memcpy(p + 40, &data_size, 4);
  std::memcpy(p + 44, pcm.data(), pcm.size());
  return wav;
}
