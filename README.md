<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./logo-dark.png" />
  <img src="./logo.png" alt="Echo logo" width="140" />
</picture>

# Echo

**Your own voice, calling you back.**
Blockers judge websites. Echo judges excuses.

**[▶ Demo Video](https://youtu.be/3kGeJJyBF8A)** · **[Live site](https://echo-hera.vercel.app/)** · **[Quick start](#quick-start)**

Sarvam AI Year-End Hackathon 2026 · Track 05: Stop Procrastinating

<img src="./Phone%20Mockup.webp" alt="Echo mobile app mockup" height="340" />
<img src="./desktop-mockup.webp" alt="Echo desktop app mockup" height="340" />

</div>

## What it does

Set a task. Drift from it, and "you, three hours from now" calls in your own cloned voice (or one of 8 ready-made voices). Explain yourself. A good reason buys 5 minutes. In Chrome, a rejected one closes the tab.

```mermaid
flowchart LR
  A[Set a task] --> B[Drift 20 s] --> C[Future you calls] --> D[You explain] --> E{Verdict}
  E -->|solid| F[5 min grace]
  E -->|unclear| G[One follow-up] --> D
  E -->|weak or repeated| H[10 s countdown, tab closes]
```

The flow above is the Chrome extension's.

## Platforms

| Platform | Checks | Code |
|---|---|---|
| Chrome (Manifest V3) | Each tab | [`extension/`](extension) |
| Android (Flutter) | Foreground app | [`app/`](app) |
| Windows (Flutter) | Foreground app, window title, browser tab via a Chrome bridge | [`app/`](app) |

All three share one backend: [`server/`](server).

## Sarvam AI

| Model | Job |
|---|---|
| [Instant Voice Cloning](server/src/sarvam/voice.ts) | Speaks as future you, with consent |
| [Bulbul v3](server/src/sarvam/bulbul.ts) | Ready-made voices and clone fallback |
| [Saaras v4](server/src/sarvam/stt.ts) | Transcribes code-mixed speech |
| [Sarvam Prism](server/src/sarvam/prism.ts) | Fast first-pass scoring of drift and excuses |
| [Sarvam 105B](server/src/sarvam/chat.ts) | Opening line, follow-up and reply |
| [Token Factory `gemma4`](server/src/sarvam/tokenFactory.ts) | Verifies uncertain tabs and analyses excuses |

10 Indian languages, Indian English and Hinglish.

## Results

Live API, 2026-12-27, **before the `gemma4` second pass was added**.

| Benchmark | Score | Avg latency |
|---|---:|---:|
| Tab classification | 41/42 | 83 ms |
| Excuse verdict (exact) | 19/34 | 75 ms |

No on-task tab was flagged. 14 of the 15 excuse misses asked a follow-up instead of deciding. Cases and runner: [`eval/`](eval).

## Quick start

Needs Node.js 20+ and Chrome.

```bash
git clone https://github.com/Shriraj888/Echo.git
cd Echo
npm run setup
```

Open `chrome://extensions`, enable **Developer mode**, **Load unpacked**, select `extension/dist`.

By default the extension uses our hosted backend, so no API key is needed. The first request may be slow while it wakes.

**Try it:** set the task to `fix React login bug`, open a gaming video, wait 20 seconds, answer "just one video".

<details>
<summary><b>Run the backend locally</b></summary>

1. Put `SARVAM_API_KEY` in `server/.env`.
2. Put `VITE_API_BASE_URL=http://127.0.0.1:8787` in `extension/.env`.
3. Run `npm run build`, reload the extension, then run `npm run dev`.

Checks: `npm test` · `npm run typecheck` · `npm run build`

Eval (server running): `npm --prefix eval install && npm --prefix eval run eval`

</details>

## Privacy and safety

- **Tab checks send** your task, hostname, page title, YouTube channel and a short visible-text snippet with emails, tokens and long numbers redacted. No full URLs, forms or keystrokes.
- **Pages with password or card fields** send no snippet.
- **Sensitive sites** (banking, health, mail, government and more) and incognito tabs are never checked or closed.
- **Apps send** the foreground app's name and identifier; Windows may add the window title.
- **Voice and excuses** go through the backend to Sarvam. Cloning needs consent, and you can delete the voice.
- **Limits:** 4 calls per session, at least 3 minutes apart. If tab checking fails, the tab stays open.

## Limitations

Echo is self-accountability, not enforcement: you can turn it off. Excuse judging is subjective and can be wrong.

[MIT License](LICENSE)