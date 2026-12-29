#include "window_monitor.h"

#include <dwmapi.h>
#include <flutter/event_stream_handler_functions.h>
#include <flutter/standard_method_codec.h>
#include <shellapi.h>
#include <shlobj.h>
#include <softpub.h>
#include <wincrypt.h>
#include <wintrust.h>
#include <wtsapi32.h>

#include <algorithm>
#include <chrono>
#include <ctime>
#include <cwctype>
#include <fstream>
#include <iomanip>
#include <sstream>
#include <unordered_set>
#include <vector>

namespace {

std::string WideToUtf8(const std::wstring& input) {
  if (input.empty()) return {};
  const int needed = WideCharToMultiByte(
      CP_UTF8, 0, input.c_str(), static_cast<int>(input.size()), nullptr, 0,
      nullptr, nullptr);
  if (needed <= 0) return {};
  std::string out(static_cast<size_t>(needed), '\0');
  WideCharToMultiByte(CP_UTF8, 0, input.c_str(),
                      static_cast<int>(input.size()), out.data(), needed,
                      nullptr, nullptr);
  return out;
}

std::wstring ToLower(std::wstring s) {
  std::transform(s.begin(), s.end(), s.begin(),
                 [](wchar_t c) { return static_cast<wchar_t>(std::towlower(c)); });
  return s;
}

std::wstring BaseName(const std::wstring& path) {
  const size_t pos = path.find_last_of(L"\\/");
  return pos == std::wstring::npos ? path : path.substr(pos + 1);
}

std::wstring StemName(const std::wstring& filename) {
  const size_t dot = filename.find_last_of(L'.');
  std::wstring stem =
      dot == std::wstring::npos ? filename : filename.substr(0, dot);
  if (!stem.empty()) {
    stem[0] = static_cast<wchar_t>(std::towupper(stem[0]));
  }
  return stem;
}

std::string UtcIsoNow() {
  using namespace std::chrono;
  const auto now = system_clock::now();
  const auto ms = duration_cast<milliseconds>(now.time_since_epoch()) % 1000;
  const std::time_t tt = system_clock::to_time_t(now);
  std::tm utc_tm{};
  gmtime_s(&utc_tm, &tt);
  std::ostringstream oss;
  oss << std::put_time(&utc_tm, "%Y-%m-%dT%H:%M:%S") << '.' << std::setw(3)
      << std::setfill('0') << ms.count() << 'Z';
  return oss.str();
}

bool ContainsAsciiInsensitive(const std::wstring& haystack,
                              const std::wstring& needle) {
  return ToLower(haystack).find(ToLower(needle)) != std::wstring::npos;
}

// Strip unread count prefix like "(3) Discord" and dangerous control/bidi chars.
std::wstring SanitizeTitle(const std::wstring& raw) {
  std::wstring out;
  out.reserve(std::min<size_t>(raw.size(), 256));
  bool prev_space = false;
  for (wchar_t ch : raw) {
    if (ch <= 0x1F || ch == 0x7F || (ch >= 0x200B && ch <= 0x200F) ||
        (ch >= 0x202A && ch <= 0x202E) || (ch >= 0x2060 && ch <= 0x206F) ||
        ch == 0xFEFF) {
      if (!prev_space && !out.empty()) {
        out.push_back(L' ');
        prev_space = true;
      }
      continue;
    }
    if (std::iswspace(ch)) {
      if (!prev_space && !out.empty()) {
        out.push_back(L' ');
        prev_space = true;
      }
      continue;
    }
    out.push_back(ch);
    prev_space = false;
    if (out.size() >= 256) break;
  }
  while (!out.empty() && out.back() == L' ') out.pop_back();
  // Trim leading "(12) " unread notification badge.
  if (out.size() > 3 && out[0] == L'(') {
    size_t i = 1;
    while (i < out.size() && std::iswdigit(out[i])) ++i;
    if (i > 1 && i < out.size() && out[i] == L')') {
      size_t j = i + 1;
      while (j < out.size() && out[j] == L' ') ++j;
      if (j < out.size()) out = out.substr(j);
    }
  }
  return out;
}

bool IsSensitiveNoTitleExe(const std::wstring& exe_lower) {
  static const std::unordered_set<std::wstring> kNoTitle = {
      L"bitwarden.exe",          L"1password.exe",
      L"keepassxc.exe",          L"keepass.exe",
      L"authy desktop.exe",      L"credentialuibroker.exe",
      L"systemsettings.exe",     L"taskmgr.exe",
      L"lockapp.exe",            L"explorer.exe",
      L"shellexperiencehost.exe",L"searchhost.exe",
      L"outlook.exe",            L"olk.exe",
      L"thunderbird.exe",        L"signal.exe",
      L"whatsapp.exe",           L"telegram.exe",
  };
  return kNoTitle.count(exe_lower) > 0;
}

bool IsTransientShellWindow(HWND hwnd) {
  if (!IsWindow(hwnd) || !IsWindowVisible(hwnd)) return true;
  DWORD cloaked = 0;
  if (SUCCEEDED(DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, &cloaked,
                                      sizeof(cloaked))) &&
      cloaked != 0) {
    return true;
  }
  const LONG_PTR ex_style = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
  RECT rc{};
  if (GetWindowRect(hwnd, &rc)) {
    const int width = rc.right - rc.left;
    const int height = rc.bottom - rc.top;
    if ((ex_style & WS_EX_TOOLWINDOW) != 0 && (width < 40 || height < 40)) {
      return true;
    }
  }
  wchar_t cls[128]{};
  if (GetClassNameW(hwnd, cls, 128) > 0) {
    const std::wstring cls_str(cls);
    if (cls_str == L"MultitaskingViewFrame" ||
        cls_str == L"XamlExplorerHostIslandWindow" ||
        cls_str == L"Shell_TrayWnd" ||
        cls_str == L"Shell_SecondaryTrayWnd" ||
        (cls_str == L"Windows.UI.Core.CoreWindow" &&
         (ex_style & WS_EX_NOACTIVATE) != 0)) {
      return true;
    }
  }
  return false;
}

bool IsBrowserExe(const std::wstring& exe_lower) {
  static const std::unordered_set<std::wstring> kBrowsers = {
      L"chrome.exe",   L"chromium.exe",  L"msedge.exe",
      L"brave.exe",    L"firefox.exe",   L"opera.exe",
      L"vivaldi.exe",  L"arc.exe",       L"tor.exe",
      L"librewolf.exe",
  };
  return kBrowsers.count(exe_lower) > 0;
}

bool IsPrivateBrowserTitle(const std::wstring& exe_lower,
                           const std::wstring& title) {
  if (!IsBrowserExe(exe_lower)) return false;
  return ContainsAsciiInsensitive(title, L" - Incognito") ||
         ContainsAsciiInsensitive(title, L" — Incognito") ||
         ContainsAsciiInsensitive(title, L"(Incognito)") ||
         ContainsAsciiInsensitive(title, L" - InPrivate") ||
         ContainsAsciiInsensitive(title, L" — InPrivate") ||
         ContainsAsciiInsensitive(title, L" - Private Browsing") ||
         ContainsAsciiInsensitive(title, L" — Private Browsing") ||
         ContainsAsciiInsensitive(title, L" - Private") ||
         ContainsAsciiInsensitive(title, L" — Private") ||
         ContainsAsciiInsensitive(title, L"Guest - Google Chrome");
}

struct CoreWindowSearch {
  DWORD host_pid = 0;
  DWORD found_pid = 0;
};

BOOL CALLBACK FindUwpChildProc(HWND child, LPARAM lparam) {
  auto* search = reinterpret_cast<CoreWindowSearch*>(lparam);
  DWORD cloaked = 0;
  if (SUCCEEDED(DwmGetWindowAttribute(child, DWMWA_CLOAKED, &cloaked,
                                      sizeof(cloaked))) &&
      cloaked != 0) {
    return TRUE;
  }
  DWORD pid = 0;
  GetWindowThreadProcessId(child, &pid);
  if (pid != 0 && pid != search->host_pid) {
    wchar_t cls[64]{};
    if (GetClassNameW(child, cls, 64) > 0 &&
        std::wstring(cls) == L"Windows.UI.Core.CoreWindow") {
      search->found_pid = pid;
      return FALSE;
    }
  }
  return TRUE;
}

std::wstring QueryProcessFullPath(DWORD pid) {
  HANDLE process =
      OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
  if (!process) return {};
  std::wstring buf(1024, L'\0');
  DWORD size = static_cast<DWORD>(buf.size());
  const BOOL ok = QueryFullProcessImageNameW(process, 0, buf.data(), &size);
  CloseHandle(process);
  if (!ok || size == 0) return {};
  buf.resize(size);
  return buf;
}

std::wstring ReadFileDescription(const std::wstring& path) {
  DWORD handle = 0;
  const DWORD ver_size = GetFileVersionInfoSizeW(path.c_str(), &handle);
  if (ver_size == 0) return {};
  std::vector<BYTE> data(ver_size);
  if (!GetFileVersionInfoW(path.c_str(), 0, ver_size, data.data())) return {};

  struct LangCodePage {
    WORD language;
    WORD code_page;
  };
  LangCodePage* translate = nullptr;
  UINT translate_len = 0;
  if (VerQueryValueW(data.data(), L"\\VarFileInfo\\Translation",
                     reinterpret_cast<LPVOID*>(&translate), &translate_len) &&
      translate && translate_len >= sizeof(LangCodePage)) {
    wchar_t sub_block[96]{};
    swprintf_s(sub_block, L"\\StringFileInfo\\%04x%04x\\FileDescription",
               translate[0].language, translate[0].code_page);
    wchar_t* desc = nullptr;
    UINT desc_len = 0;
    if (VerQueryValueW(data.data(), sub_block,
                       reinterpret_cast<LPVOID*>(&desc), &desc_len) &&
        desc && desc_len > 0) {
      return SanitizeTitle(std::wstring(desc));
    }
  }
  return {};
}

bool CheckInitialLockState() {
  LPWSTR buf = nullptr;
  DWORD bytes = 0;
  bool locked = false;
  if (WTSQuerySessionInformationW(WTS_CURRENT_SERVER_HANDLE,
                                  WTS_CURRENT_SESSION, WTSSessionInfoEx, &buf,
                                  &bytes) &&
      buf && bytes >= sizeof(WTSINFOEXW)) {
    const auto* info = reinterpret_cast<const WTSINFOEXW*>(buf);
    if (info->Level == 1) {
      locked = info->Data.WTSInfoExLevel1.SessionFlags == WTS_SESSIONSTATE_LOCK;
    }
    WTSFreeMemory(buf);
  }
  return locked;
}

bool VerifySignerContainsGoogle(const std::wstring& path) {
  WINTRUST_FILE_INFO file_info{};
  file_info.cbStruct = sizeof(file_info);
  file_info.pcwszFilePath = path.c_str();

  GUID policy_guid = WINTRUST_ACTION_GENERIC_VERIFY_V2;
  WINTRUST_DATA trust_data{};
  trust_data.cbStruct = sizeof(trust_data);
  trust_data.dwUIChoice = WTD_UI_NONE;
  trust_data.fdwRevocationChecks = WTD_REVOKE_NONE;
  trust_data.dwUnionChoice = WTD_CHOICE_FILE;
  trust_data.pFile = &file_info;
  trust_data.dwStateAction = WTD_STATEACTION_VERIFY;
  trust_data.dwProvFlags = WTD_CACHE_ONLY_URL_RETRIEVAL;

  const LONG status = WinVerifyTrust(nullptr, &policy_guid, &trust_data);
  bool is_google = false;

  if (status == ERROR_SUCCESS) {
    CRYPT_PROVIDER_DATA* prov_data =
        WTHelperProvDataFromStateData(trust_data.hWVTStateData);
    if (prov_data) {
      CRYPT_PROVIDER_SGNR* signer =
          WTHelperGetProvSignerFromChain(prov_data, 0, FALSE, 0);
      if (signer && signer->csCertChain > 0 && signer->pasCertChain &&
          signer->pasCertChain[0].pCert) {
        wchar_t subject[256]{};
        const DWORD len = CertGetNameStringW(
            signer->pasCertChain[0].pCert, CERT_NAME_SIMPLE_DISPLAY_TYPE, 0,
            nullptr, subject, 256);
        if (len > 1) {
          is_google = ContainsAsciiInsensitive(subject, L"Google LLC") ||
                      ContainsAsciiInsensitive(subject, L"Google Inc");
        }
      }
    }
  }

  trust_data.dwStateAction = WTD_STATEACTION_CLOSE;
  WinVerifyTrust(nullptr, &policy_guid, &trust_data);
  return is_google;
}

std::wstring GetTokenFilePath() {
  wchar_t local_app_data[MAX_PATH]{};
  if (SUCCEEDED(SHGetFolderPathW(nullptr, CSIDL_LOCAL_APPDATA, nullptr,
                                 SHGFP_TYPE_CURRENT, local_app_data))) {
    std::wstring dir = std::wstring(local_app_data) + L"\\Echo";
    CreateDirectoryW(dir.c_str(), nullptr);
    return dir + L"\\bridge.token.dpapi";
  }
  return {};
}

std::string GenerateHexToken32Bytes() {
  std::vector<BYTE> raw(32, 0);
  HCRYPTPROV prov = 0;
  BOOL ok = FALSE;
  if (CryptAcquireContextW(&prov, nullptr, nullptr, PROV_RSA_FULL,
                           CRYPT_VERIFYCONTEXT)) {
    ok = CryptGenRandom(prov, static_cast<DWORD>(raw.size()), raw.data());
    CryptReleaseContext(prov, 0);
  }
  if (!ok) {
    SecureZeroMemory(raw.data(), raw.size());
    return {};
  }
  std::ostringstream oss;
  for (BYTE b : raw) {
    oss << std::hex << std::setw(2) << std::setfill('0')
        << static_cast<int>(b);
  }
  SecureZeroMemory(raw.data(), raw.size());
  return oss.str();
}

}  // namespace

WindowMonitor* WindowMonitor::active_instance_ = nullptr;

WindowMonitor::WindowMonitor(HWND host_hwnd, flutter::FlutterEngine* engine)
    : host_hwnd_(host_hwnd), engine_(engine) {}

WindowMonitor::~WindowMonitor() {
  StopMonitoring();
  UnregisterChannels();
}

void WindowMonitor::RegisterChannels() {
  if (!engine_) return;
  method_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          engine_->messenger(), "echo/windows_activity",
          &flutter::StandardMethodCodec::GetInstance());
  method_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "startMonitoring") {
          result->Success(flutter::EncodableValue(StartMonitoring()));
          return;
        }
        if (call.method_name() == "stopMonitoring") {
          StopMonitoring();
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (call.method_name() == "listRunningApps") {
          ListRunningApps(std::move(result));
          return;
        }
        if (call.method_name() == "setActiveSession") {
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          bool active = false;
          if (args) {
            auto it = args->find(flutter::EncodableValue("active"));
            if (it != args->end()) {
              if (const auto* val = std::get_if<bool>(&it->second)) {
                active = *val;
              }
            }
          }
          active_session_ = active;
          if (active) {
            AddTrayIcon();
          } else {
            RemoveTrayIcon();
          }
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (call.method_name() == "loadOrCreateBridgeToken") {
          result->Success(
              flutter::EncodableValue(LoadOrCreateBridgeToken(false)));
          return;
        }
        if (call.method_name() == "rotateBridgeToken") {
          result->Success(
              flutter::EncodableValue(LoadOrCreateBridgeToken(true)));
          return;
        }
        result->NotImplemented();
      });

  event_channel_ =
      std::make_unique<flutter::EventChannel<flutter::EncodableValue>>(
          engine_->messenger(), "echo/windows_activity_events",
          &flutter::StandardMethodCodec::GetInstance());
  event_channel_->SetStreamHandler(
      std::make_unique<flutter::StreamHandlerFunctions<flutter::EncodableValue>>(
          [this](const flutter::EncodableValue*,
                 std::unique_ptr<flutter::EventSink<flutter::EncodableValue>>&&
                     events)
              -> std::unique_ptr<
                  flutter::StreamHandlerError<flutter::EncodableValue>> {
            std::lock_guard<std::mutex> lock(sink_mutex_);
            event_sink_ = std::move(events);
            return nullptr;
          },
          [this](const flutter::EncodableValue*)
              -> std::unique_ptr<
                  flutter::StreamHandlerError<flutter::EncodableValue>> {
            std::lock_guard<std::mutex> lock(sink_mutex_);
            event_sink_.reset();
            return nullptr;
          }));

  if (!wts_registered_ && host_hwnd_) {
    wts_registered_ =
        WTSRegisterSessionNotification(host_hwnd_, NOTIFY_FOR_THIS_SESSION) ==
        TRUE;
  }
  taskbar_created_msg_ = RegisterWindowMessageW(L"TaskbarCreated");

  overlay_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          engine_->messenger(), "echo/windows_overlay",
          &flutter::StandardMethodCodec::GetInstance());
  overlay_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "showOverlay") {
          std::wstring title = L"Echo check-in";
          std::wstring body = L"Return to Echo to explain why you switched.";
          if (const auto* args =
                  std::get_if<flutter::EncodableMap>(call.arguments())) {
            auto label_it = args->find(flutter::EncodableValue("activityLabel"));
            if (label_it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&label_it->second)) {
                if (!s->empty()) {
                  int needed = MultiByteToWideChar(CP_UTF8, 0, s->c_str(),
                                                   static_cast<int>(s->size()),
                                                   nullptr, 0);
                  if (needed > 0) {
                    std::wstring w(static_cast<size_t>(needed), L'\0');
                    MultiByteToWideChar(CP_UTF8, 0, s->c_str(),
                                        static_cast<int>(s->size()), w.data(),
                                        needed);
                    title = L"Echo check-in · " + w;
                  }
                }
              }
            }
            auto msg_it = args->find(flutter::EncodableValue("message"));
            if (msg_it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&msg_it->second)) {
                if (!s->empty()) {
                  int needed = MultiByteToWideChar(CP_UTF8, 0, s->c_str(),
                                                   static_cast<int>(s->size()),
                                                   nullptr, 0);
                  if (needed > 0) {
                    std::wstring w(static_cast<size_t>(needed), L'\0');
                    MultiByteToWideChar(CP_UTF8, 0, s->c_str(),
                                        static_cast<int>(s->size()), w.data(),
                                        needed);
                    body = w;
                  }
                }
              }
            }
          }
          result->Success(
              flutter::EncodableValue(ShowOverlayWindow(title, body)));
          return;
        }
        if (call.method_name() == "dismissOverlay") {
          DismissOverlayWindow();
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (call.method_name() == "showNotification") {
          std::wstring title = L"Echo check-in";
          std::wstring body;
          if (const auto* args =
                  std::get_if<flutter::EncodableMap>(call.arguments())) {
            auto t_it = args->find(flutter::EncodableValue("title"));
            if (t_it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&t_it->second)) {
                int needed = MultiByteToWideChar(CP_UTF8, 0, s->c_str(),
                                                 static_cast<int>(s->size()),
                                                 nullptr, 0);
                if (needed > 0) {
                  title.assign(static_cast<size_t>(needed), L'\0');
                  MultiByteToWideChar(CP_UTF8, 0, s->c_str(),
                                      static_cast<int>(s->size()), title.data(),
                                      needed);
                }
              }
            }
            auto b_it = args->find(flutter::EncodableValue("body"));
            if (b_it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&b_it->second)) {
                int needed = MultiByteToWideChar(CP_UTF8, 0, s->c_str(),
                                                 static_cast<int>(s->size()),
                                                 nullptr, 0);
                if (needed > 0) {
                  body.assign(static_cast<size_t>(needed), L'\0');
                  MultiByteToWideChar(CP_UTF8, 0, s->c_str(),
                                      static_cast<int>(s->size()), body.data(),
                                      needed);
                }
              }
            }
          }
          ShowTrayNotification(title, body);
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (call.method_name() == "cancelNotification") {
          ClearTrayNotification();
          result->Success(flutter::EncodableValue(true));
          return;
        }
        result->NotImplemented();
      });
}

void WindowMonitor::UnregisterChannels() {
  DismissOverlayWindow();
  StopMonitoring();
  RemoveTrayIcon();
  if (wts_registered_ && host_hwnd_) {
    WTSUnRegisterSessionNotification(host_hwnd_);
    wts_registered_ = false;
  }
  {
    std::lock_guard<std::mutex> lock(sink_mutex_);
    event_sink_.reset();
  }
  event_channel_.reset();
  overlay_channel_.reset();
  method_channel_.reset();
}

bool WindowMonitor::StartMonitoring() {
  if (is_monitoring_) {
    // Re-snapshot foreground window for session restarts/handoffs.
    EnqueueHwnd(GetForegroundWindow(), false);
    return true;
  }
  is_monitoring_ = true;
  session_locked_.store(CheckInitialLockState());
  generation_.fetch_add(1);
  active_instance_ = this;

  {
    std::lock_guard<std::mutex> lock(work_mutex_);
    worker_stop_ = false;
    work_queue_.clear();
  }
  if (!worker_.joinable()) {
    worker_ = std::thread(&WindowMonitor::WorkerLoop, this);
  }

  foreground_hook_ = SetWinEventHook(
      EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND, nullptr, WinEventProc,
      0, 0, WINEVENT_OUTOFCONTEXT | WINEVENT_SKIPOWNPROCESS);
  if (!foreground_hook_) {
    StopMonitoring();
    return false;
  }
  name_change_hook_ = SetWinEventHook(
      EVENT_OBJECT_NAMECHANGE, EVENT_OBJECT_NAMECHANGE, nullptr, WinEventProc,
      0, 0, WINEVENT_OUTOFCONTEXT | WINEVENT_SKIPOWNPROCESS);

  if (host_hwnd_) {
    SetTimer(host_hwnd_, kWatchdogTimerId, 2500, nullptr);
  }

  // Snapshot the active window immediately on start/handoff.
  if (!session_locked_.load()) {
    EnqueueHwnd(GetForegroundWindow(), false);
  } else {
    EmitLockState(true);
  }
  return true;
}

void WindowMonitor::StopMonitoring() {
  if (!is_monitoring_ && !worker_.joinable()) return;
  is_monitoring_ = false;
  generation_.fetch_add(1);

  if (host_hwnd_) {
    KillTimer(host_hwnd_, kWatchdogTimerId);
  }
  if (foreground_hook_) {
    UnhookWinEvent(foreground_hook_);
    foreground_hook_ = nullptr;
  }
  if (name_change_hook_) {
    UnhookWinEvent(name_change_hook_);
    name_change_hook_ = nullptr;
  }
  if (active_instance_ == this) {
    active_instance_ = nullptr;
  }

  {
    std::lock_guard<std::mutex> lock(work_mutex_);
    worker_stop_ = true;
    work_queue_.clear();
  }
  work_cv_.notify_all();
  if (worker_.joinable()) {
    worker_.join();
  }
  {
    std::lock_guard<std::mutex> lock(out_mutex_);
    out_queue_.clear();
  }
  last_emitted_sig_.clear();
  last_name_emit_tick_ = 0;
  {
    std::lock_guard<std::mutex> lock(watchdog_mutex_);
    last_watchdog_hwnd_ = nullptr;
    last_watchdog_title_.clear();
  }
}

bool WindowMonitor::HandleWindowMessage(UINT message, WPARAM wparam,
                                        LPARAM lparam) {
  if (taskbar_created_msg_ != 0 && message == taskbar_created_msg_) {
    if (active_session_) {
      tray_added_ = false;
      AddTrayIcon();
    }
    return true;
  }

  switch (message) {
    case kWmTrayIcon:
      if (lparam == WM_LBUTTONDBLCLK || lparam == WM_LBUTTONUP) {
        RestoreFromTray();
      } else if (lparam == WM_RBUTTONUP || lparam == WM_CONTEXTMENU) {
        ShowTrayContextMenu();
      }
      return true;
    case WM_CLOSE:
      if (!allow_real_close_ && active_session_ && tray_added_) {
        HideToTray();
        return true;
      }
      return false;
    case WM_QUERYENDSESSION:
      return false;
    case WM_ENDSESSION:
      if (wparam == TRUE) {
        allow_real_close_ = true;
        StopMonitoring();
      }
      return false;
    case kWmWindowEvent:
      DrainCompletedEvents();
      return true;
    case WM_TIMER:
      if (wparam == kWatchdogTimerId && is_monitoring_ &&
          !session_locked_.load()) {
        HWND fg = GetForegroundWindow();
        if (fg && !IsTransientShellWindow(fg)) {
          const std::wstring title = ReadWindowTitleSanitized(fg);
          HWND prev_hwnd = nullptr;
          std::wstring prev_title;
          {
            std::lock_guard<std::mutex> lock(watchdog_mutex_);
            prev_hwnd = last_watchdog_hwnd_;
            prev_title = last_watchdog_title_;
          }
          if (fg != prev_hwnd || title != prev_title) {
            EnqueueHwnd(fg, fg == prev_hwnd);
          }
        }
        return true;
      }
      return false;
    case WM_WTSSESSION_CHANGE:
      if (!is_monitoring_) return false;
      if (wparam == WTS_SESSION_LOCK || wparam == WTS_CONSOLE_DISCONNECT ||
          wparam == WTS_REMOTE_DISCONNECT) {
        session_locked_.store(true);
        EmitLockState(true);
      } else if (wparam == WTS_SESSION_UNLOCK ||
                 wparam == WTS_CONSOLE_CONNECT ||
                 wparam == WTS_REMOTE_CONNECT) {
        session_locked_.store(false);
        EmitLockState(false);
        EnqueueHwnd(GetForegroundWindow(), false);
      }
      return true;
    case WM_POWERBROADCAST:
      if (!is_monitoring_) return false;
      if (wparam == PBT_APMSUSPEND) {
        session_locked_.store(true);
        EmitLockState(true);
      } else if (wparam == PBT_APMRESUMEAUTOMATIC ||
                 wparam == PBT_APMRESUMESUSPEND) {
        const bool still_locked = CheckInitialLockState();
        session_locked_.store(still_locked);
        EmitLockState(still_locked);
        if (!still_locked) {
          EnqueueHwnd(GetForegroundWindow(), false);
        }
      }
      return true;
    default:
      return false;
  }
}

void CALLBACK WindowMonitor::WinEventProc(HWINEVENTHOOK, DWORD event,
                                          HWND hwnd, LONG id_object,
                                          LONG id_child, DWORD, DWORD) {
  WindowMonitor* self = active_instance_;
  if (!self || !self->is_monitoring_ || self->session_locked_.load()) return;
  if (!hwnd || id_object != OBJID_WINDOW || id_child != CHILDID_SELF) return;
  if (event == EVENT_OBJECT_NAMECHANGE && hwnd != GetForegroundWindow()) {
    return;
  }
  if (IsTransientShellWindow(hwnd)) return;
  self->EnqueueHwnd(hwnd, event == EVENT_OBJECT_NAMECHANGE);
}

void WindowMonitor::EnqueueHwnd(HWND hwnd, bool from_name_change) {
  if (!hwnd || hwnd == host_hwnd_) return;
  {
    std::lock_guard<std::mutex> lock(work_mutex_);
    if (work_queue_.size() >= 16) {
      work_queue_.pop_front();
    }
    work_queue_.push_back({hwnd, generation_.load(), from_name_change});
  }
  work_cv_.notify_one();
}

void WindowMonitor::WorkerLoop() {
  while (true) {
    PendingHwndWork item{};
    {
      std::unique_lock<std::mutex> lock(work_mutex_);
      work_cv_.wait(lock, [this] { return worker_stop_ || !work_queue_.empty(); });
      if (worker_stop_) return;
      item = work_queue_.front();
      work_queue_.pop_front();
    }

    if (item.generation != generation_.load() || session_locked_.load()) {
      continue;
    }

    auto resolved =
        ResolveHwnd(item.hwnd, item.generation, item.from_name_change);
    if (!resolved.has_value()) continue;
    if (item.generation != generation_.load() || session_locked_.load()) {
      continue;
    }

    {
      std::lock_guard<std::mutex> lock(out_mutex_);
      if (out_queue_.size() >= 32) {
        out_queue_.pop_front();
      }
      out_queue_.push_back(std::move(resolved->map));
    }
    if (host_hwnd_) {
      PostMessageW(host_hwnd_, kWmWindowEvent, 0, 0);
    }
  }
}

std::optional<WindowMonitor::ResolvedEvent> WindowMonitor::ResolveHwnd(
    HWND hwnd, uint64_t generation, bool from_name_change) {
  if (!IsWindow(hwnd) || GetForegroundWindow() != hwnd) return std::nullopt;
  if (IsTransientShellWindow(hwnd)) return std::nullopt;

  DWORD pid = 0;
  GetWindowThreadProcessId(hwnd, &pid);
  if (pid == 0 || pid == GetCurrentProcessId()) return std::nullopt;

  std::wstring full_path = QueryProcessFullPath(pid);
  const bool elevated_denied = full_path.empty();
  std::wstring exe_lower =
      elevated_denied ? L"unknown_elevated" : ToLower(BaseName(full_path));

  // Resolve UWP container PID cleanly (ApplicationFrameHost.exe itself is
  // never treated as protected).
  if (exe_lower == L"applicationframehost.exe") {
    const DWORD inner_pid = ResolveEffectivePid(hwnd, exe_lower);
    if (inner_pid != 0 && inner_pid != pid) {
      const std::wstring inner_path = QueryProcessFullPath(inner_pid);
      if (!inner_path.empty()) {
        full_path = inner_path;
        exe_lower = ToLower(BaseName(full_path));
      }
    }
  }

  // Re-verify focus hasn't changed while querying process metadata.
  if (generation != generation_.load() || GetForegroundWindow() != hwnd) {
    return std::nullopt;
  }

  CachedExeMeta meta;
  if (elevated_denied) {
    meta.display_name = L"Elevated app";
    meta.is_authentic_chrome = false;
  } else {
    meta = LookupExeMetadata(full_path);
  }

  // Check private-browser markers on the full raw title before truncation.
  wchar_t full_title_buf[512]{};
  const int full_title_len = GetWindowTextW(hwnd, full_title_buf, 512);
  const std::wstring full_raw_title =
      full_title_len > 0
          ? std::wstring(full_title_buf, static_cast<size_t>(full_title_len))
          : std::wstring();
  const bool private_browser =
      !elevated_denied && IsPrivateBrowserTitle(exe_lower, full_raw_title);
  std::wstring raw_title =
      full_raw_title.empty() ? std::wstring() : SanitizeTitle(full_raw_title);
  std::optional<std::wstring> safe_title;
  if (!elevated_denied && !raw_title.empty() &&
      !IsSensitiveNoTitleExe(exe_lower) && !private_browser) {
    safe_title = raw_title;
  }

  const ULONGLONG now_tick = GetTickCount64();
  const std::wstring sig =
      exe_lower + L"|" + (safe_title.has_value() ? *safe_title : L"") +
      (private_browser ? L"|priv" : L"");
  if (sig == last_emitted_sig_) return std::nullopt;
  if (from_name_change && (now_tick - last_name_emit_tick_) < 2000) {
    return std::nullopt;
  }
  last_emitted_sig_ = sig;
  last_name_emit_tick_ = now_tick;
  {
    std::lock_guard<std::mutex> lock(watchdog_mutex_);
    last_watchdog_hwnd_ = hwnd;
    last_watchdog_title_ = raw_title;
  }

  const uint64_t seq = ++event_seq_;
  flutter::EncodableMap map;
  map[flutter::EncodableValue("eventId")] =
      flutter::EncodableValue("win32_" + std::to_string(seq));
  map[flutter::EncodableValue("observedAt")] =
      flutter::EncodableValue(UtcIsoNow());
  map[flutter::EncodableValue("platform")] =
      flutter::EncodableValue("windows");
  map[flutter::EncodableValue("kind")] =
      flutter::EncodableValue("application");
  map[flutter::EncodableValue("identifier")] =
      flutter::EncodableValue(WideToUtf8(exe_lower));
  map[flutter::EncodableValue("displayName")] =
      flutter::EncodableValue(WideToUtf8(meta.display_name));
  if (safe_title.has_value()) {
    map[flutter::EncodableValue("title")] =
        flutter::EncodableValue(WideToUtf8(*safe_title));
  }
  map[flutter::EncodableValue("source")] =
      flutter::EncodableValue("win32_window");
  map[flutter::EncodableValue("granularity")] =
      flutter::EncodableValue("application");
  map[flutter::EncodableValue("confidence")] =
      flutter::EncodableValue(elevated_denied ? 0.6 : 1.0);
  map[flutter::EncodableValue("isForeground")] = flutter::EncodableValue(true);
  // Set `isIncognito: false` so private-browser windows keep title stripped
  // without granting total `isExcluded` bypass immunity.
  map[flutter::EncodableValue("isIncognito")] = flutter::EncodableValue(false);
  map[flutter::EncodableValue("collectorVersion")] =
      flutter::EncodableValue("win32-0.1");
  map[flutter::EncodableValue("isAuthenticChrome")] =
      flutter::EncodableValue(meta.is_authentic_chrome);
  map[flutter::EncodableValue("isPrivateBrowserWindow")] =
      flutter::EncodableValue(private_browser);
  map[flutter::EncodableValue("isSessionLocked")] =
      flutter::EncodableValue(false);

  return ResolvedEvent{std::move(map), false};
}

std::wstring WindowMonitor::ReadWindowTitleSanitized(HWND hwnd) {
  // GetWindowTextW reads the cached kernel window title without SendMessage,
  // preventing hangs on unresponsive apps or UIPI-blocked elevated windows.
  wchar_t title[512]{};
  const int len = GetWindowTextW(hwnd, title, 512);
  if (len <= 0) return {};
  return SanitizeTitle(std::wstring(title, static_cast<size_t>(len)));
}

WindowMonitor::CachedExeMeta WindowMonitor::LookupExeMetadata(
    const std::wstring& full_path) {
  WIN32_FILE_ATTRIBUTE_DATA attr{};
  uint64_t size = 0;
  uint64_t mtime = 0;
  if (GetFileAttributesExW(full_path.c_str(), GetFileExInfoStandard, &attr)) {
    size = (static_cast<uint64_t>(attr.nFileSizeHigh) << 32) |
           attr.nFileSizeLow;
    mtime = (static_cast<uint64_t>(attr.ftLastWriteTime.dwHighDateTime) << 32) |
            attr.ftLastWriteTime.dwLowDateTime;
  }

  auto it = exe_cache_.find(full_path);
  if (it != exe_cache_.end() && it->second.file_size == size &&
      it->second.last_write_time == mtime) {
    return it->second;
  }

  CachedExeMeta meta;
  meta.file_size = size;
  meta.last_write_time = mtime;
  const std::wstring exe_name = BaseName(full_path);
  const std::wstring desc = ReadFileDescription(full_path);
  meta.display_name = desc.empty() ? StemName(exe_name) : desc;
  meta.is_authentic_chrome =
      ToLower(exe_name) == L"chrome.exe" &&
      VerifyGoogleChromeSignature(full_path);

  if (exe_cache_.size() >= 256) {
    exe_cache_.clear();
  }
  exe_cache_[full_path] = meta;
  return meta;
}

bool WindowMonitor::VerifyGoogleChromeSignature(const std::wstring& full_path) {
  const std::wstring lower = ToLower(full_path);
  if (lower.find(L"\\google\\chrome\\application\\chrome.exe") ==
      std::wstring::npos) {
    return false;
  }
  return VerifySignerContainsGoogle(full_path);
}

DWORD WindowMonitor::ResolveEffectivePid(HWND hwnd,
                                         const std::wstring& exe_name_lower) {
  if (exe_name_lower != L"applicationframehost.exe") return 0;
  CoreWindowSearch search{};
  GetWindowThreadProcessId(hwnd, &search.host_pid);
  EnumChildWindows(hwnd, FindUwpChildProc, reinterpret_cast<LPARAM>(&search));
  return search.found_pid;
}

void WindowMonitor::DrainCompletedEvents() {
  std::deque<flutter::EncodableMap> pending;
  {
    std::lock_guard<std::mutex> lock(out_mutex_);
    pending.swap(out_queue_);
  }
  for (auto& map : pending) {
    EmitMap(std::move(map));
  }
}

void WindowMonitor::EmitLockState(bool locked) {
  flutter::EncodableMap map;
  map[flutter::EncodableValue("isSessionLocked")] =
      flutter::EncodableValue(locked);
  EmitMap(std::move(map));
}

void WindowMonitor::EmitMap(flutter::EncodableMap map) {
  std::lock_guard<std::mutex> lock(sink_mutex_);
  if (event_sink_) {
    event_sink_->Success(flutter::EncodableValue(map));
  }
}

void WindowMonitor::ListRunningApps(
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  struct Collector {
    std::unordered_set<std::wstring> seen;
    flutter::EncodableList list;
    DWORD self_pid;
  } collector{{}, {}, GetCurrentProcessId()};

  EnumWindows(
      [](HWND hwnd, LPARAM lparam) -> BOOL {
        auto* c = reinterpret_cast<Collector*>(lparam);
        if (IsTransientShellWindow(hwnd)) return TRUE;
        DWORD pid = 0;
        GetWindowThreadProcessId(hwnd, &pid);
        if (pid == 0 || pid == c->self_pid) return TRUE;
        std::wstring path = QueryProcessFullPath(pid);
        if (path.empty()) return TRUE;
        std::wstring exe = ToLower(BaseName(path));
        if (exe == L"echo.exe" || exe == L"applicationframehost.exe") {
          return TRUE;
        }
        if (c->seen.insert(exe).second) {
          std::wstring desc = ReadFileDescription(path);
          if (desc.empty()) desc = StemName(BaseName(path));
          flutter::EncodableMap item;
          item[flutter::EncodableValue("packageName")] =
              flutter::EncodableValue(WideToUtf8(exe));
          item[flutter::EncodableValue("displayName")] =
              flutter::EncodableValue(WideToUtf8(desc));
          c->list.push_back(flutter::EncodableValue(item));
        }
        return TRUE;
      },
      reinterpret_cast<LPARAM>(&collector));

  result->Success(flutter::EncodableValue(collector.list));
}

void WindowMonitor::AddTrayIcon() {
  if (tray_added_ || !host_hwnd_) return;
  NOTIFYICONDATAW nid{};
  nid.cbSize = sizeof(nid);
  nid.hWnd = host_hwnd_;
  nid.uID = kTrayIconId;
  nid.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP;
  nid.uCallbackMessage = kWmTrayIcon;
  nid.hIcon = LoadIconW(nullptr, IDI_APPLICATION);
  wcscpy_s(nid.szTip, L"Echo — Focus session active");
  tray_added_ = Shell_NotifyIconW(NIM_ADD, &nid) == TRUE;
}

void WindowMonitor::RemoveTrayIcon() {
  if (!tray_added_ || !host_hwnd_) return;
  NOTIFYICONDATAW nid{};
  nid.cbSize = sizeof(nid);
  nid.hWnd = host_hwnd_;
  nid.uID = kTrayIconId;
  Shell_NotifyIconW(NIM_DELETE, &nid);
  tray_added_ = false;
}

void WindowMonitor::HideToTray() {
  if (!host_hwnd_) return;
  ShowWindow(host_hwnd_, SW_HIDE);
  NOTIFYICONDATAW nid{};
  nid.cbSize = sizeof(nid);
  nid.hWnd = host_hwnd_;
  nid.uID = kTrayIconId;
  nid.uFlags = NIF_INFO;
  wcscpy_s(nid.szInfoTitle, L"Echo is still watching");
  wcscpy_s(nid.szInfo,
           L"Focus session stays active in the tray. Click to reopen or right-click to quit.");
  nid.dwInfoFlags = NIIF_INFO;
  Shell_NotifyIconW(NIM_MODIFY, &nid);
}

void WindowMonitor::RestoreFromTray() {
  if (!host_hwnd_) return;
  ShowWindow(host_hwnd_, SW_SHOW);
  ShowWindow(host_hwnd_, SW_RESTORE);
  SetForegroundWindow(host_hwnd_);
}

void WindowMonitor::ShowTrayContextMenu() {
  if (!host_hwnd_) return;
  HMENU menu = CreatePopupMenu();
  if (!menu) return;
  AppendMenuW(menu, MF_STRING, kMenuOpenId, L"Open Echo");
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  AppendMenuW(menu, MF_STRING, kMenuQuitId, L"Quit Echo");
  POINT pt{};
  GetCursorPos(&pt);
  SetForegroundWindow(host_hwnd_);
  const UINT cmd = TrackPopupMenu(
      menu, TPM_RETURNCMD | TPM_RIGHTBUTTON | TPM_NONOTIFY, pt.x, pt.y, 0,
      host_hwnd_, nullptr);
  DestroyMenu(menu);
  if (cmd == kMenuOpenId) {
    RestoreFromTray();
  } else if (cmd == kMenuQuitId) {
    allow_real_close_ = true;
    active_session_ = false;
    RemoveTrayIcon();
    PostMessageW(host_hwnd_, WM_CLOSE, 0, 0);
  }
}

std::string WindowMonitor::LoadOrCreateBridgeToken(bool force_rotate) {
  const std::wstring path = GetTokenFilePath();
  if (!force_rotate && !path.empty()) {
    std::ifstream in(path, std::ios::binary);
    if (in.is_open()) {
      std::vector<BYTE> encrypted((std::istreambuf_iterator<char>(in)),
                                  std::istreambuf_iterator<char>());
      if (!encrypted.empty() && encrypted.size() <= 4096) {
        DATA_BLOB in_blob{static_cast<DWORD>(encrypted.size()),
                          encrypted.data()};
        DATA_BLOB out_blob{};
        if (CryptUnprotectData(&in_blob, nullptr, nullptr, nullptr, nullptr,
                               CRYPTPROTECT_UI_FORBIDDEN, &out_blob)) {
          if (out_blob.pbData != nullptr && out_blob.cbData >= 32 &&
              out_blob.cbData <= 256) {
            std::string token(reinterpret_cast<char*>(out_blob.pbData),
                              out_blob.cbData);
            SecureZeroMemory(out_blob.pbData, out_blob.cbData);
            LocalFree(out_blob.pbData);
            return token;
          }
          if (out_blob.pbData != nullptr) {
            SecureZeroMemory(out_blob.pbData, out_blob.cbData);
            LocalFree(out_blob.pbData);
          }
        }
      }
    }
  }

  std::string token = GenerateHexToken32Bytes();
  if (token.empty()) return {};
  if (!path.empty()) {
    DATA_BLOB in_blob{static_cast<DWORD>(token.size()),
                      reinterpret_cast<BYTE*>(token.data())};
    DATA_BLOB out_blob{};
    if (CryptProtectData(&in_blob, L"Echo Bridge Token", nullptr, nullptr,
                         nullptr, CRYPTPROTECT_UI_FORBIDDEN, &out_blob)) {
      const std::wstring tmp_path = path + L".tmp";
      bool wrote = false;
      {
        std::ofstream out(tmp_path, std::ios::binary | std::ios::trunc);
        if (out.is_open()) {
          out.write(reinterpret_cast<const char*>(out_blob.pbData),
                    static_cast<std::streamsize>(out_blob.cbData));
          out.flush();
          wrote = out.good();
        }
      }
      LocalFree(out_blob.pbData);
      if (wrote) {
        MoveFileExW(tmp_path.c_str(), path.c_str(),
                    MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH);
      } else {
        DeleteFileW(tmp_path.c_str());
      }
    }
  }
  return token;
}

bool WindowMonitor::ShowOverlayWindow(const std::wstring& title,
                                      const std::wstring& body) {
  if (!host_hwnd_) return false;

  // Detect exclusive fullscreen / presentation mode where HWND_TOPMOST is
  // invisible behind DirectX/Vulkan surfaces — fall back to a tray balloon.
  QUERY_USER_NOTIFICATION_STATE quns = QUNS_ACCEPTS_NOTIFICATIONS;
  if (SUCCEEDED(SHQueryUserNotificationState(&quns)) &&
      (quns == QUNS_RUNNING_D3D_FULL_SCREEN ||
       quns == QUNS_PRESENTATION_MODE)) {
    // Return false so Dart fires its single fallback notification without
    // showing duplicate balloons.
    return false;
  }

  if (!overlay_active_) {
    overlay_was_hidden_ = IsWindowVisible(host_hwnd_) == FALSE;
    overlay_was_minimized_ = IsIconic(host_hwnd_) == TRUE;
    overlay_was_maximized_ = IsZoomed(host_hwnd_) == TRUE;
    overlay_active_ = true;
  }

  // Keep Echo on the monitor hosting the active foreground window if its
  // current rectangle drifted off-screen.
  HWND fg = GetForegroundWindow();
  HMONITOR target_mon =
      MonitorFromWindow(fg ? fg : host_hwnd_, MONITOR_DEFAULTTONEAREST);
  MONITORINFO mi{};
  mi.cbSize = sizeof(mi);
  RECT win_rc{};
  UINT pos_flags = SWP_NOMOVE | SWP_NOSIZE | SWP_SHOWWINDOW | SWP_NOACTIVATE;
  int target_x = 0;
  int target_y = 0;
  if (GetMonitorInfoW(target_mon, &mi) && GetWindowRect(host_hwnd_, &win_rc)) {
    const int width = win_rc.right - win_rc.left;
    const int height = win_rc.bottom - win_rc.top;
    const bool off_monitor = win_rc.right <= mi.rcWork.left ||
                             win_rc.left >= mi.rcWork.right ||
                             win_rc.bottom <= mi.rcWork.top ||
                             win_rc.top >= mi.rcWork.bottom;
    if (off_monitor && !overlay_was_maximized_) {
      target_x = mi.rcWork.left +
                 std::max<LONG>(0, (mi.rcWork.right - mi.rcWork.left - width) / 2);
      target_y = mi.rcWork.top +
                 std::max<LONG>(0, (mi.rcWork.bottom - mi.rcWork.top - height) / 2);
      pos_flags = SWP_NOSIZE | SWP_SHOWWINDOW | SWP_NOACTIVATE;
    }
  }

  if (overlay_was_hidden_) {
    ShowWindow(host_hwnd_, overlay_was_maximized_ ? SW_SHOWMAXIMIZED : SW_SHOWNOACTIVATE);
  } else if (overlay_was_minimized_) {
    ShowWindow(host_hwnd_, SW_SHOWNOACTIVATE);
  }
  SetWindowPos(host_hwnd_, HWND_TOPMOST, target_x, target_y, 0, 0, pos_flags);

  // Flash taskbar politely instead of using AttachThreadInput/fake keystrokes.
  FLASHWINFO fwi{};
  fwi.cbSize = sizeof(fwi);
  fwi.hwnd = host_hwnd_;
  fwi.dwFlags = FLASHW_ALL | FLASHW_TIMERNOFG;
  fwi.uCount = 0;
  fwi.dwTimeout = 0;
  FlashWindowEx(&fwi);
  return true;
}

void WindowMonitor::DismissOverlayWindow() {
  if (!host_hwnd_) return;
  if (!overlay_active_) return;
  const bool was_hidden = overlay_was_hidden_;
  const bool was_minimized = overlay_was_minimized_;
  overlay_active_ = false;
  overlay_was_hidden_ = false;
  overlay_was_minimized_ = false;
  overlay_was_maximized_ = false;

  FLASHWINFO fwi{};
  fwi.cbSize = sizeof(fwi);
  fwi.hwnd = host_hwnd_;
  fwi.dwFlags = FLASHW_STOP;
  FlashWindowEx(&fwi);

  SetWindowPos(host_hwnd_, HWND_NOTOPMOST, 0, 0, 0, 0,
               SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
  if (was_hidden && active_session_ && tray_added_) {
    ShowWindow(host_hwnd_, SW_HIDE);
  } else if (was_minimized) {
    ShowWindow(host_hwnd_, SW_MINIMIZE);
  }
}

void WindowMonitor::ShowTrayNotification(const std::wstring& title,
                                         const std::wstring& body) {
  if (!host_hwnd_) return;
  AddTrayIcon();
  if (!tray_added_) return;
  NOTIFYICONDATAW nid{};
  nid.cbSize = sizeof(nid);
  nid.hWnd = host_hwnd_;
  nid.uID = kTrayIconId;
  nid.uFlags = NIF_INFO;
  wcsncpy_s(nid.szInfoTitle, title.c_str(), _TRUNCATE);
  wcsncpy_s(nid.szInfo, body.c_str(), _TRUNCATE);
  nid.dwInfoFlags = NIIF_INFO;
  Shell_NotifyIconW(NIM_MODIFY, &nid);
}

void WindowMonitor::ClearTrayNotification() {
  if (!host_hwnd_ || !tray_added_) return;
  NOTIFYICONDATAW nid{};
  nid.cbSize = sizeof(nid);
  nid.hWnd = host_hwnd_;
  nid.uID = kTrayIconId;
  nid.uFlags = NIF_INFO;
  nid.szInfo[0] = L'\0';
  nid.szInfoTitle[0] = L'\0';
  Shell_NotifyIconW(NIM_MODIFY, &nid);
}
