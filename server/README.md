# Echo Backend (`server/`)

Express + TypeScript backend powering all three Echo clients:
- **Android Flutter app** (`app/`) — sends `granularity: "application"`
- **Windows Flutter desktop app** (`app/`) — sends `granularity: "application"` with optional sanitized `windowTitle` (and `tab` via Chrome bridge)
- **Chrome MV3 extension** (`extension/`) — omits `granularity` for tab-level classification and sends `tab.dom` / `recentReplies`

Keeps `SARVAM_API_KEY` and Supabase/Postgres credentials strictly server-side.

## Quick start

```bash
npm install
cp .env.example .env
# Edit .env and add SARVAM_API_KEY (never commit .env)
npm run dev
```

Default bind: `http://127.0.0.1:8787` (check `GET /api/health`).

## Scripts

```bash
npm run typecheck    # tsc --noEmit
npm run build        # tsc -p tsconfig.json -> dist/
npm start            # node dist/index.js
npm test             # tsx --test tests/reliability.test.ts tests/sync.test.ts
npm run smoke:voice  # live voice smoke script
```

## Endpoints

- `GET /api/health` — returns `{ ok, sarvamConfigured, authConfigured, syncConfigured, capabilities }`
- `POST /api/auth/signup`, `POST /api/auth/login`, `POST /api/auth/refresh`, `GET /api/auth/me`, `POST /api/auth/logout` — Supabase Auth proxy (503 when unconfigured)
- `GET /api/sync/state`, `PUT /api/sync/settings`, `PUT /api/sync/session`, `GET|POST|DELETE /api/sync/recaps` — cross-device sync backed by Postgres (503 when unconfigured)
- `GET /api/voice/defaults`
- `POST /api/voice/preview`
- `POST /api/voice` (multipart, requires `consent: "true"` and valid audio magic bytes)
- `DELETE /api/voice/:id`
- `POST /api/classify` (supports `granularity`, `tab.windowTitle`, `tab.dom`, and Stage-2 Token Factory verification)
- `POST /api/opening` (supports `recentReplies` dedupe and falls back to Bulbul v3 with `fallbackVoice: true` if a clone fails)
- `POST /api/judge` (multipart, Stage-2 Token Factory excuse analysis, `recentReplies` dedupe, `fallback: true` on STT/Prism outage accept, independent repeat detection, dynamic STT `detectedLanguage` adaptation, `.wav` MIME inference)

## Environment variables

| Variable | Default | Purpose |
|---|---|---|
| `SARVAM_API_KEY` | *(required)* | Server-side Sarvam API key (keep only in `.env`) |
| `HOST` | `127.0.0.1` | Bind host |
| `PORT` | `8787` | Listen port |
| `EXTENSION_ORIGIN` | *(unset)* | Optional exact `chrome-extension://<id>` CORS lock |
| `ECHO_API_TOKEN` | *(unset)* | Optional Bearer secret required on `/api/*` (except `/api/health`, `/api/auth/*`, `/api/sync/*`) |
| `TRUST_PROXY` | `false` (`1` when `RENDER=true`) | Trusted reverse-proxy hop count for `X-Forwarded-For` / rate limiting |
| `SARVAM_BASE_URL` | `https://api.sarvam.ai` | Upstream Sarvam base URL |
| `TOKEN_FACTORY_VERIFY_ENABLED` | `true` | Enable Stage-2 Token Factory verification & excuse analysis |
| `TOKEN_FACTORY_VERIFY_MODEL` | `gemma4` | Model used for Stage-2 verification & excuse analysis |
| `SUPABASE_URL` | *(unset)* | Optional Supabase project URL for accounts & sync |
| `SUPABASE_ANON_KEY` | *(unset)* | Optional Supabase anon key for accounts & sync |
| `DATABASE_URL` | *(unset)* | Optional Postgres pooler URI for cross-device sync |
| `DATABASE_SSL_CA` | *(unset)* | Optional PEM CA cert for Postgres TLS |

## Deploy on Render

Includes a [render.yaml](./render.yaml) Blueprint:
- **Build Command:** `npm ci --include=dev && npm run build`
- **Start Command:** `npm start`
- **Health Check Path:** `/api/health`
