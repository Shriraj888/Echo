export const CONFIG = {
  apiBaseUrl: "http://localhost:8787",

  // Timing rules (ms)
  debounceMs: 1500,
  dwellMs: 20_000,
  ringTimeoutMs: 30_000,
  answerTimeoutMs: 90_000,
  cooldownMs: 3 * 60_000, // 1 call per 3 minutes
  maxCallsPerSession: 4,
  graceMs: 5 * 60_000, // 5 min grace on accept
  breakMs: 5 * 60_000, // 5 min break pause (once per session)
  rejectCountdownSec: 10,
  acceptAutoCloseMs: 2000,
  maxRecordSec: 29,
  backoffOn429Ms: 30_000,

  // Session duration limits (minutes)
  sessionMinMinutes: 1,
  sessionMaxMinutes: 180,
  sessionPresetMinutes: [25, 50, 90] as const,

  // Voice setup recording guidelines
  setupMinSec: 8,
  setupIdealSec: 15,
  setupMaxSec: 35, // Discard recording if user takes too long to finish reading
  setupWarnSec: 25,
  setupFinishTailMs: 650, // Short tail after final word so the last syllable isn't clipped
  setupWavSampleRate: 24_000,

  // Default allowlist (hosts that are never classified)
  defaultAllowlist: [
    "github.com",
    "stackoverflow.com",
    "developer.mozilla.org",
    "localhost",
    "127.0.0.1",
    // Webmail
    "mail.google.com",
    "outlook.live.com",
    "outlook.office.com",
    "outlook.office365.com",
    "mail.yahoo.com",
    "mail.proton.me",
    "mail.zoho.com",
    // Indian banking & net-banking (legacy + RBI .bank.in domains)
    "onlinesbi.sbi",
    "sbi.bank.in",
    "hdfcbank.com",
    "hdfc.bank.in",
    "icicibank.com",
    "icici.bank.in",
    "axisbank.com",
    "axis.bank.in",
    "kotak.com",
    "kotak.bank.in",
    "pnbindia.in",
    "pnb.bank.in",
    "bankofbaroda.in",
    "bankofbaroda.bank.in",
    "bobibanking.com",
  ],

  // Request timeouts (ms)
  timeouts: {
    classify: 3500,
    opening: 22_000,
    judge: 45_000,
    voice: 30_000,
    health: 2500,
  },

  // Alarm names
  alarms: {
    sessionEnd: "alibi:session-end",
    dwellRecheck: "alibi:dwell-recheck",
    breakEnd: "alibi:break-end",
    ringTimeout: "alibi:ring-timeout",
    answerTimeout: "alibi:answer-timeout",
    graceEnd: "alibi:grace-end",
    cooldownEnd: "alibi:cooldown-end",
  },
} as const;
