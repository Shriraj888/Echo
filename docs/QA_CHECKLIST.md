# Echo Manual QA Checklist (Windows + Chrome Bridge + Android)

> Shared test sheet for two testers. Mark each row `[x]` (Pass) or add a short note under **Result / Notes**.  
> Never paste API keys, `server/.env`, or raw voice recordings into issues or notes.

## Environment Setup

- **Backend (`extension-echo/server`):** Copy `server/.env.example` → `server/.env` (obtain `SARVAM_API_KEY` out-of-band), run `npm install && npm run dev` on `http://127.0.0.1:8787`, verify `GET /api/health` returns `ok: true, sarvamConfigured: true`.
- **Chrome extension (`extension-echo/extension`):** Run `npm install && npm run typecheck && npm run build`, then load `extension/dist` unpacked in `chrome://extensions`.
- **Flutter app (`app-echo`):**
  - Windows: `flutter run -d windows` (toggle **Use live Echo backend** ON in **Settings**).
  - Android: `flutter build apk --debug` (or `flutter run -d <device>`), run `adb reverse tcp:8787 tcp:8787` on emulator (or use LAN/HTTPS URL on a phone), toggle **Use live Echo backend** ON.
- **Temporary debug logs:** Current builds keep `kDebugMode` traces (`[echo-win32]`, `[echo-hybrid]`, `[echo-classify]`, `[echo-state]`) in console output to help diagnose detection and scoring.

---

## Tester A — Windows Desktop + Chrome Extension Bridge (~25–30 min)

### 1. Win32 Foreground Identification & Classification
| Done | Scenario | Expected | Result / Notes |
|---|---|---|---|
| [ ] | Task: `"Read docs on Word"`, open Microsoft Word / IDE | Classified `on_task`, no call | |
| [ ] | Switch to Steam / Discord / game for ~25s | Classified `drifting`, dwell starts, call rings after 20s | |
| [ ] | Switch to neutral/empty browser window (no bridge) | Classified `unsure`, no call | |
| [ ] | Open a UWP Store app (Netflix / Spotify / Xbox) | Real child app resolved (not skipped as `ApplicationFrameHost.exe`) | |
| [ ] | Open an elevated/admin app (e.g., admin prompt/tool) | Emits `unknown_elevated` safely without crashing | |
| [ ] | Rename a test distraction window title to `test - Incognito` (non-browser) | Still monitored (no blanket `isIncognito` bypass) | |

### 2. Overlay Raise, Audio Playback & Call Flow
| Done | Scenario | Expected | Result / Notes |
|---|---|---|---|
| [ ] | Let dwell expire while Steam/Discord is focused | Echo raises cleanly (`HWND_TOPMOST` + taskbar flash), switches to **Focus** | |
| [ ] | Opening call line | Shubh/selected voice opening TTS actually plays (not dropped) | |
| [ ] | Submit vague Round 1 excuse → answer Round 2 probe | Probe plays, Round 2 excuse evaluated | |
| [ ] | Submit valid excuse (accepted) with `>3s` spoken reply | Grace activates; TTS reply finishes without clipping at `3s` | |
| [ ] | Submit weak excuse (rejected) | 3-tap `×` gate appears; tapping away or waiting `4s` resets streak | |
| [ ] | Click **Emergency stop** during ringing/listening/closing | Stops immediately, dismisses topmost state, stops audio | |
| [ ] | Trigger call during exclusive fullscreen game | Returns fallback without stealing focus; **single** tray balloon shown | |

### 3. Windows Microphone Recorder (`waveIn`)
| Done | Scenario | Expected | Result / Notes |
|---|---|---|---|
| [ ] | Record spoken excuse during a live call (≤29s) | Opening TTS stops first; WAV uploads and transcribes | |
| [ ] | Record excuse with Bluetooth headset (if available) | No hang or crash on A2DP→HFP switch | |
| [ ] | Record voice-clone sample on **Voice** screen | Shows in-memory KB message; zero files saved to disk | |
| [ ] | Disable Windows **Settings → Privacy → Microphone**, record sample | Flags silence cleanly (prompts to check privacy/mute) | |
| [ ] | Navigate away / end call mid-recording | Native recording cancels cleanly (no 29s leak) | |
| [ ] | Let recording hit the 29s auto-cap, then start a second recording | No crash; second recording works cleanly | |

### 4. Chrome Extension Bridge & Session Handoff
| Done | Scenario | Expected | Result / Notes |
|---|---|---|---|
| [ ] | Copy token from **Settings → Chrome extension bridge** → paste into extension **Bridge** → **Save & test** | Shows connected; popup health check does not drop queued commands | |
| [ ] | With Bridge mode ON, click **Start** inside Chrome popup | Launches session on **Echo Desktop** (not a dead Chrome timer); unreachable desktop shows error | |
| [ ] | Open YouTube Shorts / Instagram in paired Chrome | Extension reports tab host/title/channel; Win32 defers cleanly (no duplicate calls) | |
| [ ] | Reject drifting Chrome tab | `close_tab` fires after `10s` countdown, verifies `expectedHost` & TTL, acks via `POST /bridge/ack` | |
| [ ] | Open banking / webmail / GitHub / `localhost` tab | Excluded; never classified or closed | |
| [ ] | Switch to Incognito / Guest / 2nd Chrome profile within `2s` of Profile 1 | Win32 fallback fires after `2s`; Incognito title stripped | |
| [ ] | Restart Echo Desktop | DPAPI-persisted bridge token stays identical; Chrome reconnects automatically | |
| [ ] | Click **Rotate token** in Settings | Old token gets `403`; new token pairs cleanly | |

### 5. Lifecycle, Tray & Anti-Exploit Checks
| Done | Scenario | Expected | Result / Notes |
|---|---|---|---|
| [ ] | Launch a second `echo.exe` instance | Focuses existing instance instead of colliding on port `45678` | |
| [ ] | Click `×` or `Alt+F4` mid-session | Hides to system tray; session & hooks stay alive; **Quit Echo** exits cleanly | |
| [ ] | Press `Win+L` to lock PC, then unlock | Monitoring pauses on lock and re-snapshots active window on unlock | |
| [ ] | Try clicking **Pause** during `ringing`, `listening`, or `closing` | Ignored (cannot burn `callCount` free pass) | |
| [ ] | Alt-tab away from a drifting app for `<1.5s`, then return | Sticky dwell preserves elapsed time instead of resetting to `0s` | |
| [ ] | Switch `Game` → `VS Code` during `closing`, then dismiss `closing` | Rechecks `VS Code` (no phantom re-call on `Game`) | |

---

## Tester B — Android Device + Backend / Security Edge Cases (~25–30 min)

### 1. Android Permissions & Background Monitoring
| Done | Scenario | Expected | Result / Notes |
|---|---|---|---|
| [ ] | Grant Usage Access, Display over other apps, Notifications, Microphone | All statuses update cleanly on **Settings** on return | |
| [ ] | Revoke Usage Access mid-session | Session moves to `interrupted`, polling stops, notification clears | |
| [ ] | Ongoing notification during active session | Shows **Open Echo** + **End session** only (no 1-tap Pause) | |

### 2. Android Call Overlay, AudioFocus & Voice
| Done | Scenario | Expected | Result / Notes |
|---|---|---|---|
| [ ] | Start music/video on YouTube or Spotify, switch to Instagram | Overlay appears over Instagram; background audio pauses/ducks | |
| [ ] | Opening, probe, and verdict audio playback | Selected Bulbul or cloned voice plays clearly through speaker/headset | |
| [ ] | Record spoken excuse inside overlay (`max 29s`) | Transcribes via Saaras v4 and evaluates via Prism | |
| [ ] | Reject excuse → tap small `×` twice → tap away or wait `4s` | Streak resets to `0`; 3 consecutive taps dismiss modal | |
| [ ] | Tap **Emergency stop** on overlay | Dismisses instantly, releases audio focus, ends session | |
| [ ] | Leave overlay permission OFF | Falls back to high-priority notification without crashing | |

### 3. Android Classification Rubric (`granularity: "application"`)
| Done | Scenario | Expected | Result / Notes |
|---|---|---|---|
| [ ] | Task: `"Learn Flutter state management using YouTube"`, open YouTube | Classified `unsure` (no false call) | |
| [ ] | Task: `"Finish Flutter backend integration"`, open Instagram | Classified `drifting` → dwell → call | |
| [ ] | Task: `"Finish Flutter backend integration"`, open Android Studio / IDE | Classified `on_task` | |

### 4. Backend Outage, Security & Abuse Edge Cases
| Done | Scenario | Expected | Result / Notes |
|---|---|---|---|
| [ ] | Stop backend (`127.0.0.1:8787`) mid-call and submit excuse | Shows warning, refunds call, `30s` retry cooldown — **never** grants 5m grace or crashes | |
| [ ] | Repeat the exact same solid-sounding excuse twice in one session | 2nd attempt rejected as repeat (not skipped by `pSolid >= 0.6`) | |
| [ ] | Submit `chrome.exe` with display name `"Chrome Mail"` in **Protected apps** | Rejected; stays monitored | |
| [ ] | Submit an unknown app mid-session in **Protected apps** | Stays `pending` (not excluded) | |
| [ ] | Try toggling **Use live Echo backend** or editing **Backend URL** mid-session | Blocked with message until session ends | |
| [ ] | Optional: set `ECHO_API_TOKEN` in `server/.env` | Requests without matching Bearer token return `401` (except `/api/health`) | |

### 5. Languages, Recovery & Endurance
| Done | Scenario | Expected | Result / Notes |
|---|---|---|---|
| [ ] | Test `en-IN`, `hi-IN`, and `hinglish` sessions | Devanagari renders cleanly (no mojibake) and TTS reads naturally | |
| [ ] | Test emoji-heavy Discord/YouTube titles + long spoken excuses | No HTTP `400` surrogate/length failures | |
| [ ] | Force-close Echo mid-call/closing and relaunch | Restores `interrupted` with warning and recovery cooldown | |
| [ ] | Complete one uninterrupted 25m session | Transitions to `completed`, recap appears and persists after restart | |
| [ ] | Toggle **Keep session recaps locally** OFF and finish a session | Recap is not persisted to local storage | |

---

## Reporting Results

For each failed row, record:
- Platform & OS version (Windows 10/11 or Android API level + device model)
- Task description, app/site visited, and `useLiveBackend` state
- Relevant `[echo-win32]` / `[echo-hybrid]` / `[echo-classify]` / `[echo-state]` log lines
- Whether it is reproducible on a second try
