#ifndef RUNNER_WINDOW_MONITOR_H_
#define RUNNER_WINDOW_MONITOR_H_

#include <flutter/encodable_value.h>
#include <flutter/event_channel.h>
#include <flutter/event_sink.h>
#include <flutter/flutter_engine.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <atomic>
#include <condition_variable>
#include <cstdint>
#include <deque>
#include <mutex>
#include <optional>
#include <string>
#include <thread>
#include <unordered_map>

// Event-driven native Win32 foreground window monitor.
//
// Uses SetWinEventHook(EVENT_SYSTEM_FOREGROUND + throttled NAMECHANGE) with
// off-UI-thread process/version/signature lookup and WTS session lock tracking.
// Never reads keystrokes, clipboard, screenshots, or browser DOM contents.
class WindowMonitor {
 public:
  static constexpr UINT kWmWindowEvent = WM_APP + 141;
  static constexpr UINT kWmTrayIcon = WM_APP + 142;
  static constexpr UINT_PTR kWatchdogTimerId = 4102;
  static constexpr UINT kTrayIconId = 1;
  static constexpr UINT kMenuOpenId = 4201;
  static constexpr UINT kMenuQuitId = 4202;

  WindowMonitor(HWND host_hwnd, flutter::FlutterEngine* engine);
  ~WindowMonitor();

  void RegisterChannels();
  void UnregisterChannels();

  bool StartMonitoring();
  void StopMonitoring();

  // Returns true if the message was handled by WindowMonitor.
  bool HandleWindowMessage(UINT message, WPARAM wparam, LPARAM lparam);

  // Returns true if WM_CLOSE should be swallowed (window hidden to tray).
  bool ShouldHideOnClose() const { return active_session_ && tray_added_; }
  void HideToTray();
  void RestoreFromTray();

 private:
  struct PendingHwndWork {
    HWND hwnd;
    uint64_t generation;
    bool from_name_change;
  };

  struct CachedExeMeta {
    std::wstring display_name;
    bool is_authentic_chrome = false;
    uint64_t file_size = 0;
    uint64_t last_write_time = 0;
  };

  struct ResolvedEvent {
    flutter::EncodableMap map;
    bool is_lock_event = false;
  };

  static void CALLBACK WinEventProc(HWINEVENTHOOK hook, DWORD event, HWND hwnd,
                                    LONG id_object, LONG id_child,
                                    DWORD event_thread, DWORD event_time);
  static WindowMonitor* active_instance_;

  void EnqueueHwnd(HWND hwnd, bool from_name_change);
  void WorkerLoop();
  std::optional<ResolvedEvent> ResolveHwnd(HWND hwnd, uint64_t generation,
                                           bool from_name_change);
  void DrainCompletedEvents();
  void EmitMap(flutter::EncodableMap map);
  void EmitLockState(bool locked);
  void ListRunningApps(
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  std::string LoadOrCreateBridgeToken(bool force_rotate);
  void AddTrayIcon();
  void RemoveTrayIcon();
  void ShowTrayContextMenu();
  bool ShowOverlayWindow(const std::wstring& title, const std::wstring& body);
  void DismissOverlayWindow();
  void ShowTrayNotification(const std::wstring& title,
                            const std::wstring& body);
  void ClearTrayNotification();

  std::wstring ReadWindowTitleSanitized(HWND hwnd);
  CachedExeMeta LookupExeMetadata(const std::wstring& full_path);
  bool VerifyGoogleChromeSignature(const std::wstring& full_path);
  DWORD ResolveEffectivePid(HWND hwnd, const std::wstring& exe_name_lower);

  HWND host_hwnd_;
  flutter::FlutterEngine* engine_;

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      method_channel_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      overlay_channel_;
  std::unique_ptr<flutter::EventChannel<flutter::EncodableValue>>
      event_channel_;
  std::unique_ptr<flutter::EventSink<flutter::EncodableValue>> event_sink_;
  std::mutex sink_mutex_;

  HWINEVENTHOOK foreground_hook_ = nullptr;
  HWINEVENTHOOK name_change_hook_ = nullptr;
  bool wts_registered_ = false;
  bool is_monitoring_ = false;
  bool active_session_ = false;
  bool allow_real_close_ = false;
  bool tray_added_ = false;
  bool overlay_active_ = false;
  bool overlay_was_hidden_ = false;
  bool overlay_was_minimized_ = false;
  bool overlay_was_maximized_ = false;
  UINT taskbar_created_msg_ = 0;
  std::atomic<bool> session_locked_{false};
  std::atomic<uint64_t> generation_{0};
  uint64_t event_seq_ = 0;

  // Worker thread for off-UI-thread metadata / Authenticode lookups.
  std::thread worker_;
  std::mutex work_mutex_;
  std::condition_variable work_cv_;
  std::deque<PendingHwndWork> work_queue_;
  bool worker_stop_ = false;

  // Queue of resolved events delivered on the UI thread via PostMessageW.
  std::mutex out_mutex_;
  std::deque<flutter::EncodableMap> out_queue_;

  // Metadata cache (worker-thread owned).
  std::unordered_map<std::wstring, CachedExeMeta> exe_cache_;

  // Last emitted key/time for deduplication & namechange throttling (worker).
  std::wstring last_emitted_sig_;
  ULONGLONG last_name_emit_tick_ = 0;
  std::mutex watchdog_mutex_;
  HWND last_watchdog_hwnd_ = nullptr;
  std::wstring last_watchdog_title_;
};

#endif  // RUNNER_WINDOW_MONITOR_H_
