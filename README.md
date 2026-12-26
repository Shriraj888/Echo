<div align="center">

<img src="./logo.png" alt="Echo logo" width="96" />

# Echo

**Your own voice, calling you back.**

*Blockers judge websites. Echo judges excuses.*

[![Sarvam Year-End Hackathon](https://img.shields.io/badge/Sarvam%20AI-Year--End%20Hackathon%202026-ff6b35)](https://www.sarvam.ai/year-end-hackathon)
[![Track](https://img.shields.io/badge/Track-Resolution%2005%3A%20Stop%20Procrastinating-1f2937)](https://www.sarvam.ai/year-end-hackathon)
[![Chrome Extension](https://img.shields.io/badge/Chrome-Manifest%20V3-4285F4)](#quick-start)
[![Backend](https://img.shields.io/badge/Backend-Node%2020%2B%20%7C%20Express%20%7C%20TS-339933)](#architecture)
[![Languages](https://img.shields.io/badge/Languages-en--IN%20%7C%20hi--IN%20%7C%20Hinglish-6d28d9)](#indian-language-support)

</div>

---

## About

**Echo** is a Chrome extension that stops procrastination by making you defend your distractions out loud—to **yourself, calling from three hours in the future**.

Built for the **[Sarvam AI Year-End Hackathon](https://www.sarvam.ai/year-end-hackathon)** (Dec 25–30, 2026) under **Track: Resolution 05 — Stop Procrastinating** (*"Build an agent that gets everyday tasks done for you."*).

> **Pitch:** Traditional site blockers judge the website, not the reason. They block the tutorial you actually need, so you switch them off. Echo judges the **excuse**. It detects when a tab drifts from your stated task, rings you in your own cloned voice, hears you out, asks a sharp follow-up if you're being vague, remembers excuses you already tried, and closes the tab after a visible countdown if your excuse doesn't hold up.

---

## Why Echo Fits Resolution 05: Stop Procrastinating

| Traditional Blocker | Echo (Accountability Agent) |
|---|---|
| Blocks entire domains (`youtube.com` is always bad) | Judges **tab intent against your current task** (a React tutorial is `on_task`; a gaming edit is `drifting`) |
| Silent wall you turn off in one click | Calls you as **"You (3 Hours From Now)"** in your own voice (or a Bulbul v3 voice) |
| Doesn't care *why* you're there | Listens to your spoken excuse via **Saaras v4** and judges it with **Sarvam Prism** |
| No nuance | Grants **5 min grace** for valid reasons, **probes** vague claims once, and **rejects** weak ones with a 10 s countdown |
| Forgets everything | Remembers previous excuses in the session and **calls out repeats** |

---

## Sarvam AI Products Used

Echo wires **five Sarvam AI products** into a single end-to-end voice agent loop:

| Sarvam Product | Endpoint & Model | Role in Echo |
|---|---|---|
| **Instant Voice Cloning** | `POST /voices/create`, `POST /voices/clone`, `DELETE /voices/delete/{id}` | Clones your voice from a short (~10–15 s) consented WAV recording to speak as "future you", with one-click deletion. |
| **Bulbul v3 TTS** | `POST /text-to-speech` (`bulbul:v3`) | 8 optional default voices (`shubh`, `aditya`, `rahul`, `rohan`, `priya`, `ritu`, `neha`, `kavya`) with live preview if you skip cloning. |
| **Sarvam Prism** | `POST /v2/systemone` (`sarvam-prism`) | Probabilistic decision engine for tab drift classification (`on_task` / `unsure` / `drifting`) and excuse judging (`solid` / `vague` / `weak` + repeat detection). |
| **Saaras v4 STT** | `POST /speech-to-text` (`saaras:v4`, `mode=codemix`) | Transcribes your spoken excuse (WebM/Opus, up to 29 s) across English, Hindi, and Hinglish. |
| **Sarvam 105B Conversations** | `POST /v2/chat/completions` (`sarvam-105b-conversations`) | Generates dynamic, context-aware opening lines, sharp follow-up probe questions, and excuse-specific verdict replies. |

---

## How It Works

1. **Setup (once):** Tick the voice-cloning consent box, grant mic permission, and read a short guided teleprompter passage (live word-following, converted client-side to mono 16-bit 24 kHz WAV). Or skip cloning and pick one of 8 **Bulbul v3** voices.
2. **Start a session:** Open the **Echo side panel**, type a concrete task (e.g. `"Fix React login bug"`), pick a duration (25 / 50 / 90 min presets, or any 1–180 min), and choose your language (`en-IN`, `hi-IN`, or `hinglish`).
3. **Watch:** As you switch tabs (or navigate inside YouTube SPAs and Shorts), Echo sends only `{ host, title, channel? }` to **Sarvam Prism** after a 1.5 s debounce. Results are cached per `host + title + task` for the session.
4. **Dwell & Ring:** If you stay on a `drifting` tab for **20 s**, a popup call window opens and rings while pre-generating the opening line in your voice.
5. **Defend yourself:** Click **Answer** and explain out loud (max 29 s) — or type your excuse if your mic is unavailable (**90 s** overall answer limit while in `LISTENING`). **Saaras v4** transcribes your audio and **Sarvam Prism** scores it alongside your previous excuses.
6. **Verdict:**
   - **`accept`** — 5 minutes of grace for that host. When grace (or the 3 min cooldown) expires, Echo automatically re-checks the active tab even without a tab switch.
   - **`probe`** — Borderline excuse: **105B Conversations** asks one sharp follow-up question. Round 2 sends both your first answer and the probe question (without adding the first answer to `previous_excuses`) so the follow-up is judged in context.
   - **`reject`** — Visible **10 s countdown**, then the tab closes. Declining, letting the 30 s ring or 90 s answer limit expire, or closing the call window before `accept` also counts as `reject`: closing the call window reopens it to show the visible 10 s countdown before closing the tab (and closing it during the countdown reopens it and restarts the countdown without recording a second excuse). Using **End session** or **Take a break** closes the call window without penalty.
7. **Memory & Recap:** Repeated excuses are flagged by Prism (`pRepeated >= 0.70`), called out by name, and rejected. At the end of a session, Echo shows a summary/celebration view with calls made, drift stats, and excuse verdicts.

---

## Indian Language Support

Echo supports three spoken modes end-to-end:

- **`en-IN`** — Natural conversational English (Indian-English cadence).
- **`hi-IN`** — Hindi written strictly in **Devanagari** script (matching Sarvam Voice Cloning requirements).
- **`hinglish`** — Casual 50/50 mix of Hindi (in **Devanagari**) and common English words (`task`, `tab`, `focus`, `video`, `break`), preventing romanized Indic `400` errors on `/voices/clone` while sounding natural out loud.

**Saaras v4** runs with `mode=codemix` and `language_code=unknown`, so you can defend yourself in English, Hindi, or Hinglish seamlessly.

### More Indian Languages Powered by Sarvam AI

Echo currently ships with `en-IN`, `hi-IN`, and `hinglish` in the UI, and is built on Sarvam AI models that cover a much wider set of Indian languages for future expansion:

- **Bulbul v3 TTS (11 languages):** Hindi (`hi-IN`), Bengali (`bn-IN`), Gujarati (`gu-IN`), Kannada (`kn-IN`), Malayalam (`ml-IN`), Marathi (`mr-IN`), Odia (`od-IN`), Punjabi (`pa-IN`), Tamil (`ta-IN`), Telugu (`te-IN`), and English (`en-IN`).

---

## Architecture

```mermaid
flowchart LR
  T["Active tab"] --> C["Content script (host, title, channel)"]
  C --> SW["MV3 Service worker"]
  SW <--> S[("chrome.storage.local")]
  SW --> SP["Side panel UI"]
  SW --> CW["Call popup window"]
  SW --> API["Express backend (localhost:8787)"]
  CW --> API
  SP --> API
  API --> P["Sarvam Prism (/v2/systemone)"]
  API --> V["Voice Cloning (/voices/*)"]
  API --> B["Bulbul v3 (/text-to-speech)"]
  API --> A["Saaras v4 (/speech-to-text)"]
  API --> L["105B Conversations (/v2/chat/completions)"]
```

### Session State Machine

```text
IDLE → WATCHING → SUSPECT (20 s dwell) → RINGING → LISTENING → JUDGING
JUDGING → GRACE (5 min) → WATCHING
JUDGING → PROBING (1 follow-up) → LISTENING → JUDGING
JUDGING → CLOSING (10 s countdown) → WATCHING
any → PAUSED (5 min break, once/session) → WATCHING
any → IDLE (stop or session ends)
```

All durable state lives in `chrome.storage.local` (with `chrome.alarms` for session end, break expiry, ring timeout, 90 s answer timeout, grace expiry, cooldown expiry, and MV3 dwell backup), so the extension survives service worker suspension.

### Backend API Routes

| Method & Path | Input | Purpose |
|---|---|---|
| `GET /api/health` | — | Health & Sarvam key configuration status |
| `GET /api/voice/defaults` | — | List curated Bulbul v3 default voices |
| `POST /api/voice/preview` | `{ speaker, language, text? }` | Preview a Bulbul v3 voice |
| `POST /api/voice` | multipart `file`, `language`, `consent=true`, `name?` | Create a cloned voice on Sarvam |
| `DELETE /api/voice/:id` | — | Delete a cloned voice from Sarvam |
| `POST /api/classify` | `{ task, tab: { host, title, channel? } }` | Classify active tab via Sarvam Prism |
| `POST /api/opening` | `{ voiceSource, voiceId \| speaker, language, task, tab, callNumber, history }` | Generate & synthesize call opening line |
| `POST /api/judge` | multipart `file` (or `typedExcuse`), `task`, `tab`, `history`, `round`, optional `firstExcuse` & `probeQuestion` (round 2), `language`, voice fields | Transcribe, judge excuse (with round-1 context on follow-up), detect repeats, synthesize reply |

---

## Quick Start

### Prerequisites
- **Node.js 20+** and `npm`
- **Google Chrome** (Developer mode for loading unpacked MV3 extension)
- A **Sarvam AI API key**

### 1. Configure & start the backend
```bash
cp server/.env.example server/.env
# Add your SARVAM_API_KEY to server/.env

cd server
npm install
npm run dev
```
The server listens on `http://127.0.0.1:8787` by default.

<details>
<summary>Environment variables (<code>server/.env</code>)</summary>

| Variable | Default | Description |
|---|---|---|
| `SARVAM_API_KEY` | *(required)* | Your Sarvam subscription key (kept only in `server/.env`) |
| `HOST` | `127.0.0.1` | Server bind host |
| `PORT` | `8787` | Server port |
| `EXTENSION_ORIGIN` | *(optional)* | Lock allowed browser `Origin` (and CORS) to a specific `chrome-extension://<id>` origin; disallowed origins receive HTTP `403` |
| `SARVAM_BASE_URL` | `https://api.sarvam.ai` | Sarvam API base URL |

</details>

### 2. Build & load the Chrome extension
```bash
cd extension
npm install
npm run build
```
1. Open `chrome://extensions` in Chrome.
2. Enable **Developer mode**.
3. Click **Load unpacked** and select `extension/dist`.
4. Click the **Echo** toolbar icon to open the side panel, complete voice setup (cloned voice or Bulbul v3), enter a task, and start a session.

### 3. Verify TypeScript (optional)
```bash
cd server && npm run typecheck
cd extension && npm run typecheck
```

---

## Evaluation Suite

`eval/` includes a labeled benchmark suite and runner to measure Prism accuracy, false-positive `"drifting"` rate, repeat detection, and latency:

- **`eval/tabs.json`** — **42 tab cases** (`on_task`, `drifting`, and holdout `unsure` cases, including YouTube tutorials vs. entertainment and a prompt-injection title test).
- **`eval/excuses.json`** — **34 excuse cases** (`accept`, `probe`, `reject`, repeated excuses, two-round follow-up cases, and holdout cases).

With the server running and `SARVAM_API_KEY` configured in `server/.env`:

```bash
cd eval
npm install
npm run eval
```

Decision thresholds live in one place (`server/src/config.ts`):

| Threshold | Value | Meaning |
|---|---|---|
| `driftTrigger` | `0.65` | Minimum `pDrift` to trigger a call dwell |
| `solidAccept` | `0.60` | Minimum `pSolid` to grant 5 min grace |
| `weakReject` | `0.60` | Minimum `pWeak` to reject on round 1 |
| `repeatedReject` | `0.70` | Minimum `pRepeated` (when not solid) to call out & reject a repeat |

---

## Guardrails, Privacy & Safety

- **API key isolation:** `SARVAM_API_KEY` lives strictly in `server/.env` — never in the extension, logs, or git.
- **Origin guard:** The backend rejects requests carrying a disallowed browser `Origin` header with HTTP `403` before any route or upload parsing. Requests without an `Origin` header (e.g., `eval/` or `curl`) are still allowed.
- **Minimal context sent:** Only your task text, `hostname`, page `title`, and YouTube `channel` name are sent to the backend and **Sarvam** for classification and call replies. **Full URLs, page body text, form values, and keystrokes are never collected.** The listed mail and banking sites below are excluded from classification altogether.
- **Zero audio retention:** Uploaded audio is held in memory (`multer.memoryStorage()`, 10 MB cap) and never written to disk by Echo.
- **Explicit voice consent:** Voice cloning is gated by a required consent checkbox (`consent=true` validated server-side with `zod`). **Delete my voice** deletes both the Sarvam clone and local profile.
- **Protected browsing:** Never runs on incognito tabs, `chrome://` / browser-internal pages, or allowlisted hosts:
  - Development: `github.com`, `stackoverflow.com`, `developer.mozilla.org`, `localhost`, `127.0.0.1`
  - Webmail: `mail.google.com`, `outlook.live.com`, `outlook.office.com`, `outlook.office365.com`, `mail.yahoo.com`, `mail.proton.me`, `mail.zoho.com`
  - Indian banking / net-banking (legacy and `.bank.in` domains): `onlinesbi.sbi`, `sbi.bank.in`, `hdfcbank.com`, `hdfc.bank.in`, `icicibank.com`, `icici.bank.in`, `axisbank.com`, `axis.bank.in`, `kotak.com`, `kotak.bank.in`, `pnbindia.in`, `pnb.bank.in`, `bankofbaroda.in`, `bankofbaroda.bank.in`, `bobibanking.com`
- **Rate limits & fail-open behavior:** At most **1 call per 3 minutes** (re-checked via alarm when cooldown or grace ends) and **4 calls per session**, one **5 min break** per session, **90 s** answer timeout (voice or typing), **visible 10 s countdown** before closing any tab (reopened if the call window is closed early), rate-limiting on `/api/*`, 30 s backoff on `429`, and **fail-open** on API errors (no call, no tab close).
- **Prompt-injection defense:** Page titles, excuses, and transcripts are passed strictly as JSON data fields, never as system instructions.
- **Emergency stop:** Always available in the side panel (closes any active call window without penalty).

---

## Known Limitations

- A determined user can disable or uninstall the extension — Echo is designed for self-accountability, not hard parental/enterprise locking.
- Judging excuses is inherently subjective; use `eval/` to inspect misses and tune thresholds for your workflow.
- The backend binds to `localhost` for hackathon use; deploying publicly requires pinning `EXTENSION_ORIGIN` and stricter per-user quotas.
- If a browser blocks autoplay before user interaction, the call window still shows a clear visual ring until **Answer** unlocks playback.

---

## Repository Structure

```text
.
├── extension/              # Chrome MV3 extension (React + TypeScript + Vite)
│   ├── manifest.json       # Side panel, permissions, content script config
│   ├── public/             # Icons, ring.wav, fallback audio notes
│   └── src/
│       ├── background/     # service-worker.ts, session.ts, drift.ts, calls.ts
│       ├── content/        # context.ts (reads host, title, YouTube channel)
│       ├── components/     # SignalOrb, DriftSparkline, CelebrationView, Icons
│       ├── lib/            # api.ts, config.ts, storage.ts, wav.ts, speech-follower.ts
│       └── pages/          # popup/ (side panel), setup/ (voice onboarding), call/
├── server/                 # Node 20+ / Express 5 / TypeScript backend
│   ├── src/
│   │   ├── routes/         # health.ts, voice.ts, classify.ts, opening.ts, judge.ts
│   │   ├── sarvam/         # client.ts, prism.ts, voice.ts, bulbul.ts, stt.ts, chat.ts
│   │   ├── config.ts       # Model IDs, thresholds, timeouts, rate limits
│   │   ├── lines.ts        # Fallback spoken lines (en-IN, hi-IN, hinglish)
│   │   └── schemas.ts      # Zod validation schemas
│   └── .env.example
├── eval/                   # Labeled tab & excuse benchmark datasets + runner
│   ├── tabs.json           # 42 labeled tab cases
│   ├── excuses.json        # 34 labeled excuse cases (incl. two-round follow-ups)
│   └── run.ts              # Imports judgeExcuseWithPrism & decideVerdict from server/src
├── web/                    # Landing page / web app
└── logo.png
```

*(Note: internal package names in `package.json` reference the project's original codename `alibi`; the user-facing extension name is **Echo**.)*

---

<div align="center">

Built for **#SarvamYearEndHackathon** · **Resolution 05: Stop Procrastinating**

</div>
