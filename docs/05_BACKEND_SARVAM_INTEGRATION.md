# 05 — Backend and Sarvam Integration

## 1. Goal

Reuse the current Echo Express backend and its Sarvam integration. Flutter should be a client of Echo's backend, not a second implementation of the Sarvam workflow.

This keeps the Sarvam API key off Android/Windows clients and allows the existing extension and new Flutter app to share one AI service boundary.

## 2. Current backend baseline from repository README

The existing public README describes a Node.js 20+ / Express 5 / TypeScript backend with Sarvam-specific modules and these route groups:

| Method | Route | Documented purpose |
|---|---|---|
| GET | `/api/health` | Backend health and Sarvam key configuration status |
| GET | `/api/voice/defaults` | Curated default Bulbul voices |
| POST | `/api/voice/preview` | Preview a selected default voice |
| POST | `/api/voice` | Create a voice clone from multipart audio with explicit consent |
| DELETE | `/api/voice/:id` | Delete a cloned voice |
| POST | `/api/classify` | Classify task against current browser tab context |
| POST | `/api/opening` | Generate a contextual opening line and audio |
| POST | `/api/judge` | Transcribe/evaluate an excuse and generate a response |

The README documents the following Sarvam roles:

| Sarvam capability | Role |
|---|---|
| Instant Voice Cloning | Create/delete the user's cloned voice |
| Bulbul v3 | Text-to-speech for default or cloned voice output as configured |
| Sarvam Prism | Activity classification and excuse judgement/repeat detection |
| Saaras v4 | Speech-to-text for spoken excuses |
| Sarvam 105B Conversations | Generate opening lines, follow-up questions, and contextual replies |

**Important:** These are documented route summaries. Before writing the Flutter API client, inspect the current backend route files and Zod schemas to confirm exact field names, multipart names, status codes, response bodies, and error formats. Do not assume this documentation replaces source-level schema verification.

## 3. Backend responsibilities

The server should:

- Validate every request using shared schemas.
- Authenticate/authorise clients if the product introduces accounts or remote deployment.
- Keep `SARVAM_API_KEY` in server-side environment configuration only.
- Call Sarvam APIs and normalise provider responses.
- Return stable Echo-level response contracts to clients.
- Apply request size limits, timeouts, and rate limits.
- Redact secrets and avoid logging raw audio/transcripts unless explicitly justified.
- Fail safely when a provider is unavailable or rate limited.

The Flutter app should:

- Submit typed JSON/multipart requests to Echo endpoints.
- Handle loading, timeout, retry, and offline states.
- Validate response payloads.
- Never embed Sarvam credentials or call the provider directly with a secret key.

## 4. Cross-platform activity contract

The current documented `/api/classify` input is browser-oriented: `{ task, tab: { host, title, channel? } }`.

The new Android client produces application-level activity. The backend must evolve without breaking the existing extension.

Recommended compatibility approach:

```json
{
  "task": "Study React Native",
  "activity": {
    "platform": "android",
    "kind": "application",
    "identifier": "com.google.android.youtube",
    "displayName": "YouTube",
    "title": null,
    "channel": null,
    "source": "usage_stats",
    "granularity": "application",
    "observedAt": "2026-12-26T10:00:00.000Z"
  }
}
```

For backward compatibility, the backend can temporarily accept both:

- Legacy `tab` payload from the current extension.
- New `activity` payload from Flutter.

An adapter on the server can map legacy tab inputs into the internal activity schema. Alternatively, create a new versioned endpoint such as `/api/v2/classify` and keep `/api/classify` unchanged until the extension migrates. Choose one path and document it before coding.

### Classifier requirements

The internal classification output should remain stable:

- `on_task`
- `unsure`
- `drifting`

It should also return confidence/probability fields only if they are available and stable in the current model response contract.

The prompt/rubric must understand evidence granularity:

- A browser tab title and hostname provide one kind of evidence.
- An Android package name and display name provide less detail.
- The classifier must not invent the content of the app currently on screen.
- Broad apps such as YouTube, Chrome, Instagram, or a browser should frequently produce `unsure` when task relevance cannot be inferred.

## 5. Opening endpoint

The opening-generation request should include:

- Current task.
- Normalized activity summary.
- Interaction/call number.
- Selected language.
- Voice source and voice identifier/default speaker.
- A bounded conversation/session summary.

Do not send full application content or private page text. The opening response should provide both display text and a playable audio reference or audio payload, with a consistent response contract for Flutter and the extension.

## 6. Excuse judgement endpoint

The judge flow should support:

- Uploaded audio, or typed excuse.
- Task and normalized activity context.
- Language mode.
- Interaction ID and round number.
- Relevant bounded session history.
- Optional first excuse and probe question for round two.
- Selected voice configuration for spoken response.

The response should be a stable typed object with:

```json
{
  "verdict": "accept",
  "replyText": "That is relevant to your task. Continue.",
  "audio": null,
  "graceSeconds": 300,
  "repeatDetected": false
}
```

This is an illustrative target shape, not a statement of the current API response. Finalise response fields after inspecting `server/src/routes/judge.ts`, `server/src/schemas.ts`, and the service implementation.

## 7. Voice lifecycle

- Voice clone creation requires explicit consent.
- The client should show the consent copy before upload.
- The server validates the consent field; client-only consent is insufficient.
- Keep only the provider voice ID and minimum metadata needed by the user profile.
- Provide a reliable delete action and confirm the result.
- Offer a default voice if cloning is skipped or unavailable.
- Do not start recording without a visible recording state and user action.

## 8. Error contract

The backend should provide machine-readable errors. Recommended categories:

- `VALIDATION_ERROR`
- `UNAUTHENTICATED` / `FORBIDDEN` (if auth is introduced)
- `VOICE_NOT_FOUND`
- `CONSENT_REQUIRED`
- `RATE_LIMITED`
- `PROVIDER_UNAVAILABLE`
- `PROVIDER_TIMEOUT`
- `TRANSCRIPTION_FAILED`
- `CLASSIFICATION_UNAVAILABLE`
- `INTERNAL_ERROR`

Include a safe message and optional retry hint. Never expose provider API keys, raw stack traces, or internal request headers to a client.

## 9. Network configuration

The current README documents a local default of `127.0.0.1:8787` for hackathon development. This is not a usable remote endpoint for a physical Android phone: the phone's `localhost` refers to the phone itself, not the development computer.

Development options:

- Android emulator: use the emulator's host-machine alias when connecting to a server running on the development computer, and configure Android cleartext/network policy appropriately for local development.
- Physical device: use a reachable LAN address or a secure tunnel for development, with firewall and authentication considerations.
- Release: use HTTPS and an appropriately secured deployment.

Never ship a production app with a hard-coded developer machine IP or an HTTP-only public API. Do not enable broad cleartext traffic in release builds without a specific, reviewed need.

## 10. Evaluation changes

Keep the current `eval/tabs.json` and `eval/excuses.json` baselines. Add separate activity cases, for example:

- Task: learn React Native; app: IDE → likely on-task.
- Task: study a chapter; app: video platform → unsure without video context.
- Task: write a report; app: game → likely drifting.
- Task: contact a teammate; app: messaging app → potentially on-task.
- Task: attend an online class; app: browser/meeting app → likely on-task where evidence supports it.

Measure false-positive rates separately by evidence granularity. An app-level classifier should be held to a more conservative intervention threshold than a detailed tab-level classifier until sufficient evidence is available.
