<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./logo-dark.png" />
  <img src="./logo.png" alt="Echo logo" width="160" />
</picture>

# Echo

**Your own voice, calling you back — blockers judge websites, Echo judges excuses.**

[![Sarvam Year-End Hackathon](https://img.shields.io/badge/Sarvam%20AI-Year--End%20Hackathon%202026-ff6b35)](https://www.sarvam.ai/year-end-hackathon)
![Track](https://img.shields.io/badge/Track-05%20Stop%20Procrastinating-1f2937)
![Sarvam products](https://img.shields.io/badge/Sarvam%20products-5-6d28d9)
![Chrome](https://img.shields.io/badge/Chrome-Manifest%20V3-4285F4)

**[Live site](https://echo-hera.vercel.app/)** · **[Demo video](https://youtu.be/3kGeJJyBF8A)**

</div>

---

Domain blockers treat a React tutorial and a gaming montage on YouTube the same way.
When a rigid wall blocks a tab you actually need for work, you turn the whole blocker off.
Echo checks tab intent against your active task and calls you in your own cloned voice to ask why.

## Screenshots

_No product screenshots are committed in this repo yet. Watch the [demo video](https://youtu.be/3kGeJJyBF8A) or explore the [live site](https://echo-hera.vercel.app/) in the meantime._

## Judge it in 60 seconds

**What to watch for in the [demo video](https://youtu.be/3kGeJJyBF8A):**

1. **Voice setup** — record a consented sample for cloning or pick one of 8 Bulbul v3 voices (`extension/src/pages/setup/SetupApp.tsx`).
2. **Intent-based drift detection** — on-task tabs pass even on YouTube; drifting tabs trigger a call after a 20 s dwell (`extension/src/background/service-worker.ts`, `extension/src/lib/config.ts`).
3. **Incoming call & opening line** — a popup window rings with a generated opening line spoken in your chosen voice (`extension/src/background/calls.ts`, `extension/src/pages/call/CallApp.tsx`).
4. **Spoken defense & verdict** — your excuse is transcribed in code-mix mode, scored (with repeat detection and one round-2 follow-up when borderline), and answered aloud (`server/src/routes/judge.ts`).
5. **Consequences & recap** — solid excuses earn 5 min of grace; weak, repeated, declined, or unanswered calls start a visible 10 s close countdown; sessions finish with a recap (`extension/src/components/CelebrationView.tsx`).

### Built on five Sarvam AI products (proof in code)

| Product | Model / Endpoint | What it does in Echo | Source file |
|---|---|---|---|
| **Instant Voice Cloning** | `POST /voices/create`, `POST /voices/clone`, `DELETE /voices/delete/:id` | Clones and deletes a consented voice sample, and synthesizes cloned speech | [`server/src/sarvam/voice.ts`](server/src/sarvam/voice.ts) |
| **Bulbul v3** | `bulbul:v3` (`POST /text-to-speech`) | 8 ready-made voices (`shubh`, `aditya`, `rahul`, `rohan`, `priya`, `ritu`, `neha`, `kavya`), also used as fallback if a cloned voice fails | [`server/src/sarvam/bulbul.ts`](server/src/sarvam/bulbul.ts) |
| **Sarvam Prism** | `sarvam-prism` (`POST /v2/systemone`) | Scores tab drift (`choice`), excuse quality (`choice`), and repeated excuses (`noul`) | [`server/src/sarvam/prism.ts`](server/src/sarvam/prism.ts) |
| **Saaras v4** | `saaras:v4` (`POST /speech-to-text`, `mode=codemix`, `language_code=unknown`) | Transcribes spoken excuses with auto language detection | [`server/src/sarvam/stt.ts`](server/src/sarvam/stt.ts) |
| **Sarvam 105B Conversations** | `sarvam-105b-conversations` (`POST /v2/chat/completions`) | Writes the opening line, follow-up probe, verdict reply, and repeat callout | [`server/src/sarvam/chat.ts`](server/src/sarvam/chat.ts) |

## Results

Measured with `npm --prefix eval run eval` against the live Sarvam API on 2026-12-27 (thresholds in [`server/src/config.ts`](server/src/config.ts): drift `0.65`, accept `0.60`, reject `0.60`, repeat `0.70`).

| Benchmark | Cases | Non-holdout | Holdout | Overall | Extra metric | Avg latency |
|---|---:|---:|---:|---:|---|---:|
| **Tab classification** (`POST /api/classify`) | 42 | 39/40 | 2/2 | **41/42** | 0 false `on_task → drifting`; prompt-injection title passed (`pDrift=0.97`) | 83 ms |
| **Excuse judging** (`judgeExcuseWithPrism` + `decideVerdict`) | 34 | 18/31 | 1/3 | **19/34** | Repeat detection: **2/2** · Round-2 follow-up: **4/4** (round-1 non-holdout: 14/27) | 75 ms |

**Why excuse accuracy is 19/34:** 14 of the 15 misses returned `probe` on round 1 (11 `reject → probe`, 3 `accept → probe`) because `decideVerdict` asks one follow-up unless `pWeak >= 0.60`, `pSolid >= 0.60`, or `pRepeated >= 0.70`. On the 4 round-2 follow-up cases, it scored **4/4**. Only 1 case erred toward accepting (`probe → accept`).

**2 real failures from this run:**

- **Tab (`on_task → unsure`):** `expressjs.com — Using middleware` for task `fix React login bug` returned `unsure` (`pDrift=0.38`, `89 ms`). Not flagged as drifting, so it would not trigger a call.
- **Excuse (`reject → probe`):** `"Just one video"` on `YouTube Gaming Highlight` for task `fix React login bug` returned `probe` instead of `reject` (`183 ms`), triggering a follow-up question rather than an immediate close.

> Scope note: `eval/run.ts` tests `/api/classify` over HTTP and imports `judgeExcuseWithPrism` + `decideVerdict` directly from `server/src` — it does not benchmark end-to-end Saaras v4 transcription or Sarvam 105B voice replies, and the holdout subsets (2 tab, 3 excuse) are small.

## Quick start

You need **Node.js 20+**, **Google Chrome**, and a **Sarvam AI API key**.

```bash
git clone https://github.com/Shriraj888/Echo.git
cd Echo
npm run setup        # creates server/.env if missing, installs server + extension, builds extension/dist
# Add your SARVAM_API_KEY to server/.env
npm run dev          # starts the backend at http://127.0.0.1:8787
```

1. Open `chrome://extensions`, enable **Developer mode**, click **Load unpacked**, and select `extension/dist`.
2. Click the Echo icon, set up a voice, enter your task, and start a session.

**Try it in a minute:** set the task to `fix React login bug`, open a gaming video, wait 20 seconds, and answer with `"just one video"`.

**If it doesn't ring:** open `http://127.0.0.1:8787/api/health` and confirm `{"ok":true,"sarvamConfigured":true}`. Keep the drifting Chrome window focused (Echo clears the drift timer while Chrome is unfocused).

## Made for how India talks

Supports **11 Indian languages plus Hinglish** end-to-end across voice cloning, Bulbul v3, 105B replies, and fallback lines (`server/src/types.ts`, `server/src/lines.ts`). `hinglish` maps to `hi-IN` and enforces Devanagari Hindi + English tech words; Saaras v4 runs in `codemix` mode with `language_code=unknown` and normalizes `or-IN` to `od-IN` (`server/src/routes/judge.ts`).

<details>
<summary><b>Sample lines for all 12 modes</b></summary>

| Mode | Fallback `opening2` line (`server/src/lines.ts`) |
|---|---|
| `en-IN` | "Okay, me again... honestly, what does this have to do with the task?" |
| `hi-IN` | "फिर से मैं... सच बताना, इसका task से क्या लेना-देना है?" |
| `hinglish` | "अरे फिर से मैं... honestly बताओ, इस tab का task से क्या connection है?" |
| `bn-IN` | "আবার আমি... সত্যি বলো তো, এটার task-এর সাথে কী সম্পর্ক?" |
| `gu-IN` | "ફરીથી હું... સાચું કહે, આનું task સાથે શું લેવાદેવા છે?" |
| `kn-IN` | "ಮತ್ತೆ ನಾನೇ... ನಿಜ ಹೇಳು, ಇದಕ್ಕೂ task ಗೂ ಏನು ಸಂಬಂಧ?" |
| `ml-IN` | "വീണ്ടും ഞാൻ... സത്യം പറയൂ, ഇതിന് task ഉമായി എന്താണ് ബന്ധം?" |
| `mr-IN` | "पुन्हा मीच... खरं सांग, याचा task शी काय संबंध आहे?" |
| `od-IN` | "ପୁଣି ମୁଁ... ସତ କହ, ଏହାର task ସହିତ କ'ଣ ସମ୍ପର୍କ ଅଛି?" |
| `pa-IN` | "ਫੇਰ ਮੈਂ... ਸੱਚ ਦੱਸ, ਇਹਦਾ task ਨਾਲ ਕੀ ਲੈਣਾ-ਦੇਣਾ ਹੈ?" |
| `ta-IN` | "மறுபடியும் நான்தான்... உண்மையா சொல்லு, இதுக்கும் task க்கும் என்ன சம்பந்தம்?" |
| `te-IN` | "మళ్ళీ నేనే... నిజం చెప్పు, దీనికి task కి ఏంటి సంబంధం?" |

</details>

## Privacy and safety

- **API key stays local on the server** — read only from `server/.env` (`server/src/config.ts`), never bundled into `extension/`.
- **Localhost backend with guards** — binds to `127.0.0.1:8787`, disables `x-powered-by`, rate-limits `/api` to 180 req/min per IP, and rejects disallowed `Origin` headers (when `EXTENSION_ORIGIN` is unset, arbitrary `localhost` origins are still blocked on mutating `POST`/`DELETE /api/voice*` routes).
- **Minimal tab metadata sent** — `POST /api/classify` sends only `{ task, tab: { host, title, channel? } }`. No full URLs, page text, or keystrokes. (`lastCheck.favIconUrl` is saved only in `chrome.storage.local` for the popup UI.) The extension declares `<all_urls>` in `extension/manifest.json` solely so the content script can read page titles and YouTube channel names on active HTTP/HTTPS tabs.
- **In-memory audio & consent** — audio uploads use `multer.memoryStorage()` with a 10 MB cap and magic-byte checks (`server/src/audio.ts`); the server never writes audio to disk. Spoken excuses go to Sarvam Saaras v4; cloning requires `consent="true"` (`server/src/schemas.ts`, `extension/src/pages/setup/SetupApp.tsx`) and can be deleted via `DELETE /api/voice/:id`.
- **Minimal logs** — `server/src/sarvam/client.ts` logs only label, HTTP status, latency, and request ID (no keys, transcripts, titles, or audio).
- **Session guardrails & fail-open behavior** — max 4 calls/session, 3 min cooldown, one 5 min break, 20 s dwell, 30 s ring timeout, 90 s answer timeout, 5 min grace, visible 10 s close countdown, and end session anytime. Classify/STT/judge errors fail open (never close the tab).

<details>
<summary><b>Never-checked sites (default allowlist)</b></summary>

Defined in [`extension/src/background/drift.ts`](extension/src/background/drift.ts) and [`extension/src/lib/config.ts`](extension/src/lib/config.ts):

- **Browser/private:** incognito tabs, `chrome://`, `chrome-extension://`, `edge://`, `about:`, `devtools://`, `view-source:`, `chrome-search://`, loopback (`localhost`, `127.*.*.*`, `[::1]`)
- **Developer docs:** `github.com`, `stackoverflow.com`, `developer.mozilla.org`
- **Webmail (7):** `mail.google.com`, `outlook.live.com`, `outlook.office.com`, `outlook.office365.com`, `mail.yahoo.com`, `mail.proton.me`, `mail.zoho.com`
- **Indian banking (15):** `onlinesbi.sbi`, `sbi.bank.in`, `hdfcbank.com`, `hdfc.bank.in`, `icicibank.com`, `icici.bank.in`, `axisbank.com`, `axis.bank.in`, `kotak.com`, `kotak.bank.in`, `pnbindia.in`, `pnb.bank.in`, `bankofbaroda.in`, `bankofbaroda.bank.in`, `bobibanking.com`

</details>

<details>
<summary><b>Architecture and stack</b></summary>

```mermaid
flowchart LR
  T["Active tab"] --> C["Content script"]
  C --> SW["Service worker"]
  SW <--> S[("chrome.storage")]
  SW --> UI["Side panel & call window"]
  SW --> API["Express server on 127.0.0.1:8787"]
  UI --> API
  API --> AI["Sarvam APIs"]
```

**Stack:** React 19, TypeScript, Vite, Chrome Manifest V3, Express 5, Zod, Multer.

</details>

<details>
<summary><b>API routes</b></summary>

| Route | Purpose |
|---|---|
| `GET /api/health` | Server and key status |
| `GET /api/voice/defaults` | List 8 Bulbul v3 voices |
| `POST /api/voice/preview` | Preview a Bulbul v3 voice |
| `POST /api/voice` | Clone a voice (`consent="true"` required) |
| `DELETE /api/voice/:id` | Delete a cloned voice |
| `POST /api/classify` | Classify the active tab via Prism |
| `POST /api/opening` | Generate and speak the opening line |
| `POST /api/judge` | Transcribe, judge, detect repeats, and reply |

</details>

<details>
<summary><b>Environment variables and thresholds</b></summary>

| Variable | Default |
|---|---|
| `SARVAM_API_KEY` | required |
| `HOST` | `127.0.0.1` |
| `PORT` | `8787` |
| `EXTENSION_ORIGIN` | optional; restricts CORS to your extension ID |
| `SARVAM_BASE_URL` | `https://api.sarvam.ai` |

Thresholds in [`server/src/config.ts`](server/src/config.ts): `driftTrigger: 0.65`, `solidAccept: 0.6`, `weakReject: 0.6`, `repeatedReject: 0.7`.

</details>

<details>
<summary><b>Commands, project layout, and limitations</b></summary>

```text
extension/   Chrome extension (Manifest V3)
server/      Express backend and Sarvam integrations
eval/        Labelled cases (tabs.json, excuses.json) and runner
web/         Landing page
```

- Root scripts: `npm run setup`, `npm run dev`, `npm run build`, `npm run typecheck`, `npm test`
- Eval: `npm --prefix eval install && npm --prefix eval run eval` (requires running server; override URL with `ECHO_SERVER_URL`)
- Web landing page: `npm --prefix web install && npm --prefix web run build`

**Limitations:**
- You can always disable the extension — Echo is for self-accountability, not enforcement.
- Judging excuses is subjective and sometimes asks a follow-up when a human would reject immediately.
- The backend is intended for local execution on your own machine, not public deployment.

</details>

---

<div align="center">

Built for **#SarvamYearEndHackathon** · MIT License

</div>
