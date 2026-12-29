export type LanguageCode =
  | "en-IN"
  | "hi-IN"
  | "hinglish"
  | "bn-IN"
  | "gu-IN"
  | "kn-IN"
  | "ml-IN"
  | "mr-IN"
  | "od-IN"
  | "pa-IN"
  | "ta-IN"
  | "te-IN";

export type PlatformId = "android" | "windows" | "chrome";

export type PlatformInstallStep = {
  id: string;
  title: string;
  code: string;
  copyLabel: string;
  note: string;
};

export type PlatformInfo = {
  id: PlatformId;
  name: string;
  builtWith: string;
  shortDescription: string;
  watches: string;
  onReject: string;
  downloadUrl: string;
  ctaLabel: string;
  requirements: string;
  backendNote: string;
  permissionsNote: string;
  installSteps: readonly PlatformInstallStep[];
  footerLinkLabel?: string;
  footerLinkHref?: string;
};

export const NAV_LINKS = [
  { href: "#platforms", label: "Platforms" },
  { href: "#features", label: "Features" },
  { href: "#demo", label: "Demo" },
  { href: "#voices", label: "Voices" },
  { href: "#tech", label: "Tech" },
] as const;

export const BACKEND_SETUP_STEPS: readonly PlatformInstallStep[] = [
  {
    id: "backend-install",
    title: "Clone and install backend",
    code: "git clone https://github.com/Shriraj888/Echo.git\ncd Echo && npm run setup",
    copyLabel: "backend clone and setup commands",
    note: "Installs dependencies, builds the Chrome extension, and creates server/.env.",
  },
  {
    id: "backend-dev",
    title: "Add your key and start",
    code: "npm run dev",
    copyLabel: "npm run dev command",
    note: "Set SARVAM_API_KEY in server/.env first. Serves on http://127.0.0.1:8787.",
  },
];

export const PLATFORMS: readonly PlatformInfo[] = [
  {
    id: "android",
    name: "Android",
    builtWith: "Flutter + Kotlin",
    shortDescription:
      "Tracks foreground apps on your phone and calls you in your cloned voice when you drift off task.",
    watches:
      "App-level activity only: package name and app display name. Never reads URLs, page titles, screen content, messages, or passwords.",
    onReject:
      "Shows a reminder overlay or notification — never force-closes Android apps.",
    downloadUrl: "",
    ctaLabel: "Coming soon",
    requirements:
      "Requires Flutter 3.47+, Android SDK (API 36), a device or emulator, and an Echo backend with a Sarvam AI API key.",
    backendNote:
      "Mock mode is on by default. In Settings → Echo backend, enter your Echo backend URL (release builds require HTTPS; locally use adb reverse or http://10.0.2.2:8787 on an emulator), toggle Use live Echo backend ON, then tap Save & test connection.",
    permissionsNote:
      "Usage Access (PACKAGE_USAGE_STATS), Notifications (Android 13+), foreground service, optional microphone (in-memory, 29 s cap), optional overlay (falls back to notification).",
    installSteps: [
      {
        id: "android-run",
        title: "Forward backend & run",
        code: "adb -s <device-id> reverse tcp:8787 tcp:8787\nflutter pub get\nflutter run -d <device-id>",
        copyLabel: "Android run commands",
        note: "Run inside the Echo Flutter app (app-echo). Start the backend first with npm run dev for local testing, or skip adb reverse when using an HTTPS backend URL.",
      },
      {
        id: "android-backend",
        title: "Connect Echo backend",
        code: "http://127.0.0.1:8787",
        copyLabel: "local backend URL",
        note: "Open Settings → Echo backend, paste your Echo backend URL (use http://10.0.2.2:8787 on an emulator without adb reverse, or HTTPS on release builds), toggle Use live Echo backend ON, and tap Save & test connection.",
      },
      {
        id: "android-perms",
        title: "Grant permissions",
        code: "Usage Access · Notifications\nOptional: Mic · Overlay",
        copyLabel: "Android permissions summary",
        note: "Enable Usage Access for app-level tracking. Microphone (in-memory, 29 s cap) and overlay are optional; Echo falls back to typed replies and notifications.",
      },
    ],
  },
  {
    id: "windows",
    name: "Windows",
    builtWith: "Flutter + Win32",
    shortDescription:
      "Watches foreground desktop apps, automatically sanitized window titles, and Chrome tabs via a local loopback bridge.",
    watches:
      "Executable name, display name, and automatically sanitized window title (stripped for sensitive apps and private browser windows), plus Chrome tab context through a local bridge on 127.0.0.1:45678.",
    onReject:
      "Shows a reminder modal for desktop apps (never force-closes them); queues a 10 s countdown tab close for Chrome-bridge tabs.",
    downloadUrl: "",
    ctaLabel: "Coming soon",
    requirements:
      "Requires Flutter 3.47+, Visual Studio C++ desktop workload, and an Echo backend with a Sarvam AI API key.",
    backendNote:
      "Mock mode is on by default. In Settings → Echo backend, enter your Echo backend URL (e.g. http://127.0.0.1:8787 when self-hosting), toggle Use live Echo backend ON, then tap Save & test connection.",
    permissionsNote:
      "Uses Win32 SetWinEventHook for foreground apps and optional in-memory Win32 waveIn mic recording (16 kHz mono, 29 s cap) with typed fallback always available. Chrome bridge uses a DPAPI-stored random token and chrome-extension:// origin guard.",
    installSteps: [
      {
        id: "windows-run",
        title: "Fetch deps & run",
        code: "flutter pub get\nflutter run -d windows",
        copyLabel: "Windows run commands",
        note: "Run inside the Echo Flutter app (app-echo) with Visual Studio C++ desktop tools installed. Start the backend separately if self-hosting.",
      },
      {
        id: "windows-backend",
        title: "Connect Echo backend",
        code: "http://127.0.0.1:8787",
        copyLabel: "local backend URL",
        note: "Open Settings → Echo backend, paste your Echo backend URL, toggle Use live Echo backend ON, and tap Save & test connection.",
      },
      {
        id: "windows-bridge",
        title: "Pair Chrome bridge (optional)",
        code: "127.0.0.1:45678",
        copyLabel: "Windows Chrome bridge address",
        note: "Open Settings → Chrome extension bridge to pair a bridge-enabled Chrome companion extension using the DPAPI-protected loopback token. Titles for sensitive apps and private windows are stripped automatically.",
      },
    ],
  },
  {
    id: "chrome",
    name: "Chrome",
    builtWith: "Manifest V3 extension",
    shortDescription:
      "Scores active browser tabs against your task and calls you in the Chrome side panel when a tab drifts.",
    watches:
      "Task, hostname, page title, YouTube channel, and a capped visible DOM snippet (heading, meta description, excerpt ≤360 chars) — never full DOM, full URLs, forms, passwords, or keystrokes. Incognito and allowlisted domains are excluded.",
    onReject:
      "Runs a visible 10 s countdown before closing the tab. API errors fail open and never close a tab.",
    downloadUrl: "#setup",
    ctaLabel: "Install for Chrome",
    requirements:
      "Requires Node.js 20+, Google Chrome, and a Sarvam AI API key.",
    backendNote:
      "Connects to the local Express backend on http://127.0.0.1:8787. Set SARVAM_API_KEY in server/.env and optionally pin EXTENSION_ORIGIN to restrict CORS.",
    permissionsNote:
      "Permissions: tabs, storage, alarms, sidePanel. Host access limited to http://127.0.0.1:8787/* and http://localhost:8787/*.",
    installSteps: [
      {
        id: "chrome-install",
        title: "Clone and install",
        code: "git clone https://github.com/Shriraj888/Echo.git\ncd Echo && npm run setup",
        copyLabel: "clone and setup commands",
        note: "Installs dependencies, builds the extension, and creates server/.env.",
      },
      {
        id: "chrome-dev",
        title: "Add your key and start",
        code: "npm run dev",
        copyLabel: "npm run dev command",
        note: "Set SARVAM_API_KEY in server/.env first. Serves on http://127.0.0.1:8787.",
      },
      {
        id: "chrome-load",
        title: "Load the extension",
        code: "chrome://extensions/dist",
        copyLabel: "chrome://extensions URL",
        note: "Turn on Developer mode, choose Load unpacked, and select extension/dist.",
      },
    ],
    footerLinkLabel: "Read the full guide on GitHub",
    footerLinkHref: "https://github.com/Shriraj888/Echo#quick-start",
  },
];

export const DEMO_VIDEO = {
  id: "3kGeJJyBF8A",
  url: "https://youtu.be/3kGeJJyBF8A",
  title: "Echo — Demo Video",
} as const;

export const HERO_LINKS = {
  repo: "https://github.com/Shriraj888/Echo",
  demoVideo: DEMO_VIDEO.url,
} as const;

export const SARVAM_MODELS = [
  { name: "Voice Cloning", model: "Instant clone", role: "Speaks as future you from one consented recording." },
  { name: "Bulbul v3", model: "bulbul:v3", role: "8 default voices and automatic fallback if a clone fails." },
  { name: "Sarvam Prism", model: "sarvam-prism", role: "Fast Stage-1 drift scoring (Token Factory), excuse quality, and repeats." },
  { name: "Gemma 4", model: "gemma4", role: "Token Factory Stage-2 verifier on borderline tabs using a bounded DOM snippet." },
  { name: "Saaras v4", model: "saaras:v4", role: "Transcribes spoken excuses in code-mix mode." },
  { name: "Sarvam 105B", model: "sarvam-105b-conversations", role: "Writes openings, one follow-up, and verdicts (Token Factory)." },
] as const;

export const EVAL_HIGHLIGHTS = {
  tabs: { score: "41/42", label: "Chrome tab classification", detail: "83 ms avg · 0 false drifts" },
  excuses: { score: "19/34", label: "Excuse verdict (tab eval)", detail: "75 ms avg · 2/2 repeats · 4/4 round-2" },
  date: "2026-12-27",
  note: "Evaluated on Chrome tab & excuse datasets (eval/tabs.json, eval/excuses.json). 14 of 15 excuse misses asked a follow-up instead of deciding immediately (3 accept, 11 reject). Round-1 judging is intentionally cautious and is the next tuning target.",
} as const;

export type MomentCard = {
  id: string;
  tag: string;
  tone: "sea" | "sky" | "coral";
  host: string;
  title: string;
  quote: string;
  metric: string;
  metricLabel: string;
};

export const MOMENT_CARDS: MomentCard[] = [
  {
    id: "tutorial",
    tag: "On task",
    tone: "sea",
    host: "youtube.com",
    title: "useEffect Loop Explained",
    quote: "Same site as entertainment — still passes when it fits your task.",
    metric: "14%",
    metricLabel: "drift score",
  },
  {
    id: "dwell",
    tag: "Dwell trigger",
    tone: "coral",
    host: "youtube.com",
    title: "GTA 6 Edit 4K 60fps",
    quote: "Crosses 0.65 drift threshold. Starts a 20 s dwell timer before ringing.",
    metric: "20s",
    metricLabel: "grace dwell",
  },
  {
    id: "hinglish",
    tag: "Hinglish mode",
    tone: "sky",
    host: "saaras:v4",
    title: "Natural code-mix reply",
    quote: "“अरे फिर से मैं... honestly बताओ, इसका task से क्या connection है?”",
    metric: "12",
    metricLabel: "language modes",
  },
  {
    id: "repeat",
    tag: "Repeat caught",
    tone: "coral",
    host: "sarvam-prism",
    title: "Memory across session",
    quote: "Reuse “just one video” later and future you calls it out right away.",
    metric: "2/2",
    metricLabel: "eval repeats",
  },
  {
    id: "accepted",
    tag: "Granted",
    tone: "sea",
    host: "react.dev",
    title: "Specific reason wins",
    quote: "Tie the app or tab to a concrete step and Echo buys five quiet minutes.",
    metric: "5 min",
    metricLabel: "grace window",
  },
  {
    id: "recap",
    tag: "Session end",
    tone: "sky",
    host: "Echo Recap",
    title: "Clean sweep finish",
    quote: "Every session closes with focus score, drift time, and call verdicts.",
    metric: "100%",
    metricLabel: "untouched",
  },
];

export const LANGUAGE_DETAILS: Array<{
  code: LanguageCode;
  label: string;
  nativeLabel: string;
}> = [
  { code: "en-IN", label: "English", nativeLabel: "English" },
  { code: "hinglish", label: "Hinglish", nativeLabel: "Hinglish" },
  { code: "hi-IN", label: "Hindi", nativeLabel: "हिन्दी" },
  { code: "bn-IN", label: "Bengali", nativeLabel: "বাংলা" },
  { code: "gu-IN", label: "Gujarati", nativeLabel: "ગુજરાતી" },
  { code: "kn-IN", label: "Kannada", nativeLabel: "ಕನ್ನಡ" },
  { code: "ml-IN", label: "Malayalam", nativeLabel: "മലയാളം" },
  { code: "mr-IN", label: "Marathi", nativeLabel: "मराठी" },
  { code: "od-IN", label: "Odia", nativeLabel: "ଓଡ଼ିଆ" },
  { code: "pa-IN", label: "Punjabi", nativeLabel: "ਪੰਜਾਬੀ" },
  { code: "ta-IN", label: "Tamil", nativeLabel: "தமிழ்" },
  { code: "te-IN", label: "Telugu", nativeLabel: "తెలుగు" },
];

export const FSM_META = {
  chromeSummary: "10 Chrome states · 14 native",
  nativeNote:
    "Chrome MV3 uses the 10 states below. Android and Windows Flutter apps extend this to 14 states (adding PREPARING, INTERRUPTED, COMPLETED, and STOPPED).",
} as const;

export const FSM_STATES = [
  { id: "IDLE", desc: "Waiting in the Chrome side panel until a session starts.", next: ["WATCHING"] },
  { id: "WATCHING", desc: "Tracks active tab switches & YouTube SPAs with 1.5s debounce.", next: ["SUSPECT", "PAUSED"] },
  { id: "SUSPECT", desc: "20s dwell timer runs after pDrift ≥ 0.65.", next: ["RINGING", "WATCHING"] },
  { id: "RINGING", desc: "Call popup opens (30s timeout); declining counts as reject.", next: ["LISTENING", "CLOSING"] },
  { id: "LISTENING", desc: "Captures up to 29s of spoken defense or typed excuse.", next: ["JUDGING"] },
  { id: "JUDGING", desc: "Saaras v4 transcribes; Prism scores quality & repeats.", next: ["GRACE", "PROBING", "CLOSING"] },
  { id: "GRACE", desc: "5 min host grace before re-checking.", next: ["WATCHING"] },
  { id: "PROBING", desc: "One follow-up question from 105B, then round 2.", next: ["LISTENING"] },
  { id: "CLOSING", desc: "Visible 10s countdown, then closes the Chrome tab.", next: ["WATCHING"] },
  { id: "PAUSED", desc: "One optional 5 min break per session.", next: ["WATCHING"] },
] as const;

export const API_ROUTES = [
  { method: "GET", path: "/api/health", purpose: "Server & Sarvam key status" },
  { method: "GET", path: "/api/voice/defaults", purpose: "List 8 Bulbul v3 voices" },
  { method: "POST", path: "/api/voice/preview", purpose: "Preview a default voice" },
  { method: "POST", path: "/api/voice", purpose: "Clone a voice (consent=true)" },
  { method: "DELETE", path: "/api/voice/:id", purpose: "Delete a cloned voice" },
  { method: "POST", path: "/api/classify", purpose: "Classify activity context via Prism" },
  { method: "POST", path: "/api/opening", purpose: "Generate & speak opening line" },
  { method: "POST", path: "/api/judge", purpose: "Transcribe, judge & reply" },
] as const;

export const DECISION_THRESHOLDS = [
  { key: "driftTrigger", value: 0.65 },
  { key: "solidAccept", value: 0.60 },
  { key: "weakReject", value: 0.60 },
  { key: "repeatedReject", value: 0.70 },
] as const;

export const GUARDRAILS = [
  { title: "Local key isolation", desc: "SARVAM_API_KEY stays in server/.env (or your configured backend) — never in clients." },
  { title: "Chrome bounded snippet", desc: "Extension sends task, hostname, page title, YouTube channel, and a capped visible DOM snippet (≤360-char excerpt, redacted) — never full DOM, URLs, forms, or keystrokes." },
  { title: "Native app privacy", desc: "Android sends package & app name only. Windows sends exe name, sanitized title (sensitive apps & private windows stripped), and Chrome-bridge tabs." },
  { title: "Zero audio & fail-open", desc: "In-memory audio only (10 MB server cap; 29 s mic cap). Max 4 calls/session; errors fail open without closing tabs, and native apps never force-close apps." },
] as const;

export const PIPELINE_NODES = [
  { label: "Clients", sub: "Android · Windows · Chrome" },
  { label: "Context", sub: "app · title · tab" },
  { label: "Session FSM", sub: "14-state · 10-state" },
  { label: "Express :8787", sub: "Zod · Multer" },
  { label: "Sarvam AI", sub: "Token Factory + Speech" },
] as const;

export const ENV_VARS = [
  { name: "SARVAM_API_KEY", defaultVal: "required", desc: "Sarvam subscription key" },
  { name: "HOST", defaultVal: "127.0.0.1", desc: "Bind address" },
  { name: "PORT", defaultVal: "8787", desc: "Local backend port" },
  { name: "EXTENSION_ORIGIN", defaultVal: "optional", desc: "Restrict CORS to Chrome extension ID (native apps send no Origin)" },
  { name: "SARVAM_BASE_URL", defaultVal: "https://api.sarvam.ai", desc: "Sarvam API base URL" },
  { name: "TOKEN_FACTORY_VERIFY_ENABLED", defaultVal: "true", desc: "Enable Stage-2 Token Factory verification for borderline tabs" },
  { name: "TOKEN_FACTORY_VERIFY_MODEL", defaultVal: "gemma4", desc: "Token Factory model for Stage-2 tab drift verification" },
] as const;
