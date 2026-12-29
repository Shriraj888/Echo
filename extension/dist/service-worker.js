const he = {}, we = "https://backend-echo-2z00.onrender.com";
function be() {
  const e = typeof import.meta < "u" && he ? "https://backend-echo-2z00.onrender.com" : void 0;
  return (typeof e == "string" && e.trim() ? e.trim() : we).replace(/\/+$/, "");
}
const s = {
  apiBaseUrl: be(),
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
    voice: 3e4,
    health: 2500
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
    cooldownEnd: "echo:cooldown-end"
  }
};
function pe(e, a) {
  const t = /* @__PURE__ */ new Set(), i = [], n = (l) => {
    const o = l?.trim();
    if (!o) return;
    const c = o.toLowerCase();
    t.has(c) || (t.add(c), i.push(o.slice(0, 300)));
  };
  for (const l of e)
    n(l.reply);
  if (a)
    for (const l of a)
      n(l);
  return i.slice(-12);
}
async function oe(e, a, t) {
  const i = new AbortController(), n = setTimeout(() => i.abort(), t);
  try {
    return await fetch(e, { ...a, signal: i.signal });
  } finally {
    clearTimeout(n);
  }
}
async function ye(e) {
  try {
    const a = await oe(
      `${s.apiBaseUrl}/api/classify`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(e)
      },
      s.timeouts.classify
    );
    return a.status === 429 ? { label: "on_task", pDrift: 0, rateLimited: !0, fallback: !0 } : a.ok ? await a.json() : { label: "on_task", pDrift: 0, fallback: !0 };
  } catch {
    return { label: "on_task", pDrift: 0, fallback: !0 };
  }
}
const Z = {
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
async function ge(e) {
  const a = Z[e.language] ?? Z["en-IN"], t = (e.callNumber <= 1 ? a[0] : a[1]).replace("{task}", () => e.task), i = pe(e.history ?? [], e.recentReplies), n = {
    voiceSource: e.voice.source,
    ...e.voice.source === "bulbul" ? { speaker: e.voice.speaker } : { voiceId: e.voice.voiceId },
    language: e.language,
    tab: e.tab,
    task: e.task,
    callNumber: e.callNumber,
    history: e.history,
    recentReplies: i
  };
  try {
    const l = await oe(
      `${s.apiBaseUrl}/api/opening`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(n)
      },
      s.timeouts.opening
    );
    return l.status === 429 ? { text: t, audioB64: "", fallback: !0, rateLimited: !0 } : l.ok ? await l.json() : { text: t, audioB64: "", fallback: !0 };
  } catch {
    return { text: t, audioB64: "", fallback: !0 };
  }
}
const Se = {
  profile: {},
  session: null,
  appState: "IDLE",
  suspect: null,
  activeCall: null,
  classifyCache: {},
  backoffUntil: 0,
  lastSummary: null,
  pendingCelebration: !1,
  lastCheck: null
};
async function ce(e) {
  const a = await chrome.storage.local.get(e), t = {};
  for (const i of e)
    t[i] = a[i] !== void 0 ? a[i] : Se[i];
  return t;
}
async function u() {
  return ce([
    "profile",
    "session",
    "appState",
    "suspect",
    "activeCall",
    "classifyCache",
    "backoffUntil",
    "lastSummary",
    "pendingCelebration",
    "lastCheck"
  ]);
}
const Ce = 200;
function Ie(e, a = Ce) {
  if (a <= 0) return {};
  const t = Object.entries(e);
  return t.length <= a ? e : (t.sort((i, n) => n[1].at - i[1].at), Object.fromEntries(t.slice(0, a)));
}
async function ke() {
  return ce([
    "profile",
    "session",
    "appState",
    "suspect",
    "activeCall",
    "backoffUntil",
    "lastSummary",
    "pendingCelebration",
    "lastCheck"
  ]);
}
async function r(e) {
  await chrome.storage.local.set(e);
}
async function F(e) {
  await r({ profile: e });
}
async function ve(e) {
  await r({ appState: e });
}
async function Ae(e) {
  await r({ suspect: e });
}
async function O(e) {
  await r({ activeCall: e });
}
async function Ee(e) {
  await r({ classifyCache: Ie(e) });
}
const Ne = [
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
function Te(e) {
  return !!(e && Ne.some((a) => a.code === e));
}
function re(e) {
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
function K(e) {
  return re(e) !== null;
}
const Me = [
  "chrome://",
  "chrome-extension://",
  "edge://",
  "about:",
  "devtools://",
  "view-source:",
  "chrome-search://"
];
function Y(e) {
  if (!e) return null;
  const a = e.toLowerCase();
  if (Me.some((t) => a.startsWith(t)))
    return null;
  try {
    const t = new URL(e);
    return t.protocol !== "http:" && t.protocol !== "https:" ? null : t.hostname.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  } catch {
    return null;
  }
}
const Le = /\.(gov|mil)$|(^|\.)(gov|gouv|gob|govt|go|gv|mil|nic|gc)\.[a-z]{2}$/, Be = /\.(bank|insurance)$|(^|\.)(bank|fin)\.[a-z]{2}$/, He = /(^|\.)nhs\.[a-z]{2}$/, xe = /* @__PURE__ */ new Set(["europa.eu", "who.int", "un.org"]), De = /* @__PURE__ */ new Set(["nhs.uk", "mychart.com"]), _e = /* @__PURE__ */ new Set([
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
]), Pe = /* @__PURE__ */ new Set([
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
]), Re = /* @__PURE__ */ new Set([
  "github.com",
  "stackoverflow.com",
  "developer.mozilla.org",
  "localhost",
  "127.0.0.1"
]), Ge = /^(netbanking|onlinebanking|ebanking|ibank|ibanking|mybank|banking|checkout|payments|billing)\./, Ue = /^(sso|oauth|signin|login|auth|2fa|mfa|vault)\./, je = /^webmail\./;
function R(e, a) {
  for (const t of a)
    if (e === t || e.endsWith(`.${t}`)) return !0;
  return !1;
}
function Oe(e) {
  const a = e.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  return a ? Le.test(a) || R(a, xe) ? "government" : He.test(a) || R(a, De) ? "health" : Be.test(a) || Ge.test(a) ? "banking" : Ue.test(a) || R(a, Pe) ? "security" : je.test(a) || R(a, _e) ? "email" : !R(a, Re) && s.defaultAllowlist.some((t) => a === t || a.endsWith(`.${t}`)) ? "banking" : null : null;
}
function $e(e) {
  return Oe(e) !== null;
}
function $(e) {
  const a = e.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  return a === "[::1]" || a === "::1" || /^127\.\d{1,3}\.\d{1,3}\.\d{1,3}$/.test(a) || $e(a) ? !0 : s.defaultAllowlist.some(
    (t) => a === t || a.endsWith(`.${t}`)
  );
}
function V(e) {
  if (!e || e.id === void 0 || !e.url || e.incognito) return !1;
  const a = Y(e.url);
  return !(!a || $(a));
}
function We(e) {
  let a = 2166136261;
  for (let t = 0; t < e.length; t++)
    a ^= e.charCodeAt(t), a = Math.imul(a, 16777619);
  return (a >>> 0).toString(36);
}
function Fe(e, a) {
  const t = `${a.host}::${a.title}::${e}`.toLowerCase();
  if (!a.dom) return t;
  const n = [
    a.dom.heading ?? "",
    a.dom.description ?? "",
    a.dom.contentType ?? "",
    a.dom.excerpt ?? ""
  ].join("").trim().toLowerCase();
  return n ? `${t}::d:${We(n)}` : t;
}
function de(e, a, t = Date.now()) {
  const i = e.grace[a.toLowerCase()];
  return typeof i == "number" && i > t;
}
function ue(e, a = Date.now()) {
  return !(e.callsMade >= s.maxCallsPerSession || e.lastCallAt && a - e.lastCallAt < s.cooldownMs);
}
function H(e, a = Date.now()) {
  return e ? typeof e.callPausedAt == "number" ? !0 : e.endsAt > a : !1;
}
function U(e, a = Date.now()) {
  return typeof e.pauseEndsAt == "number" && e.pauseEndsAt > a;
}
function Je(e) {
  const a = Math.max(0, Math.round(e / 1e3));
  if (a < 60) return `${a}s`;
  const t = Math.floor(a / 3600), i = Math.floor(a % 3600 / 60), n = a % 60;
  return t > 0 ? i > 0 ? `${t}h ${i}m` : `${t}h` : n > 0 && i < 5 ? `${i}m ${n}s` : `${i}m`;
}
const ze = {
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
function Ke(e) {
  const a = Te(e.language) ? e.language : "en-IN", t = ze[a], i = e.completed !== !1, n = Math.max(0, e.callsMade || 0), l = Math.max(e.driftCount ?? 0, n), o = e.driftedHosts ?? [], c = Array.isArray(e.excuses) ? e.excuses : [], d = c.filter((P) => P.verdict === "accept").length, f = c.filter((P) => P.verdict === "reject").length, p = !!e.breakUsed, M = Math.max(6e4, (e.durationMin ?? 25) * 6e4), S = e.startedAt !== void 0 && e.endedAt >= e.startedAt ? Math.max(1e3, e.endedAt - e.startedAt) : M, h = Math.max(1e3, S - Math.max(0, e.callPausedMs ?? 0)), w = Math.min(h, Math.max(0, e.driftMs ?? 0)), C = h > 0 ? w / h : 0, L = Math.round(Math.max(0, Math.min(100, (1 - C) * 100)));
  let b;
  n === 0 && l === 0 ? b = "locked_in" : n >= 3 || f >= 2 || C >= 0.25 ? b = "turbulent" : n === 0 || n === 1 && f === 0 ? b = "steady" : b = "tested";
  let I = "", k = "", m = "", v = "sky";
  return i ? b === "locked_in" ? (v = "sea", I = t.lockedInBadge, k = t.lockedInHeadline, m = t.lockedInSubtitle) : b === "steady" ? (v = "sky", n === 0 ? (I = t.steadySelfBadge, k = t.steadySelfHeadline, m = t.steadySelfSubtitle) : (I = t.steadyCallBadge, k = t.steadyCallHeadline, m = t.steadyCallSubtitle)) : b === "tested" ? (v = "sky", I = t.testedBadge, k = t.testedHeadline, m = t.testedSubtitle) : (v = "coral", I = t.turbulentBadge, k = t.turbulentHeadline, m = t.turbulentSubtitle) : (v = b === "turbulent" ? "coral" : b === "locked_in" ? "sea" : "sky", I = t.earlyBadge, k = t.earlyHeadline, m = t.earlySubtitle(Je(h))), {
    tier: b,
    completed: i,
    language: a,
    focusPct: L,
    elapsedMs: h,
    plannedMs: M,
    driftMs: w,
    driftCount: l,
    callsMade: n,
    acceptedCount: d,
    rejectedCount: f,
    breakUsed: p,
    driftedHosts: o,
    badge: I,
    headline: k,
    subtitle: m,
    theme: v
  };
}
async function Ye(e) {
  const a = Date.now(), t = Math.round(Number(e.durationMin)), i = Number.isFinite(t) ? Math.min(s.sessionMaxMinutes, Math.max(s.sessionMinMinutes, t)) : s.sessionPresetMinutes[0], n = a + i * 6e4, l = {
    task: e.task.trim(),
    startedAt: a,
    durationMin: i,
    endsAt: n,
    language: e.language,
    callsMade: 0,
    driftCount: 0,
    driftMs: 0,
    driftedHosts: [],
    breakUsed: !1,
    excuses: [],
    grace: {}
  };
  return await r({
    session: l,
    classifyCache: {},
    suspect: null,
    activeCall: null,
    lastCheck: null,
    pendingCelebration: !1,
    appState: "WATCHING"
  }), await X(), await chrome.alarms.clear(s.alarms.breakEnd), await chrome.alarms.clear(s.alarms.dwellRecheck), await chrome.alarms.clear(s.alarms.ringTimeout), await chrome.alarms.clear(s.alarms.answerTimeout), await chrome.alarms.clear(s.alarms.rejectClose), await chrome.alarms.clear(s.alarms.graceEnd), await chrome.alarms.clear(s.alarms.cooldownEnd), await chrome.alarms.create(s.alarms.sessionEnd, { when: n }), l;
}
let J = !1;
function W(e, a) {
  const t = e.driftMs ?? 0;
  if (typeof e.driftStartedAt != "number") return t;
  const i = Math.max(0, a - e.driftStartedAt);
  return t + i;
}
function Ve(e, a, t = Date.now()) {
  const i = a.trim().toLowerCase(), n = e.driftedHosts ?? [], l = i && !n.includes(i) && n.length < 10 ? [...n, i] : n;
  return {
    ...e,
    driftCount: (e.driftCount ?? 0) + 1,
    driftMs: W(e, t),
    driftStartedAt: t,
    driftedHosts: l
  };
}
function T(e, a = Date.now()) {
  if (typeof e.driftStartedAt != "number") return e;
  const t = {
    ...e,
    driftMs: W(e, a)
  };
  return delete t.driftStartedAt, t;
}
function Xe(e, a = Date.now()) {
  if (typeof e.callPausedAt == "number")
    return { session: e, didPause: !1 };
  const t = Math.max(0, e.endsAt - a);
  return {
    session: {
      ...e,
      callPausedAt: a,
      callRemainingMs: t
    },
    didPause: !0
  };
}
function D(e, a = Date.now()) {
  if (typeof e.callPausedAt != "number")
    return { session: e, nextEndsAt: null };
  const t = Math.max(0, a - e.callPausedAt), i = Math.max(
    1e3,
    typeof e.callRemainingMs == "number" ? e.callRemainingMs : Math.max(0, e.endsAt - e.callPausedAt)
  ), n = a + i, l = {
    ...e,
    endsAt: n,
    callPausedTotalMs: (e.callPausedTotalMs ?? 0) + t
  };
  return delete l.callPausedAt, delete l.callRemainingMs, { session: l, nextEndsAt: n };
}
function qe(e, a, t = Date.now()) {
  const i = t + s.graceMs;
  return {
    session: {
      ...e,
      grace: {
        ...e.grace,
        [a.toLowerCase()]: i
      }
    },
    expiry: i
  };
}
function j(e, a, t = Date.now()) {
  const i = {
    at: t,
    text: a.text,
    host: a.host,
    verdict: a.verdict,
    ...a.reply ? { reply: a.reply.slice(0, 300) } : {}
  };
  return {
    ...e,
    excuses: [...e.excuses, i]
  };
}
async function Qe(e) {
  const { theme: a } = Ke(e), t = a === "sea" ? "#2d8f8b" : a === "coral" ? "#c94a34" : "#0075de";
  await chrome.action.setBadgeBackgroundColor({ color: t }).catch(() => {
  }), await chrome.action.setBadgeText({ text: "✓" }).catch(() => {
  });
}
async function X() {
  await chrome.action.setBadgeText({ text: "" }).catch(() => {
  });
}
async function Ze() {
  await r({ pendingCelebration: !1 }), await X();
}
async function N(e) {
  if (!J) {
    J = !0;
    try {
      const a = await u(), t = a.session, i = !!e?.completed;
      let n = null;
      if (t) {
        const o = Date.now(), c = typeof t.callPausedAt == "number" ? Math.max(0, o - t.callPausedAt) : 0, d = (t.callPausedTotalMs ?? 0) + c, f = i ? Math.min(o, t.endsAt) : o, p = W(t, f);
        n = {
          task: t.task,
          startedAt: t.startedAt,
          durationMin: t.durationMin,
          endedAt: f,
          language: t.language,
          completed: i,
          callsMade: t.callsMade,
          driftCount: t.driftCount ?? 0,
          driftMs: p,
          driftedHosts: t.driftedHosts ?? [],
          callPausedMs: d,
          breakUsed: t.breakUsed,
          excuses: t.excuses
        };
      }
      const l = a.activeCall?.callWindowId;
      await r({
        ...n ? { lastSummary: n } : {},
        session: null,
        suspect: null,
        activeCall: null,
        classifyCache: {},
        lastCheck: null,
        pendingCelebration: !!(n && i),
        appState: "IDLE"
      }), await chrome.alarms.clearAll(), l !== void 0 && await chrome.windows.remove(l).catch(() => {
      }), n && i ? await Qe(n) : await X();
    } finally {
      J = !1;
    }
  }
}
async function ee() {
  const e = await u();
  if (!e.session)
    return { ok: !1, reason: "No active session" };
  if (e.session.breakUsed)
    return { ok: !1, reason: "Break already used this session" };
  const a = Date.now(), t = a + s.breakMs, i = typeof e.session.callPausedAt == "number", n = i ? Math.max(
    1e3,
    typeof e.session.callRemainingMs == "number" ? e.session.callRemainingMs : Math.max(0, e.session.endsAt - e.session.callPausedAt)
  ) : null, l = n !== null ? a + n : e.session.endsAt, o = i ? Math.max(0, a - e.session.callPausedAt) : 0, c = {
    ...e.session,
    endsAt: l,
    callPausedTotalMs: (e.session.callPausedTotalMs ?? 0) + o,
    driftMs: W(e.session, a),
    breakUsed: !0,
    pauseEndsAt: t
  };
  delete c.driftStartedAt, delete c.callPausedAt, delete c.callRemainingMs;
  const d = e.activeCall?.callWindowId;
  return await r({
    session: c,
    suspect: null,
    activeCall: null,
    appState: "PAUSED"
  }), await chrome.alarms.clear(s.alarms.dwellRecheck), await chrome.alarms.clear(s.alarms.ringTimeout), await chrome.alarms.clear(s.alarms.answerTimeout), await chrome.alarms.clear(s.alarms.rejectClose), await chrome.alarms.create(s.alarms.breakEnd, { when: t }), i && await chrome.alarms.create(s.alarms.sessionEnd, { when: l }), d !== void 0 && await chrome.windows.remove(d).catch(() => {
  }), { ok: !0, pauseEndsAt: t };
}
async function fe() {
  const e = await u();
  if (!e.session) {
    await ve("IDLE");
    return;
  }
  if (typeof e.session.callPausedAt != "number" && Date.now() >= e.session.endsAt) {
    await N({ completed: !0 });
    return;
  }
  const a = { ...e.session };
  delete a.pauseEndsAt, await r({ session: a, appState: "WATCHING" });
}
const et = {
  RINGING: ["SPEAKING", "LISTENING", "ACCEPT", "REJECT"],
  SPEAKING: ["SPEAKING", "LISTENING", "JUDGING", "REJECT"],
  LISTENING: ["LISTENING", "JUDGING", "REJECT"],
  JUDGING: ["SPEAKING", "LISTENING", "ACCEPT", "REJECT"],
  ACCEPT: [],
  REJECT: []
};
function tt(e, a) {
  return et[e].includes(a);
}
async function _() {
  await chrome.alarms.create(s.alarms.rejectClose, { delayInMinutes: 0.5 });
}
const te = {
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
}, ae = {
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
}, ne = {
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
}, ie = {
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
function at() {
  return `call-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
}
async function nt(e) {
  if ($(e.tab.host)) return null;
  const a = await u(), t = re(a.profile);
  if (!a.session || !t || a.activeCall) return null;
  const i = Date.now(), n = a.session.callsMade + 1, { dom: l, ...o } = e.tab, c = {
    id: at(),
    tabId: e.tabId,
    windowId: e.windowId,
    tab: o,
    task: a.session.task,
    language: a.session.language,
    callNumber: n,
    round: 1,
    ringDeadlineAt: i + s.ringTimeoutMs,
    phase: "RINGING"
  }, d = a.session.callsMade, f = a.session.lastCallAt, p = T(a.session, i), { session: M, didPause: S } = Xe(
    {
      ...p,
      callsMade: n,
      lastCallAt: i
    },
    i
  );
  await r({
    session: M,
    suspect: null,
    activeCall: c,
    appState: "RINGING"
  }), S && await chrome.alarms.clear(s.alarms.sessionEnd), await chrome.alarms.create(s.alarms.ringTimeout, { when: c.ringDeadlineAt }), await chrome.alarms.create(s.alarms.cooldownEnd, { when: i + s.cooldownMs });
  try {
    const h = await chrome.windows.create({
      url: chrome.runtime.getURL("call.html"),
      type: "popup",
      width: 390,
      height: 680,
      focused: !0
    });
    if (h?.id !== void 0) {
      const w = (await u()).activeCall;
      w && w.id === c.id && await O({ ...w, callWindowId: h.id });
    }
  } catch {
    await chrome.alarms.clear(s.alarms.ringTimeout), await chrome.alarms.clear(s.alarms.cooldownEnd);
    const h = (await u()).session;
    if (h) {
      const { session: w, nextEndsAt: C } = D({
        ...h,
        callsMade: d,
        lastCallAt: f
      });
      await r({
        activeCall: null,
        session: w,
        appState: "WATCHING"
      }), C !== null && await chrome.alarms.create(s.alarms.sessionEnd, { when: C });
    } else
      await r({
        activeCall: null,
        appState: "WATCHING"
      });
    return null;
  }
  return (async () => {
    const h = await ge({
      voice: t,
      language: a.session.language,
      tab: o,
      task: a.session.task,
      callNumber: n,
      history: a.session.excuses
    });
    h.rateLimited && await r({ backoffUntil: Date.now() + s.backoffOn429Ms });
    const w = (await u()).activeCall;
    w && w.id === c.id && await O({ ...w, opening: h });
  })(), c;
}
async function it() {
  const e = await u(), a = e.activeCall;
  if (!a || a.phase !== "RINGING") return;
  const t = te[a.language] ?? te["en-IN"], i = Date.now() + s.rejectCountdownSec * 1e3, n = e.session ? j(e.session, {
    text: "(no answer)",
    host: a.tab.host,
    verdict: "reject"
  }) : void 0;
  await r({
    ...n ? { session: n } : {},
    activeCall: {
      ...a,
      phase: "REJECT",
      verdict: "reject",
      reply: { text: t, audioB64: "", fallback: !0 },
      closeAt: i
    },
    appState: "CLOSING"
  }), await _();
}
async function se(e) {
  const a = await u();
  if (!a.activeCall || e && a.activeCall.id !== e) return;
  await chrome.alarms.clear(s.alarms.ringTimeout), await chrome.alarms.clear(s.alarms.answerTimeout), await chrome.alarms.clear(s.alarms.rejectClose);
  let t = a.session, i = null;
  if (t) {
    const n = D(T(t));
    t = n.session, i = n.nextEndsAt;
  }
  await r({
    activeCall: null,
    ...t ? { session: t } : {},
    appState: a.session ? "WATCHING" : "IDLE"
  }), i !== null && await chrome.alarms.create(s.alarms.sessionEnd, { when: i });
}
async function st() {
  const e = await u(), a = e.activeCall;
  if (!a || a.phase !== "LISTENING") return;
  const t = ae[a.language] ?? ae["en-IN"], i = Date.now() + s.rejectCountdownSec * 1e3, n = e.session ? j(e.session, {
    text: "(no answer)",
    host: a.tab.host,
    verdict: "reject"
  }) : void 0;
  await r({
    ...n ? { session: n } : {},
    activeCall: {
      ...a,
      phase: "REJECT",
      verdict: "reject",
      reply: { text: t, audioB64: "", fallback: !0 },
      closeAt: i,
      answerDeadlineAt: void 0
    },
    appState: "CLOSING"
  }), await _();
}
function lt(e) {
  return ne[e] ?? ne["en-IN"];
}
async function ot(e) {
  const a = await u(), t = a.activeCall;
  if (!t || t.callWindowId !== e) return;
  if (await chrome.alarms.clear(s.alarms.ringTimeout), await chrome.alarms.clear(s.alarms.answerTimeout), t.phase === "ACCEPT" || !a.session) {
    await chrome.alarms.clear(s.alarms.rejectClose);
    let d = a.session, f = null;
    if (d) {
      const p = D(T(d));
      d = p.session, f = p.nextEndsAt;
    }
    await r({
      activeCall: null,
      ...d ? { session: d } : {},
      appState: a.session ? "WATCHING" : "IDLE"
    }), f !== null && await chrome.alarms.create(s.alarms.sessionEnd, { when: f });
    return;
  }
  const i = t.phase === "REJECT", n = i ? void 0 : j(a.session, {
    text: "(call closed)",
    host: t.tab.host,
    verdict: "reject"
  }), l = i && t.reply ? { ...t.reply, audioB64: "" } : { text: lt(t.language), audioB64: "", fallback: !0 }, o = {
    ...t,
    phase: "REJECT",
    verdict: "reject",
    reply: l,
    closeAt: Date.now() + s.rejectCountdownSec * 1e3,
    answerDeadlineAt: void 0,
    callWindowId: void 0
  };
  await r({
    ...n ? { session: n } : {},
    activeCall: o,
    appState: "CLOSING"
  }), await _();
  try {
    const d = await chrome.windows.create({
      url: chrome.runtime.getURL("call.html"),
      type: "popup",
      width: 390,
      height: 680,
      focused: !0
    });
    if (d?.id !== void 0) {
      const f = (await u()).activeCall;
      f && f.id === t.id && await O({ ...f, callWindowId: d.id });
      return;
    }
  } catch {
  }
  const c = await u();
  if (c.activeCall && c.activeCall.id === t.id) {
    await chrome.alarms.clear(s.alarms.rejectClose);
    let d = c.session, f = null;
    if (d) {
      const p = D(T(d));
      d = p.session, f = p.nextEndsAt;
    }
    await r({
      activeCall: null,
      ...d ? { session: d } : {},
      appState: c.session ? "WATCHING" : "IDLE"
    }), f !== null && await chrome.alarms.create(s.alarms.sessionEnd, { when: f });
  }
}
async function ct(e) {
  const t = (await u()).activeCall;
  !t || t.id !== e || t.phase !== "RINGING" || (await chrome.alarms.clear(s.alarms.ringTimeout), await r({
    activeCall: { ...t, phase: "SPEAKING" },
    appState: "LISTENING"
  }));
}
async function rt(e) {
  const a = await u(), t = a.activeCall;
  if (!t || t.id !== e || t.phase !== "RINGING") return;
  await chrome.alarms.clear(s.alarms.ringTimeout);
  const i = ie[t.language] ?? ie["en-IN"], n = Date.now() + s.rejectCountdownSec * 1e3, l = a.session ? j(a.session, {
    text: "(declined)",
    host: t.tab.host,
    verdict: "reject"
  }) : void 0;
  await r({
    ...l ? { session: l } : {},
    activeCall: {
      ...t,
      phase: "REJECT",
      verdict: "reject",
      reply: { text: i, audioB64: "", fallback: !0 },
      closeAt: n
    },
    appState: "CLOSING"
  }), await _();
}
const dt = 25e3;
function ut(e) {
  const a = e.now ?? Date.now(), t = (e.countdownSec ?? s.rejectCountdownSec) * 1e3;
  return e.hasAudio ? { closeAt: a + dt + t } : { closeAt: a + t, replyFinishedAt: a };
}
async function ft(e) {
  const t = (await u()).activeCall;
  if (!t || t.id !== e || t.phase !== "REJECT") return null;
  if (typeof t.replyFinishedAt == "number" && typeof t.closeAt == "number")
    return t.closeAt;
  const i = Date.now(), n = i + s.rejectCountdownSec * 1e3;
  return await O({
    ...t,
    replyFinishedAt: i,
    closeAt: n
  }), await _(), n;
}
async function mt(e) {
  const a = await u(), t = a.activeCall;
  if (!t || t.id !== e.callId) return;
  if (t.phase !== "JUDGING") {
    console.warn(
      `[echo] Ignoring stale CALL_JUDGE_RESULT for ${e.callId}: expected phase JUDGING, got ${t.phase}`
    );
    return;
  }
  await chrome.alarms.clear(s.alarms.answerTimeout);
  const i = e.rateLimited ? { backoffUntil: Date.now() + s.backoffOn429Ms } : {};
  if (e.needsRepeat) {
    await r({
      ...i,
      activeCall: {
        ...t,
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
  if (e.verdict === "probe" && t.round === 1) {
    await r({
      ...i,
      activeCall: {
        ...t,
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
  const n = e.verdict === "accept" ? "accept" : "reject", l = a.session ? j(a.session, {
    text: e.transcript || "(empty excuse)",
    host: t.tab.host,
    verdict: n,
    reply: e.reply.text
  }) : void 0;
  if (n === "accept") {
    const o = l ? qe(l, t.tab.host) : void 0;
    await r({
      ...i,
      ...o ? { session: o.session } : {},
      activeCall: {
        ...t,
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
    }), o && await chrome.alarms.create(s.alarms.graceEnd, { when: o.expiry });
  } else {
    const { closeAt: o, replyFinishedAt: c } = ut({
      hasAudio: !!e.reply.audioB64
    });
    await r({
      ...i,
      ...l ? { session: l } : {},
      activeCall: {
        ...t,
        phase: "REJECT",
        verdict: "reject",
        repeated: e.repeated,
        needsRepeat: !1,
        transcript: e.transcript,
        reply: e.reply,
        analysis: e.analysis,
        answerDeadlineAt: void 0,
        closeAt: o,
        replyFinishedAt: c
      },
      appState: "CLOSING"
    }), await _();
  }
}
async function ht(e) {
  const a = await u(), t = a.activeCall;
  if (!t || t.id !== e || t.phase !== "ACCEPT") return;
  const i = t.callWindowId;
  await chrome.alarms.clear(s.alarms.answerTimeout), await chrome.alarms.clear(s.alarms.rejectClose);
  let n = a.session, l = null;
  if (n) {
    const o = D(T(n));
    n = o.session, l = o.nextEndsAt;
  }
  await r({
    activeCall: null,
    ...n ? { session: n } : {},
    appState: a.session ? "WATCHING" : "IDLE"
  }), l !== null && await chrome.alarms.create(s.alarms.sessionEnd, { when: l }), i !== void 0 && await chrome.windows.remove(i).catch(() => {
  });
}
async function q(e) {
  const a = await u(), t = a.activeCall;
  if (!t || t.id !== e || t.phase !== "REJECT") return;
  const i = t.callWindowId;
  await chrome.alarms.clear(s.alarms.answerTimeout), await chrome.alarms.clear(s.alarms.rejectClose);
  let n = a.session, l = null;
  if (n) {
    const d = D(T(n));
    n = d.session, l = d.nextEndsAt;
  }
  await r({
    activeCall: null,
    ...n ? { session: n } : {},
    appState: a.session ? "WATCHING" : "IDLE"
  }), l !== null && await chrome.alarms.create(s.alarms.sessionEnd, { when: l });
  const o = await chrome.tabs.get(t.tabId).catch(() => null);
  !$(t.tab.host) && o !== null && V(o) ? await chrome.tabs.remove(t.tabId).catch(() => {
  }) : o !== null && console.info(
    `[echo] Skipping tab close for protected/allowlisted tab ${t.tabId}`
  ), i !== void 0 && await chrome.windows.remove(i).catch(() => {
  });
}
const wt = /^data:image\/(png|jpe?g|webp|gif|x-icon|vnd\.microsoft\.icon|bmp|avif);/i;
function bt(e) {
  if (typeof e != "string") return;
  const a = e.trim();
  if (/^https:\/\//i.test(a) || wt.test(a)) return a;
}
let x, A;
function G() {
  x && (clearTimeout(x), x = void 0), A && (clearTimeout(A), A = void 0);
}
async function me() {
  const e = await u();
  if (e.activeCall)
    if (e.activeCall.phase === "REJECT" && typeof e.activeCall.closeAt == "number" && Date.now() >= e.activeCall.closeAt)
      await q(e.activeCall.id);
    else {
      const t = e.activeCall.callWindowId;
      t !== void 0 ? await chrome.windows.get(t).catch(() => null) || await se(e.activeCall.id) : Date.now() > e.activeCall.ringDeadlineAt + 6e4 && await se(e.activeCall.id);
    }
  const a = await u();
  a.session && (typeof a.session.pauseEndsAt == "number" && Date.now() >= a.session.pauseEndsAt ? await fe() : H(a.session) || await N({ completed: !0 }));
}
async function y() {
  A && (clearTimeout(A), A = void 0), await chrome.alarms.clear(s.alarms.dwellRecheck);
  const e = await u(), a = {};
  e.suspect && (a.suspect = null, e.session && (a.session = T(e.session))), e.appState === "SUSPECT" && e.session && (a.appState = "WATCHING"), Object.keys(a).length > 0 && await r(a);
}
function pt(e) {
  if (!e || typeof e != "object" || Array.isArray(e)) return;
  const a = e, t = {};
  return typeof a.heading == "string" && a.heading.trim() && (t.heading = a.heading.trim().slice(0, 160)), typeof a.description == "string" && a.description.trim() && (t.description = a.description.trim().slice(0, 220)), typeof a.excerpt == "string" && a.excerpt.trim() && (t.excerpt = a.excerpt.trim().slice(0, 360)), typeof a.contentType == "string" && a.contentType.trim() && (t.contentType = a.contentType.trim().slice(0, 40)), Object.keys(t).length > 0 ? t : void 0;
}
function le(e) {
  if (!("dom" in e)) return e;
  const { dom: a, ...t } = e;
  return t;
}
async function yt(e) {
  const a = Y(e.url);
  if (!a) return null;
  try {
    const t = await chrome.tabs.sendMessage(e.id, { type: "ECHO_GET_CONTEXT" });
    if (t && typeof t.host == "string") {
      const i = pt(t.dom), n = {
        host: t.host || a,
        title: (t.title || e.title || "").slice(0, 300)
      };
      return typeof t.channel == "string" && t.channel.trim() && (n.channel = t.channel.trim().slice(0, 120)), i && (n.dom = i), n;
    }
  } catch {
  }
  return {
    host: a,
    title: (e.title || "").slice(0, 300)
  };
}
async function z() {
  const e = await u(), a = e.suspect;
  if (!a || !H(e.session) || U(e.session) || e.activeCall || !K(e.profile) || Date.now() - a.since < s.dwellMs - 200) return;
  const [t] = await chrome.tabs.query({ active: !0, lastFocusedWindow: !0 });
  if (!t || t.id !== a.tabId || !V(t)) {
    await y();
    return;
  }
  const i = await chrome.windows.get(t.windowId).catch(() => null);
  if (!i || !i.focused) {
    await y();
    return;
  }
  if (de(e.session, a.tab.host)) {
    await y();
    return;
  }
  if (!ue(e.session)) {
    await y();
    return;
  }
  await nt(a);
}
async function gt() {
  const e = await u();
  if (!e.session) return;
  if (!H(e.session)) {
    await N({ completed: !0 });
    return;
  }
  if (U(e.session) || e.activeCall || Date.now() < e.backoffUntil || !K(e.profile)) return;
  const [a] = await chrome.tabs.query({ active: !0, lastFocusedWindow: !0 });
  if (!V(a)) {
    await y();
    return;
  }
  const t = await chrome.windows.get(a.windowId).catch(() => null);
  if (!t || !t.focused) {
    await y();
    return;
  }
  const i = Y(a.url);
  if (!i || de(e.session, i)) {
    await y();
    return;
  }
  const n = await yt(a);
  if (!n || $(n.host)) {
    await y();
    return;
  }
  const l = Fe(e.session.task, n);
  let o = e.classifyCache[l]?.label, c = e.classifyCache[l]?.pDrift ?? 0, d = !1;
  if (o)
    console.info(`[echo] host=${n.host} label=${o} pDrift=${c.toFixed(2)} (cached)`);
  else {
    const E = await ye({
      task: e.session.task,
      tab: n
    });
    if (E.rateLimited) {
      await r({ backoffUntil: Date.now() + s.backoffOn429Ms });
      return;
    }
    const B = await u();
    if (!B.session || B.session.startedAt !== e.session.startedAt || !H(B.session) || U(B.session) || B.activeCall)
      return;
    o = E.label, c = E.pDrift, d = !!E.fallback, E.fallback || await Ee({
      ...B.classifyCache,
      [l]: { label: o, pDrift: c, at: Date.now() }
    }), console.info(
      `[echo] host=${n.host} label=${o} pDrift=${c.toFixed(2)} source=${E.source ?? "prism"}${E.verified ? " verified=true" : ""}${E.fallback ? " (fallback)" : ""}`
    );
  }
  const f = await u();
  if (!f.session || f.session.startedAt !== e.session.startedAt || !H(f.session) || U(f.session) || f.activeCall)
    return;
  const p = f.session?.lastCallAt !== void 0 && Date.now() - f.session.lastCallAt < s.cooldownMs, M = (f.session?.callsMade ?? 0) >= s.maxCallsPerSession;
  let S;
  d ? S = "AI offline — failing open" : o === "drifting" && (M ? S = "Max calls reached" : p ? S = "Cooldown active" : S = "Calling in 20s");
  const h = bt(a.favIconUrl), w = n.title ? n.title.slice(0, 80) : void 0, C = Date.now(), L = f.lastCheck?.history ?? [], b = L[L.length - 1], I = b && b.host === n.host && Math.abs(b.p - c) < 5e-3 && C - b.at < 2e3, k = d || I ? L : [
    ...L.slice(-23),
    {
      p: c,
      label: o,
      host: n.host,
      title: w,
      favIconUrl: h,
      at: C
    }
  ];
  if (await r({
    lastCheck: {
      host: n.host,
      title: w,
      favIconUrl: h,
      label: o,
      pDrift: c,
      at: C,
      note: S,
      fallback: d || void 0,
      history: k
    }
  }), o !== "drifting") {
    await y();
    return;
  }
  const m = await u();
  if (m.activeCall || !H(m.session) || U(m.session))
    return;
  if (!ue(m.session)) {
    await y();
    return;
  }
  if (m.suspect && m.suspect.tabId === a.id && m.suspect.tab.host === n.host) {
    (m.suspect.tab.title !== n.title || m.suspect.tab.channel !== n.channel || Math.abs(m.suspect.pDrift - c) >= 0.01) && await Ae({
      ...m.suspect,
      tab: le(n),
      pDrift: c
    }), Date.now() - m.suspect.since >= s.dwellMs && await z();
    return;
  }
  const v = Date.now(), P = {
    tabId: a.id,
    windowId: a.windowId,
    tab: le(n),
    since: v,
    pDrift: c
  };
  await r({
    ...m.session ? { session: Ve(m.session, n.host, v) } : {},
    suspect: P,
    appState: "SUSPECT"
  }), A && clearTimeout(A), A = setTimeout(() => {
    z();
  }, s.dwellMs), await chrome.alarms.create(s.alarms.dwellRecheck, { delayInMinutes: 0.5 });
}
function g() {
  x && clearTimeout(x), x = setTimeout(() => {
    gt();
  }, s.debounceMs);
}
function Q() {
  chrome.sidePanel?.setPanelBehavior({ openPanelOnActionClick: !0 }).catch(() => {
  });
}
Q();
chrome.runtime.onInstalled.addListener(Q);
chrome.runtime.onStartup.addListener(() => {
  Q(), me();
});
chrome.tabs.onActivated.addListener(() => {
  g();
});
chrome.tabs.onUpdated.addListener((e, a, t) => {
  t.active && (a.title !== void 0 || a.url !== void 0 || a.status === "complete") && g();
});
chrome.windows.onFocusChanged.addListener((e) => {
  if (e === chrome.windows.WINDOW_ID_NONE) {
    y();
    return;
  }
  g();
});
chrome.windows.onRemoved.addListener((e) => {
  ot(e).then(() => g());
});
chrome.alarms.onAlarm.addListener((e) => {
  e.name === s.alarms.sessionEnd ? N({ completed: !0 }) : e.name === s.alarms.breakEnd ? fe().then(() => g()) : e.name === s.alarms.dwellRecheck ? z() : e.name === s.alarms.ringTimeout ? it() : e.name === s.alarms.answerTimeout ? st() : e.name === s.alarms.rejectClose ? (async () => {
    const t = (await u()).activeCall;
    !t || t.phase !== "REJECT" || typeof t.closeAt != "number" || (Date.now() >= t.closeAt ? (await q(t.id), g()) : await chrome.alarms.create(s.alarms.rejectClose, { delayInMinutes: 0.5 }));
  })() : (e.name === s.alarms.graceEnd || e.name === s.alarms.cooldownEnd) && g();
});
chrome.runtime.onMessage.addListener((e, a, t) => ((async () => {
  switch (e.type) {
    case "GET_STATE": {
      await me(), t(await ke());
      return;
    }
    case "START_SESSION": {
      G();
      const i = await Ye({
        task: e.task,
        durationMin: e.durationMin,
        language: e.language
      });
      g(), t({ ok: !0, session: i });
      return;
    }
    case "END_SESSION": {
      G(), await N(), t({ ok: !0 });
      return;
    }
    case "TAKE_BREAK": {
      G();
      const i = await ee();
      t(i);
      return;
    }
    case "CALL_ANSWERED": {
      await ct(e.callId), t({ ok: !0 });
      return;
    }
    case "CALL_DECLINED": {
      await rt(e.callId), t({ ok: !0 });
      return;
    }
    case "CALL_BREAK": {
      const i = await ee();
      t(i);
      return;
    }
    case "CALL_PHASE": {
      const n = (await u()).activeCall;
      if (n && n.id === e.callId) {
        if (!(n.phase === "SPEAKING" && e.phase === "LISTENING" || (n.phase === "SPEAKING" || n.phase === "LISTENING") && e.phase === "JUDGING") || !tt(n.phase, e.phase)) {
          console.warn(
            `[echo] Ignoring invalid CALL_PHASE transition ${n.phase} -> ${e.phase} for ${n.id}`
          ), t({ ok: !1, error: "Invalid phase transition" });
          return;
        }
        if (e.phase === "LISTENING") {
          const o = Date.now() + s.answerTimeoutMs;
          await chrome.alarms.create(s.alarms.answerTimeout, { when: o }), await r({
            activeCall: { ...n, phase: e.phase, answerDeadlineAt: o }
          });
        } else
          await chrome.alarms.clear(s.alarms.answerTimeout), await r({
            activeCall: { ...n, phase: e.phase, answerDeadlineAt: void 0 }
          });
      }
      t({ ok: !0 });
      return;
    }
    case "CALL_JUDGE_RESULT": {
      await mt({
        callId: e.callId,
        transcript: e.transcript,
        verdict: e.verdict,
        repeated: e.repeated,
        needsRepeat: e.needsRepeat,
        rateLimited: e.rateLimited,
        reply: e.reply,
        analysis: e.analysis
      }), t({ ok: !0 });
      return;
    }
    case "CALL_REPLY_FINISHED": {
      const i = await ft(e.callId);
      t({ ok: !0, closeAt: i });
      return;
    }
    case "CALL_FINISH_ACCEPT": {
      await ht(e.callId), g(), t({ ok: !0 });
      return;
    }
    case "CALL_EXECUTE_REJECT": {
      await q(e.callId), g(), t({ ok: !0 });
      return;
    }
    case "DISMISS_CELEBRATION": {
      await Ze(), t({ ok: !0 });
      return;
    }
    case "VOICE_DELETED": {
      if (e.onlyClone) {
        const n = { ...(await u()).profile };
        delete n.voiceId, delete n.consentAt, delete n.pendingDeleteVoiceId, await F(n), K(n) || (G(), await N());
      } else
        G(), await F({}), await N();
      t({ ok: !0 });
      return;
    }
    case "VOICE_DELETE_FAILED": {
      const i = (await u()).profile, n = {
        ...i,
        voiceId: i.voiceId || e.voiceId,
        pendingDeleteVoiceId: e.voiceId
      };
      await F(n), t({ ok: !0 });
      return;
    }
    default:
      t({ ok: !1, error: "Unknown message" });
  }
})(), !0));
