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

export const NAV_LINKS = [
  { href: "#features", label: "Features" },
  { href: "#demo", label: "Demo" },
  { href: "#voices", label: "Voices" },
  { href: "#tech", label: "Tech" },
  { href: "#setup", label: "Setup" },
] as const;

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
  { name: "Sarvam Prism", model: "sarvam-prism", role: "Scores tab drift, excuse quality, and repeated claims." },
  { name: "Saaras v4", model: "saaras:v4", role: "Transcribes spoken excuses in code-mix mode." },
  { name: "Sarvam 105B", model: "sarvam-105b-conversations", role: "Writes openings, one follow-up, and verdicts." },
] as const;

export const EVAL_HIGHLIGHTS = {
  tabs: { score: "41/42", label: "Tab classification", detail: "83 ms avg · 0 false drifts" },
  excuses: { score: "19/34", label: "Excuse verdict", detail: "75 ms avg · 2/2 repeats · 4/4 round-2" },
  date: "2026-12-27",
  note: "14 of 15 excuse misses asked a follow-up instead of deciding immediately (3 accept, 11 reject). Round-1 judging is intentionally cautious and is the next tuning target.",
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
    quote: "“अरे फिर से मैं... honestly बताओ, इस tab का task से क्या connection है?”",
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
    quote: "Tie the tab to a concrete step and Echo buys five quiet minutes.",
    metric: "5 min",
    metricLabel: "host grace",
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

export const FSM_STATES = [
  { id: "IDLE", desc: "Waiting in the side panel until a session starts.", next: ["WATCHING"] },
  { id: "WATCHING", desc: "Tracks active tab switches & YouTube SPAs with 1.5s debounce.", next: ["SUSPECT", "PAUSED"] },
  { id: "SUSPECT", desc: "20s dwell timer runs after pDrift ≥ 0.65.", next: ["RINGING", "WATCHING"] },
  { id: "RINGING", desc: "Call popup opens (30s timeout); declining counts as reject.", next: ["LISTENING", "CLOSING"] },
  { id: "LISTENING", desc: "Captures up to 29s of spoken defense or typed excuse.", next: ["JUDGING"] },
  { id: "JUDGING", desc: "Saaras v4 transcribes; Prism scores quality & repeats.", next: ["GRACE", "PROBING", "CLOSING"] },
  { id: "GRACE", desc: "5 min host grace before re-checking.", next: ["WATCHING"] },
  { id: "PROBING", desc: "One follow-up question from 105B, then round 2.", next: ["LISTENING"] },
  { id: "CLOSING", desc: "Visible 10s countdown, then closes the tab.", next: ["WATCHING"] },
  { id: "PAUSED", desc: "One optional 5 min break per session.", next: ["WATCHING"] },
] as const;

export const API_ROUTES = [
  { method: "GET", path: "/api/health", purpose: "Server & Sarvam key status" },
  { method: "GET", path: "/api/voice/defaults", purpose: "List 8 Bulbul v3 voices" },
  { method: "POST", path: "/api/voice/preview", purpose: "Preview a default voice" },
  { method: "POST", path: "/api/voice", purpose: "Clone a voice (consent=true)" },
  { method: "DELETE", path: "/api/voice/:id", purpose: "Delete a cloned voice" },
  { method: "POST", path: "/api/classify", purpose: "Classify active tab via Prism" },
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
  { title: "Local key isolation", desc: "SARVAM_API_KEY stays strictly in server/.env." },
  { title: "Metadata only", desc: "Sends task, host, title, and channel — never URLs or text." },
  { title: "Zero audio stored", desc: "In-memory 10 MB buffer; nothing written to disk." },
  { title: "Fail-open & capped", desc: "Max 4 calls/session. API errors never close a tab." },
] as const;

export const PIPELINE_NODES = [
  { label: "Active tab", sub: "host · title" },
  { label: "Content script", sub: "1.5 s debounce" },
  { label: "MV3 worker", sub: "10-state FSM" },
  { label: "Express :8787", sub: "Zod · Multer" },
  { label: "Sarvam AI", sub: "5 models" },
] as const;

export const QUICKSTART_STEPS = [
  {
    step: 1,
    title: "Install & configure",
    code: "git clone https://github.com/Shriraj888/Echo.git\ncd Echo && npm run setup",
  },
  {
    step: 2,
    title: "Add key & start server",
    code: "# add SARVAM_API_KEY in server/.env\nnpm run dev",
  },
  {
    step: 3,
    title: "Load Chrome extension",
    code: "chrome://extensions → Developer mode\nLoad unpacked → extension/dist",
  },
] as const;

export const ENV_VARS = [
  { name: "SARVAM_API_KEY", defaultVal: "required", desc: "Sarvam subscription key" },
  { name: "HOST", defaultVal: "127.0.0.1", desc: "Bind address" },
  { name: "PORT", defaultVal: "8787", desc: "Local backend port" },
  { name: "EXTENSION_ORIGIN", defaultVal: "optional", desc: "Restrict CORS to extension ID" },
  { name: "SARVAM_BASE_URL", defaultVal: "https://api.sarvam.ai", desc: "Sarvam API base URL" },
] as const;
