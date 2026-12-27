<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./logo-dark.png" />
  <img src="./logo.png" alt="Echo logo" width="180" />
</picture>

# Echo

**Your own voice, calling you back.**

*Blockers judge websites. Echo judges excuses.*

[![Sarvam Year-End Hackathon](https://img.shields.io/badge/Sarvam%20AI-Year--End%20Hackathon%202026-ff6b35)](https://www.sarvam.ai/year-end-hackathon)
![Track](https://img.shields.io/badge/Track-05%20Stop%20Procrastinating-1f2937)
![Sarvam products](https://img.shields.io/badge/Sarvam%20products-5-6d28d9)
![Chrome](https://img.shields.io/badge/Chrome-Manifest%20V3-4285F4)

**[Live site](https://echo-hera.vercel.app/)** · **[Demo video](https://youtu.be/3kGeJJyBF8A)**

</div>

---

Site blockers block YouTube, including the tutorial you need, so you turn them off.

**Echo** is a Chrome extension that asks *why* instead. Drift off your task and **you, three hours from now** calls, in your own cloned voice. Explain yourself out loud. A good reason buys 5 minutes. A weak one closes the tab.

## How it works

```mermaid
flowchart LR
  A["Set a task"] --> B["Drift for 20 s"]
  B --> C["Future you calls"]
  C --> D["You explain"]
  D --> E{"Verdict"}
  E -->|solid| F["5 min grace"]
  E -->|vague| G["One follow-up"]
  G --> D
  E -->|weak or repeated| H["10 s countdown, tab closes"]
```

- **Judges intent, not domains.** A React tutorial on YouTube is on task for a React bug. A gaming montage is not.
- **Remembers your excuses.** Try the same one twice in a session and Echo calls it out.
- **Talks like you do.** 11 Indian languages plus Hinglish.
- **Ends with a recap** of your calls, drift and verdicts.

Declining a call or letting it ring for 30 s counts as a rejected excuse.

## Built on five Sarvam AI products

| Product | What it does in Echo | Code |
|---|---|---|
| **Instant Voice Cloning** | Speaks as future you, from a short consented recording | [`voice.ts`](server/src/sarvam/voice.ts) |
| **Bulbul v3** | 8 ready-made voices if you skip cloning | [`bulbul.ts`](server/src/sarvam/bulbul.ts) |
| **Sarvam Prism** | Scores tab drift, excuse quality and repeats | [`prism.ts`](server/src/sarvam/prism.ts) |
| **Saaras v4** | Transcribes your spoken excuse in code-mix mode | [`stt.ts`](server/src/sarvam/stt.ts) |
| **Sarvam 105B Conversations** | Writes the opening line, follow-up and verdict | [`chat.ts`](server/src/sarvam/chat.ts) |

## Made for how India talks

| Mode | Future you might say |
|---|---|
| `en-IN` | "Okay, me again... honestly, what does this have to do with the task?" |
| `hi-IN` | "फिर से मैं... सच बताना, इसका काम से क्या लेना-देना है?" |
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

All 11 Sarvam Bulbul v3 + Sarvam 105B languages (plus Hinglish) are supported end-to-end across voice cloning, default voices, chat replies, and fallback lines. Saaras v4 transcribes spoken excuses in code-mix mode with auto language detection. (`as-IN` is currently beta-gated on Bulbul v3.)

## Quick start

You need **Node.js 20+**, **Google Chrome** and a **Sarvam AI API key**.

```bash
git clone https://github.com/Shriraj888/Echo.git
cd Echo

# 1. Backend
cp server/.env.example server/.env    # add your SARVAM_API_KEY
cd server && npm install && npm run dev

# 2. Extension (new terminal, from the Echo folder)
cd extension && npm install && npm run build
```

3. Open `chrome://extensions`, turn on **Developer mode**, click **Load unpacked** and pick `extension/dist`.
4. Click the Echo icon, set up a voice, type your task and start a session.

**Try it in a minute:** set the task to `fix React login bug`, open a gaming video, wait 20 seconds and answer the call with "just one video".

**If it doesn't ring:** open `http://localhost:8787/api/health` and confirm `{"ok":true,"sarvamConfigured":true}`. If `sarvamConfigured` is `false`, check `SARVAM_API_KEY` in `server/.env` and restart the server. Also make sure the drifting Chrome window stays focused (Echo pauses calls while you are in another app).

## Architecture

```mermaid
flowchart LR
  T["Active tab"] --> C["Content script"]
  C --> SW["Service worker"]
  SW <--> S[("chrome.storage")]
  SW --> UI["Side panel and call window"]
  SW --> API["Express server on localhost"]
  UI --> API
  API --> AI["Sarvam APIs"]
```

**Stack:** React 19, TypeScript, Vite, Manifest V3, Express 5, Zod.

<details>
<summary><b>API routes</b></summary>

| Route | Purpose |
|---|---|
| `GET /api/health` | Server and key status |
| `GET /api/voice/defaults` | List Bulbul voices |
| `POST /api/voice/preview` | Preview a voice |
| `POST /api/voice` | Clone a voice (consent required) |
| `DELETE /api/voice/:id` | Delete a cloned voice |
| `POST /api/classify` | Classify the active tab |
| `POST /api/opening` | Generate and speak the opening line |
| `POST /api/judge` | Transcribe, judge and reply |

</details>

<details>
<summary><b>Environment variables and decision thresholds</b></summary>

| Variable | Default |
|---|---|
| `SARVAM_API_KEY` | required |
| `HOST` | `127.0.0.1` |
| `PORT` | `8787` |
| `EXTENSION_ORIGIN` | optional, restricts CORS to your extension |
| `SARVAM_BASE_URL` | `https://api.sarvam.ai` |

Thresholds live in [`config.ts`](server/src/config.ts): drift `0.65`, accept `0.60`, reject `0.60`, repeat `0.70`.

</details>

## Privacy and safety

- **Your API key stays on the server**, in `server/.env`.
- **For tab checks**, only your task, the hostname, page title and YouTube channel are sent. No full URLs, page text or keystrokes.
- **For calls**, your excuse (audio or typed) goes to Sarvam, as does your voice sample if you clone it. Echo's server does not write audio to disk.
- **Cloning needs explicit consent**, and you can delete your voice from the extension.
- **Some sites are never checked:** incognito tabs, browser pages, GitHub, Stack Overflow, MDN and localhost.
- **You stay in control:** at most 4 calls per session, 3 minutes apart, one 5-minute break, and you can end the session at any time.
- **Errors fail open:** if the AI is unavailable, your tab is not closed.

## Evaluation

[`eval/`](eval) holds 42 labelled tab cases and 34 excuse cases (including 4 round-2 follow-up cases), YouTube edge cases, and a prompt-injection title.

```bash
cd eval && npm install && npm run eval    # server must be running
```

## Limitations

- You can always disable the extension. Echo is for self-accountability, not enforcement.
- Judging excuses is subjective and will sometimes be wrong.
- The server is meant to run on your own machine, not to be deployed publicly.

## Project layout

```text
extension/   Chrome extension
server/      Express backend and Sarvam integration
eval/        Labelled test cases and runner
web/         Landing page
```

---

<div align="center">

Built for **#SarvamYearEndHackathon**

</div>