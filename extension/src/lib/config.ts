const DEFAULT_API_BASE_URL = "https://backend-echo-2z00.onrender.com";

function getApiBaseUrl(): string {
  const envUrl =
    typeof import.meta !== "undefined" && import.meta.env
      ? import.meta.env.VITE_API_BASE_URL
      : undefined;
  const raw = typeof envUrl === "string" && envUrl.trim() ? envUrl.trim() : DEFAULT_API_BASE_URL;
  return raw.replace(/\/+$/, "");
}

export const CONFIG = {
  apiBaseUrl: getApiBaseUrl(),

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
  setupMaxSec: 35, // Discard recording if user takes too long to finish reading
  setupWarnSec: 25,
  setupFinishTailMs: 650, // Short tail after final word so the last syllable isn't clipped
  setupAutoCloseMs: 900, // Brief confirmation pause before closing setup tab on save
  setupWavSampleRate: 24_000,

  // Default allowlist (hosts that are never classified, counted as drift, or closed).
  // Government, military, and .bank/.fin/.nhs TLDs plus sensitive subdomains (netbanking,
  // checkout, sso, login, etc.) are also matched dynamically in drift.ts.
  defaultAllowlist: [
    // Dev & local docs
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
    "mail.icloud.com",
    "fastmail.com",
    "tuta.com",
    "tutanota.com",
    // Identity, Auth, SSO & Password Managers
    "accounts.google.com",
    "myaccount.google.com",
    "login.microsoftonline.com",
    "account.microsoft.com",
    "appleid.apple.com",
    "account.apple.com",
    "account.proton.me",
    "pass.proton.me",
    "bitwarden.com",
    "1password.com",
    "dashlane.com",
    "lastpass.com",
    "keepersecurity.com",
    "nordpass.com",
    "okta.com",
    "auth0.com",
    "duosecurity.com",
    // Indian banking, regulators & net-banking (legacy + RBI .bank.in domains)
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
    "rbi.org.in",
    "npci.org.in",
    "yesbank.in",
    "indusind.com",
    "idfcfirstbank.com",
    "federalbank.co.in",
    "unionbankofindia.co.in",
    "canarabank.com",
    "bankofindia.co.in",
    "indianbank.in",
    "centralbankofindia.co.in",
    "iob.in",
    "ucobank.com",
    "bandhanbank.com",
    "rblbank.com",
    "idbibank.in",
    "hsbc.co.in",
    "sc.com",
    "dbs.com",
    // Payments, brokerage, tax & insurance
    "paytm.com",
    "phonepe.com",
    "razorpay.com",
    "billdesk.com",
    "payu.in",
    "ccavenue.com",
    "cashfree.com",
    "paypal.com",
    "stripe.com",
    "wise.com",
    "pay.google.com",
    "zerodha.com",
    "groww.in",
    "upstox.com",
    "angelone.in",
    "camsonline.com",
    "kfintech.com",
    "nsdl.co.in",
    "cdslindia.com",
    "licindia.in",
    "policybazaar.com",
    "cleartax.in",
    "irctc.co.in",
    // Major global banks & brokerages
    "chase.com",
    "bankofamerica.com",
    "wellsfargo.com",
    "citi.com",
    "citibank.com",
    "capitalone.com",
    "discover.com",
    "americanexpress.com",
    "usbank.com",
    "pnc.com",
    "schwab.com",
    "fidelity.com",
    "vanguard.com",
    "barclays.co.uk",
    "lloydsbank.com",
    "natwest.com",
    "hsbc.com",
    "hsbc.co.uk",
    "santander.co.uk",
    "monzo.com",
    "starlingbank.com",
    "revolut.com",
    "td.com",
    "rbc.com",
    "scotiabank.com",
    "bmo.com",
    "cibc.com",
    "commbank.com.au",
    "anz.com",
    "westpac.com.au",
    "nab.com.au",
    "ubs.com",
    "deutsche-bank.de",
    "ing.com",
    "bnpparibas.com",
    // Intergovernmental & health portals
    "europa.eu",
    "who.int",
    "un.org",
    "nhs.uk",
    "mychart.com",
  ],

  // Request timeouts (ms)
  timeouts: {
    classify: 6000,
    opening: 22_000,
    judge: 45_000,
    voice: 45_000,
    health: 55_000,
    auth: 45_000,
    sync: 15_000,
  },

  // Alarm names
  alarms: {
    sessionEnd: "echo:session-end",
    dwellRecheck: "echo:dwell-recheck",
    breakEnd: "echo:break-end",
    ringTimeout: "echo:ring-timeout",
    answerTimeout: "echo:answer-timeout",
    rejectClose: "echo:reject-close",
    graceEnd: "echo:grace-end",
    cooldownEnd: "echo:cooldown-end",
    syncPoll: "echo:sync-poll",
  },
} as const;
