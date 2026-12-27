#include "flutter_window.h"

#include <windows.h>
#include <mmsystem.h>

#include <cstring>
#include <optional>
#include <string>
#include <vector>

#include "flutter/generated_plugin_registrant.h"

namespace {

constexpr size_t kMaxWavBytes = 10 * 1024 * 1024;

bool IsValidWavBuffer(const std::vector<uint8_t>& bytes) {
  if (bytes.size() < 44 || bytes.size() > kMaxWavBytes) return false;
  if (std::memcmp(bytes.data(), "RIFF", 4) != 0 ||
      std::memcmp(bytes.data() + 8, "WAVE", 4) != 0 ||
      std::memcmp(bytes.data() + 12, "fmt ", 4) != 0) {
    return false;
  }
  uint32_t riff_size = 0;
  std::memcpy(&riff_size, bytes.data() + 4, sizeof(uint32_t));
  if (riff_size < 36 || static_cast<size_t>(riff_size) > bytes.size() - 8) {
    return false;
  }
  uint16_t audio_format = 0;
  std::memcpy(&audio_format, bytes.data() + 20, sizeof(uint16_t));
  return audio_format == 1;  // WAVE_FORMAT_PCM only
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());

  // Feed live PCM chunks from AudioRecorder straight into SpeechFollower so
  // word verification shares the single waveIn mic capture (zero conflict).
  audio_recorder_.SetPcmChunkCallback(
      [this](const uint8_t* data, size_t size) {
        speech_follower_.PushPcm(data, size);
      });

  // Lightweight in-memory WAV playback channel (no temp files or plugins).
  audio_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "echo/windows_audio",
          &flutter::StandardMethodCodec::GetInstance());
  audio_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "playWavBytes") {
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (!args) {
            result->Success(flutter::EncodableValue(false));
            return;
          }
          auto it = args->find(flutter::EncodableValue("bytes"));
          if (it == args->end()) {
            result->Success(flutter::EncodableValue(false));
            return;
          }
          const auto* bytes = std::get_if<std::vector<uint8_t>>(&it->second);
          if (!bytes || !IsValidWavBuffer(*bytes)) {
            result->Success(flutter::EncodableValue(false));
            return;
          }
          PlaySoundW(nullptr, nullptr, 0);
          active_wav_buffer_ = *bytes;
          const BOOL ok = PlaySoundW(
              reinterpret_cast<LPCWSTR>(active_wav_buffer_.data()), nullptr,
              SND_MEMORY | SND_ASYNC | SND_NODEFAULT);
          if (!ok) {
            active_wav_buffer_.clear();
          }
          result->Success(flutter::EncodableValue(ok == TRUE));
          return;
        }
        if (call.method_name() == "stopAudio") {
          PlaySoundW(nullptr, nullptr, 0);
          active_wav_buffer_.clear();
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (call.method_name() == "getMicPermissionStatus") {
          result->Success(
              flutter::EncodableValue(audio_recorder_.GetMicPermissionStatus()));
          return;
        }
        if (call.method_name() == "requestMicPermission") {
          result->Success(
              flutter::EncodableValue(audio_recorder_.RequestMicPermission()));
          return;
        }
        if (call.method_name() == "startRecording") {
          DWORD max_ms = AudioRecorder::kHardMaxDurationMs;
          if (const auto* args =
                  std::get_if<flutter::EncodableMap>(call.arguments())) {
            auto it = args->find(flutter::EncodableValue("maxDurationMs"));
            if (it != args->end()) {
              if (const auto* v = std::get_if<int32_t>(&it->second)) {
                max_ms = (*v <= 0) ? 1000 : static_cast<DWORD>(*v);
              } else if (const auto* v64 = std::get_if<int64_t>(&it->second)) {
                max_ms = (*v64 <= 0)
                             ? 1000
                             : ((*v64 > AudioRecorder::kHardMaxDurationMs)
                                    ? AudioRecorder::kHardMaxDurationMs
                                    : static_cast<DWORD>(*v64));
              }
            }
          }
          // Stop any active playback before opening the mic (avoids capturing
          // Echo's own voice or Bluetooth A2DP->HFP overlap glitches).
          PlaySoundW(nullptr, nullptr, 0);
          active_wav_buffer_.clear();
          result->Success(
              flutter::EncodableValue(audio_recorder_.StartRecording(max_ms)));
          return;
        }
        if (call.method_name() == "stopRecording") {
          auto captured = audio_recorder_.StopRecording();
          if (!captured.has_value() || captured->wav_bytes.empty()) {
            result->Success(flutter::EncodableValue());
            return;
          }
          result->Success(flutter::EncodableValue(captured->wav_bytes));
          return;
        }
        if (call.method_name() == "cancelRecording") {
          speech_follower_.Stop();
  audio_recorder_.SetPcmChunkCallback(nullptr);
  audio_recorder_.CancelRecording();
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (call.method_name() == "isRecording") {
          result->Success(
              flutter::EncodableValue(audio_recorder_.IsRecording()));
          return;
        }
        if (call.method_name() == "wasLastCaptureSilent") {
          result->Success(flutter::EncodableValue(
              audio_recorder_.WasLastCaptureSilent()));
          return;
        }
        if (call.method_name() == "getCurrentLevel") {
          result->Success(
              flutter::EncodableValue(audio_recorder_.GetCurrentRms()));
          return;
        }
        if (call.method_name() == "startSpeechFollower") {
          std::string lang = "en-US";
          if (const auto* args =
                  std::get_if<flutter::EncodableMap>(call.arguments())) {
            auto it = args->find(flutter::EncodableValue("language"));
            if (it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&it->second)) {
                lang = *s;
              }
            }
          }
          result->Success(
              flutter::EncodableValue(speech_follower_.Start(lang)));
          return;
        }
        if (call.method_name() == "stopSpeechFollower") {
          speech_follower_.Stop();
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (call.method_name() == "pollSpeechFollower") {
          const auto snap = speech_follower_.Poll();
          flutter::EncodableMap map;
          map[flutter::EncodableValue("active")] =
              flutter::EncodableValue(snap.active);
          map[flutter::EncodableValue("finalSeq")] =
              flutter::EncodableValue(snap.final_seq);
          map[flutter::EncodableValue("finalText")] =
              flutter::EncodableValue(snap.final_text);
          map[flutter::EncodableValue("interimText")] =
              flutter::EncodableValue(snap.interim_text);
          map[flutter::EncodableValue("error")] =
              flutter::EncodableValue(snap.error);
          result->Success(flutter::EncodableValue(map));
          return;
        }
        result->NotImplemented();
      });

  window_monitor_ = std::make_unique<WindowMonitor>(
      GetHandle(), flutter_controller_->engine());
  window_monitor_->RegisterChannels();

  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (destroyed_) return;
  destroyed_ = true;
  speech_follower_.Stop();
  audio_recorder_.SetPcmChunkCallback(nullptr);
  audio_recorder_.CancelRecording();
  if (window_monitor_) {
    window_monitor_->UnregisterChannels();
    window_monitor_.reset();
  }
  PlaySoundW(nullptr, nullptr, 0);
  active_wav_buffer_.clear();
  audio_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  if (window_monitor_ &&
      window_monitor_->HandleWindowMessage(message, wparam, lparam)) {
    return 0;
  }

  switch (message) {
    case WM_FONTCHANGE:
      if (flutter_controller_ && flutter_controller_->engine()) {
        flutter_controller_->engine()->ReloadSystemFonts();
      }
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
