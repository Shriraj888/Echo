const Te = {}, Me = "https://backend-echo-2z00.onrender.com";
function Le() {
  const e = typeof import.meta < "u" && Te ? "https://backend-echo-2z00.onrender.com" : void 0;
  return (typeof e == "string" && e.trim() ? e.trim() : Me).replace(/\/+$/, "");
}
const i = {
  apiBaseUrl: Le(),
  // Timing rules (ms)
  debounceMs: 1500,
  dwellMs: 2e4,
  ringTimeoutMs: 3e4,
  answerTimeoutMs: 9e4,
  cooldownMs: 3 * 6e4,
  // 1 call per 3 minutes
  maxCallsPerSession: 4,
  graceMs: 5 * 6e4,
  // 5 min grace on accept
  breakMs: 5 * 6e4,
  // 5 min break pause (once per session)
  rejectCountdownSec: 10,
  acceptAutoCloseMs: 2e3,
  maxRecordSec: 29,
  backoffOn429Ms: 3e4,
  // Session duration limits (minutes)
  sessionMinMinutes: 1,
  sessionMaxMinutes: 180,
  sessionPresetMinutes: [25, 50, 90],
  // Voice setup recording guidelines
  setupMaxSec: 35,
  // Discard recording if user takes too long to finish reading
  setupWarnSec: 25,
  setupFinishTailMs: 650,
  // Short tail after final word so the last syllable isn't clipped
  setupAutoCloseMs: 900,
  // Brief confirmation pause before closing setup tab on save
  setupWavSampleRate: 24e3,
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
    "mychart.com"
  ],
  // Request timeouts (ms)
  timeouts: {
    classify: 6e3,
    opening: 22e3,
    judge: 45e3,
    voice: 45e3,
    health: 55e3,
    auth: 45e3,
    sync: 15e3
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
    syncPoll: "echo:sync-poll"
  }
}, He = {
  deviceId: "",
  revision: 0,
  settingsRevision: 0,
  serverHasActiveSession: !1
}, xe = {
  profile: {},
  session: null,
  appState: "IDLE",
  suspect: null,
  activeCall: null,
  classifyCache: {},
  backoffUntil: 0,
  lastSummary: null,
  pendingCelebration: !1,
  lastCheck: null,
  auth: null,
  syncMeta: He,
  syncStatus: "local",
  recaps: []
};
function Be() {
  const e = new Uint8Array(8);
  return crypto.getRandomValues(e), `ext-${Array.from(e, (a) => a.toString(16).padStart(2, "0")).join("")}`;
}
async function Y(e) {
  const t = await chrome.storage.local.get(e), a = {};
  for (const s of e)
    a[s] = t[s] !== void 0 ? t[s] : xe[s];
  return a;
}
async function d() {
  return Y([
    "profile",
    "session",
    "appState",
    "suspect",
    "activeCall",
    "classifyCache",
    "backoffUntil",
    "lastSummary",
    "pendingCelebration",
    "lastCheck",
    "auth",
    "syncMeta",
    "syncStatus",
    "recaps"
  ]);
}
const De = 200;
function Pe(e, t = De) {
  if (t <= 0) return {};
  const a = Object.entries(e);
  return a.length <= t ? e : (a.sort((s, n) => n[1].at - s[1].at), Object.fromEntries(a.slice(0, t)));
}
async function _e() {
  return Y([
    "profile",
    "session",
    "appState",
    "suspect",
    "activeCall",
    "backoffUntil",
    "lastSummary",
    "pendingCelebration",
    "lastCheck",
    "auth",
    "syncMeta",
    "syncStatus",
    "recaps"
  ]);
}
async function K() {
  const { syncMeta: e } = await Y(["syncMeta"]);
  if (e.deviceId && e.deviceId.trim())
    return e.deviceId;
  const t = Be();
  return await c({ syncMeta: { ...e, deviceId: t } }), t;
}
async function W() {
  return (await Y(["auth"])).auth;
}
async function ee(e) {
  await c({ auth: e });
}
async function z(e) {
  await c({ syncStatus: e });
}
async function c(e) {
  await chrome.storage.local.set(e);
}
async function te(e) {
  await c({ profile: e });
}
async function Re(e) {
  await c({ appState: e });
}
async function Ge(e) {
  await c({ suspect: e });
}
async function V(e) {
  await c({ activeCall: e });
}
async function Ue(e) {
  await c({ classifyCache: Pe(e) });
}
function Oe(e, t) {
  const a = /* @__PURE__ */ new Set(), s = [], n = (o) => {
    const l = o?.trim();
    if (!l) return;
    const r = l.toLowerCase();
    a.has(r) || (a.add(r), s.push(l.slice(0, 300)));
  };
  for (const o of e)
    n(o.reply);
  if (t)
    for (const o of t)
      n(o);
  return s.slice(-12);
}
class b extends Error {
  status;
  code;
  failureReasons;
  constructor(t, a, s, n) {
    super(t), this.name = "ApiError", this.status = a, this.code = s, this.failureReasons = n;
  }
}
async function P(e, t, a) {
  const s = new AbortController(), n = setTimeout(() => s.abort(), a);
  try {
    return await fetch(e, { ...t, signal: s.signal });
  } finally {
    clearTimeout(n);
  }
}
async function X(e, t) {
  const a = e.status === 401 ? "Session expired — sign in again." : t;
  try {
    const s = await e.json();
    return new b(
      s.error || s.message || a,
      e.status,
      s.code,
      s.failureReasons
    );
  } catch {
    return new b(a, e.status);
  }
}
function fe(e) {
  if (typeof e != "string") return null;
  const t = e.trim();
  return t.length > 0 ? t : null;
}
function je(e) {
  if (!e || typeof e != "object" || Array.isArray(e))
    throw new b("Invalid sync snapshot payload.", 502, "INVALID_SYNC_SNAPSHOT");
  const t = e;
  if (typeof t.revision != "number" || !Number.isFinite(t.revision))
    throw new b("Sync snapshot missing valid revision.", 502, "INVALID_SYNC_SNAPSHOT");
  const a = typeof t.settingsRevision == "number" && Number.isFinite(t.settingsRevision) ? t.settingsRevision : 0, s = {
    revision: t.revision,
    settingsRevision: a,
    unchanged: t.unchanged === !0
  };
  return t.settings !== void 0 && (s.settings = t.settings && typeof t.settings == "object" && !Array.isArray(t.settings) ? t.settings : null), "activeSession" in t && (s.activeSession = t.activeSession && typeof t.activeSession == "object" && !Array.isArray(t.activeSession) ? t.activeSession : null), "activeDeviceId" in t && (s.activeDeviceId = fe(t.activeDeviceId)), "activeCallDeviceId" in t && (s.activeCallDeviceId = fe(t.activeCallDeviceId)), typeof t.updatedAt == "string" && (s.updatedAt = t.updatedAt), typeof t.serverNow == "string" && (s.serverNow = t.serverNow), s;
}
function ke(e) {
  if (!e || typeof e != "object" || Array.isArray(e))
    throw new b("Invalid account response from server.", 502, "INVALID_AUTH_RESPONSE");
  const t = e;
  if (typeof t.id != "string" || typeof t.email != "string" || !t.email.trim())
    throw new b("Account response missing user details.", 502, "INVALID_AUTH_RESPONSE");
  const a = {
    id: t.id,
    email: t.email.trim()
  };
  return typeof t.displayName == "string" && t.displayName.trim() && (a.displayName = t.displayName.trim()), a;
}
function ie(e) {
  if (!e || typeof e != "object" || Array.isArray(e))
    throw new b("Invalid sign-in response from server.", 502, "INVALID_AUTH_RESPONSE");
  const t = e;
  if (typeof t.token != "string" || !t.token.trim())
    throw new b("Sign-in response missing access token.", 502, "INVALID_AUTH_RESPONSE");
  const a = {
    token: t.token,
    user: ke(t.user)
  };
  return typeof t.refreshToken == "string" && t.refreshToken.trim() && (a.refreshToken = t.refreshToken), a;
}
let O = null;
async function $e() {
  return O || (O = (async () => {
    const e = await W();
    if (!e || !e.refreshToken)
      return e && !e.authPaused && (await ee({ ...e, authPaused: !0 }), await z("authPaused")), !1;
    try {
      const t = await P(
        `${i.apiBaseUrl}/api/auth/refresh`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ refreshToken: e.refreshToken })
        },
        i.timeouts.auth
      );
      if (t.status === 400 || t.status === 401) {
        const o = await W();
        return o && o.user.id === e.user.id && (await ee({ ...o, authPaused: !0 }), await z("authPaused")), !1;
      }
      if (t.status === 429 || t.status === 502 || t.status === 503 || !t.ok)
        return await z("offline"), !1;
      const a = ie(await t.json()), s = await W();
      if (!s || s.user.id !== e.user.id)
        return !1;
      const n = {
        token: a.token,
        refreshToken: a.refreshToken ?? s.refreshToken,
        user: a.user,
        authPaused: !1
      };
      return await ee(n), !0;
    } catch {
      return await z("offline"), !1;
    }
  })().finally(() => {
    O = null;
  }), O);
}
async function q(e, t, a = {}) {
  const s = a.timeoutMs ?? i.timeouts.sync, n = a.includeAuth === !0, o = `${i.apiBaseUrl}${e}`, l = (g) => {
    const S = new Headers(t.headers);
    return g ? S.set("Authorization", `Bearer ${g}`) : S.delete("Authorization"), S;
  };
  if (!n)
    return P(o, { ...t, headers: l(void 0) }, s);
  let r = a.tokenOverride;
  if (!r) {
    const g = await W();
    if (!g || g.authPaused)
      throw new b("Session expired — sign in again.", 401, "AUTH_PAUSED");
    r = g.token;
  }
  const u = await P(o, { ...t, headers: l(r) }, s);
  if (u.status !== 401 || a.tokenOverride || !await $e())
    return u;
  const m = await W();
  return !m || m.authPaused ? u : P(o, { ...t, headers: l(m.token) }, s);
}
async function Fe(e) {
  const t = {
    email: e.email.trim(),
    password: e.password
  }, a = e.displayName?.trim();
  a && (t.displayName = a.slice(0, 80));
  const s = await q(
    "/api/auth/signup",
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(t)
    },
    { timeoutMs: i.timeouts.auth, includeAuth: !1 }
  );
  if (s.status === 202) {
    const n = await s.json();
    return {
      needsEmailConfirmation: !0,
      user: ke(n.user),
      message: n.message?.trim() || "Check your email to confirm your account, then sign in here."
    };
  }
  if (!s.ok)
    throw await X(s, "Could not create account");
  return {
    needsEmailConfirmation: !1,
    ...ie(await s.json())
  };
}
async function We(e) {
  const t = await q(
    "/api/auth/login",
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        email: e.email.trim(),
        password: e.password
      })
    },
    { timeoutMs: i.timeouts.auth, includeAuth: !1 }
  );
  if (!t.ok)
    throw await X(t, "Could not sign in");
  return ie(await t.json());
}
async function Je(e) {
  const t = await q(
    "/api/auth/logout",
    { method: "POST" },
    {
      timeoutMs: i.timeouts.auth,
      includeAuth: !!e,
      tokenOverride: e
    }
  );
  if (!t.ok && t.status !== 204 && t.status !== 401)
    throw await X(t, "Could not sign out");
}
async function ze(e = {}) {
  const t = new URLSearchParams();
  typeof e.sinceRev == "number" && Number.isFinite(e.sinceRev) && t.set("sinceRev", String(e.sinceRev)), typeof e.sinceSettingsRev == "number" && Number.isFinite(e.sinceSettingsRev) && t.set("sinceSettingsRev", String(e.sinceSettingsRev));
  const a = t.toString() ? `?${t.toString()}` : "", s = await q(
    `/api/sync/state${a}`,
    { method: "GET" },
    { timeoutMs: i.timeouts.sync, includeAuth: !0 }
  );
  if (!s.ok)
    throw await X(s, "Could not sync account state");
  return je(await s.json());
}
async function Ke(e) {
  try {
    const t = await P(
      `${i.apiBaseUrl}/api/classify`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(e)
      },
      i.timeouts.classify
    );
    return t.status === 429 ? { label: "on_task", pDrift: 0, rateLimited: !0, fallback: !0 } : t.ok ? await t.json() : { label: "on_task", pDrift: 0, fallback: !0 };
  } catch {
    return { label: "on_task", pDrift: 0, fallback: !0 };
  }
}
const he = {
  "en-IN": [
    "Hey... it's you, three hours from now. Wait, is {task} actually done yet?",
    "Okay, me again... honestly, what does this have to do with {task}?"
  ],
  "hi-IN": [
    "अरे... मैं तुम ही हूँ, तीन घंटे बाद से। रुको, {task} पूरा हुआ क्या?",
    "फिर से मैं... सच बताना, इसका {task} से क्या लेना-देना है?"
  ],
  hinglish: [
    "अरे... मैं तुम्हारा future self हूँ, three hours आगे से। Quick check... क्या {task} finish हुआ?",
    "अरे फिर से मैं... honestly बताओ, इस tab का {task} से क्या connection है?"
  ],
  "bn-IN": [
    "এই... আমিই তো, তিন ঘণ্টা পর থেকে বলছি। দাঁড়াও, {task} কি সত্যিই শেষ হয়েছে?",
    "আবার আমি... সত্যি বলো তো, এটার {task}-এর সাথে কী সম্পর্ক?"
  ],
  "gu-IN": [
    "અરે... હું તું જ છું, ત્રણ કલાક પછીથી. ઊભો રહે, {task} પૂરું થયું કે નહીં?",
    "ફરીથી હું... સાચું કહે, આનું {task} સાથે શું લેવાદેવા છે?"
  ],
  "kn-IN": [
    "ಹೇಯ್... ಇದು ನಾನೇ, ಮೂರು ಗಂಟೆ ಮುಂದಿನಿಂದ. ಇರು, {task} ನಿಜವಾಗ್ಲೂ ಮುಗಿದಿದೆಯಾ?",
    "ಮತ್ತೆ ನಾನೇ... ನಿಜ ಹೇಳು, ಇದಕ್ಕೂ {task} ಗೂ ಏನು ಸಂಬಂಧ?"
  ],
  "ml-IN": [
    "ഹേയ്... ഇത് ഞാൻ തന്നെയാണ്, മൂന്ന് മണിക്കൂർ മുന്നിൽ നിന്ന്. നിൽക്കൂ, {task} ശരിക്കും കഴിഞ്ഞോ?",
    "വീണ്ടും ഞാൻ... സത്യം പറയൂ, ഇതിന് {task} ഉമായി എന്താണ് ബന്ധം?"
  ],
  "mr-IN": [
    "अरे... मीच आहे, तीन तासांनंतरचा. थांब, {task} खरंच पूर्ण झालं का?",
    "पुन्हा मीच... खरं सांग, याचा {task} शी काय संबंध आहे?"
  ],
  "od-IN": [
    "ଆରେ... ମୁଁ ତୁମେ ହିଁ, ତିନି ଘଣ୍ଟା ପରେ। ଟିକେ ରୁହ, {task} ସତରେ ସରିଲା କି?",
    "ପୁଣି ମୁଁ... ସତ କହ, ଏହାର {task} ସହିତ କ'ଣ ସମ୍ପର୍କ ଅଛି?"
  ],
  "pa-IN": [
    "ਓਏ... ਮੈਂ ਤੂੰ ਹੀ ਹਾਂ, ਤਿੰਨ ਘੰਟੇ ਅੱਗੇ ਤੋਂ। ਰੁਕ, {task} ਸੱਚੀਂ ਪੂਰਾ ਹੋ ਗਿਆ?",
    "ਫੇਰ ਮੈਂ... ਸੱਚ ਦੱਸ, ਇਹਦਾ {task} ਨਾਲ ਕੀ ਲੈਣਾ-ਦੇਣਾ ਹੈ?"
  ],
  "ta-IN": [
    "ஹேய்... இது நான்தான், மூணு மணி நேரம் கழிச்சு. இரு, {task} நிஜமாவே முடிஞ்சுதா?",
    "மறுபடியும் நான்தான்... உண்மையா சொல்லு, இதுக்கும் {task} க்கும் என்ன சம்பந்தம்?"
  ],
  "te-IN": [
    "హేయ్... ఇది నేనే, మూడు గంటల ముందు నుంచి. ఆగు, {task} నిజంగా అయిపోయిందా?",
    "మళ్ళీ నేనే... నిజం చెప్పు, దీనికి {task} కి ఏంటి సంబంధం?"
  ]
};
async function Ve(e) {
  const t = he[e.language] ?? he["en-IN"], a = (e.callNumber <= 1 ? t[0] : t[1]).replace("{task}", () => e.task), s = Oe(e.history ?? [], e.recentReplies), n = {
    voiceSource: e.voice.source,
    ...e.voice.source === "bulbul" ? { speaker: e.voice.speaker } : { voiceId: e.voice.voiceId },
    language: e.language,
    tab: e.tab,
    task: e.task,
    callNumber: e.callNumber,
    history: e.history,
    recentReplies: s
  };
  try {
    const o = await P(
      `${i.apiBaseUrl}/api/opening`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(n)
      },
      i.timeouts.opening
    );
    return o.status === 429 ? { text: a, audioB64: "", fallback: !0, rateLimited: !0 } : o.ok ? await o.json() : { text: a, audioB64: "", fallback: !0 };
  } catch {
    return { text: a, audioB64: "", fallback: !0 };
  }
}
const Ye = [
  { code: "en-IN", label: "English", nativeLabel: "English", shortLabel: "EN" },
  { code: "hi-IN", label: "Hindi", nativeLabel: "हिन्दी", shortLabel: "HI" },
  { code: "hinglish", label: "Hinglish", nativeLabel: "Hinglish", shortLabel: "HG" },
  { code: "bn-IN", label: "Bengali", nativeLabel: "বাংলা", shortLabel: "BN" },
  { code: "gu-IN", label: "Gujarati", nativeLabel: "ગુજરાતી", shortLabel: "GU" },
  { code: "kn-IN", label: "Kannada", nativeLabel: "ಕನ್ನಡ", shortLabel: "KN" },
  { code: "ml-IN", label: "Malayalam", nativeLabel: "മലയാളം", shortLabel: "ML" },
  { code: "mr-IN", label: "Marathi", nativeLabel: "मराठी", shortLabel: "MR" },
  { code: "od-IN", label: "Odia", nativeLabel: "ଓଡ଼ିଆ", shortLabel: "OD" },
  { code: "pa-IN", label: "Punjabi", nativeLabel: "ਪੰਜਾਬੀ", shortLabel: "PA" },
  { code: "ta-IN", label: "Tamil", nativeLabel: "தமிழ்", shortLabel: "TA" },
  { code: "te-IN", label: "Telugu", nativeLabel: "తెలుగు", shortLabel: "TE" }
];
function Ie(e) {
  return !!(e && Ye.some((t) => t.code === e));
}
function Ce(e) {
  return e ? e.voiceSource === "bulbul" && e.speaker ? {
    source: "bulbul",
    speaker: e.speaker,
    speakerName: e.speakerName
  } : e.voiceId ? { source: "clone", voiceId: e.voiceId } : e.speaker ? {
    source: "bulbul",
    speaker: e.speaker,
    speakerName: e.speakerName
  } : null : null;
}
function oe(e) {
  return Ce(e) !== null;
}
const Xe = [
  "chrome://",
  "chrome-extension://",
  "edge://",
  "about:",
  "devtools://",
  "view-source:",
  "chrome-search://"
];
function le(e) {
  if (!e) return null;
  const t = e.toLowerCase();
  if (Xe.some((a) => t.startsWith(a)))
    return null;
  try {
    const a = new URL(e);
    return a.protocol !== "http:" && a.protocol !== "https:" ? null : a.hostname.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  } catch {
    return null;
  }
}
const qe = /\.(gov|mil)$|(^|\.)(gov|gouv|gob|govt|go|gv|mil|nic|gc)\.[a-z]{2}$/, Qe = /\.(bank|insurance)$|(^|\.)(bank|fin)\.[a-z]{2}$/, Ze = /(^|\.)nhs\.[a-z]{2}$/, et = /* @__PURE__ */ new Set(["europa.eu", "who.int", "un.org"]), tt = /* @__PURE__ */ new Set(["nhs.uk", "mychart.com"]), at = /* @__PURE__ */ new Set([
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
  "tutanota.com"
]), nt = /* @__PURE__ */ new Set([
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
  "duosecurity.com"
]), st = /* @__PURE__ */ new Set([
  "github.com",
  "stackoverflow.com",
  "developer.mozilla.org",
  "localhost",
  "127.0.0.1"
]), it = /^(netbanking|onlinebanking|ebanking|ibank|ibanking|mybank|banking|checkout|payments|billing)\./, ot = /^(sso|oauth|signin|login|auth|2fa|mfa|vault)\./, lt = /^webmail\./;
function j(e, t) {
  for (const a of t)
    if (e === a || e.endsWith(`.${a}`)) return !0;
  return !1;
}
function rt(e) {
  const t = e.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  return t ? qe.test(t) || j(t, et) ? "government" : Ze.test(t) || j(t, tt) ? "health" : Qe.test(t) || it.test(t) ? "banking" : ot.test(t) || j(t, nt) ? "security" : lt.test(t) || j(t, at) ? "email" : !j(t, st) && i.defaultAllowlist.some((a) => t === a || t.endsWith(`.${a}`)) ? "banking" : null : null;
}
function ct(e) {
  return rt(e) !== null;
}
function Q(e) {
  const t = e.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  return t === "[::1]" || t === "::1" || /^127\.\d{1,3}\.\d{1,3}\.\d{1,3}$/.test(t) || ct(t) ? !0 : i.defaultAllowlist.some(
    (a) => t === a || t.endsWith(`.${a}`)
  );
}
function re(e) {
  if (!e || e.id === void 0 || !e.url || e.incognito) return !1;
  const t = le(e.url);
  return !(!t || Q(t));
}
function ut(e) {
  let t = 2166136261;
  for (let a = 0; a < e.length; a++)
    t ^= e.charCodeAt(a), t = Math.imul(t, 16777619);
  return (t >>> 0).toString(36);
}
function dt(e, t) {
  const a = `${t.host}::${t.title}::${e}`.toLowerCase();
  if (!t.dom) return a;
  const n = [
    t.dom.heading ?? "",
    t.dom.description ?? "",
    t.dom.contentType ?? "",
    t.dom.excerpt ?? ""
  ].join("").trim().toLowerCase();
  return n ? `${a}::d:${ut(n)}` : a;
}
function ve(e, t, a = Date.now()) {
  const s = e.grace[t.toLowerCase()];
  return typeof s == "number" && s > a;
}
function Ae(e, t = Date.now()) {
  return !(e.callsMade >= i.maxCallsPerSession || e.lastCallAt && t - e.lastCallAt < i.cooldownMs);
}
function D(e, t = Date.now()) {
  return e ? typeof e.callPausedAt == "number" ? !0 : e.endsAt > t : !1;
}
function F(e, t = Date.now()) {
  return typeof e.pauseEndsAt == "number" && e.pauseEndsAt > t;
}
function ft(e) {
  const t = Math.max(0, Math.round(e / 1e3));
  if (t < 60) return `${t}s`;
  const a = Math.floor(t / 3600), s = Math.floor(t % 3600 / 60), n = t % 60;
  return a > 0 ? s > 0 ? `${a}h ${s}m` : `${a}h` : n > 0 && s < 5 ? `${s}m ${n}s` : `${s}m`;
}
const ht = {
  "en-IN": {
    earlyBadge: "Ended early",
    earlyHeadline: "Wrapped early.",
    earlySubtitle: (e) => `You put in ${e} before ending the timer.`,
    lockedInBadge: "Clean sweep",
    lockedInHeadline: "Untouched.",
    lockedInSubtitle: "Not a single drift. Future you didn't even have to dial.",
    steadySelfBadge: "Self-corrected",
    steadySelfHeadline: "Caught yourself.",
    steadySelfSubtitle: "You drifted briefly, then pulled right back before the phone rang.",
    steadyCallBadge: "Steady focus",
    steadyCallHeadline: "Barely rattled.",
    steadyCallSubtitle: "One check-in, and you stayed right on track.",
    testedBadge: "Finish line",
    testedHeadline: "You made it through.",
    testedSubtitle: "A few detours, a few excuses — still crossed the finish line.",
    turbulentBadge: "Survived",
    turbulentHeadline: "Future you is exhausted.",
    turbulentSubtitle: "Rough ride, but the timer hit zero. Next round is yours."
  },
  "hi-IN": {
    earlyBadge: "सत्र समाप्त",
    earlyHeadline: "जल्दी विराम लिया।",
    earlySubtitle: (e) => `आपने ${e} तक ध्यान लगाया।`,
    lockedInBadge: "बेदाग फोकस",
    lockedInHeadline: "एक बार भी नहीं भटके।",
    lockedInSubtitle: "भविष्य वाले आपको कॉल तक नहीं करना पड़ा। शानदार फोकस!",
    steadySelfBadge: "खुद संभले",
    steadySelfHeadline: "खुद को वापस खींच लिया।",
    steadySelfSubtitle: "थोड़ा भटके, लेकिन कॉल बजने से पहले ही वापस काम पर आ गए।",
    steadyCallBadge: "सधा हुआ फोकस",
    steadyCallHeadline: "बस हल्की सी झलक।",
    steadyCallSubtitle: "सिर्फ एक कॉल और आपने पूरा फोकस बनाए रखा।",
    testedBadge: "लक्ष्य पूरा",
    testedHeadline: "आख़िरकार पार कर गए।",
    testedSubtitle: "कुछ भटकाव, कुछ बहाने—फिर भी समय पूरा कर लिया।",
    turbulentBadge: "कठिन सफर",
    turbulentHeadline: "काफ़ी मशक्कत रही।",
    turbulentSubtitle: "ध्यान बार-बार भटका, पर टाइमर पूरा हुआ। अगली बार और बेहतर होगा।"
  },
  hinglish: {
    earlyBadge: "Ended early",
    earlyHeadline: "Jaldi wrap kar diya.",
    earlySubtitle: (e) => `Timer end hone se pehle tumne ${e} focus kiya.`,
    lockedInBadge: "Clean sweep",
    lockedInHeadline: "Bina drift ke.",
    lockedInSubtitle: "Ek bhi detour nahi. Future you ko dial hi nahi karna pada!",
    steadySelfBadge: "Self-corrected",
    steadySelfHeadline: "Khud hi sambhal gaye.",
    steadySelfSubtitle: "Thoda drift hue, par call bajne se pehle hi track pe wapas aa gaye.",
    steadyCallBadge: "Steady focus",
    steadyCallHeadline: "Solid focus tha.",
    steadyCallSubtitle: "Bas ek check-in call, aur tumne poora session hold kar liya.",
    testedBadge: "Finish line",
    testedHeadline: "Finally cross kar liya.",
    testedSubtitle: "Thode detours, thode excuses — phir bhi timer finish kar hi liya.",
    turbulentBadge: "Survived",
    turbulentHeadline: "Future you thak gaya.",
    turbulentSubtitle: "Rough ride tha, par timer zero pe aa gaya. Next round tumhara hai!"
  },
  "bn-IN": {
    earlyBadge: "আগেই শেষ",
    earlyHeadline: "আগেই থেমে গেলেন।",
    earlySubtitle: (e) => `টাইমার শেষ করার আগে আপনি ${e} মনোযোগ দিয়েছেন।`,
    lockedInBadge: "নিখুঁত ফোকাস",
    lockedInHeadline: "একবারও বিচ্যুত হননি।",
    lockedInSubtitle: "একটিও বিচ্যুতি নয়। ভবিষ্যতের আপনাকে ফোনই করতে হয়নি!",
    steadySelfBadge: "নিজেই সামলালেন",
    steadySelfHeadline: "সময়ে ফিরে এলেন।",
    steadySelfSubtitle: "সামান্য সরে গিয়েছিলেন, তবে ফোন বাজার আগেই কাজে ফিরে এসেছেন।",
    steadyCallBadge: "স্থির ফোকাস",
    steadyCallHeadline: "দারুণ ধরে রেখেছেন।",
    steadyCallSubtitle: "মাত্র একটি কল, আর পুরো সেশনজুড়ে মনোযোগ অটুট ছিল।",
    testedBadge: "লক্ষ্য পূর্ণ",
    testedHeadline: "অবশেষে পার করলেন।",
    testedSubtitle: "কিছু ভ্রান্তি, কিছু অজুহাত—তবুও সময়টা শেষ করেছেন।",
    turbulentBadge: "কোনোমতে পার",
    turbulentHeadline: "ভবিষ্যতের আপনি ক্লান্ত।",
    turbulentSubtitle: "কঠিন সফর ছিল, তবে টাইমার শূন্যে পৌঁছেছে। পরের রাউন্ড আপনার!"
  },
  "gu-IN": {
    earlyBadge: "વહેલું પૂર્ણ",
    earlyHeadline: "વહેલો વિરામ લીધો.",
    earlySubtitle: (e) => `ટાઈમર બંધ કરતા પહેલા તમે ${e} ધ્યાન કેન્દ્રિત કર્યું.`,
    lockedInBadge: "બેદાગ ફોકસ",
    lockedInHeadline: "જરા પણ ભટક્યા નહીં.",
    lockedInSubtitle: "એક પણ ભટકાવ નહીં. ભવિષ્યના તમારે કૉલ પણ ન કરવો પડ્યો!",
    steadySelfBadge: "જાતે સંભાળ્યું",
    steadySelfHeadline: "સમયસર પાછા ફર્યા.",
    steadySelfSubtitle: "થોડા ભટક્યા, પણ કૉલ વાગે તે પહેલા જ કામ પર પાછા આવી ગયા.",
    steadyCallBadge: "સ્થિર ફોકસ",
    steadyCallHeadline: "સરસ જાળવી રાખ્યું.",
    steadyCallSubtitle: "માત્ર એક કૉલ, અને તમે પૂરો ફોકસ જાળવી રાખ્યો.",
    testedBadge: "લક્ષ્ય પૂર્ણ",
    testedHeadline: "આખરે પાર પડ્યું.",
    testedSubtitle: "થોડા ભટકાવ, થોડા બહાના — છતાં સમય પૂરો કરી લીધો.",
    turbulentBadge: "ટકી રહ્યા",
    turbulentHeadline: "ભવિષ્યના તમે થાકી ગયા.",
    turbulentSubtitle: "મુશ્કેલ સફર હતી, પણ ટાઈમર શૂન્ય થયું. આગળનો રાઉન્ડ તમારો!"
  },
  "kn-IN": {
    earlyBadge: "ಬೇಗ ಮುಕ್ತಾಯ",
    earlyHeadline: "ಬೇಗ ನಿಲ್ಲಿಸಿದಿರಿ.",
    earlySubtitle: (e) => `ಟೈಮರ್ ನಿಲ್ಲಿಸುವ ಮೊದಲು ನೀವು ${e} ಏಕಾಗ್ರತೆ ವಹಿಸಿದಿರಿ.`,
    lockedInBadge: "ಶುದ್ಧ ಫೋಕಸ್",
    lockedInHeadline: "ಒಮ್ಮೆಯೂ ವಿಚಲಿತರಾಗಲಿಲ್ಲ.",
    lockedInSubtitle: "ಒಂದೂ ತಿರುವು ಇಲ್ಲ. ಭವಿಷ್ಯದ ನೀವು ಕರೆ ಮಾಡುವ ಅಗತ್ಯವೇ ಬರಲಿಲ್ಲ!",
    steadySelfBadge: "ತಾವೇ ಸರಿಪಡಿಸಿದಿರಿ",
    steadySelfHeadline: "ಮತ್ತೆ ದಾರಿಗೆ ಬಂದಿರಿ.",
    steadySelfSubtitle: "ಸ್ವಲ್ಪ ವಿಚಲಿತರಾದರೂ ಕರೆ ಬರುವ ಮುನ್ನವೇ ಕೆಲಸಕ್ಕೆ ಮರಳಿದಿರಿ.",
    steadyCallBadge: "ಸ್ಥಿರ ಫೋಕಸ್",
    steadyCallHeadline: "ಚೆನ್ನಾಗಿ ಉಳಿಸಿಕೊಂಡಿರಿ.",
    steadyCallSubtitle: "ಒಂದೇ ಒಂದು ಕರೆ, ಆದರೂ ನೀವು ಏಕಾಗ್ರತೆ ಕಳೆದುಕೊಳ್ಳಲಿಲ್ಲ.",
    testedBadge: "ಗುರಿ ತಲುಪಿದಿರಿ",
    testedHeadline: "ಕೊನೆಗೂ ಪೂರ್ಣಗೊಳಿಸಿದಿರಿ.",
    testedSubtitle: "ಕೆಲವು ತಿರುವುಗಳು, ಕೆಲವು ನೆಪಗಳು — ಆದರೂ ಅವಧಿ ಮುಗಿಸಿದಿರಿ.",
    turbulentBadge: "ಕಷ್ಟದಿಂದ ಪಾರು",
    turbulentHeadline: "ಭವಿಷ್ಯದ ನೀವು ಸುಸ್ತಾಗಿದ್ದಾರೆ.",
    turbulentSubtitle: "ಕಠಿಣ ಸುತ್ತು ಆಗಿತ್ತು, ಆದರೂ ಟೈಮರ್ ಶೂನ್ಯಕ್ಕೆ ತಲುಪಿತು. ಮುಂದಿನ ಸುತ್ತು ನಿಮ್ಮದು!"
  },
  "ml-IN": {
    earlyBadge: "നേരത്തെ നിർത്തി",
    earlyHeadline: "നേരത്തെ അവസാനിപ്പിച്ചു.",
    earlySubtitle: (e) => `ടൈമർ നിർത്തുന്നതിന് മുമ്പ് നിങ്ങൾ ${e} ശ്രദ്ധ കേന്ദ്രീകരിച്ചു.`,
    lockedInBadge: "തികഞ്ഞ ഫോക്കസ്",
    lockedInHeadline: "ഒരിക്കൽ പോലും തെറ്റിയില്ല.",
    lockedInSubtitle: "ഒരു വഴിതെറ്റലുമില്ല. ഭാവിയിലെ നിങ്ങൾക്ക് വിളിക്കേണ്ടി പോലും വന്നില്ല!",
    steadySelfBadge: "സ്വയം തിരുത്തി",
    steadySelfHeadline: "വേഗം തിരികെയെത്തി.",
    steadySelfSubtitle: "അല്പം ശ്രദ്ധ മാറിയെങ്കിലും കോൾ വരുന്നതിന് മുമ്പേ തിരികെയെത്തി.",
    steadyCallBadge: "സ്ഥിരമായ ഫോക്കസ്",
    steadyCallHeadline: "നന്നായി പിടിച്ചുനിന്നു.",
    steadyCallSubtitle: "ഒരു കോൾ മാത്രം, എന്നിട്ടും മുഴുവൻ സമയവും ശ്രദ്ധ നിലനിർത്തി.",
    testedBadge: "ലക്ഷ്യം കണ്ടു",
    testedHeadline: "അവസാനം പൂർത്തിയാക്കി.",
    testedSubtitle: "കുറച്ച് വഴിതെറ്റലുകൾ, കുറച്ച് ഒഴികഴിവുകൾ — എങ്കിലും സമയം പൂർത്തിയാക്കി.",
    turbulentBadge: "അതിജീവിച്ചു",
    turbulentHeadline: "ഭാവിയിലെ നിങ്ങൾ തളർന്നുപോയി.",
    turbulentSubtitle: "കഠിനമായിരുന്നു, പക്ഷേ ടൈമർ പൂജ്യത്തിലെത്തി. അടുത്ത റൗണ്ട് നിങ്ങളുടേതാണ്!"
  },
  "mr-IN": {
    earlyBadge: "लवकर थांबवले",
    earlyHeadline: "लवकर विराम घेतला.",
    earlySubtitle: (e) => `टायमर थांबवण्यापूर्वी तुम्ही ${e} लक्ष केंद्रित केले.`,
    lockedInBadge: "अचूक फोकस",
    lockedInHeadline: "एकदाही भटकला नाहीत.",
    lockedInSubtitle: "एकही विचलन नाही. भविष्यातील तुम्हाला कॉलही करावा लागला नाही!",
    steadySelfBadge: "स्वतःच सावरले",
    steadySelfHeadline: "वेळेवर परत आलात.",
    steadySelfSubtitle: "थोडे विचलित झालात, पण कॉल येण्याआधीच कामावर परतलात.",
    steadyCallBadge: "स्थिर फोकस",
    steadyCallHeadline: "छान टिकवून ठेवले.",
    steadyCallSubtitle: "फक्त एक कॉल, आणि तुम्ही पूर्ण लक्ष टिकवून ठेवले.",
    testedBadge: "ध्येय पूर्ण",
    testedHeadline: "अखेर पार केले.",
    testedSubtitle: "काही भटकाव, काही बहाणे — तरीही वेळ पूर्ण केली.",
    turbulentBadge: "टिकून राहिलात",
    turbulentHeadline: "भविष्यातील तुम्ही थकलेत.",
    turbulentSubtitle: "कठीण प्रवास होता, पण टायमर शून्यावर आला. पुढची फेरी तुमची!"
  },
  "od-IN": {
    earlyBadge: "ଆଗରୁ ସମାପ୍ତ",
    earlyHeadline: "ଆଗରୁ ବିରାମ ନେଲେ।",
    earlySubtitle: (e) => `ଟାଇମର୍ ବନ୍ଦ କରିବା ପୂର୍ବରୁ ଆପଣ ${e} ଧ୍ୟାନ ଦେଇଛନ୍ତି।`,
    lockedInBadge: "ନିଖୁଣ ଫୋକସ୍",
    lockedInHeadline: "ଥରେ ବି ବିଚ୍ୟୁତ ହୋଇନାହାନ୍ତି।",
    lockedInSubtitle: "ଗୋଟିଏ ବି ଭଟକ ନାହିଁ। ଭବିଷ୍ୟତର ଆପଣଙ୍କୁ କଲ୍ କରିବାକୁ ବି ପଡ଼ିଲାନି!",
    steadySelfBadge: "ନିଜେ ସମ୍ଭାଳିଲେ",
    steadySelfHeadline: "ଠିକ୍ ସମୟରେ ଫେରିଆସିଲେ।",
    steadySelfSubtitle: "ଟିକିଏ ଭଟକିଥିଲେ, କିନ୍ତୁ କଲ୍ ବାଜିବା ଆଗରୁ କାମକୁ ଫେରିଆସିଲେ।",
    steadyCallBadge: "ସ୍ଥିର ଫୋକସ୍",
    steadyCallHeadline: "ଭଲ ଭାବେ ଧରିରଖିଲେ।",
    steadyCallSubtitle: "ମାତ୍ର ଗୋଟିଏ କଲ୍, ତଥାପି ଆପଣ ସମ୍ପୂର୍ଣ୍ଣ ଧ୍ୟାନ ରଖିଲେ।",
    testedBadge: "ଲକ୍ଷ୍ୟ ପୂର୍ଣ୍ଣ",
    testedHeadline: "ଶେଷରେ ପାର ହେଲେ।",
    testedSubtitle: "କିଛି ଭଟକ, କିଛି ବାହାନା — ତଥାପି ସମୟ ପୂରା କଲେ।",
    turbulentBadge: "କଷ୍ଟରେ ପାର",
    turbulentHeadline: "ଭବିଷ୍ୟତର ଆପଣ ଥକିଗଲେ।",
    turbulentSubtitle: "କଠିନ ଯାତ୍ରା ଥିଲା, କିନ୍ତୁ ଟାଇମର୍ ଶୂନ ହେଲା। ପରବର୍ତ୍ତୀ ରାଉଣ୍ଡ ଆପଣଙ୍କର!"
  },
  "pa-IN": {
    earlyBadge: "ਜਲਦੀ ਖਤਮ",
    earlyHeadline: "ਜਲਦੀ ਰੋਕ ਦਿੱਤਾ।",
    earlySubtitle: (e) => `ਟਾਈਮਰ ਬੰਦ ਕਰਨ ਤੋਂ ਪਹਿਲਾਂ ਤੁਸੀਂ ${e} ਧਿਆਨ ਲਗਾਇਆ।`,
    lockedInBadge: "ਸਾਫ਼ ਫੋਕਸ",
    lockedInHeadline: "ਇੱਕ ਵਾਰ ਵੀ ਨਹੀਂ ਭਟਕੇ।",
    lockedInSubtitle: "ਇੱਕ ਵੀ ਭਟਕਣ ਨਹੀਂ। ਭਵਿੱਖ ਵਾਲੇ ਤੁਹਾਨੂੰ ਕਾਲ ਵੀ ਨਹੀਂ ਕਰਨੀ ਪਈ!",
    steadySelfBadge: "ਖੁਦ ਸੰਭਾਲਿਆ",
    steadySelfHeadline: "ਸਮੇਂ ਸਿਰ ਵਾਪਸ ਆਏ।",
    steadySelfSubtitle: "ਥੋੜ੍ਹਾ ਭਟਕੇ, ਪਰ ਕਾਲ ਵੱਜਣ ਤੋਂ ਪਹਿਲਾਂ ਹੀ ਕੰਮ 'ਤੇ ਵਾਪਸ ਆ ਗਏ।",
    steadyCallBadge: "ਸਥਿਰ ਫੋਕਸ",
    steadyCallHeadline: "ਵਧੀਆ ਕਾਇਮ ਰੱਖਿਆ।",
    steadyCallSubtitle: "ਬਸ ਇੱਕ ਕਾਲ, ਅਤੇ ਤੁਸੀਂ ਪੂਰਾ ਧਿਆਨ ਬਣਾਈ ਰੱਖਿਆ।",
    testedBadge: "ਟੀਚਾ ਪੂਰਾ",
    testedHeadline: "ਆਖ਼ਰਕਾਰ ਪਾਰ ਕਰ ਲਿਆ।",
    testedSubtitle: "ਥੋੜ੍ਹੇ ਭਟਕਾਅ, ਥੋੜ੍ਹੇ ਬਹਾਨੇ — ਫਿਰ ਵੀ ਸਮਾਂ ਪੂਰਾ ਕਰ ਲਿਆ।",
    turbulentBadge: "ਟਿਕੇ ਰਹੇ",
    turbulentHeadline: "ਭਵਿੱਖ ਵਾਲੇ ਤੁਸੀਂ ਥੱਕ ਗਏ।",
    turbulentSubtitle: "ਮੁਸ਼ਕਲ ਦੌਰ ਸੀ, ਪਰ ਟਾਈਮਰ ਜ਼ੀਰੋ 'ਤੇ ਆ ਗਿਆ। ਅਗਲਾ ਰਾਊਂਡ ਤੁਹਾਡਾ!"
  },
  "ta-IN": {
    earlyBadge: "முன்கூட்டியே முடிவு",
    earlyHeadline: "முன்கூட்டியே நிறுத்தினீர்கள்.",
    earlySubtitle: (e) => `டைமரை முடிக்கும் முன் ${e} கவனம் செலுத்தினீர்கள்.`,
    lockedInBadge: "குறையற்ற கவனம்",
    lockedInHeadline: "ஒருமுறை கூட சிதறவில்லை.",
    lockedInSubtitle: "ஒரு திசைதிருப்பலும் இல்லை. எதிர்கால நீங்கள் அழைக்கவே வேண்டியதில்லை!",
    steadySelfBadge: "தானாக சரிசெய்தீர்கள்",
    steadySelfHeadline: "சரியாக மீண்டீர்கள்.",
    steadySelfSubtitle: "சற்று திசைமாறினாலும் அழைப்பு வருமுன்பே பணிக்குத் திரும்பினீர்கள்.",
    steadyCallBadge: "நிலையான கவனம்",
    steadyCallHeadline: "நன்றாக தக்கவைத்தீர்கள்.",
    steadyCallSubtitle: "ஒரே ஒரு அழைப்பு, ஆனாலும் முழு நேரமும் கவனத்தில் இருந்தீர்கள்.",
    testedBadge: "இலக்கு முடிவு",
    testedHeadline: "கடைசியில் முடித்தீர்கள்.",
    testedSubtitle: "சில திசைதிருப்பல்கள், சில சாக்குகள் — இருந்தும் நேரத்தை முடித்தீர்கள்.",
    turbulentBadge: "தாக்குப்பிடித்தீர்கள்",
    turbulentHeadline: "எதிர்கால நீங்கள் சோர்வடைந்துவிட்டார்.",
    turbulentSubtitle: "கடினமான பயணம், ஆனால் டைமர் பூஜ்ஜியத்தைத் தொட்டது. அடுத்த சுற்று உங்களுடையது!"
  },
  "te-IN": {
    earlyBadge: "ముందే ముగిసింది",
    earlyHeadline: "ముందే ఆపేశారు.",
    earlySubtitle: (e) => `టైమర్ ఆపే ముందు మీరు ${e} దృష్టి పెట్టారు.`,
    lockedInBadge: "స్వచ్ఛమైన ఫోకస్",
    lockedInHeadline: "ఒక్కసారి కూడా చెదరలేదు.",
    lockedInSubtitle: "ఒక్క పక్కదారి కూడా లేదు. భవిష్యత్ మీరు కాల్ చేయాల్సిన అవసరమే రాలేదు!",
    steadySelfBadge: "స్వయంగా సరిదిద్దుకున్నారు",
    steadySelfHeadline: "సమయానికి తిరిగి వచ్చారు.",
    steadySelfSubtitle: "కాస్త పక్కదారి పట్టినా కాల్ వచ్చే లోపే తిరిగి పనిలో పడ్డారు.",
    steadyCallBadge: "స్థిరమైన ఫోకస్",
    steadyCallHeadline: "బాగా నిలబెట్టుకున్నారు.",
    steadyCallSubtitle: "ఒకే ఒక కాల్, అయినా మీరు దృష్టిని నిలబెట్టుకున్నారు.",
    testedBadge: "లక్ష్యం పూర్తయింది",
    testedHeadline: "చివరకు పూర్తి చేశారు.",
    testedSubtitle: "కొన్ని పక్కదారులు, కొన్ని సాకులు — అయినా సమయాన్ని పూర్తి చేశారు.",
    turbulentBadge: "తట్టుకున్నారు",
    turbulentHeadline: "భవిష్యత్ మీరు అలసిపోయారు.",
    turbulentSubtitle: "కష్టమైన ప్రయాణం, కానీ టైమర్ సున్నాకి చేరింది. తదుపరి రౌండ్ మీదే!"
  }
};
function mt(e) {
  const t = Ie(e.language) ? e.language : "en-IN", a = ht[t], s = e.completed !== !1, n = Math.max(0, e.callsMade || 0), o = Math.max(e.driftCount ?? 0, n), l = e.driftedHosts ?? [], r = Array.isArray(e.excuses) ? e.excuses : [], u = r.filter((U) => U.verdict === "accept").length, f = r.filter((U) => U.verdict === "reject").length, m = !!e.breakUsed, g = Math.max(6e4, (e.durationMin ?? 25) * 6e4), S = e.startedAt !== void 0 && e.endedAt >= e.startedAt ? Math.max(1e3, e.endedAt - e.startedAt) : g, w = Math.max(1e3, S - Math.max(0, e.callPausedMs ?? 0)), y = Math.min(w, Math.max(0, e.driftMs ?? 0)), C = w > 0 ? y / w : 0, x = Math.round(Math.max(0, Math.min(100, (1 - C) * 100)));
  let p;
  n === 0 && o === 0 ? p = "locked_in" : n >= 3 || f >= 2 || C >= 0.25 ? p = "turbulent" : n === 0 || n === 1 && f === 0 ? p = "steady" : p = "tested";
  let v = "", A = "", h = "", N = "sky";
  return s ? p === "locked_in" ? (N = "sea", v = a.lockedInBadge, A = a.lockedInHeadline, h = a.lockedInSubtitle) : p === "steady" ? (N = "sky", n === 0 ? (v = a.steadySelfBadge, A = a.steadySelfHeadline, h = a.steadySelfSubtitle) : (v = a.steadyCallBadge, A = a.steadyCallHeadline, h = a.steadyCallSubtitle)) : p === "tested" ? (N = "sky", v = a.testedBadge, A = a.testedHeadline, h = a.testedSubtitle) : (N = "coral", v = a.turbulentBadge, A = a.turbulentHeadline, h = a.turbulentSubtitle) : (N = p === "turbulent" ? "coral" : p === "locked_in" ? "sea" : "sky", v = a.earlyBadge, A = a.earlyHeadline, h = a.earlySubtitle(ft(w))), {
    tier: p,
    completed: s,
    language: t,
    focusPct: x,
    elapsedMs: w,
    plannedMs: g,
    driftMs: y,
    driftCount: o,
    callsMade: n,
    acceptedCount: u,
    rejectedCount: f,
    breakUsed: m,
    driftedHosts: l,
    badge: v,
    headline: A,
    subtitle: h,
    theme: N
  };
}
async function wt(e) {
  const { auth: t } = await d(), a = Date.now(), s = Math.round(Number(e.durationMin)), n = Number.isFinite(s) ? Math.min(i.sessionMaxMinutes, Math.max(i.sessionMinMinutes, s)) : i.sessionPresetMinutes[0], o = a + n * 6e4, l = {
    task: e.task.trim(),
    startedAt: a,
    durationMin: n,
    endsAt: o,
    language: e.language,
    callsMade: 0,
    driftCount: 0,
    driftMs: 0,
    driftedHosts: [],
    breakUsed: !1,
    excuses: [],
    grace: {},
    syncEnabled: !!(t && !t.authPaused),
    activeCallDeviceId: null
  };
  return await c({
    session: l,
    classifyCache: {},
    suspect: null,
    activeCall: null,
    lastCheck: null,
    pendingCelebration: !1,
    appState: "WATCHING"
  }), await ce(), await chrome.alarms.clear(i.alarms.breakEnd), await chrome.alarms.clear(i.alarms.dwellRecheck), await chrome.alarms.clear(i.alarms.ringTimeout), await chrome.alarms.clear(i.alarms.answerTimeout), await chrome.alarms.clear(i.alarms.rejectClose), await chrome.alarms.clear(i.alarms.graceEnd), await chrome.alarms.clear(i.alarms.cooldownEnd), await chrome.alarms.create(i.alarms.sessionEnd, { when: o }), l;
}
let ae = !1;
function Z(e, t) {
  const a = e.driftMs ?? 0;
  if (typeof e.driftStartedAt != "number") return a;
  const s = Math.max(0, t - e.driftStartedAt);
  return a + s;
}
function yt(e, t, a = Date.now()) {
  const s = t.trim().toLowerCase(), n = e.driftedHosts ?? [], o = s && !n.includes(s) && n.length < 10 ? [...n, s] : n;
  return {
    ...e,
    driftCount: (e.driftCount ?? 0) + 1,
    driftMs: Z(e, a),
    driftStartedAt: a,
    driftedHosts: o
  };
}
function H(e, t = Date.now()) {
  if (typeof e.driftStartedAt != "number") return e;
  const a = {
    ...e,
    driftMs: Z(e, t)
  };
  return delete a.driftStartedAt, a;
}
function pt(e, t = Date.now()) {
  if (typeof e.callPausedAt == "number")
    return { session: e, didPause: !1 };
  const a = Math.max(0, e.endsAt - t);
  return {
    session: {
      ...e,
      callPausedAt: t,
      callRemainingMs: a
    },
    didPause: !0
  };
}
function R(e, t = Date.now()) {
  if (typeof e.callPausedAt != "number")
    return { session: e, nextEndsAt: null };
  const a = Math.max(0, t - e.callPausedAt), s = Math.max(
    1e3,
    typeof e.callRemainingMs == "number" ? e.callRemainingMs : Math.max(0, e.endsAt - e.callPausedAt)
  ), n = t + s, o = {
    ...e,
    endsAt: n,
    callPausedTotalMs: (e.callPausedTotalMs ?? 0) + a
  };
  return delete o.callPausedAt, delete o.callRemainingMs, { session: o, nextEndsAt: n };
}
function bt(e, t, a = Date.now()) {
  const s = a + i.graceMs;
  return {
    session: {
      ...e,
      grace: {
        ...e.grace,
        [t.toLowerCase()]: s
      }
    },
    expiry: s
  };
}
function J(e, t, a = Date.now()) {
  const s = {
    at: a,
    text: t.text,
    host: t.host,
    verdict: t.verdict,
    ...t.reply ? { reply: t.reply.slice(0, 300) } : {}
  };
  return {
    ...e,
    excuses: [...e.excuses, s]
  };
}
async function gt(e) {
  const { theme: t } = mt(e), a = t === "sea" ? "#2d8f8b" : t === "coral" ? "#c94a34" : "#0075de";
  await chrome.action.setBadgeBackgroundColor({ color: a }).catch(() => {
  }), await chrome.action.setBadgeText({ text: "✓" }).catch(() => {
  });
}
async function ce() {
  await chrome.action.setBadgeText({ text: "" }).catch(() => {
  });
}
async function St() {
  await c({ pendingCelebration: !1 }), await ce();
}
async function L(e) {
  if (!ae) {
    ae = !0;
    try {
      const t = await d(), a = t.session, s = !!e?.completed;
      let n = null;
      if (a) {
        const l = Date.now(), r = typeof a.callPausedAt == "number" ? Math.max(0, l - a.callPausedAt) : 0, u = (a.callPausedTotalMs ?? 0) + r, f = s ? Math.min(l, a.endsAt) : l, m = Z(a, f);
        n = {
          task: a.task,
          startedAt: a.startedAt,
          durationMin: a.durationMin,
          endedAt: f,
          language: a.language,
          completed: s,
          callsMade: a.callsMade,
          driftCount: a.driftCount ?? 0,
          driftMs: m,
          driftedHosts: a.driftedHosts ?? [],
          callPausedMs: u,
          breakUsed: a.breakUsed,
          excuses: a.excuses
        };
      }
      const o = t.activeCall?.callWindowId;
      await c({
        ...n ? { lastSummary: n } : {},
        session: null,
        suspect: null,
        activeCall: null,
        classifyCache: {},
        lastCheck: null,
        pendingCelebration: !!(n && s),
        appState: "IDLE"
      }), await chrome.alarms.clearAll(), o !== void 0 && await chrome.windows.remove(o).catch(() => {
      }), n && s ? await gt(n) : await ce();
    } finally {
      ae = !1;
    }
  }
}
async function me() {
  const e = await d();
  if (!e.session)
    return { ok: !1, reason: "No active session" };
  if (e.session.breakUsed)
    return { ok: !1, reason: "Break already used this session" };
  const t = Date.now(), a = t + i.breakMs, s = typeof e.session.callPausedAt == "number", n = s ? Math.max(
    1e3,
    typeof e.session.callRemainingMs == "number" ? e.session.callRemainingMs : Math.max(0, e.session.endsAt - e.session.callPausedAt)
  ) : null, o = n !== null ? t + n : e.session.endsAt, l = s ? Math.max(0, t - e.session.callPausedAt) : 0, r = {
    ...e.session,
    endsAt: o,
    callPausedTotalMs: (e.session.callPausedTotalMs ?? 0) + l,
    driftMs: Z(e.session, t),
    breakUsed: !0,
    pauseEndsAt: a
  };
  delete r.driftStartedAt, delete r.callPausedAt, delete r.callRemainingMs;
  const u = e.activeCall?.callWindowId;
  return await c({
    session: r,
    suspect: null,
    activeCall: null,
    appState: "PAUSED"
  }), await chrome.alarms.clear(i.alarms.dwellRecheck), await chrome.alarms.clear(i.alarms.ringTimeout), await chrome.alarms.clear(i.alarms.answerTimeout), await chrome.alarms.clear(i.alarms.rejectClose), await chrome.alarms.create(i.alarms.breakEnd, { when: a }), s && await chrome.alarms.create(i.alarms.sessionEnd, { when: o }), u !== void 0 && await chrome.windows.remove(u).catch(() => {
  }), { ok: !0, pauseEndsAt: a };
}
async function Ne() {
  const e = await d();
  if (!e.session) {
    await Re("IDLE");
    return;
  }
  if (typeof e.session.callPausedAt != "number" && Date.now() >= e.session.endsAt) {
    await L({ completed: !0 });
    return;
  }
  const t = { ...e.session };
  delete t.pauseEndsAt, await c({ session: t, appState: "WATCHING" });
}
const kt = {
  RINGING: ["SPEAKING", "LISTENING", "ACCEPT", "REJECT"],
  SPEAKING: ["SPEAKING", "LISTENING", "JUDGING", "REJECT"],
  LISTENING: ["LISTENING", "JUDGING", "REJECT"],
  JUDGING: ["SPEAKING", "LISTENING", "ACCEPT", "REJECT"],
  ACCEPT: [],
  REJECT: []
};
function It(e, t) {
  return kt[e].includes(t);
}
async function G() {
  await chrome.alarms.create(i.alarms.rejectClose, { delayInMinutes: 0.5 });
}
const we = {
  "en-IN": "No answer. Closing it.",
  "hi-IN": "कोई जवाब नहीं मिला। टैब बंद कर रहा हूँ।",
  hinglish: "कोई answer नहीं मिला। ये tab close कर रहा हूँ।",
  "bn-IN": "কোনো উত্তর নেই। ট্যাব বন্ধ করছি।",
  "gu-IN": "કોઈ જવાબ નથી. ટેબ બંધ કરું છું.",
  "kn-IN": "ಉತ್ತರವಿಲ್ಲ. ಟ್ಯಾಬ್ ಮುಚ್ಚುತ್ತಿದೀನಿ.",
  "ml-IN": "മറുപടിയില്ല. ടാബ് അടയ്ക്കുകയാണ്.",
  "mr-IN": "उत्तर मिळालं नाही. टॅब बंद करतोय.",
  "od-IN": "କୌଣସି ଉତ୍ତର ନାହିଁ। ଟ୍ୟାବ୍ ବନ୍ଦ କରୁଛି।",
  "pa-IN": "ਕੋਈ ਜਵਾਬ ਨਹੀਂ। ਟੈਬ ਬੰਦ ਕਰ ਰਿਹਾ ਹਾਂ।",
  "ta-IN": "பதில் இல்ல. டேபை மூடுறேன்.",
  "te-IN": "సమాధానం లేదు. ట్యాబ్ క్లోజ్ చేస్తున్నా."
}, ye = {
  "en-IN": "Time's up. Closing it.",
  "hi-IN": "जवाब देने का समय खत्म हो गया। टैब बंद कर रहा हूँ।",
  hinglish: "Answer करने का time खत्म हो गया। ये tab close कर रहा हूँ।",
  "bn-IN": "সময় শেষ। ট্যাব বন্ধ করছি।",
  "gu-IN": "સમય પૂરો થયો. ટેબ બંધ કરું છું.",
  "kn-IN": "ಸಮಯ ಮುಗಿಯಿತು. ಟ್ಯಾಬ್ ಮುಚ್ಚುತ್ತಿದೀನಿ.",
  "ml-IN": "സമയം കഴിഞ്ഞു. ടാബ് അടയ്ക്കുകയാണ്.",
  "mr-IN": "वेळ संपली. टॅब बंद करतोय.",
  "od-IN": "ସମୟ ସରିଗଲା। ଟ୍ୟାବ୍ ବନ୍ଦ କରୁଛି।",
  "pa-IN": "ਸਮਾਂ ਖਤਮ। ਟੈਬ ਬੰਦ ਕਰ ਰਿਹਾ ਹਾਂ।",
  "ta-IN": "நேரம் முடிஞ்சது. டேபை மூடுறேன்.",
  "te-IN": "సమయం అయిపోయింది. ట్యాబ్ క్లోజ్ చేస్తున్నా."
}, pe = {
  "en-IN": "Call closed. Closing it.",
  "hi-IN": "कॉल बंद कर दिया। टैब बंद कर रहा हूँ।",
  hinglish: "Call close कर दिया। ये tab close कर रहा हूँ।",
  "bn-IN": "কল বন্ধ করা হয়েছে। ট্যাব বন্ধ করছি।",
  "gu-IN": "કૉલ બંધ કર્યો. ટેબ બંધ કરું છું.",
  "kn-IN": "ಕರೆ ಮುಚ್ಚಲಾಗಿದೆ. ಟ್ಯಾಬ್ ಮುಚ್ಚುತ್ತಿದೀನಿ.",
  "ml-IN": "കോൾ അടച്ചു. ടാബ് അടയ്ക്കുകയാണ്.",
  "mr-IN": "कॉल बंद केला. टॅब बंद करतोय.",
  "od-IN": "କଲ୍ ବନ୍ଦ କଲ। ଟ୍ୟାବ୍ ବନ୍ଦ କରୁଛି।",
  "pa-IN": "ਕਾਲ ਬੰਦ ਕੀਤੀ। ਟੈਬ ਬੰਦ ਕਰ ਰਿਹਾ ਹਾਂ।",
  "ta-IN": "அழைப்பு மூடப்பட்டது. டேபை மூடுறேன்.",
  "te-IN": "కాల్ క్లోజ్ చేశారు. ట్యాబ్ క్లోజ్ చేస్తున్నా."
}, be = {
  "en-IN": "Call declined. Closing it.",
  "hi-IN": "कॉल काट दिया। टैब बंद कर रहा हूँ।",
  hinglish: "Call cut कर दिया। ये tab close कर रहा हूँ।",
  "bn-IN": "কল কেটে দেওয়া হয়েছে। ট্যাব বন্ধ করছি।",
  "gu-IN": "કૉલ કાપી નાખ્યો. ટેબ બંધ કરું છું.",
  "kn-IN": "ಕರೆ ತಿರಸ್ಕರಿಸಲಾಗಿದೆ. ಟ್ಯಾಬ್ ಮುಚ್ಚುತ್ತಿದೀನಿ.",
  "ml-IN": "കോൾ നിരസിച്ചു. ടാബ് അടയ്ക്കുകയാണ്.",
  "mr-IN": "कॉल नाकारला. टॅब बंद करतोय.",
  "od-IN": "କଲ୍ କାଟି ଦିଆଗଲା। ଟ୍ୟାବ୍ ବନ୍ଦ କରୁଛି।",
  "pa-IN": "ਕਾਲ ਕੱਟ ਦਿੱਤੀ। ਟੈਬ ਬੰਦ ਕਰ ਰਿਹਾ ਹਾਂ।",
  "ta-IN": "அழைப்பு நிராகரிக்கப்பட்டது. டேபை மூடுறேன்.",
  "te-IN": "కాల్ కట్ చేశారు. ట్యాబ్ క్లోజ్ చేస్తున్నా."
};
function Ct() {
  return `call-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
}
async function vt(e) {
  if (Q(e.tab.host)) return null;
  const t = await d(), a = Ce(t.profile);
  if (!t.session || !a || t.activeCall) return null;
  const s = Date.now(), n = t.session.callsMade + 1, { dom: o, ...l } = e.tab, r = {
    id: Ct(),
    tabId: e.tabId,
    windowId: e.windowId,
    tab: l,
    task: t.session.task,
    language: t.session.language,
    callNumber: n,
    round: 1,
    ringDeadlineAt: s + i.ringTimeoutMs,
    phase: "RINGING"
  }, u = t.session.callsMade, f = t.session.lastCallAt, m = H(t.session, s), { session: g, didPause: S } = pt(
    {
      ...m,
      callsMade: n,
      lastCallAt: s
    },
    s
  );
  await c({
    session: g,
    suspect: null,
    activeCall: r,
    appState: "RINGING"
  }), S && await chrome.alarms.clear(i.alarms.sessionEnd), await chrome.alarms.create(i.alarms.ringTimeout, { when: r.ringDeadlineAt }), await chrome.alarms.create(i.alarms.cooldownEnd, { when: s + i.cooldownMs });
  try {
    const w = await chrome.windows.create({
      url: chrome.runtime.getURL("call.html"),
      type: "popup",
      width: 390,
      height: 680,
      focused: !0
    });
    if (w?.id !== void 0) {
      const y = (await d()).activeCall;
      y && y.id === r.id && await V({ ...y, callWindowId: w.id });
    }
  } catch {
    await chrome.alarms.clear(i.alarms.ringTimeout), await chrome.alarms.clear(i.alarms.cooldownEnd);
    const w = (await d()).session;
    if (w) {
      const { session: y, nextEndsAt: C } = R({
        ...w,
        callsMade: u,
        lastCallAt: f
      });
      await c({
        activeCall: null,
        session: y,
        appState: "WATCHING"
      }), C !== null && await chrome.alarms.create(i.alarms.sessionEnd, { when: C });
    } else
      await c({
        activeCall: null,
        appState: "WATCHING"
      });
    return null;
  }
  return (async () => {
    const w = await Ve({
      voice: a,
      language: t.session.language,
      tab: l,
      task: t.session.task,
      callNumber: n,
      history: t.session.excuses
    });
    w.rateLimited && await c({ backoffUntil: Date.now() + i.backoffOn429Ms });
    const y = (await d()).activeCall;
    y && y.id === r.id && await V({ ...y, opening: w });
  })(), r;
}
async function At() {
  const e = await d(), t = e.activeCall;
  if (!t || t.phase !== "RINGING") return;
  const a = we[t.language] ?? we["en-IN"], s = Date.now() + i.rejectCountdownSec * 1e3, n = e.session ? J(e.session, {
    text: "(no answer)",
    host: t.tab.host,
    verdict: "reject"
  }) : void 0;
  await c({
    ...n ? { session: n } : {},
    activeCall: {
      ...t,
      phase: "REJECT",
      verdict: "reject",
      reply: { text: a, audioB64: "", fallback: !0 },
      closeAt: s
    },
    appState: "CLOSING"
  }), await G();
}
async function ge(e) {
  const t = await d();
  if (!t.activeCall || e && t.activeCall.id !== e) return;
  await chrome.alarms.clear(i.alarms.ringTimeout), await chrome.alarms.clear(i.alarms.answerTimeout), await chrome.alarms.clear(i.alarms.rejectClose);
  let a = t.session, s = null;
  if (a) {
    const n = R(H(a));
    a = n.session, s = n.nextEndsAt;
  }
  await c({
    activeCall: null,
    ...a ? { session: a } : {},
    appState: t.session ? "WATCHING" : "IDLE"
  }), s !== null && await chrome.alarms.create(i.alarms.sessionEnd, { when: s });
}
async function Nt() {
  const e = await d(), t = e.activeCall;
  if (!t || t.phase !== "LISTENING") return;
  const a = ye[t.language] ?? ye["en-IN"], s = Date.now() + i.rejectCountdownSec * 1e3, n = e.session ? J(e.session, {
    text: "(no answer)",
    host: t.tab.host,
    verdict: "reject"
  }) : void 0;
  await c({
    ...n ? { session: n } : {},
    activeCall: {
      ...t,
      phase: "REJECT",
      verdict: "reject",
      reply: { text: a, audioB64: "", fallback: !0 },
      closeAt: s,
      answerDeadlineAt: void 0
    },
    appState: "CLOSING"
  }), await G();
}
function Et(e) {
  return pe[e] ?? pe["en-IN"];
}
async function Tt(e) {
  const t = await d(), a = t.activeCall;
  if (!a || a.callWindowId !== e) return;
  if (await chrome.alarms.clear(i.alarms.ringTimeout), await chrome.alarms.clear(i.alarms.answerTimeout), a.phase === "ACCEPT" || !t.session) {
    await chrome.alarms.clear(i.alarms.rejectClose);
    let u = t.session, f = null;
    if (u) {
      const m = R(H(u));
      u = m.session, f = m.nextEndsAt;
    }
    await c({
      activeCall: null,
      ...u ? { session: u } : {},
      appState: t.session ? "WATCHING" : "IDLE"
    }), f !== null && await chrome.alarms.create(i.alarms.sessionEnd, { when: f });
    return;
  }
  const s = a.phase === "REJECT", n = s ? void 0 : J(t.session, {
    text: "(call closed)",
    host: a.tab.host,
    verdict: "reject"
  }), o = s && a.reply ? { ...a.reply, audioB64: "" } : { text: Et(a.language), audioB64: "", fallback: !0 }, l = {
    ...a,
    phase: "REJECT",
    verdict: "reject",
    reply: o,
    closeAt: Date.now() + i.rejectCountdownSec * 1e3,
    answerDeadlineAt: void 0,
    callWindowId: void 0
  };
  await c({
    ...n ? { session: n } : {},
    activeCall: l,
    appState: "CLOSING"
  }), await G();
  try {
    const u = await chrome.windows.create({
      url: chrome.runtime.getURL("call.html"),
      type: "popup",
      width: 390,
      height: 680,
      focused: !0
    });
    if (u?.id !== void 0) {
      const f = (await d()).activeCall;
      f && f.id === a.id && await V({ ...f, callWindowId: u.id });
      return;
    }
  } catch {
  }
  const r = await d();
  if (r.activeCall && r.activeCall.id === a.id) {
    await chrome.alarms.clear(i.alarms.rejectClose);
    let u = r.session, f = null;
    if (u) {
      const m = R(H(u));
      u = m.session, f = m.nextEndsAt;
    }
    await c({
      activeCall: null,
      ...u ? { session: u } : {},
      appState: r.session ? "WATCHING" : "IDLE"
    }), f !== null && await chrome.alarms.create(i.alarms.sessionEnd, { when: f });
  }
}
async function Mt(e) {
  const a = (await d()).activeCall;
  !a || a.id !== e || a.phase !== "RINGING" || (await chrome.alarms.clear(i.alarms.ringTimeout), await c({
    activeCall: { ...a, phase: "SPEAKING" },
    appState: "LISTENING"
  }));
}
async function Lt(e) {
  const t = await d(), a = t.activeCall;
  if (!a || a.id !== e || a.phase !== "RINGING") return;
  await chrome.alarms.clear(i.alarms.ringTimeout);
  const s = be[a.language] ?? be["en-IN"], n = Date.now() + i.rejectCountdownSec * 1e3, o = t.session ? J(t.session, {
    text: "(declined)",
    host: a.tab.host,
    verdict: "reject"
  }) : void 0;
  await c({
    ...o ? { session: o } : {},
    activeCall: {
      ...a,
      phase: "REJECT",
      verdict: "reject",
      reply: { text: s, audioB64: "", fallback: !0 },
      closeAt: n
    },
    appState: "CLOSING"
  }), await G();
}
const Ht = 25e3;
function xt(e) {
  const t = e.now ?? Date.now(), a = (e.countdownSec ?? i.rejectCountdownSec) * 1e3;
  return e.hasAudio ? { closeAt: t + Ht + a } : { closeAt: t + a, replyFinishedAt: t };
}
async function Bt(e) {
  const a = (await d()).activeCall;
  if (!a || a.id !== e || a.phase !== "REJECT") return null;
  if (typeof a.replyFinishedAt == "number" && typeof a.closeAt == "number")
    return a.closeAt;
  const s = Date.now(), n = s + i.rejectCountdownSec * 1e3;
  return await V({
    ...a,
    replyFinishedAt: s,
    closeAt: n
  }), await G(), n;
}
async function Dt(e) {
  const t = await d(), a = t.activeCall;
  if (!a || a.id !== e.callId) return;
  if (a.phase !== "JUDGING") {
    console.warn(
      `[echo] Ignoring stale CALL_JUDGE_RESULT for ${e.callId}: expected phase JUDGING, got ${a.phase}`
    );
    return;
  }
  await chrome.alarms.clear(i.alarms.answerTimeout);
  const s = e.rateLimited ? { backoffUntil: Date.now() + i.backoffOn429Ms } : {};
  if (e.needsRepeat) {
    await c({
      ...s,
      activeCall: {
        ...a,
        phase: "SPEAKING",
        emptyRetried: !0,
        needsRepeat: !0,
        reply: e.reply,
        transcript: ""
      },
      appState: "PROBING"
    });
    return;
  }
  if (e.verdict === "probe" && a.round === 1) {
    await c({
      ...s,
      activeCall: {
        ...a,
        phase: "SPEAKING",
        round: 2,
        needsRepeat: !1,
        verdict: "probe",
        repeated: !1,
        firstExcuse: e.transcript,
        probeQuestion: e.reply.text,
        transcript: e.transcript,
        reply: e.reply,
        analysis: e.analysis
      },
      appState: "PROBING"
    });
    return;
  }
  const n = e.verdict === "accept" ? "accept" : "reject", o = t.session ? J(t.session, {
    text: e.transcript || "(empty excuse)",
    host: a.tab.host,
    verdict: n,
    reply: e.reply.text
  }) : void 0;
  if (n === "accept") {
    const l = o ? bt(o, a.tab.host) : void 0;
    await c({
      ...s,
      ...l ? { session: l.session } : {},
      activeCall: {
        ...a,
        phase: "ACCEPT",
        verdict: "accept",
        repeated: !1,
        needsRepeat: !1,
        transcript: e.transcript,
        reply: e.reply,
        analysis: e.analysis,
        answerDeadlineAt: void 0
      },
      appState: "GRACE"
    }), l && await chrome.alarms.create(i.alarms.graceEnd, { when: l.expiry });
  } else {
    const { closeAt: l, replyFinishedAt: r } = xt({
      hasAudio: !!e.reply.audioB64
    });
    await c({
      ...s,
      ...o ? { session: o } : {},
      activeCall: {
        ...a,
        phase: "REJECT",
        verdict: "reject",
        repeated: e.repeated,
        needsRepeat: !1,
        transcript: e.transcript,
        reply: e.reply,
        analysis: e.analysis,
        answerDeadlineAt: void 0,
        closeAt: l,
        replyFinishedAt: r
      },
      appState: "CLOSING"
    }), await G();
  }
}
async function Pt(e) {
  const t = await d(), a = t.activeCall;
  if (!a || a.id !== e || a.phase !== "ACCEPT") return;
  const s = a.callWindowId;
  await chrome.alarms.clear(i.alarms.answerTimeout), await chrome.alarms.clear(i.alarms.rejectClose);
  let n = t.session, o = null;
  if (n) {
    const l = R(H(n));
    n = l.session, o = l.nextEndsAt;
  }
  await c({
    activeCall: null,
    ...n ? { session: n } : {},
    appState: t.session ? "WATCHING" : "IDLE"
  }), o !== null && await chrome.alarms.create(i.alarms.sessionEnd, { when: o }), s !== void 0 && await chrome.windows.remove(s).catch(() => {
  });
}
async function ue(e) {
  const t = await d(), a = t.activeCall;
  if (!a || a.id !== e || a.phase !== "REJECT") return;
  const s = a.callWindowId;
  await chrome.alarms.clear(i.alarms.answerTimeout), await chrome.alarms.clear(i.alarms.rejectClose);
  let n = t.session, o = null;
  if (n) {
    const u = R(H(n));
    n = u.session, o = u.nextEndsAt;
  }
  await c({
    activeCall: null,
    ...n ? { session: n } : {},
    appState: t.session ? "WATCHING" : "IDLE"
  }), o !== null && await chrome.alarms.create(i.alarms.sessionEnd, { when: o });
  const l = await chrome.tabs.get(a.tabId).catch(() => null);
  !Q(a.tab.host) && l !== null && re(l) ? await chrome.tabs.remove(a.tabId).catch(() => {
  }) : l !== null && console.info(
    `[echo] Skipping tab close for protected/allowlisted tab ${a.tabId}`
  ), s !== void 0 && await chrome.windows.remove(s).catch(() => {
  });
}
const _t = /^data:image\/(png|jpe?g|webp|gif|x-icon|vnd\.microsoft\.icon|bmp|avif);/i;
function Rt(e) {
  if (typeof e != "string") return;
  const t = e.trim();
  if (/^https:\/\//i.test(t) || _t.test(t)) return t;
}
let _, E, M = 0;
async function ne(e = {}) {
  const t = M, a = await d(), s = a.auth;
  if (!s)
    return await c({ syncStatus: "local" }), { ok: !1, reason: "Not signed in." };
  if (s.authPaused)
    return await c({ syncStatus: "authPaused" }), { ok: !1, reason: "Session expired — sign in again." };
  const n = await K();
  if (t !== M) return { ok: !1, reason: "Account changed." };
  await c({ syncStatus: "syncing" });
  try {
    const o = await ze(
      e.forceFull ? {} : {
        sinceRev: a.syncMeta.revision,
        sinceSettingsRev: a.syncMeta.settingsRevision
      }
    );
    if (t !== M) return { ok: !1, reason: "Account changed." };
    const l = await d();
    if (!l.auth || l.auth.user.id !== s.user.id)
      return { ok: !1, reason: "Account changed." };
    const r = {
      ...l.syncMeta,
      deviceId: n,
      revision: Math.max(l.syncMeta.revision, o.revision),
      settingsRevision: Math.max(l.syncMeta.settingsRevision, o.settingsRevision),
      serverHasActiveSession: o.unchanged === !0 ? l.syncMeta.serverHasActiveSession : !!o.activeSession
    };
    delete r.lastSyncMessage;
    const u = {
      syncMeta: r,
      syncStatus: "synced"
    };
    if (o.unchanged !== !0 && o.settings) {
      const f = o.settings.languageMode;
      Ie(f) && l.profile.language !== f && (u.profile = { ...l.profile, language: f });
    }
    return await c(u), { ok: !0 };
  } catch (o) {
    if (t !== M) return { ok: !1, reason: "Account changed." };
    const l = await d();
    if (!l.auth || l.auth.user.id !== s.user.id)
      return { ok: !1, reason: "Account changed." };
    const r = o instanceof b && o.status === 401, u = o instanceof Error ? o.message : r ? "Session expired — sign in again." : "Offline — changes stay local.", f = r ? { ...l.auth, authPaused: !0 } : l.auth;
    return await c({
      auth: f,
      syncStatus: r ? "authPaused" : "offline",
      syncMeta: {
        ...l.syncMeta,
        deviceId: n,
        lastSyncMessage: u
      }
    }), { ok: !1, reason: u };
  }
}
function $() {
  _ && (clearTimeout(_), _ = void 0), E && (clearTimeout(E), E = void 0);
}
async function Ee() {
  const e = await d();
  if (e.activeCall)
    if (e.activeCall.phase === "REJECT" && typeof e.activeCall.closeAt == "number" && Date.now() >= e.activeCall.closeAt)
      await ue(e.activeCall.id);
    else {
      const a = e.activeCall.callWindowId;
      a !== void 0 ? await chrome.windows.get(a).catch(() => null) || await ge(e.activeCall.id) : Date.now() > e.activeCall.ringDeadlineAt + 6e4 && await ge(e.activeCall.id);
    }
  const t = await d();
  t.session && (typeof t.session.pauseEndsAt == "number" && Date.now() >= t.session.pauseEndsAt ? await Ne() : D(t.session) || await L({ completed: !0 }));
}
async function k() {
  E && (clearTimeout(E), E = void 0), await chrome.alarms.clear(i.alarms.dwellRecheck);
  const e = await d(), t = {};
  e.suspect && (t.suspect = null, e.session && (t.session = H(e.session))), e.appState === "SUSPECT" && e.session && (t.appState = "WATCHING"), Object.keys(t).length > 0 && await c(t);
}
function Gt(e) {
  if (!e || typeof e != "object" || Array.isArray(e)) return;
  const t = e, a = {};
  return typeof t.heading == "string" && t.heading.trim() && (a.heading = t.heading.trim().slice(0, 160)), typeof t.description == "string" && t.description.trim() && (a.description = t.description.trim().slice(0, 220)), typeof t.excerpt == "string" && t.excerpt.trim() && (a.excerpt = t.excerpt.trim().slice(0, 360)), typeof t.contentType == "string" && t.contentType.trim() && (a.contentType = t.contentType.trim().slice(0, 40)), Object.keys(a).length > 0 ? a : void 0;
}
function Se(e) {
  if (!("dom" in e)) return e;
  const { dom: t, ...a } = e;
  return a;
}
async function Ut(e) {
  const t = le(e.url);
  if (!t) return null;
  try {
    const a = await chrome.tabs.sendMessage(e.id, { type: "ECHO_GET_CONTEXT" });
    if (a && typeof a.host == "string") {
      const s = Gt(a.dom), n = {
        host: a.host || t,
        title: (a.title || e.title || "").slice(0, 300)
      };
      return typeof a.channel == "string" && a.channel.trim() && (n.channel = a.channel.trim().slice(0, 120)), s && (n.dom = s), n;
    }
  } catch {
  }
  return {
    host: t,
    title: (e.title || "").slice(0, 300)
  };
}
async function se() {
  const e = await d(), t = e.suspect;
  if (!t || !D(e.session) || F(e.session) || e.activeCall || !oe(e.profile) || Date.now() - t.since < i.dwellMs - 200) return;
  const [a] = await chrome.tabs.query({ active: !0, lastFocusedWindow: !0 });
  if (!a || a.id !== t.tabId || !re(a)) {
    await k();
    return;
  }
  const s = await chrome.windows.get(a.windowId).catch(() => null);
  if (!s || !s.focused) {
    await k();
    return;
  }
  if (ve(e.session, t.tab.host)) {
    await k();
    return;
  }
  if (!Ae(e.session)) {
    await k();
    return;
  }
  await vt(t);
}
async function Ot() {
  const e = await d();
  if (!e.session) return;
  if (!D(e.session)) {
    await L({ completed: !0 });
    return;
  }
  if (F(e.session) || e.activeCall || Date.now() < e.backoffUntil || !oe(e.profile)) return;
  const [t] = await chrome.tabs.query({ active: !0, lastFocusedWindow: !0 });
  if (!re(t)) {
    await k();
    return;
  }
  const a = await chrome.windows.get(t.windowId).catch(() => null);
  if (!a || !a.focused) {
    await k();
    return;
  }
  const s = le(t.url);
  if (!s || ve(e.session, s)) {
    await k();
    return;
  }
  const n = await Ut(t);
  if (!n || Q(n.host)) {
    await k();
    return;
  }
  const o = dt(e.session.task, n);
  let l = e.classifyCache[o]?.label, r = e.classifyCache[o]?.pDrift ?? 0, u = !1;
  if (l)
    console.info(`[echo] host=${n.host} label=${l} pDrift=${r.toFixed(2)} (cached)`);
  else {
    const T = await Ke({
      task: e.session.task,
      tab: n
    });
    if (T.rateLimited) {
      await c({ backoffUntil: Date.now() + i.backoffOn429Ms });
      return;
    }
    const B = await d();
    if (!B.session || B.session.startedAt !== e.session.startedAt || !D(B.session) || F(B.session) || B.activeCall)
      return;
    l = T.label, r = T.pDrift, u = !!T.fallback, T.fallback || await Ue({
      ...B.classifyCache,
      [o]: { label: l, pDrift: r, at: Date.now() }
    }), console.info(
      `[echo] host=${n.host} label=${l} pDrift=${r.toFixed(2)} source=${T.source ?? "prism"}${T.verified ? " verified=true" : ""}${T.fallback ? " (fallback)" : ""}`
    );
  }
  const f = await d();
  if (!f.session || f.session.startedAt !== e.session.startedAt || !D(f.session) || F(f.session) || f.activeCall)
    return;
  const m = f.session?.lastCallAt !== void 0 && Date.now() - f.session.lastCallAt < i.cooldownMs, g = (f.session?.callsMade ?? 0) >= i.maxCallsPerSession;
  let S;
  u ? S = "AI offline — failing open" : l === "drifting" && (g ? S = "Max calls reached" : m ? S = "Cooldown active" : S = "Calling in 20s");
  const w = Rt(t.favIconUrl), y = n.title ? n.title.slice(0, 80) : void 0, C = Date.now(), x = f.lastCheck?.history ?? [], p = x[x.length - 1], v = p && p.host === n.host && Math.abs(p.p - r) < 5e-3 && C - p.at < 2e3, A = u || v ? x : [
    ...x.slice(-23),
    {
      p: r,
      label: l,
      host: n.host,
      title: y,
      favIconUrl: w,
      at: C
    }
  ];
  if (await c({
    lastCheck: {
      host: n.host,
      title: y,
      favIconUrl: w,
      label: l,
      pDrift: r,
      at: C,
      note: S,
      fallback: u || void 0,
      history: A
    }
  }), l !== "drifting") {
    await k();
    return;
  }
  const h = await d();
  if (h.activeCall || !D(h.session) || F(h.session))
    return;
  if (!Ae(h.session)) {
    await k();
    return;
  }
  if (h.suspect && h.suspect.tabId === t.id && h.suspect.tab.host === n.host) {
    (h.suspect.tab.title !== n.title || h.suspect.tab.channel !== n.channel || Math.abs(h.suspect.pDrift - r) >= 0.01) && await Ge({
      ...h.suspect,
      tab: Se(n),
      pDrift: r
    }), Date.now() - h.suspect.since >= i.dwellMs && await se();
    return;
  }
  const N = Date.now(), U = {
    tabId: t.id,
    windowId: t.windowId,
    tab: Se(n),
    since: N,
    pDrift: r
  };
  await c({
    ...h.session ? { session: yt(h.session, n.host, N) } : {},
    suspect: U,
    appState: "SUSPECT"
  }), E && clearTimeout(E), E = setTimeout(() => {
    se();
  }, i.dwellMs), await chrome.alarms.create(i.alarms.dwellRecheck, { delayInMinutes: 0.5 });
}
function I() {
  _ && clearTimeout(_), _ = setTimeout(() => {
    Ot();
  }, i.debounceMs);
}
function de() {
  chrome.sidePanel?.setPanelBehavior({ openPanelOnActionClick: !0 }).catch(() => {
  });
}
de();
chrome.runtime.onInstalled.addListener((e) => {
  de(), e.reason === "install" && (async () => {
    const { auth: t } = await d();
    t || await chrome.tabs.create({ url: chrome.runtime.getURL("auth.html?mode=signup") });
  })();
});
chrome.runtime.onStartup.addListener(() => {
  de(), Ee();
});
chrome.tabs.onActivated.addListener(() => {
  I();
});
chrome.tabs.onUpdated.addListener((e, t, a) => {
  a.active && (t.title !== void 0 || t.url !== void 0 || t.status === "complete") && I();
});
chrome.windows.onFocusChanged.addListener((e) => {
  if (e === chrome.windows.WINDOW_ID_NONE) {
    k();
    return;
  }
  I();
});
chrome.windows.onRemoved.addListener((e) => {
  Tt(e).then(() => I());
});
chrome.alarms.onAlarm.addListener((e) => {
  e.name === i.alarms.sessionEnd ? L({ completed: !0 }) : e.name === i.alarms.breakEnd ? Ne().then(() => I()) : e.name === i.alarms.dwellRecheck ? se() : e.name === i.alarms.ringTimeout ? At() : e.name === i.alarms.answerTimeout ? Nt() : e.name === i.alarms.rejectClose ? (async () => {
    const a = (await d()).activeCall;
    !a || a.phase !== "REJECT" || typeof a.closeAt != "number" || (Date.now() >= a.closeAt ? (await ue(a.id), I()) : await chrome.alarms.create(i.alarms.rejectClose, { delayInMinutes: 0.5 }));
  })() : (e.name === i.alarms.graceEnd || e.name === i.alarms.cooldownEnd) && I();
});
chrome.runtime.onMessage.addListener((e, t, a) => ((async () => {
  switch (e.type) {
    case "GET_STATE": {
      await Ee(), a(await _e());
      return;
    }
    case "AUTH_SIGNUP": {
      if ((await d()).session) {
        a({
          ok: !1,
          reason: "End the active session before creating or switching accounts."
        });
        return;
      }
      try {
        const n = await Fe({
          email: e.email,
          password: e.password,
          displayName: e.displayName
        });
        if (n.needsEmailConfirmation) {
          a({
            ok: !0,
            needsEmailConfirmation: !0,
            user: n.user,
            message: n.message
          });
          return;
        }
        M += 1;
        const o = await K(), l = {
          token: n.token,
          ...n.refreshToken ? { refreshToken: n.refreshToken } : {},
          user: n.user,
          authPaused: !1
        };
        await c({
          auth: l,
          syncStatus: "syncing",
          syncMeta: {
            deviceId: o,
            revision: 0,
            settingsRevision: 0,
            serverHasActiveSession: !1
          }
        }), await ne({ forceFull: !0 }), a({ ok: !0, needsEmailConfirmation: !1, user: n.user });
      } catch (n) {
        const o = n instanceof b ? n.status : 0, l = n instanceof b ? n.code : void 0, r = n instanceof Error ? n.message : "Could not create account.";
        a({ ok: !1, status: o, code: l, reason: r });
      }
      return;
    }
    case "AUTH_LOGIN": {
      const s = await d();
      if (s.session) {
        a({
          ok: !1,
          reason: "End the active session before signing in or switching accounts."
        });
        return;
      }
      try {
        const n = await We({
          email: e.email,
          password: e.password
        });
        M += 1;
        const o = await K(), l = {
          token: n.token,
          ...n.refreshToken ? { refreshToken: n.refreshToken } : {},
          user: n.user,
          authPaused: !1
        }, r = s.auth?.user.id === n.user.id;
        await c({
          auth: l,
          syncStatus: "syncing",
          syncMeta: {
            deviceId: o,
            revision: r ? s.syncMeta.revision : 0,
            settingsRevision: r ? s.syncMeta.settingsRevision : 0,
            serverHasActiveSession: !1
          }
        }), await ne({ forceFull: !0 }), a({ ok: !0, user: n.user });
      } catch (n) {
        const o = n instanceof b ? n.status : 0, l = n instanceof b ? n.code : void 0, r = n instanceof Error ? n.message : "Could not sign in.";
        a({ ok: !1, status: o, code: l, reason: r });
      }
      return;
    }
    case "AUTH_LOGOUT": {
      const s = await d();
      if (s.session) {
        a({
          ok: !1,
          reason: "End the active session before signing out."
        });
        return;
      }
      const n = s.auth?.token;
      M += 1;
      const o = await K();
      await c({
        auth: null,
        syncStatus: "local",
        syncMeta: {
          deviceId: o,
          revision: 0,
          settingsRevision: 0,
          serverHasActiveSession: !1
        }
      }), n && await Je(n).catch(() => {
      }), a({ ok: !0 });
      return;
    }
    case "SYNC_NOW": {
      const s = await ne({ forceFull: !0 });
      a(s);
      return;
    }
    case "AUTH_CLEAR_MESSAGES": {
      const s = await d();
      if (s.syncMeta.lastSyncMessage) {
        const n = { ...s.syncMeta };
        delete n.lastSyncMessage, await c({ syncMeta: n });
      }
      a({ ok: !0 });
      return;
    }
    case "START_SESSION": {
      if (!(await d()).auth) {
        a({
          ok: !1,
          reason: "Please sign up or sign in to use Echo."
        });
        return;
      }
      $();
      const n = await wt({
        task: e.task,
        durationMin: e.durationMin,
        language: e.language
      });
      I(), a({ ok: !0, session: n });
      return;
    }
    case "END_SESSION": {
      $(), await L(), a({ ok: !0 });
      return;
    }
    case "TAKE_BREAK": {
      $();
      const s = await me();
      a(s);
      return;
    }
    case "CALL_ANSWERED": {
      await Mt(e.callId), a({ ok: !0 });
      return;
    }
    case "CALL_DECLINED": {
      await Lt(e.callId), a({ ok: !0 });
      return;
    }
    case "CALL_BREAK": {
      const s = await me();
      a(s);
      return;
    }
    case "CALL_PHASE": {
      const n = (await d()).activeCall;
      if (n && n.id === e.callId) {
        if (!(n.phase === "SPEAKING" && e.phase === "LISTENING" || (n.phase === "SPEAKING" || n.phase === "LISTENING") && e.phase === "JUDGING") || !It(n.phase, e.phase)) {
          console.warn(
            `[echo] Ignoring invalid CALL_PHASE transition ${n.phase} -> ${e.phase} for ${n.id}`
          ), a({ ok: !1, error: "Invalid phase transition" });
          return;
        }
        if (e.phase === "LISTENING") {
          const l = Date.now() + i.answerTimeoutMs;
          await chrome.alarms.create(i.alarms.answerTimeout, { when: l }), await c({
            activeCall: { ...n, phase: e.phase, answerDeadlineAt: l }
          });
        } else
          await chrome.alarms.clear(i.alarms.answerTimeout), await c({
            activeCall: { ...n, phase: e.phase, answerDeadlineAt: void 0 }
          });
      }
      a({ ok: !0 });
      return;
    }
    case "CALL_JUDGE_RESULT": {
      await Dt({
        callId: e.callId,
        transcript: e.transcript,
        verdict: e.verdict,
        repeated: e.repeated,
        needsRepeat: e.needsRepeat,
        rateLimited: e.rateLimited,
        reply: e.reply,
        analysis: e.analysis
      }), a({ ok: !0 });
      return;
    }
    case "CALL_REPLY_FINISHED": {
      const s = await Bt(e.callId);
      a({ ok: !0, closeAt: s });
      return;
    }
    case "CALL_FINISH_ACCEPT": {
      await Pt(e.callId), I(), a({ ok: !0 });
      return;
    }
    case "CALL_EXECUTE_REJECT": {
      await ue(e.callId), I(), a({ ok: !0 });
      return;
    }
    case "DISMISS_CELEBRATION": {
      await St(), a({ ok: !0 });
      return;
    }
    case "VOICE_DELETED": {
      if (e.onlyClone) {
        const n = { ...(await d()).profile };
        delete n.voiceId, delete n.consentAt, delete n.pendingDeleteVoiceId, await te(n), oe(n) || ($(), await L());
      } else
        $(), await te({}), await L();
      a({ ok: !0 });
      return;
    }
    case "VOICE_DELETE_FAILED": {
      const s = (await d()).profile, n = {
        ...s,
        voiceId: s.voiceId || e.voiceId,
        pendingDeleteVoiceId: e.voiceId
      };
      await te(n), a({ ok: !0 });
      return;
    }
    default:
      a({ ok: !1, error: "Unknown message" });
  }
})(), !0));
