const Me = {}, Le = "https://backend-echo-2z00.onrender.com";
function xe() {
  const e = typeof import.meta < "u" && Me ? "https://backend-echo-2z00.onrender.com" : void 0;
  return (typeof e == "string" && e.trim() ? e.trim() : Le).replace(/\/+$/, "");
}
const o = {
  apiBaseUrl: xe(),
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
}, De = {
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
async function q(e) {
  const t = await chrome.storage.local.get(e), a = {};
  for (const s of e)
    a[s] = t[s] !== void 0 ? t[s] : De[s];
  return a;
}
async function d() {
  return q([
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
const Pe = 200;
function Re(e, t = Pe) {
  if (t <= 0) return {};
  const a = Object.entries(e);
  return a.length <= t ? e : (a.sort((s, n) => n[1].at - s[1].at), Object.fromEntries(a.slice(0, t)));
}
async function _e() {
  return q([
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
async function Y() {
  const { syncMeta: e } = await q(["syncMeta"]);
  if (e.deviceId && e.deviceId.trim())
    return e.deviceId;
  const t = Be();
  return await c({ syncMeta: { ...e, deviceId: t } }), t;
}
async function W() {
  return (await q(["auth"])).auth;
}
async function ee(e) {
  await c({ auth: e });
}
async function V(e) {
  await c({ syncStatus: e });
}
async function c(e) {
  await chrome.storage.local.set(e);
}
async function te(e) {
  await c({ profile: e });
}
async function Ge(e) {
  await c({ appState: e });
}
async function je(e) {
  await c({ suspect: e });
}
async function X(e) {
  await c({ activeCall: e });
}
async function Ue(e) {
  await c({ classifyCache: Re(e) });
}
function Oe(e, t) {
  const a = /* @__PURE__ */ new Set(), s = [], n = (i) => {
    const l = i?.trim();
    if (!l) return;
    const r = l.toLowerCase();
    a.has(r) || (a.add(r), s.push(l.slice(0, 300)));
  };
  for (const i of e)
    n(i.reply);
  if (t)
    for (const i of t)
      n(i);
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
async function J(e, t) {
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
function he(e) {
  if (typeof e != "string") return null;
  const t = e.trim();
  return t.length > 0 ? t : null;
}
function $e(e) {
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
  return t.settings !== void 0 && (s.settings = t.settings && typeof t.settings == "object" && !Array.isArray(t.settings) ? t.settings : null), "activeSession" in t && (s.activeSession = t.activeSession && typeof t.activeSession == "object" && !Array.isArray(t.activeSession) ? t.activeSession : null), "activeDeviceId" in t && (s.activeDeviceId = he(t.activeDeviceId)), "activeCallDeviceId" in t && (s.activeCallDeviceId = he(t.activeCallDeviceId)), typeof t.updatedAt == "string" && (s.updatedAt = t.updatedAt), typeof t.serverNow == "string" && (s.serverNow = t.serverNow), s;
}
function Ie(e) {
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
    user: Ie(t.user)
  };
  return typeof t.refreshToken == "string" && t.refreshToken.trim() && (a.refreshToken = t.refreshToken), a;
}
let U = null;
async function Fe() {
  return U || (U = (async () => {
    const e = await W();
    if (!e || !e.refreshToken)
      return e && !e.authPaused && (await ee({ ...e, authPaused: !0 }), await V("authPaused")), !1;
    try {
      const t = await P(
        `${o.apiBaseUrl}/api/auth/refresh`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ refreshToken: e.refreshToken })
        },
        o.timeouts.auth
      );
      if (t.status === 400 || t.status === 401) {
        const i = await W();
        return i && i.user.id === e.user.id && (await ee({ ...i, authPaused: !0 }), await V("authPaused")), !1;
      }
      if (t.status === 429 || t.status === 502 || t.status === 503 || !t.ok)
        return await V("offline"), !1;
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
      return await V("offline"), !1;
    }
  })().finally(() => {
    U = null;
  }), U);
}
async function z(e, t, a = {}) {
  const s = a.timeoutMs ?? o.timeouts.sync, n = a.includeAuth === !0, i = `${o.apiBaseUrl}${e}`, l = (g) => {
    const S = new Headers(t.headers);
    return g ? S.set("Authorization", `Bearer ${g}`) : S.delete("Authorization"), S;
  };
  if (!n)
    return P(i, { ...t, headers: l(void 0) }, s);
  let r = a.tokenOverride;
  if (!r) {
    const g = await W();
    if (!g || g.authPaused)
      throw new b("Session expired — sign in again.", 401, "AUTH_PAUSED");
    r = g.token;
  }
  const u = await P(i, { ...t, headers: l(r) }, s);
  if (u.status !== 401 || a.tokenOverride || !await Fe())
    return u;
  const m = await W();
  return !m || m.authPaused ? u : P(i, { ...t, headers: l(m.token) }, s);
}
async function We(e) {
  const t = {
    email: e.email.trim(),
    password: e.password
  }, a = e.displayName?.trim();
  a && (t.displayName = a.slice(0, 80));
  const s = await z(
    "/api/auth/signup",
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(t)
    },
    { timeoutMs: o.timeouts.auth, includeAuth: !1 }
  );
  if (s.status === 202) {
    const n = await s.json();
    return {
      needsEmailConfirmation: !0,
      user: Ie(n.user),
      message: n.message?.trim() || "Check your email to confirm your account, then sign in here."
    };
  }
  if (!s.ok)
    throw await J(s, "Could not create account");
  return {
    needsEmailConfirmation: !1,
    ...ie(await s.json())
  };
}
async function Je(e) {
  const t = await z(
    "/api/auth/login",
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        email: e.email.trim(),
        password: e.password
      })
    },
    { timeoutMs: o.timeouts.auth, includeAuth: !1 }
  );
  if (!t.ok)
    throw await J(t, "Could not sign in");
  return ie(await t.json());
}
async function ze(e) {
  const t = await z(
    "/api/auth/logout",
    { method: "POST" },
    {
      timeoutMs: o.timeouts.auth,
      includeAuth: !!e,
      tokenOverride: e
    }
  );
  if (!t.ok && t.status !== 204 && t.status !== 401)
    throw await J(t, "Could not sign out");
}
async function Ke(e = {}) {
  const t = new URLSearchParams();
  typeof e.sinceRev == "number" && Number.isFinite(e.sinceRev) && t.set("sinceRev", String(e.sinceRev)), typeof e.sinceSettingsRev == "number" && Number.isFinite(e.sinceSettingsRev) && t.set("sinceSettingsRev", String(e.sinceSettingsRev));
  const a = t.toString() ? `?${t.toString()}` : "", s = await z(
    `/api/sync/state${a}`,
    { method: "GET" },
    { timeoutMs: o.timeouts.sync, includeAuth: !0 }
  );
  if (!s.ok)
    throw await J(s, "Could not sync account state");
  return $e(await s.json());
}
async function Ve(e) {
  const t = await z(
    "/api/sync/settings",
    {
      method: "PUT",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(e)
    },
    { timeoutMs: o.timeouts.sync, includeAuth: !0 }
  );
  if (!t.ok)
    throw await J(t, "Could not update account settings");
  if (t.status === 204)
    return {};
  try {
    const a = await t.json();
    return typeof a?.settingsRevision == "number" && Number.isFinite(a.settingsRevision) ? { settingsRevision: a.settingsRevision } : {};
  } catch {
    return {};
  }
}
async function Ye(e) {
  try {
    const t = await P(
      `${o.apiBaseUrl}/api/classify`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(e)
      },
      o.timeouts.classify
    );
    return t.status === 429 ? { label: "on_task", pDrift: 0, rateLimited: !0, fallback: !0 } : t.ok ? await t.json() : { label: "on_task", pDrift: 0, fallback: !0 };
  } catch {
    return { label: "on_task", pDrift: 0, fallback: !0 };
  }
}
const me = {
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
async function Xe(e) {
  const t = me[e.language] ?? me["en-IN"], a = (e.callNumber <= 1 ? t[0] : t[1]).replace("{task}", () => e.task), s = Oe(e.history ?? [], e.recentReplies), n = {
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
    const i = await P(
      `${o.apiBaseUrl}/api/opening`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(n)
      },
      o.timeouts.opening
    );
    return i.status === 429 ? { text: a, audioB64: "", fallback: !0, rateLimited: !0 } : i.ok ? await i.json() : { text: a, audioB64: "", fallback: !0 };
  } catch {
    return { text: a, audioB64: "", fallback: !0 };
  }
}
const qe = [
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
function Ce(e) {
  return !!(e && qe.some((t) => t.code === e));
}
function oe(e) {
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
function le(e) {
  return oe(e) !== null;
}
function Qe(e) {
  const t = oe(e);
  if (!t) return null;
  if (t.source === "clone")
    return { source: "clone", voiceId: t.voiceId };
  const a = t.speakerName?.trim();
  return {
    source: "bulbul",
    speakerId: t.speaker,
    ...a ? { displayName: a } : {}
  };
}
function Ze(e, t) {
  let a = { ...e }, s = !1;
  const n = t.languageMode;
  Ce(n) && a.language !== n && (a.language = n, s = !0);
  const i = t.voiceProfile;
  if (i && typeof i == "object" && !Array.isArray(i)) {
    const l = i.source === "clone" || i.source === "bulbul" ? i.source : void 0, r = typeof i.voiceId == "string" && i.voiceId.trim() ? i.voiceId.trim() : void 0, u = typeof i.speakerId == "string" && i.speakerId.trim() ? i.speakerId.trim() : void 0, f = typeof i.displayName == "string" && i.displayName.trim() ? i.displayName.trim() : void 0;
    if (l === "clone" && r)
      (a.voiceSource !== "clone" || a.voiceId !== r) && (a = { ...a, voiceSource: "clone", voiceId: r }, s = !0);
    else if (l === "bulbul" && u) {
      const m = f !== void 0 ? f : a.speaker === u ? a.speakerName : void 0;
      (a.voiceSource !== "bulbul" || a.speaker !== u || a.speakerName !== m) && (a = { ...a, voiceSource: "bulbul", speaker: u }, m !== void 0 ? a.speakerName = m : delete a.speakerName, s = !0);
    }
  }
  return s ? a : null;
}
const et = [
  "chrome://",
  "chrome-extension://",
  "edge://",
  "about:",
  "devtools://",
  "view-source:",
  "chrome-search://"
];
function re(e) {
  if (!e) return null;
  const t = e.toLowerCase();
  if (et.some((a) => t.startsWith(a)))
    return null;
  try {
    const a = new URL(e);
    return a.protocol !== "http:" && a.protocol !== "https:" ? null : a.hostname.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  } catch {
    return null;
  }
}
const tt = /\.(gov|mil)$|(^|\.)(gov|gouv|gob|govt|go|gv|mil|nic|gc)\.[a-z]{2}$/, at = /\.(bank|insurance)$|(^|\.)(bank|fin)\.[a-z]{2}$/, nt = /(^|\.)nhs\.[a-z]{2}$/, st = /* @__PURE__ */ new Set(["europa.eu", "who.int", "un.org"]), it = /* @__PURE__ */ new Set(["nhs.uk", "mychart.com"]), ot = /* @__PURE__ */ new Set([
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
]), lt = /* @__PURE__ */ new Set([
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
]), rt = /* @__PURE__ */ new Set([
  "github.com",
  "stackoverflow.com",
  "developer.mozilla.org",
  "localhost",
  "127.0.0.1"
]), ct = /^(netbanking|onlinebanking|ebanking|ibank|ibanking|mybank|banking|checkout|payments|billing)\./, ut = /^(sso|oauth|signin|login|auth|2fa|mfa|vault)\./, dt = /^webmail\./;
function O(e, t) {
  for (const a of t)
    if (e === a || e.endsWith(`.${a}`)) return !0;
  return !1;
}
function ft(e) {
  const t = e.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  return t ? tt.test(t) || O(t, st) ? "government" : nt.test(t) || O(t, it) ? "health" : at.test(t) || ct.test(t) ? "banking" : ut.test(t) || O(t, lt) ? "security" : dt.test(t) || O(t, ot) ? "email" : !O(t, rt) && o.defaultAllowlist.some((a) => t === a || t.endsWith(`.${a}`)) ? "banking" : null : null;
}
function ht(e) {
  return ft(e) !== null;
}
function Q(e) {
  const t = e.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  return t === "[::1]" || t === "::1" || /^127\.\d{1,3}\.\d{1,3}\.\d{1,3}$/.test(t) || ht(t) ? !0 : o.defaultAllowlist.some(
    (a) => t === a || t.endsWith(`.${a}`)
  );
}
function ce(e) {
  if (!e || e.id === void 0 || !e.url || e.incognito) return !1;
  const t = re(e.url);
  return !(!t || Q(t));
}
function mt(e) {
  let t = 2166136261;
  for (let a = 0; a < e.length; a++)
    t ^= e.charCodeAt(a), t = Math.imul(t, 16777619);
  return (t >>> 0).toString(36);
}
function wt(e, t) {
  const a = `${t.host}::${t.title}::${e}`.toLowerCase();
  if (!t.dom) return a;
  const n = [
    t.dom.heading ?? "",
    t.dom.description ?? "",
    t.dom.contentType ?? "",
    t.dom.excerpt ?? ""
  ].join("").trim().toLowerCase();
  return n ? `${a}::d:${mt(n)}` : a;
}
function Ae(e, t, a = Date.now()) {
  const s = e.grace[t.toLowerCase()];
  return typeof s == "number" && s > a;
}
function Ne(e, t = Date.now()) {
  return !(e.callsMade >= o.maxCallsPerSession || e.lastCallAt && t - e.lastCallAt < o.cooldownMs);
}
function B(e, t = Date.now()) {
  return e ? typeof e.callPausedAt == "number" ? !0 : e.endsAt > t : !1;
}
function F(e, t = Date.now()) {
  return typeof e.pauseEndsAt == "number" && e.pauseEndsAt > t;
}
function yt(e) {
  const t = Math.max(0, Math.round(e / 1e3));
  if (t < 60) return `${t}s`;
  const a = Math.floor(t / 3600), s = Math.floor(t % 3600 / 60), n = t % 60;
  return a > 0 ? s > 0 ? `${a}h ${s}m` : `${a}h` : n > 0 && s < 5 ? `${s}m ${n}s` : `${s}m`;
}
const pt = {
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
function bt(e) {
  const t = Ce(e.language) ? e.language : "en-IN", a = pt[t], s = e.completed !== !1, n = Math.max(0, e.callsMade || 0), i = Math.max(e.driftCount ?? 0, n), l = e.driftedHosts ?? [], r = Array.isArray(e.excuses) ? e.excuses : [], u = r.filter((j) => j.verdict === "accept").length, f = r.filter((j) => j.verdict === "reject").length, m = !!e.breakUsed, g = Math.max(6e4, (e.durationMin ?? 25) * 6e4), S = e.startedAt !== void 0 && e.endedAt >= e.startedAt ? Math.max(1e3, e.endedAt - e.startedAt) : g, w = Math.max(1e3, S - Math.max(0, e.callPausedMs ?? 0)), y = Math.min(w, Math.max(0, e.driftMs ?? 0)), C = w > 0 ? y / w : 0, H = Math.round(Math.max(0, Math.min(100, (1 - C) * 100)));
  let p;
  n === 0 && i === 0 ? p = "locked_in" : n >= 3 || f >= 2 || C >= 0.25 ? p = "turbulent" : n === 0 || n === 1 && f === 0 ? p = "steady" : p = "tested";
  let A = "", N = "", h = "", E = "sky";
  return s ? p === "locked_in" ? (E = "sea", A = a.lockedInBadge, N = a.lockedInHeadline, h = a.lockedInSubtitle) : p === "steady" ? (E = "sky", n === 0 ? (A = a.steadySelfBadge, N = a.steadySelfHeadline, h = a.steadySelfSubtitle) : (A = a.steadyCallBadge, N = a.steadyCallHeadline, h = a.steadyCallSubtitle)) : p === "tested" ? (E = "sky", A = a.testedBadge, N = a.testedHeadline, h = a.testedSubtitle) : (E = "coral", A = a.turbulentBadge, N = a.turbulentHeadline, h = a.turbulentSubtitle) : (E = p === "turbulent" ? "coral" : p === "locked_in" ? "sea" : "sky", A = a.earlyBadge, N = a.earlyHeadline, h = a.earlySubtitle(yt(w))), {
    tier: p,
    completed: s,
    language: t,
    focusPct: H,
    elapsedMs: w,
    plannedMs: g,
    driftMs: y,
    driftCount: i,
    callsMade: n,
    acceptedCount: u,
    rejectedCount: f,
    breakUsed: m,
    driftedHosts: l,
    badge: A,
    headline: N,
    subtitle: h,
    theme: E
  };
}
async function gt(e) {
  const { auth: t } = await d(), a = Date.now(), s = Math.round(Number(e.durationMin)), n = Number.isFinite(s) ? Math.min(o.sessionMaxMinutes, Math.max(o.sessionMinMinutes, s)) : o.sessionPresetMinutes[0], i = a + n * 6e4, l = {
    task: e.task.trim(),
    startedAt: a,
    durationMin: n,
    endsAt: i,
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
  }), await ue(), await chrome.alarms.clear(o.alarms.breakEnd), await chrome.alarms.clear(o.alarms.dwellRecheck), await chrome.alarms.clear(o.alarms.ringTimeout), await chrome.alarms.clear(o.alarms.answerTimeout), await chrome.alarms.clear(o.alarms.rejectClose), await chrome.alarms.clear(o.alarms.graceEnd), await chrome.alarms.clear(o.alarms.cooldownEnd), await chrome.alarms.create(o.alarms.sessionEnd, { when: i }), l;
}
let ae = !1;
function Z(e, t) {
  const a = e.driftMs ?? 0;
  if (typeof e.driftStartedAt != "number") return a;
  const s = Math.max(0, t - e.driftStartedAt);
  return a + s;
}
function St(e, t, a = Date.now()) {
  const s = t.trim().toLowerCase(), n = e.driftedHosts ?? [], i = s && !n.includes(s) && n.length < 10 ? [...n, s] : n;
  return {
    ...e,
    driftCount: (e.driftCount ?? 0) + 1,
    driftMs: Z(e, a),
    driftStartedAt: a,
    driftedHosts: i
  };
}
function x(e, t = Date.now()) {
  if (typeof e.driftStartedAt != "number") return e;
  const a = {
    ...e,
    driftMs: Z(e, t)
  };
  return delete a.driftStartedAt, a;
}
function kt(e, t = Date.now()) {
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
function _(e, t = Date.now()) {
  if (typeof e.callPausedAt != "number")
    return { session: e, nextEndsAt: null };
  const a = Math.max(0, t - e.callPausedAt), s = Math.max(
    1e3,
    typeof e.callRemainingMs == "number" ? e.callRemainingMs : Math.max(0, e.endsAt - e.callPausedAt)
  ), n = t + s, i = {
    ...e,
    endsAt: n,
    callPausedTotalMs: (e.callPausedTotalMs ?? 0) + a
  };
  return delete i.callPausedAt, delete i.callRemainingMs, { session: i, nextEndsAt: n };
}
function vt(e, t, a = Date.now()) {
  const s = a + o.graceMs;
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
function K(e, t, a = Date.now()) {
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
async function It(e) {
  const { theme: t } = bt(e), a = t === "sea" ? "#2d8f8b" : t === "coral" ? "#c94a34" : "#0075de";
  await chrome.action.setBadgeBackgroundColor({ color: a }).catch(() => {
  }), await chrome.action.setBadgeText({ text: "✓" }).catch(() => {
  });
}
async function ue() {
  await chrome.action.setBadgeText({ text: "" }).catch(() => {
  });
}
async function Ct() {
  await c({ pendingCelebration: !1 }), await ue();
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
      const i = t.activeCall?.callWindowId;
      await c({
        ...n ? { lastSummary: n } : {},
        session: null,
        suspect: null,
        activeCall: null,
        classifyCache: {},
        lastCheck: null,
        pendingCelebration: !!(n && s),
        appState: "IDLE"
      }), await chrome.alarms.clearAll(), i !== void 0 && await chrome.windows.remove(i).catch(() => {
      }), n && s ? await It(n) : await ue();
    } finally {
      ae = !1;
    }
  }
}
async function we() {
  const e = await d();
  if (!e.session)
    return { ok: !1, reason: "No active session" };
  if (e.session.breakUsed)
    return { ok: !1, reason: "Break already used this session" };
  const t = Date.now(), a = t + o.breakMs, s = typeof e.session.callPausedAt == "number", n = s ? Math.max(
    1e3,
    typeof e.session.callRemainingMs == "number" ? e.session.callRemainingMs : Math.max(0, e.session.endsAt - e.session.callPausedAt)
  ) : null, i = n !== null ? t + n : e.session.endsAt, l = s ? Math.max(0, t - e.session.callPausedAt) : 0, r = {
    ...e.session,
    endsAt: i,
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
  }), await chrome.alarms.clear(o.alarms.dwellRecheck), await chrome.alarms.clear(o.alarms.ringTimeout), await chrome.alarms.clear(o.alarms.answerTimeout), await chrome.alarms.clear(o.alarms.rejectClose), await chrome.alarms.create(o.alarms.breakEnd, { when: a }), s && await chrome.alarms.create(o.alarms.sessionEnd, { when: i }), u !== void 0 && await chrome.windows.remove(u).catch(() => {
  }), { ok: !0, pauseEndsAt: a };
}
async function Ee() {
  const e = await d();
  if (!e.session) {
    await Ge("IDLE");
    return;
  }
  if (typeof e.session.callPausedAt != "number" && Date.now() >= e.session.endsAt) {
    await L({ completed: !0 });
    return;
  }
  const t = { ...e.session };
  delete t.pauseEndsAt, await c({ session: t, appState: "WATCHING" });
}
const At = {
  RINGING: ["SPEAKING", "LISTENING", "ACCEPT", "REJECT"],
  SPEAKING: ["SPEAKING", "LISTENING", "JUDGING", "REJECT"],
  LISTENING: ["LISTENING", "JUDGING", "REJECT"],
  JUDGING: ["SPEAKING", "LISTENING", "ACCEPT", "REJECT"],
  ACCEPT: [],
  REJECT: []
};
function Nt(e, t) {
  return At[e].includes(t);
}
async function G() {
  await chrome.alarms.create(o.alarms.rejectClose, { delayInMinutes: 0.5 });
}
const ye = {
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
}, pe = {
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
}, be = {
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
}, ge = {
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
function Et() {
  return `call-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
}
async function Tt(e) {
  if (Q(e.tab.host)) return null;
  const t = await d(), a = oe(t.profile);
  if (!t.session || !a || t.activeCall) return null;
  const s = Date.now(), n = t.session.callsMade + 1, { dom: i, ...l } = e.tab, r = {
    id: Et(),
    tabId: e.tabId,
    windowId: e.windowId,
    tab: l,
    task: t.session.task,
    language: t.session.language,
    callNumber: n,
    round: 1,
    ringDeadlineAt: s + o.ringTimeoutMs,
    phase: "RINGING"
  }, u = t.session.callsMade, f = t.session.lastCallAt, m = x(t.session, s), { session: g, didPause: S } = kt(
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
  }), S && await chrome.alarms.clear(o.alarms.sessionEnd), await chrome.alarms.create(o.alarms.ringTimeout, { when: r.ringDeadlineAt }), await chrome.alarms.create(o.alarms.cooldownEnd, { when: s + o.cooldownMs });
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
      y && y.id === r.id && await X({ ...y, callWindowId: w.id });
    }
  } catch {
    await chrome.alarms.clear(o.alarms.ringTimeout), await chrome.alarms.clear(o.alarms.cooldownEnd);
    const w = (await d()).session;
    if (w) {
      const { session: y, nextEndsAt: C } = _({
        ...w,
        callsMade: u,
        lastCallAt: f
      });
      await c({
        activeCall: null,
        session: y,
        appState: "WATCHING"
      }), C !== null && await chrome.alarms.create(o.alarms.sessionEnd, { when: C });
    } else
      await c({
        activeCall: null,
        appState: "WATCHING"
      });
    return null;
  }
  return (async () => {
    const w = await Xe({
      voice: a,
      language: t.session.language,
      tab: l,
      task: t.session.task,
      callNumber: n,
      history: t.session.excuses
    });
    w.rateLimited && await c({ backoffUntil: Date.now() + o.backoffOn429Ms });
    const y = (await d()).activeCall;
    y && y.id === r.id && await X({ ...y, opening: w });
  })(), r;
}
async function Mt() {
  const e = await d(), t = e.activeCall;
  if (!t || t.phase !== "RINGING") return;
  const a = ye[t.language] ?? ye["en-IN"], s = Date.now() + o.rejectCountdownSec * 1e3, n = e.session ? K(e.session, {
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
async function Se(e) {
  const t = await d();
  if (!t.activeCall || e && t.activeCall.id !== e) return;
  await chrome.alarms.clear(o.alarms.ringTimeout), await chrome.alarms.clear(o.alarms.answerTimeout), await chrome.alarms.clear(o.alarms.rejectClose);
  let a = t.session, s = null;
  if (a) {
    const n = _(x(a));
    a = n.session, s = n.nextEndsAt;
  }
  await c({
    activeCall: null,
    ...a ? { session: a } : {},
    appState: t.session ? "WATCHING" : "IDLE"
  }), s !== null && await chrome.alarms.create(o.alarms.sessionEnd, { when: s });
}
async function Lt() {
  const e = await d(), t = e.activeCall;
  if (!t || t.phase !== "LISTENING") return;
  const a = pe[t.language] ?? pe["en-IN"], s = Date.now() + o.rejectCountdownSec * 1e3, n = e.session ? K(e.session, {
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
function xt(e) {
  return be[e] ?? be["en-IN"];
}
async function Ht(e) {
  const t = await d(), a = t.activeCall;
  if (!a || a.callWindowId !== e) return;
  if (await chrome.alarms.clear(o.alarms.ringTimeout), await chrome.alarms.clear(o.alarms.answerTimeout), a.phase === "ACCEPT" || !t.session) {
    await chrome.alarms.clear(o.alarms.rejectClose);
    let u = t.session, f = null;
    if (u) {
      const m = _(x(u));
      u = m.session, f = m.nextEndsAt;
    }
    await c({
      activeCall: null,
      ...u ? { session: u } : {},
      appState: t.session ? "WATCHING" : "IDLE"
    }), f !== null && await chrome.alarms.create(o.alarms.sessionEnd, { when: f });
    return;
  }
  const s = a.phase === "REJECT", n = s ? void 0 : K(t.session, {
    text: "(call closed)",
    host: a.tab.host,
    verdict: "reject"
  }), i = s && a.reply ? { ...a.reply, audioB64: "" } : { text: xt(a.language), audioB64: "", fallback: !0 }, l = {
    ...a,
    phase: "REJECT",
    verdict: "reject",
    reply: i,
    closeAt: Date.now() + o.rejectCountdownSec * 1e3,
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
      f && f.id === a.id && await X({ ...f, callWindowId: u.id });
      return;
    }
  } catch {
  }
  const r = await d();
  if (r.activeCall && r.activeCall.id === a.id) {
    await chrome.alarms.clear(o.alarms.rejectClose);
    let u = r.session, f = null;
    if (u) {
      const m = _(x(u));
      u = m.session, f = m.nextEndsAt;
    }
    await c({
      activeCall: null,
      ...u ? { session: u } : {},
      appState: r.session ? "WATCHING" : "IDLE"
    }), f !== null && await chrome.alarms.create(o.alarms.sessionEnd, { when: f });
  }
}
async function Dt(e) {
  const a = (await d()).activeCall;
  !a || a.id !== e || a.phase !== "RINGING" || (await chrome.alarms.clear(o.alarms.ringTimeout), await c({
    activeCall: { ...a, phase: "SPEAKING" },
    appState: "LISTENING"
  }));
}
async function Bt(e) {
  const t = await d(), a = t.activeCall;
  if (!a || a.id !== e || a.phase !== "RINGING") return;
  await chrome.alarms.clear(o.alarms.ringTimeout);
  const s = ge[a.language] ?? ge["en-IN"], n = Date.now() + o.rejectCountdownSec * 1e3, i = t.session ? K(t.session, {
    text: "(declined)",
    host: a.tab.host,
    verdict: "reject"
  }) : void 0;
  await c({
    ...i ? { session: i } : {},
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
const Pt = 25e3;
function Rt(e) {
  const t = e.now ?? Date.now(), a = (e.countdownSec ?? o.rejectCountdownSec) * 1e3;
  return e.hasAudio ? { closeAt: t + Pt + a } : { closeAt: t + a, replyFinishedAt: t };
}
async function _t(e) {
  const a = (await d()).activeCall;
  if (!a || a.id !== e || a.phase !== "REJECT") return null;
  if (typeof a.replyFinishedAt == "number" && typeof a.closeAt == "number")
    return a.closeAt;
  const s = Date.now(), n = s + o.rejectCountdownSec * 1e3;
  return await X({
    ...a,
    replyFinishedAt: s,
    closeAt: n
  }), await G(), n;
}
async function Gt(e) {
  const t = await d(), a = t.activeCall;
  if (!a || a.id !== e.callId) return;
  if (a.phase !== "JUDGING") {
    console.warn(
      `[echo] Ignoring stale CALL_JUDGE_RESULT for ${e.callId}: expected phase JUDGING, got ${a.phase}`
    );
    return;
  }
  await chrome.alarms.clear(o.alarms.answerTimeout);
  const s = e.rateLimited ? { backoffUntil: Date.now() + o.backoffOn429Ms } : {};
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
  const n = e.verdict === "accept" ? "accept" : "reject", i = t.session ? K(t.session, {
    text: e.transcript || "(empty excuse)",
    host: a.tab.host,
    verdict: n,
    reply: e.reply.text
  }) : void 0;
  if (n === "accept") {
    const l = i ? vt(i, a.tab.host) : void 0;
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
    }), l && await chrome.alarms.create(o.alarms.graceEnd, { when: l.expiry });
  } else {
    const { closeAt: l, replyFinishedAt: r } = Rt({
      hasAudio: !!e.reply.audioB64
    });
    await c({
      ...s,
      ...i ? { session: i } : {},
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
async function jt(e) {
  const t = await d(), a = t.activeCall;
  if (!a || a.id !== e || a.phase !== "ACCEPT") return;
  const s = a.callWindowId;
  await chrome.alarms.clear(o.alarms.answerTimeout), await chrome.alarms.clear(o.alarms.rejectClose);
  let n = t.session, i = null;
  if (n) {
    const l = _(x(n));
    n = l.session, i = l.nextEndsAt;
  }
  await c({
    activeCall: null,
    ...n ? { session: n } : {},
    appState: t.session ? "WATCHING" : "IDLE"
  }), i !== null && await chrome.alarms.create(o.alarms.sessionEnd, { when: i }), s !== void 0 && await chrome.windows.remove(s).catch(() => {
  });
}
async function de(e) {
  const t = await d(), a = t.activeCall;
  if (!a || a.id !== e || a.phase !== "REJECT") return;
  const s = a.callWindowId;
  await chrome.alarms.clear(o.alarms.answerTimeout), await chrome.alarms.clear(o.alarms.rejectClose);
  let n = t.session, i = null;
  if (n) {
    const u = _(x(n));
    n = u.session, i = u.nextEndsAt;
  }
  await c({
    activeCall: null,
    ...n ? { session: n } : {},
    appState: t.session ? "WATCHING" : "IDLE"
  }), i !== null && await chrome.alarms.create(o.alarms.sessionEnd, { when: i });
  const l = await chrome.tabs.get(a.tabId).catch(() => null);
  !Q(a.tab.host) && l !== null && ce(l) ? await chrome.tabs.remove(a.tabId).catch(() => {
  }) : l !== null && console.info(
    `[echo] Skipping tab close for protected/allowlisted tab ${a.tabId}`
  ), s !== void 0 && await chrome.windows.remove(s).catch(() => {
  });
}
const Ut = /^data:image\/(png|jpe?g|webp|gif|x-icon|vnd\.microsoft\.icon|bmp|avif);/i;
function Ot(e) {
  if (typeof e != "string") return;
  const t = e.trim();
  if (/^https:\/\//i.test(t) || Ut.test(t)) return t;
}
let R, T, v = 0;
async function ne(e = {}) {
  const t = v, a = await d(), s = a.auth;
  if (!s)
    return await c({ syncStatus: "local" }), { ok: !1, reason: "Not signed in." };
  if (s.authPaused)
    return await c({ syncStatus: "authPaused" }), { ok: !1, reason: "Session expired — sign in again." };
  const n = await Y();
  if (t !== v) return { ok: !1, reason: "Account changed." };
  await c({ syncStatus: "syncing" });
  try {
    const i = await Ke(
      e.forceFull ? {} : {
        sinceRev: a.syncMeta.revision,
        sinceSettingsRev: a.syncMeta.settingsRevision
      }
    );
    if (t !== v) return { ok: !1, reason: "Account changed." };
    const l = await d();
    if (!l.auth || l.auth.user.id !== s.user.id)
      return { ok: !1, reason: "Account changed." };
    const r = {
      ...l.syncMeta,
      deviceId: n,
      revision: Math.max(l.syncMeta.revision, i.revision),
      settingsRevision: Math.max(l.syncMeta.settingsRevision, i.settingsRevision),
      serverHasActiveSession: i.unchanged === !0 ? l.syncMeta.serverHasActiveSession : !!i.activeSession
    };
    delete r.lastSyncMessage;
    const u = {
      syncMeta: r,
      syncStatus: "synced"
    };
    if (i.unchanged !== !0 && i.settings) {
      const f = Ze(l.profile, i.settings);
      f && (u.profile = f);
    }
    return await c(u), { ok: !0 };
  } catch (i) {
    if (t !== v) return { ok: !1, reason: "Account changed." };
    const l = await d();
    if (!l.auth || l.auth.user.id !== s.user.id)
      return { ok: !1, reason: "Account changed." };
    const r = i instanceof b && i.status === 401, u = i instanceof Error ? i.message : r ? "Session expired — sign in again." : "Offline — changes stay local.", f = r ? { ...l.auth, authPaused: !0 } : l.auth;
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
async function ke(e) {
  const t = v, s = (await d()).auth;
  if (!(!s || s.authPaused))
    try {
      const n = await Ve({
        voiceProfile: Qe(e)
      });
      if (t !== v || n.settingsRevision === void 0) return;
      const i = await d();
      if (!i.auth || i.auth.user.id !== s.user.id) return;
      const l = Math.max(i.syncMeta.settingsRevision, n.settingsRevision);
      l !== i.syncMeta.settingsRevision && await c({
        syncMeta: { ...i.syncMeta, settingsRevision: l }
      });
    } catch (n) {
      if (t !== v) return;
      if (n instanceof b && n.status === 401) {
        const l = await d();
        l.auth && l.auth.user.id === s.user.id && await c({
          auth: { ...l.auth, authPaused: !0 },
          syncStatus: "authPaused"
        });
        return;
      }
      console.warn("[echo] Could not push voiceProfile to sync settings", n);
    }
}
function $() {
  R && (clearTimeout(R), R = void 0), T && (clearTimeout(T), T = void 0);
}
async function Te() {
  const e = await d();
  if (e.activeCall)
    if (e.activeCall.phase === "REJECT" && typeof e.activeCall.closeAt == "number" && Date.now() >= e.activeCall.closeAt)
      await de(e.activeCall.id);
    else {
      const a = e.activeCall.callWindowId;
      a !== void 0 ? await chrome.windows.get(a).catch(() => null) || await Se(e.activeCall.id) : Date.now() > e.activeCall.ringDeadlineAt + 6e4 && await Se(e.activeCall.id);
    }
  const t = await d();
  t.session && (typeof t.session.pauseEndsAt == "number" && Date.now() >= t.session.pauseEndsAt ? await Ee() : B(t.session) || await L({ completed: !0 }));
}
async function k() {
  T && (clearTimeout(T), T = void 0), await chrome.alarms.clear(o.alarms.dwellRecheck);
  const e = await d(), t = {};
  e.suspect && (t.suspect = null, e.session && (t.session = x(e.session))), e.appState === "SUSPECT" && e.session && (t.appState = "WATCHING"), Object.keys(t).length > 0 && await c(t);
}
function $t(e) {
  if (!e || typeof e != "object" || Array.isArray(e)) return;
  const t = e, a = {};
  return typeof t.heading == "string" && t.heading.trim() && (a.heading = t.heading.trim().slice(0, 160)), typeof t.description == "string" && t.description.trim() && (a.description = t.description.trim().slice(0, 220)), typeof t.excerpt == "string" && t.excerpt.trim() && (a.excerpt = t.excerpt.trim().slice(0, 360)), typeof t.contentType == "string" && t.contentType.trim() && (a.contentType = t.contentType.trim().slice(0, 40)), Object.keys(a).length > 0 ? a : void 0;
}
function ve(e) {
  if (!("dom" in e)) return e;
  const { dom: t, ...a } = e;
  return a;
}
async function Ft(e) {
  const t = re(e.url);
  if (!t) return null;
  try {
    const a = await chrome.tabs.sendMessage(e.id, { type: "ECHO_GET_CONTEXT" });
    if (a && typeof a.host == "string") {
      const s = $t(a.dom), n = {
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
  if (!t || !B(e.session) || F(e.session) || e.activeCall || !le(e.profile) || Date.now() - t.since < o.dwellMs - 200) return;
  const [a] = await chrome.tabs.query({ active: !0, lastFocusedWindow: !0 });
  if (!a || a.id !== t.tabId || !ce(a)) {
    await k();
    return;
  }
  const s = await chrome.windows.get(a.windowId).catch(() => null);
  if (!s || !s.focused) {
    await k();
    return;
  }
  if (Ae(e.session, t.tab.host)) {
    await k();
    return;
  }
  if (!Ne(e.session)) {
    await k();
    return;
  }
  await Tt(t);
}
async function Wt() {
  const e = await d();
  if (!e.session) return;
  if (!B(e.session)) {
    await L({ completed: !0 });
    return;
  }
  if (F(e.session) || e.activeCall || Date.now() < e.backoffUntil || !le(e.profile)) return;
  const [t] = await chrome.tabs.query({ active: !0, lastFocusedWindow: !0 });
  if (!ce(t)) {
    await k();
    return;
  }
  const a = await chrome.windows.get(t.windowId).catch(() => null);
  if (!a || !a.focused) {
    await k();
    return;
  }
  const s = re(t.url);
  if (!s || Ae(e.session, s)) {
    await k();
    return;
  }
  const n = await Ft(t);
  if (!n || Q(n.host)) {
    await k();
    return;
  }
  const i = wt(e.session.task, n);
  let l = e.classifyCache[i]?.label, r = e.classifyCache[i]?.pDrift ?? 0, u = !1;
  if (l)
    console.info(`[echo] host=${n.host} label=${l} pDrift=${r.toFixed(2)} (cached)`);
  else {
    const M = await Ye({
      task: e.session.task,
      tab: n
    });
    if (M.rateLimited) {
      await c({ backoffUntil: Date.now() + o.backoffOn429Ms });
      return;
    }
    const D = await d();
    if (!D.session || D.session.startedAt !== e.session.startedAt || !B(D.session) || F(D.session) || D.activeCall)
      return;
    l = M.label, r = M.pDrift, u = !!M.fallback, M.fallback || await Ue({
      ...D.classifyCache,
      [i]: { label: l, pDrift: r, at: Date.now() }
    }), console.info(
      `[echo] host=${n.host} label=${l} pDrift=${r.toFixed(2)} source=${M.source ?? "prism"}${M.verified ? " verified=true" : ""}${M.fallback ? " (fallback)" : ""}`
    );
  }
  const f = await d();
  if (!f.session || f.session.startedAt !== e.session.startedAt || !B(f.session) || F(f.session) || f.activeCall)
    return;
  const m = f.session?.lastCallAt !== void 0 && Date.now() - f.session.lastCallAt < o.cooldownMs, g = (f.session?.callsMade ?? 0) >= o.maxCallsPerSession;
  let S;
  u ? S = "AI offline — failing open" : l === "drifting" && (g ? S = "Max calls reached" : m ? S = "Cooldown active" : S = "Calling in 20s");
  const w = Ot(t.favIconUrl), y = n.title ? n.title.slice(0, 80) : void 0, C = Date.now(), H = f.lastCheck?.history ?? [], p = H[H.length - 1], A = p && p.host === n.host && Math.abs(p.p - r) < 5e-3 && C - p.at < 2e3, N = u || A ? H : [
    ...H.slice(-23),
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
      history: N
    }
  }), l !== "drifting") {
    await k();
    return;
  }
  const h = await d();
  if (h.activeCall || !B(h.session) || F(h.session))
    return;
  if (!Ne(h.session)) {
    await k();
    return;
  }
  if (h.suspect && h.suspect.tabId === t.id && h.suspect.tab.host === n.host) {
    (h.suspect.tab.title !== n.title || h.suspect.tab.channel !== n.channel || Math.abs(h.suspect.pDrift - r) >= 0.01) && await je({
      ...h.suspect,
      tab: ve(n),
      pDrift: r
    }), Date.now() - h.suspect.since >= o.dwellMs && await se();
    return;
  }
  const E = Date.now(), j = {
    tabId: t.id,
    windowId: t.windowId,
    tab: ve(n),
    since: E,
    pDrift: r
  };
  await c({
    ...h.session ? { session: St(h.session, n.host, E) } : {},
    suspect: j,
    appState: "SUSPECT"
  }), T && clearTimeout(T), T = setTimeout(() => {
    se();
  }, o.dwellMs), await chrome.alarms.create(o.alarms.dwellRecheck, { delayInMinutes: 0.5 });
}
function I() {
  R && clearTimeout(R), R = setTimeout(() => {
    Wt();
  }, o.debounceMs);
}
function fe() {
  chrome.sidePanel?.setPanelBehavior({ openPanelOnActionClick: !0 }).catch(() => {
  });
}
fe();
chrome.runtime.onInstalled.addListener((e) => {
  fe(), e.reason === "install" && (async () => {
    const { auth: t } = await d();
    t || await chrome.tabs.create({ url: chrome.runtime.getURL("auth.html?mode=signup") });
  })();
});
chrome.runtime.onStartup.addListener(() => {
  fe(), Te();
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
  Ht(e).then(() => I());
});
chrome.alarms.onAlarm.addListener((e) => {
  e.name === o.alarms.sessionEnd ? L({ completed: !0 }) : e.name === o.alarms.breakEnd ? Ee().then(() => I()) : e.name === o.alarms.dwellRecheck ? se() : e.name === o.alarms.ringTimeout ? Mt() : e.name === o.alarms.answerTimeout ? Lt() : e.name === o.alarms.rejectClose ? (async () => {
    const a = (await d()).activeCall;
    !a || a.phase !== "REJECT" || typeof a.closeAt != "number" || (Date.now() >= a.closeAt ? (await de(a.id), I()) : await chrome.alarms.create(o.alarms.rejectClose, { delayInMinutes: 0.5 }));
  })() : (e.name === o.alarms.graceEnd || e.name === o.alarms.cooldownEnd) && I();
});
chrome.runtime.onMessage.addListener((e, t, a) => ((async () => {
  switch (e.type) {
    case "GET_STATE": {
      await Te(), a(await _e());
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
        const n = await We({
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
        v += 1;
        const i = await Y(), l = {
          token: n.token,
          ...n.refreshToken ? { refreshToken: n.refreshToken } : {},
          user: n.user,
          authPaused: !1
        };
        await c({
          auth: l,
          syncStatus: "syncing",
          syncMeta: {
            deviceId: i,
            revision: 0,
            settingsRevision: 0,
            serverHasActiveSession: !1
          }
        }), await ne({ forceFull: !0 }), a({ ok: !0, needsEmailConfirmation: !1, user: n.user });
      } catch (n) {
        const i = n instanceof b ? n.status : 0, l = n instanceof b ? n.code : void 0, r = n instanceof Error ? n.message : "Could not create account.";
        a({ ok: !1, status: i, code: l, reason: r });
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
        const n = await Je({
          email: e.email,
          password: e.password
        });
        v += 1;
        const i = await Y(), l = {
          token: n.token,
          ...n.refreshToken ? { refreshToken: n.refreshToken } : {},
          user: n.user,
          authPaused: !1
        }, r = s.auth?.user.id === n.user.id;
        await c({
          auth: l,
          syncStatus: "syncing",
          syncMeta: {
            deviceId: i,
            revision: r ? s.syncMeta.revision : 0,
            settingsRevision: r ? s.syncMeta.settingsRevision : 0,
            serverHasActiveSession: !1
          }
        }), await ne({ forceFull: !0 }), a({ ok: !0, user: n.user });
      } catch (n) {
        const i = n instanceof b ? n.status : 0, l = n instanceof b ? n.code : void 0, r = n instanceof Error ? n.message : "Could not sign in.";
        a({ ok: !1, status: i, code: l, reason: r });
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
      v += 1;
      const i = await Y();
      await c({
        auth: null,
        syncStatus: "local",
        syncMeta: {
          deviceId: i,
          revision: 0,
          settingsRevision: 0,
          serverHasActiveSession: !1
        }
      }), n && await ze(n).catch(() => {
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
      const n = await gt({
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
      const s = await we();
      a(s);
      return;
    }
    case "CALL_ANSWERED": {
      await Dt(e.callId), a({ ok: !0 });
      return;
    }
    case "CALL_DECLINED": {
      await Bt(e.callId), a({ ok: !0 });
      return;
    }
    case "CALL_BREAK": {
      const s = await we();
      a(s);
      return;
    }
    case "CALL_PHASE": {
      const n = (await d()).activeCall;
      if (n && n.id === e.callId) {
        if (!(n.phase === "SPEAKING" && e.phase === "LISTENING" || (n.phase === "SPEAKING" || n.phase === "LISTENING") && e.phase === "JUDGING") || !Nt(n.phase, e.phase)) {
          console.warn(
            `[echo] Ignoring invalid CALL_PHASE transition ${n.phase} -> ${e.phase} for ${n.id}`
          ), a({ ok: !1, error: "Invalid phase transition" });
          return;
        }
        if (e.phase === "LISTENING") {
          const l = Date.now() + o.answerTimeoutMs;
          await chrome.alarms.create(o.alarms.answerTimeout, { when: l }), await c({
            activeCall: { ...n, phase: e.phase, answerDeadlineAt: l }
          });
        } else
          await chrome.alarms.clear(o.alarms.answerTimeout), await c({
            activeCall: { ...n, phase: e.phase, answerDeadlineAt: void 0 }
          });
      }
      a({ ok: !0 });
      return;
    }
    case "CALL_JUDGE_RESULT": {
      await Gt({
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
      const s = await _t(e.callId);
      a({ ok: !0, closeAt: s });
      return;
    }
    case "CALL_FINISH_ACCEPT": {
      await jt(e.callId), I(), a({ ok: !0 });
      return;
    }
    case "CALL_EXECUTE_REJECT": {
      await de(e.callId), I(), a({ ok: !0 });
      return;
    }
    case "DISMISS_CELEBRATION": {
      await Ct(), a({ ok: !0 });
      return;
    }
    case "VOICE_UPDATED": {
      const s = (await d()).profile;
      await ke(s), a({ ok: !0 });
      return;
    }
    case "VOICE_DELETED": {
      let s = {};
      if (e.onlyClone) {
        const i = { ...(await d()).profile };
        delete i.voiceId, delete i.consentAt, delete i.pendingDeleteVoiceId, s = i, await te(i), le(i) || ($(), await L());
      } else
        $(), await te({}), await L();
      await ke(s), a({ ok: !0 });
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
