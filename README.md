# Echo (Flutter — Android & Windows)

> **Your own voice, calling you back.** Cross-platform Flutter client for Echo — sharing one Dart session engine across Android (`UsageStatsManager` + foreground service + call-style overlay) and Windows (Chrome MV3 extension loopback bridge).

This repository contains the Flutter application (`lib/`, `android/`, `windows/`, `test/`, and target architecture specs in `docs/`). The companion Express/Sarvam backend (`server/`), Chrome MV3 extension (`extension/`), and eval suite (`eval/`) live in the separate companion repo (`Echo-main`).

## Current Status (Phases 1–5 Complete)

- **Phase 1 — Shared foundation:** Domain models (`ActivityObservation`, `Session`, `ClassificationResult`, `ExcuseVerdict`, `VoiceProfile`, `UserSettings`, `ProtectedAppRequest`), 14-state `EchoSessionController`, injectable `Clock` / `TimerScheduler`, Material 3 theme, responsive 5-tab shell (`NavigationBar` on compact, `NavigationRail` on medium/expanded), and `SharedPreferences` local persistence with interrupted-session restart recovery.
- **Phase 2 — Android monitoring adapter:** Thin Kotlin `UsageStatsManager` reader + user-initiated foreground service (`EchoMonitoringService`, `foregroundServiceType="specialUse"`) with ongoing silent notification (`Open Echo` + `End session` only — no 1-tap `Pause`), `<queries>` launcher-label lookup, screen-off pause, mid-session `AppOpsManager` revocation detection, and request-driven protected-app exclusions (`ProtectedAppPolicy`).
- **Phase 3 — Express backend integration:** Typed `EchoApiClient` covering all 8 routes documented in [`docs/API_JSON_BODIES.md`](docs/API_JSON_BODIES.md) with UTF-8 byte decoding, single GET retry, explicit consent & size validation, hybrid local-mock/live switch, and fail-open error handling. Sends optional `granularity` (`application` / `website` / `tab`) on `POST /api/classify`.
- **Phase 4 — Audio & call-style overlay:**
  - Android native in-memory WAV playback (`EchoAudioPlayer.kt` via `MediaDataSource`) with `AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE` so background YouTube/music pauses during check-ins.
  - Android native in-memory microphone capture (`EchoAudioRecorder.kt`, 16 kHz mono PCM → WAV, hard `29s` cap, zero disk writes) for spoken excuses (`emptyRetry` supported) and explicit-consent voice cloning (`POST /api/voice`).
  - Android `SYSTEM_ALERT_WINDOW` call-style overlay (`EchoOverlayController.kt`) with notification fallback and a **3-consecutive-tap `×` close gate** after rejection (resets on tap elsewhere or after 4s; **Emergency stop session** always exits immediately).
  - Windows in-memory WAV playback (`echo/windows_audio` via Win32 `PlaySoundW` + `winmm.lib`).
- **Phase 5 — Windows Chrome MV3 extension bridge:** Authenticated, loopback-only HTTP server (`127.0.0.1:45678`) in `WindowsExtensionMonitor` with random pairing token, `chrome-extension://` origin guard, 16 KB limit, active-session check, schema validation, and `close_tab` command delivery after the visible 10s Windows countdown.

## Quick Start

### Prerequisites
- Flutter stable (`>=3.47.0`, Dart `>=3.14.4`)
- Android SDK (API 36) + emulator or physical Android phone
- Visual Studio C++ desktop workload (for Windows builds)
- Running companion Express server (`server/` on `http://127.0.0.1:8787` with `SARVAM_API_KEY` in `server/.env` — **never** put provider keys in Flutter)

### Verify & Run
```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

### Android Emulator Setup
```powershell
# Forward emulator localhost:8787 to the Windows host backend (re-run after emulator restart)
adb -s <device-id> reverse tcp:8787 tcp:8787

flutter run -d <device-id>
```

Inside the app:
1. **Settings → Monitoring & permissions:** Grant **Android Usage Access**, **Notifications**, and optionally **Display over other apps (overlay)** (declining overlay falls back to high-priority notifications).
2. **Settings → Echo backend:** Keep `http://127.0.0.1:8787` (with `adb reverse`) or enter a reachable LAN/HTTPS URL, toggle **Use live Echo backend** ON, and tap **Save & test connection**.
3. **Focus:** Start a session; switch to another non-protected app for ~22s (`1.5s` debounce + `20s` dwell) to trigger the check-in overlay.

*(Note: cleartext HTTP is enabled only in `android/app/src/debug/AndroidManifest.xml`; release builds must use HTTPS.)*

### Windows Chrome Extension Bridge
1. In the companion repo's `extension/` folder, run `npm install` and `npm run build`, then load `extension/dist` as an unpacked extension in Chrome.
2. Run Echo on Windows (`flutter run -d windows`).
3. Open **Settings → Chrome extension bridge**, copy the pairing token.
4. In the Echo Chrome extension popup, click **Bridge**, enable **Companion Bridge mode**, paste the token, and click **Save & test**.

## Project Layout
```text
lib/
├── app/            # Bootstrap, DI (EchoScope), responsive shell, Material 3 theme
├── core/           # Injectable Clock/TimerScheduler, SessionDefaults, EchoError
├── domain/         # Pure Dart models, interfaces, session engine, policies
├── data/           # Express API client/adapters, SharedPreferences stores, mocks
├── platform/       # Android MethodChannel/EventChannel facade, Windows bridge & audio, fakes
└── presentation/   # AppController + Home, Focus, Voice, History, Settings screens
android/            # Kotlin UsageStatsManager service, overlay, AudioRecord, MediaPlayer
windows/            # Flutter Windows runner + Win32 PlaySoundW WAV channel
test/               # Unit and responsive widget tests (51 passing)
docs/               # Product, architecture, API schemas, privacy, testing, roadmap
```

## Remaining Work (Phase 6 / Polish)
- Run `npm install && npm run typecheck && npm run build` inside the companion `extension/` repo and validate the live Windows ↔ Chrome bridge end-to-end.
- Add `eval/apps.json` and measure app-level false-positive rates separately from browser tabs (and decide whether bare `YouTube` should stay `unsure` even when the task does not mention YouTube).
- Interactive QA on a physical Android device (battery impact, mid-session permission revocation, mic recording, voice cloning + deletion, AudioFocus across music/video apps).
- Optional Windows microphone capture (Windows currently uses typed fallback for excuses).
- Complete Play Store declarations/privacy review before public release (`PACKAGE_USAGE_STATS`, `FOREGROUND_SERVICE_SPECIAL_USE`, `SYSTEM_ALERT_WINDOW`).
