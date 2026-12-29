<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./logo-dark.png" />
  <img src="./logo.png" alt="Echo logo" width="160" />
</picture>

# Echo

**Your own voice, calling you back.**

*Blockers judge websites. Echo judges excuses.*

[![Sarvam Year-End Hackathon](https://img.shields.io/badge/Sarvam%20AI-Year--End%20Hackathon%202026-ff6b35)](https://www.sarvam.ai/year-end-hackathon)
![Track](https://img.shields.io/badge/Track-05%20Stop%20Procrastinating-1f2937)
![Sarvam products](https://img.shields.io/badge/Sarvam%20products-5-6d28d9)
![Chrome](https://img.shields.io/badge/Chrome-Manifest%20V3-4285F4)

**[▶ Watch the demo](https://youtu.be/3kGeJJyBF8A)** · **[Live site](https://echo-hera.vercel.app/)** · **[Quick start](#quick-start)**

</div>

---

## The problem

Site blockers treat a React tutorial and a gaming montage on YouTube the same way. When the wall blocks something you need for work, you switch the whole blocker off.

**Echo asks why instead.** It is a Chrome extension that checks each tab against the task you set. Drift off, and "you, three hours from now" calls in your own cloned voice. You explain yourself out loud. A good reason buys 5 minutes. A rejected one closes the tab.

## How it works

```mermaid
flowchart LR
  A["Set a task"] --> B["Drift for 20 s"]
  B --> C["Future you calls"]
  C --> D["You explain"]
  D --> E{"Verdict"}
  E -->|solid| F["5 min grace"]
  E -->|borderline| G["One follow-up"]
  G --> D
  E -->|weak or repeated| H["10 s countdown, tab closes"]
```

- **Judges intent, not domains.** A tutorial that fits your task passes, even on YouTube.
- **Remembers excuses.** Reuse one in the same session and Echo calls it out.
- **Talks like you do.** 10 Indian languages, Indian English and Hinglish.
- **Ends with a recap** of your calls, drift and verdicts.

Declining a call, or letting it ring for 30 s, counts as a rejected excuse.

## Built on Sarvam AI & Token Factory

| Product | What it does in Echo | Code |
|---|---|---|
| **Instant Voice Cloning** | Speaks as future you, from a short consented recording | [`voice.ts`](server/src/sarvam/voice.ts) |
| **Bulbul v3** | 8 ready-made voices, and the fallback if a clone fails | [`bulbul.ts`](server/src/sarvam/bulbul.ts) |
| **Sarvam Prism (Token Factory)** | Fast Stage-1 tab drift scoring, excuse quality and repeats | [`prism.ts`](server/src/sarvam/prism.ts) |
| **Token Factory Verifier (`gemma4`)** | Stage-2 verification on uncertain/borderline tabs using a bounded DOM snippet | [`tokenFactory.ts`](server/src/sarvam/tokenFactory.ts) |
| **Saaras v4** | Transcribes your spoken excuse in code-mix mode | [`stt.ts`](server/src/sarvam/stt.ts) |
| **Sarvam 105B Conversations (Token Factory)** | Writes the opening line, follow-up and verdict | [`chat.ts`](server/src/sarvam/chat.ts) |

## Results

Run against the live Sarvam API on 2026-12-27.

| Benchmark | Overall | Non-holdout | Holdout | Avg latency |
|---|---:|---:|---:|---:|
| Tab classification | **41/42** | 39/40 | 2/2 | 83 ms |
| Excuse judging (exact verdict) | **19/34** | 18/31 | 1/3 | 75 ms |

- **Tabs:** no on-task tab was flagged as drifting, and the prompt-injection title was still caught.
- **Excuses:** repeat detection scored 2/2 and round-2 follow-ups 4/4.
- **Where it falls short:** 14 of the 15 excuse misses asked a follow-up where the expected verdict was accept (3) or reject (11). Round-1 judging is too cautious, and that is the next thing to improve.
- **Example:** "Just one video" on a gaming tab gets a follow-up, not an immediate rejection.

The holdout sets are small. The eval covers classification and judging, not speech transcription or generated replies. Cases and runner are in [`eval/`](eval).

## Quick start

You need **Node.js 20+**, **Google Chrome** and a **Sarvam AI API key**.

```bash
git clone https://github.com/Shriraj888/Echo.git
cd Echo
npm run setup   # installs, builds the extension, creates server/.env
# add your SARVAM_API_KEY to server/.env
npm run dev     # backend at http://127.0.0.1:8787
```

Then open `chrome://extensions`, turn on **Developer mode**, click **Load unpacked** and select `extension/dist`. Click the Echo icon, set up a voice, enter a task and start a session.

**Try it:** set the task to `fix React login bug`, open a gaming video and wait 20 seconds. Answer the call with "just one video" and see how Echo pushes back.

**No call?** Check that `http://127.0.0.1:8787/api/health` returns `"sarvamConfigured":true`, and keep the Chrome window focused.

## Privacy and safety

- **Your API key stays on the server**, in `server/.env`.
- **Tab checks send only** your task, the hostname, page title, YouTube channel, and a compact visible DOM snippet (`heading` ≤160 chars, `description` ≤220 chars, `contentType` ≤40 chars, `excerpt` ≤360 chars) with emails and long digit runs redacted. No full DOM, full URLs, forms, passwords, hidden elements, or keystrokes; pages with password or payment card inputs omit the DOM snippet entirely.
- **Calls send your excuse** (audio or text) to Sarvam, as does your voice sample if you clone it. Echo's server does not write audio to disk.
- **Cloning needs consent**, and you can delete the voice.
- **Sensitive sites are never checked, counted as drift, or closed:** incognito tabs, browser pages, localhost, GitHub, Stack Overflow, MDN, government/military domains (`.gov`, `.mil`, `.gov.*`, `.nic.*`, `.gouv.*`, `.gob.*`, `.gc.*`, `.go.*`, etc.), banks/regulators/payment/tax/brokerage portals (including `.bank`, `.bank.in`, `.fin.in`, and major Indian and global banks), webmail, password managers, health portals, and sensitive subdomains (`netbanking.*`, `checkout.*`, `payments.*`, `billing.*`, `sso.*`, `oauth.*`, `login.*`, `signin.*`, `auth.*`, `2fa.*`, `mfa.*`, `vault.*`). The tab's current URL is also re-checked right before closing, so switching to a protected site mid-call or mid-countdown keeps the tab open.
- **You stay in control:** at most 4 calls per session, 3 minutes apart, one 5-minute break, and you can end a session at any time.
- **Errors fail open:** if the AI is unavailable, your tab is not closed.

<details>
<summary><b>Sample lines in all 12 modes</b></summary>

| Mode | Fallback line |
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

<details>
<summary><b>Architecture and API</b></summary>

```mermaid
flowchart LR
  T["Active tab"] --> C["Content script"]
  C --> SW["Service worker"]
  SW <--> S[("chrome.storage")]
  SW --> UI["Side panel and call window"]
  SW --> API["Express server on 127.0.0.1:8787"]
  UI --> API
  API --> AI["Sarvam APIs"]
```

**Stack:** React 19, TypeScript, Vite, Chrome Manifest V3, Express 5, Zod, Multer.

| Route | Purpose |
|---|---|
| `GET /api/health` | Server and key status |
| `GET /api/voice/defaults` | List Bulbul v3 voices |
| `POST /api/voice/preview` | Preview a voice |
| `POST /api/voice` | Clone a voice (consent required) |
| `DELETE /api/voice/:id` | Delete a cloned voice |
| `POST /api/classify` | Classify the active tab |
| `POST /api/opening` | Generate and speak the opening line |
| `POST /api/judge` | Transcribe, judge and reply |

</details>

<details>
<summary><b>Configuration and commands</b></summary>

| Variable | Default |
|---|---|
| `SARVAM_API_KEY` | required |
| `HOST` | `127.0.0.1` |
| `PORT` | `8787` |
| `EXTENSION_ORIGIN` | optional; restricts CORS to your extension |
| `SARVAM_BASE_URL` | `https://api.sarvam.ai` |
| `TOKEN_FACTORY_VERIFY_ENABLED` | `true` |
| `TOKEN_FACTORY_VERIFY_MODEL` | `gemma4` |
| `VITE_API_BASE_URL` (in `extension/.env`) | `https://backend-echo-2z00.onrender.com` (set `http://127.0.0.1:8787` for local dev) |

Thresholds are in [`server/src/config.ts`](server/src/config.ts).

- `npm test`, `npm run typecheck`, `npm run build`
- Eval (server running): `npm --prefix eval install && npm --prefix eval run eval`
- Landing page: `npm --prefix web install && npm --prefix web run build`

**Layout:** `extension/` Chrome extension · `server/` backend · `eval/` test cases · `web/` landing page

</details>

## Limitations

- You can disable the extension at any time. Echo is for self-accountability, not enforcement.
- Judging excuses is subjective, and Echo sometimes asks a follow-up when a person would decide at once.
- The backend is meant to run on your own machine, not to be deployed publicly.

---

<div align="center">

Built for **#SarvamYearEndHackathon** · [MIT License](LICENSE)

</div>