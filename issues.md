# Echo Extension Audit — Issues Report

**Date:** 2026-12-28  
**Scope:** Chrome extension (`extension/`) and its API boundary contract with `server/`

## Verification Baseline

- **Typecheck (`npm run typecheck`):** Passed for both `server` and `extension` (`tsc --noEmit`).
- **Tests (`npm test`):** 11/11 passed in `server/tests/reliability.test.ts` (note: only `extractHost` and `isAllowlistedHost` from the extension are covered).
- **Static Security Scan (`extension/src/`):** No `dangerouslySetInnerHTML`, `innerHTML`, `outerHTML`, `eval(`, `new Function`, or external `@import`/font requests found.
- **Git Status:** `extension/dist/` is tracked in git and currently out of sync with `HEAD` (deleted/untracked hashed asset bundles and modified HTML files). `extension/src/styles/theme.css` also has an uncommitted diff (`+3/-1`).

---

## Summary Table

| ID | Severity | Area | Summary | Location |
|---|---|---|---|---|
| ECHO-01 | High | State / Races | `handleCallJudgeResult` does not verify `call.phase === "JUDGING"` | `extension/src/background/calls.ts` |
| ECHO-02 | High | State / Races | `CALL_PHASE` allows overwriting terminal phases (`ACCEPT` / `REJECT`) | `extension/src/background/service-worker.ts` |
| ECHO-03 | High | Call UI | `call.html` cannot recover if reloaded mid-call (`answeredRef` reset) | `extension/src/pages/call/CallApp.tsx` |
| ECHO-04 | High | Privacy / Data | `confirmDeleteVoice` clears `voiceId` locally even if Sarvam delete fails | `extension/src/pages/popup/PopupApp.tsx` |
| ECHO-05 | High | Reliability | `REJECT` close countdown has no service-worker backup alarm and ignores `call.closeAt` | `extension/src/background/calls.ts`, `extension/src/pages/call/CallApp.tsx` |
| ECHO-06 | High | Networking | `localhost` vs `127.0.0.1` mismatch between extension config and server host | `extension/src/lib/config.ts`, `server/src/config.ts` |
| ECHO-07 | Medium | Permissions | Unnecessary `<all_urls>` entry in `host_permissions` | `extension/manifest.json` |
| ECHO-08 | Medium | Storage / Perf | Unbounded `classifyCache` growth in `chrome.storage.local` | `extension/src/background/service-worker.ts`, `extension/src/lib/storage.ts` |
| ECHO-09 | Medium | Storage / Perf | Over-fetching `GET_STATE` and non-atomic multi-key storage writes | `extension/src/pages/popup/PopupApp.tsx`, `extension/src/background/calls.ts`, `extension/src/background/session.ts` |
| ECHO-10 | Medium | MV3 Lifecycle | 20 s `setTimeout` dwell timer vs 30 s MV3 alarm minimum floor | `extension/src/background/service-worker.ts` |
| ECHO-11 | Medium | Error Handling | Popup runtime message handlers do not catch rejections or guard `undefined` | `extension/src/pages/popup/PopupApp.tsx` |
| ECHO-12 | Medium | Setup UI / Async | Un-guarded `prepareStudioVoiceWav` callback in `recorder.onstop` + unmount cleanup | `extension/src/pages/setup/SetupApp.tsx` |
| ECHO-13 | Medium | Privacy | Live third-party `http://`/`https://` favicon fetches from extension popup | `extension/src/background/service-worker.ts`, `extension/src/components/DriftSparkline.tsx` |
| ECHO-14 | Medium | API Contract | `judgeExcuseApi` silently turns `400`/`413`/`5xx` into `verdict: "accept"` | `extension/src/lib/api.ts` |
| ECHO-15 | Low | Localization | Recap and celebration views only localize 3 of 12 languages | `extension/src/lib/summary.ts`, `extension/src/components/CelebrationView.tsx` |
| ECHO-16 | Low | Repo Hygiene | `extension/dist/` is committed to git and stale vs `HEAD` | `.gitignore`, `extension/dist/` |
| ECHO-17 | Low | Dead Code / Assets | Unused `fallback/README.txt`, `TrashIcon`, `blobToMonoWav`, `setupMinSec`, `setupIdealSec` | Multiple files |
| ECHO-18 | Low | Testing | No unit test suite for extension state machines, audio, speech, or summary helpers | `extension/` |
| ECHO-19 | Low | Bundle / CSS | Large CSS (`theme.css`: 3,815 lines) and misleadingly named shared chunk (`types-*.js`) | `extension/src/styles/theme.css`, `extension/dist/assets/` |

---

## High-Priority Issues

### ECHO-01: `handleCallJudgeResult` does not verify `call.phase === "JUDGING"`
- **File:** `extension/src/background/calls.ts` (lines 354–357)
- **Root Cause:** The handler checks `if (!call || call.id !== params.callId) return;` without checking that the call is still in the `"JUDGING"` phase.
- **Impact / Failure Scenario:** If the 90 s answer timeout fires, the user declines/closes the call window, or another transition moves the call to `REJECT` while `/api/judge` is still in flight, the delayed judge response can overwrite `REJECT` with `ACCEPT` (granting 5 min grace) or `SPEAKING` (reopening a rejected call).
- **Recommended Fix:** Require `call.phase === "JUDGING"` before applying any judge result (and log/ignore stale results).

### ECHO-02: `CALL_PHASE` allows overwriting terminal phases (`ACCEPT` / `REJECT`)
- **File:** `extension/src/background/service-worker.ts` (lines 482–497)
- **Root Cause:** The `CALL_PHASE` message listener updates `activeCall.phase` for any matching `callId` without restricting valid transitions.
- **Impact / Failure Scenario:** If `answerTimeout` moves a call to `REJECT` and a delayed `CALL_PHASE` (`"JUDGING"` or `"LISTENING"`) arrives milliseconds later from `CallApp`, it overwrites `REJECT`, clears or resets `answerTimeout`, and leaves the call stuck in `JUDGING`.
- **Recommended Fix:** Reject `CALL_PHASE` transitions out of terminal phases (`ACCEPT`, `REJECT`) and allow only valid forward transitions (`SPEAKING -> LISTENING -> JUDGING`).

### ECHO-03: `call.html` cannot recover if reloaded mid-call
- **File:** `extension/src/pages/call/CallApp.tsx` (lines 55, 107–120)
- **Root Cause:** `answeredRef` is a local React ref initialized to `false`, and there is no mount/sync handling for resuming when storage already shows `phase === "SPEAKING"` or `phase === "LISTENING"`.
- **Impact / Failure Scenario:** If `call.html` reloads or crashes/reopens during `SPEAKING`, `playLineThenListen` never runs and the screen stays stuck on `"Connecting…"`. If it reloads during `LISTENING`, `startListening()` never starts. In both cases, the user sits until timeout and receives a reject.
- **Recommended Fix:** Derive answered state from `call.phase` instead of a local `answeredRef`, and resume playback (for `SPEAKING`) or microphone/typing UI (for `LISTENING`) when mounting with an active answered call.

### ECHO-04: `confirmDeleteVoice` deletes `profile.voiceId` locally even when server deletion fails
- **File:** `extension/src/pages/popup/PopupApp.tsx` (lines 213–233)
- **Root Cause:** When `deleteVoiceApi(voiceId)` throws (for example, server offline), the `.catch()` block shows `"Removed locally. Retry deleting on Sarvam if server was offline."`, then execution continues and dispatches `VOICE_DELETED`, which wipes `profile.voiceId` from `chrome.storage.local`.
- **Impact / Failure Scenario:** The user loses the only local reference to the cloned `voiceId`, making it impossible to retry deletion from Sarvam later through the UI—contradicting the error message.
- **Recommended Fix:** Either keep `voiceId` in a pending-deletion field (e.g., `pendingDeleteVoiceId`) so the user can retry when the server is back online, or abort local removal until confirmed / explicitly forced via a secondary option.

### ECHO-05: `REJECT` close countdown ignores `call.closeAt` and has no service-worker backup alarm
- **Files:** `extension/src/background/calls.ts` (lines 187–194, 223–231, 331–338, 410–420), `extension/src/pages/call/CallApp.tsx` (lines 169–196)
- **Root Cause:** The service worker persists `closeAt: Date.now() + CONFIG.rejectCountdownSec * 1000`, but `CallApp` recomputes a brand-new `closeAt` locally and is the only component that sends `CALL_EXECUTE_REJECT`. There is no MV3 alarm backing up `closeAt`.
- **Impact / Failure Scenario:** If the call popup window is throttled, fails to open, or closes unexpectedly during `REJECT`, `activeCall` can stay stuck in `REJECT` indefinitely (no tab is closed—safer than closing invisibly—but the session remains frozen until manual intervention/restart).
- **Recommended Fix:** Drive the visible countdown from `call.closeAt` (when no reject audio is playing) and register a reconciliation/expiry check or fallback alarm so a dead `REJECT` state cannot remain stuck forever.

### ECHO-06: `localhost` vs `127.0.0.1` mismatch
- **Files:** `extension/src/lib/config.ts` (line 2), `server/src/config.ts` (line 4), `README.md` (line 83)
- **Root Cause:** The extension sends all API requests to `http://localhost:8787`, while the server defaults to `HOST=127.0.0.1` (IPv4 loopback only) and the README documents `http://127.0.0.1:8787`.
- **Impact / Failure Scenario:** On dual-stack Windows systems where `localhost` resolves to IPv6 `::1` first, requests can suffer connection-refused fallback latency on every call or fail depending on loopback configuration.
- **Recommended Fix:** Change `CONFIG.apiBaseUrl` in `extension/src/lib/config.ts` to `"http://127.0.0.1:8787"` to match `server/src/config.ts` and `README.md`.

---

## Medium-Priority Issues

### ECHO-07: Unnecessary `<all_urls>` in `host_permissions`
- **File:** `extension/manifest.json` (lines 12–16)
- **Root Cause:** `host_permissions` includes `"<all_urls>"` alongside `"http://localhost:8787/*"` and `"http://127.0.0.1:8787/*"`.
- **Impact:** The extension never calls `chrome.scripting.executeScript` or fetches arbitrary origins. The `tabs` permission already grants `url`, `title`, and `favIconUrl`, and `content_scripts` declares `http://*/*` and `https://*/*`. Keeping `<all_urls>` triggers unnecessarily broad Chrome permission warnings and harder Web Store review.
- **Recommended Fix:** Remove `"<all_urls>"` from `host_permissions`, leaving only `"http://127.0.0.1:8787/*"` and `"http://localhost:8787/*"`.

### ECHO-08: Unbounded `classifyCache` growth in `chrome.storage.local`
- **Files:** `extension/src/background/service-worker.ts` (lines 227–230), `extension/src/lib/storage.ts` (lines 36–49)
- **Root Cause:** Every unique `host::title::task` tuple visited in a session is written into `classifyCache` with no entry cap or LRU/TTL eviction.
- **Impact:** Heavy browsing—especially SPAs with constantly changing titles (YouTube, social feeds)—grows `classifyCache` continuously, slowing down every storage read/write and counting against `chrome.storage.local` quota.
- **Recommended Fix:** Cap `classifyCache` (e.g., most recent 200 entries) and evict stale entries on write. Separate `classifyCache` from `getAllStorage()` so UI pages never load it.

### ECHO-09: Over-fetching `GET_STATE` and non-atomic multi-key storage writes
- **Files:** `extension/src/pages/popup/PopupApp.tsx` (lines 100–103), `extension/src/background/calls.ts` (lines 108–116), `extension/src/background/session.ts` (lines 41–46, 206–214)
- **Root Cause:**
  1. `PopupApp` listens to `chrome.storage.onChanged` for *all* keys and calls `GET_STATE` (which runs `reconcileState()` and returns `classifyCache`) on every change.
  2. Transitions like `initiateCall` and `endSession` perform 5–7 sequential `chrome.storage.local.set()` calls instead of one batched `setStorage({...})`.
- **Impact:** Each transition triggers bursts of `onChanged` events, redundant `GET_STATE` roundtrips, and brief inconsistent intermediate states across popup and call windows.
- **Recommended Fix:** Batch related writes into a single `setStorage({...})` call per transition and ignore `classifyCache` changes in UI `onChanged` listeners.

### ECHO-10: 20 s dwell timer vs 30 s MV3 alarm floor
- **File:** `extension/src/background/service-worker.ts` (lines 354–360)
- **Root Cause:** Dwell detection uses a `20_000 ms` `setTimeout` backed by `chrome.alarms.create(..., { delayInMinutes: 0.5 })` (`30_000 ms`, the Chrome MV3 alarm minimum).
- **Impact:** If Chrome suspends the service worker during the dwell window, the call fires up to ~10 s later than the promised 20 s (or not at all if the user switches away before 30 s).
- **Recommended Fix:** Document this MV3 limitation explicitly or evaluate whether a 30 s dwell rule is clearer and matches the guaranteed alarm cadence.

### ECHO-11: Missing error handling on popup runtime messages
- **File:** `extension/src/pages/popup/PopupApp.tsx` (lines 167–207)
- **Root Cause:** `handleStart`, `handleBreak`, and `handleEnd` do not wrap `chrome.runtime.sendMessage` in `try/catch`, and `handleBreak` accesses `res.ok` without verifying `res` is defined.
- **Impact:** If the service worker fails to respond or throws, the popup surfaces an unhandled promise rejection instead of an actionable error banner.
- **Recommended Fix:** Wrap all three handlers in `try/catch`, guard `if (!res)`, and display errors via `setStatusError`.

### ECHO-12: Async race in voice setup `prepareStudioVoiceWav` + unmount cleanup
- **File:** `extension/src/pages/setup/SetupApp.tsx` (lines 258–264, 669–695)
- **Root Cause:** `recorder.onstop` kicks off async `prepareStudioVoiceWav(...)` without tracking a take ID or mounted flag. Also, the unmount cleanup does not clear `recorderRef.current.onstop` or stop `recorderRef.current` directly.
- **Impact:** If the user clicks Discard, switches modes, starts a new take, or closes the tab before conditioning completes, the resolved `.then()` can overwrite state with stale audio or create an unrevoked object URL.
- **Recommended Fix:** Maintain a `takeIdRef` counter and `mountedRef` flag; ignore `.then()`/`.catch()` results if the take ID changed or the component unmounted, and revoke any orphaned preview URL. Stop and detach `recorderRef.current` in unmount cleanup.

### ECHO-13: Live third-party favicon fetches from extension popup
- **Files:** `extension/src/background/service-worker.ts` (lines 273–279), `extension/src/components/DriftSparkline.tsx` (lines 160–167)
- **Root Cause:** `favIconUrl` values starting with `http://`, `https://`, or `data:image/` are persisted and rendered directly as `<img src={displayFavIcon}>` inside the popup.
- **Impact:** Opening the popup triggers outbound HTTP/HTTPS requests to previously visited hosts (minor privacy/tracking leak and potential plain-HTTP requests).
- **Recommended Fix:** Restrict to raster `data:image/` URLs or `https://` only, or use the monogram fallback by default to avoid third-party requests from the extension popup.

### ECHO-14: `judgeExcuseApi` silently treats all non-OK responses as `verdict: "accept"`
- **File:** `extension/src/lib/api.ts` (lines 345–355)
- **Root Cause:** Every error thrown by `fetch` or `parseError`—including `400` validation errors and `413` payload errors—is caught and turned into `{ verdict: "accept", fallback: true }`.
- **Impact:** While fail-open behavior is right for transient network/AI outages, swallowing `400`/`413` silently hides client/server contract bugs (such as schema mismatches or exceeding `history`'s `.max(50)` limit).
- **Recommended Fix:** Log non-429 client errors (`4xx`) clearly with `console.error` (and consider surfacing a diagnostic note in dev/UI), while preserving fail-open behavior for users.

---

## Low-Priority Issues

### ECHO-15: Recap and celebration UI only localize 3 of 12 languages
- **Files:** `extension/src/lib/summary.ts` (lines 36–39), `extension/src/components/CelebrationView.tsx` (lines 86–87)
- **Root Cause:** Only `en-IN`, `hi-IN`, and `hinglish` have localized strings; several labels in `CelebrationView.tsx` (`"Didn't dial"`, `"Zero detours"`, `"Timer completed"`, `"Focused"`, `"Drifted"`, `"Calls made"`, `"Excuses log"`) only check `hi-IN` and skip `hinglish`.
- **Impact:** Users running sessions in Bengali, Gujarati, Kannada, Malayalam, Marathi, Odia, Punjabi, Tamil, or Telugu see English summaries and badges.
- **Recommended Fix:** Add a keyed translation table covering all 12 `LanguageCode` values in both `summary.ts` and `CelebrationView.tsx`.

### ECHO-16: `extension/dist/` is tracked in git and currently stale
- **Files:** `.gitignore` (lines 4–6), `extension/dist/`
- **Root Cause:** `.gitignore` has an empty `# Build output` section, and compiled Vite output is checked into git. Running a build leaves deleted/untracked hashed files and modified HTML files.
- **Impact:** Noisy diffs, merge conflicts on hashed bundles, and risk of users loading stale built files.
- **Recommended Fix:** Either gitignore `extension/dist/` (and build on `setup`/release), or enforce clean rebuilds in CI.

### ECHO-17: Unused assets, exports, and config keys
- `extension/public/fallback/README.txt` documents pre-recorded fallback WAV files (`opening1.wav`, `accept.wav`, etc.) that no code in `extension/src/` loads.
- `TrashIcon` in `extension/src/components/Icons.tsx` (line 183) is unused.
- `blobToMonoWav` in `extension/src/lib/wav.ts` (line 216) is unused.
- `setupMinSec` and `setupIdealSec` in `extension/src/lib/config.ts` (lines 24–25) are unused.
- **Recommended Fix:** Remove unused exports/assets (or wire up `fallback/*.wav` if offline audio playback is still planned).

### ECHO-18: No unit tests for extension logic
- **Files:** `extension/` (no test files), `server/tests/reliability.test.ts` (tests only 2 helpers from `drift.ts`)
- **Impact:** State-machine transitions (`calls.ts`, `session.ts`), audio trimming/normalization (`wav.ts`), cursor matching (`speech-follower.ts`), and summary metrics (`summary.ts`) have no regression protection.
- **Recommended Fix:** Add a lightweight `node --test` (via `tsx`) suite under `extension/tests/` covering `calls.ts` phase guards, `session.ts` drift/timer pause-resume math, `speech-follower.ts` token matching, and `summary.ts`.

### ECHO-19: Large stylesheet and misleading shared chunk name
- **Files:** `extension/src/styles/theme.css` (3,815 lines, ~61 KB minified), `extension/dist/assets/types-*.js` (~245 KB)
- **Impact:** Harder to maintain styles across 3 pages; Rollup names the shared React/vendor chunk after `types`, which can confuse debugging/bundle inspection.
- **Recommended Fix:** Split `theme.css` by concern (`tokens.css`, `popup.css`, `setup.css`, `call.css`) when touching styles, and configure `manualChunks` in `extension/scripts/build.mjs` to name the vendor chunk cleanly (e.g., `react-vendor`).

---

## Strengths Worth Preserving

- **Privacy boundary:** Tab classification sends only `task`, `host`, `title`, and YouTube `channel`. Incognito tabs, browser pages, localhost, `127.*`, `[::1]`, trailing dots, webmail, and listed banking sites are excluded.
- **Fail-open design:** AI/network errors do not falsely close user tabs, and 429 responses trigger a 30 s backoff.
- **Safe window-close ordering:** `finishAcceptCall`, `executeRejectClose`, `endSession`, and `takeBreak` clear storage *before* calling `chrome.windows.remove`, preventing races with `windows.onRemoved`.
- **Audio conditioning:** `prepareStudioVoiceWav` properly mixes to mono, applies a 75 Hz high-pass filter, resamples to 24 kHz, trims silence with breath margins, and normalizes while preserving vocal dynamics.
- **Accessibility & motion:** Good `aria-live`, keyboard/typeahead listbox handling (`LanguageSelect.tsx`), slider keyboard support (`ActivityRibbon.tsx`), and `prefers-reduced-motion` handling across CSS, canvas, and WebGL.

---

## Suggested Remediation Order

1. **Quick wins & correctness:** ECHO-01, ECHO-02, ECHO-06, ECHO-07, ECHO-11
2. **Call & voice lifecycle hardening:** ECHO-03, ECHO-04, ECHO-05, ECHO-12
3. **Performance & storage hygiene:** ECHO-08, ECHO-09, ECHO-13, ECHO-14
4. **Tests, cleanup & polish:** ECHO-18, ECHO-16, ECHO-17, ECHO-15, ECHO-10, ECHO-19
