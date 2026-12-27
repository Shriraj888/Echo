const i = {
  apiBaseUrl: "http://localhost:8787",
  // Timing rules (ms)
  debounceMs: 1500,
  dwellMs: 2e4,
  ringTimeoutMs: 3e4,
  answerTimeoutMs: 9e4,
  cooldownMs: 18e4,
  // 1 call per 3 minutes
  maxCallsPerSession: 4,
  graceMs: 3e5,
  // 5 min grace on accept
  breakMs: 3e5,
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
  setupMinSec: 8,
  setupIdealSec: 15,
  setupMaxSec: 35,
  // Discard recording if user takes too long to finish reading
  setupWarnSec: 25,
  setupFinishTailMs: 650,
  // Short tail after final word so the last syllable isn't clipped
  setupWavSampleRate: 24e3,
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
    "bobibanking.com"
  ],
  // Request timeouts (ms)
  timeouts: {
    classify: 3500,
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
    graceEnd: "echo:grace-end",
    cooldownEnd: "echo:cooldown-end"
  }
};
async function ne(e, a, t) {
  const s = new AbortController(), n = setTimeout(() => s.abort(), t);
  try {
    return await fetch(e, { ...a, signal: s.signal });
  } finally {
    clearTimeout(n);
  }
}
async function ue(e) {
  try {
    const a = await ne(
      `${i.apiBaseUrl}/api/classify`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(e)
      },
      i.timeouts.classify
    );
    return a.status === 429 ? { label: "on_task", pDrift: 0, rateLimited: !0, fallback: !0 } : a.ok ? await a.json() : { label: "on_task", pDrift: 0, fallback: !0 };
  } catch {
    return { label: "on_task", pDrift: 0, fallback: !0 };
  }
}
const q = {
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
async function we(e) {
  const a = q[e.language] ?? q["en-IN"], t = (e.callNumber <= 1 ? a[0] : a[1]).replace("{task}", () => e.task), s = {
    voiceSource: e.voice.source,
    ...e.voice.source === "bulbul" ? { speaker: e.voice.speaker } : { voiceId: e.voice.voiceId },
    language: e.language,
    tab: e.tab,
    task: e.task,
    callNumber: e.callNumber,
    history: e.history
  };
  try {
    const n = await ne(
      `${i.apiBaseUrl}/api/opening`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(s)
      },
      i.timeouts.opening
    );
    return n.status === 429 ? { text: t, audioB64: "", fallback: !0, rateLimited: !0 } : n.ok ? await n.json() : { text: t, audioB64: "", fallback: !0 };
  } catch {
    return { text: t, audioB64: "", fallback: !0 };
  }
}
const fe = {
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
async function he(e) {
  const a = await chrome.storage.local.get(e), t = {};
  for (const s of e)
    t[s] = a[s] !== void 0 ? a[s] : fe[s];
  return t;
}
async function o() {
  return he([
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
async function m(e) {
  await chrome.storage.local.set(e);
}
async function Q(e) {
  await m({ profile: e });
}
async function k(e) {
  await m({ session: e });
}
async function d(e) {
  await m({ appState: e });
}
async function L(e) {
  await m({ suspect: e });
}
async function u(e) {
  await m({ activeCall: e });
}
async function K(e) {
  await m({ classifyCache: e });
}
async function me(e) {
  await m({ lastSummary: e });
}
const pe = [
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
function be(e) {
  return !!(e && pe.some((a) => a.code === e));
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
function X(e) {
  return oe(e) !== null;
}
function $(e) {
  const a = Math.max(0, Math.round(e / 1e3));
  if (a < 60) return `${a}s`;
  const t = Math.floor(a / 3600), s = Math.floor(a % 3600 / 60), n = a % 60;
  return t > 0 ? s > 0 ? `${t}h ${s}m` : `${t}h` : n > 0 && s < 5 ? `${s}m ${n}s` : `${s}m`;
}
function Ce(e) {
  const a = be(e.language) ? e.language : "en-IN", t = a === "hi-IN", s = a === "hinglish", n = e.completed !== !1, l = Math.max(0, e.callsMade || 0), r = Math.max(e.driftCount ?? 0, l), c = e.driftedHosts ?? [], h = e.excuses.filter((g) => g.verdict === "accept").length, f = e.excuses.filter((g) => g.verdict === "reject").length, b = !!e.breakUsed, C = Math.max(6e4, (e.durationMin ?? 25) * 6e4), E = e.startedAt !== void 0 && e.endedAt >= e.startedAt ? Math.max(1e3, e.endedAt - e.startedAt) : C, v = Math.max(1e3, E - Math.max(0, e.callPausedMs ?? 0)), _ = Math.min(v, Math.max(0, e.driftMs ?? 0)), D = v > 0 ? _ / v : 0, P = Math.round(Math.max(0, Math.min(100, (1 - D) * 100)));
  let p;
  l === 0 && r === 0 ? p = "locked_in" : l >= 3 || f >= 2 || D >= 0.25 ? p = "turbulent" : l === 0 || l === 1 && f === 0 ? p = "steady" : p = "tested";
  let y = "", N = "", w = "", M = "sky";
  return n ? p === "locked_in" ? (M = "sea", y = t ? "बेदाग फोकस" : "Clean sweep", N = t ? "एक बार भी नहीं भटके।" : s ? "Bina drift ke." : "Untouched.", w = t ? "भविष्य वाले आपको कॉल तक नहीं करना पड़ा। शानदार फोकस!" : s ? "Ek bhi detour nahi. Future you ko dial hi nahi karna pada!" : "Not a single drift. Future you didn't even have to dial.") : p === "steady" ? (M = "sky", l === 0 ? (y = t ? "खुद संभले" : "Self-corrected", N = t ? "खुद को वापस खींच लिया।" : s ? "Khud hi sambhal gaye." : "Caught yourself.", w = t ? "थोड़ा भटके, लेकिन कॉल बजने से पहले ही वापस काम पर आ गए।" : s ? "Thoda drift hue, par call bajne se pehle hi track pe wapas aa gaye." : "You drifted briefly, then pulled right back before the phone rang.") : (y = t ? "सधा हुआ फोकस" : "Steady focus", N = t ? "बस हल्की सी झलक।" : s ? "Solid focus tha." : "Barely rattled.", w = t ? "सिर्फ एक कॉल और आपने पूरा फोकस बनाए रखा।" : s ? "Bas ek check-in call, aur tumne poora session hold kar liya." : "One check-in, and you stayed right on track.")) : p === "tested" ? (M = "sky", y = t ? "लक्ष्य पूरा" : "Finish line", N = t ? "आख़िरकार पार कर गए।" : s ? "Finally cross kar liya." : "You made it through.", w = t ? "कुछ भटकाव, कुछ बहाने—फिर भी समय पूरा कर लिया।" : s ? "Thode detours, thode excuses — phir bhi timer finish kar hi liya." : "A few detours, a few excuses — still crossed the finish line.") : (M = "coral", y = t ? "कठिन सफर" : "Survived", N = t ? "काफ़ी मशक्कत रही।" : s ? "Future you thak gaya." : "Future you is exhausted.", w = t ? "ध्यान बार-बार भटका, पर टाइमर पूरा हुआ। अगली बार और बेहतर होगा।" : s ? "Rough ride tha, par timer zero pe aa gaya. Next round tumhara hai!" : "Rough ride, but the timer hit zero. Next round is yours.") : (M = p === "turbulent" ? "coral" : p === "locked_in" ? "sea" : "sky", y = t ? "सत्र समाप्त" : "Ended early", N = t ? "जल्दी विराम लिया।" : s ? "Jaldi wrap kar diya." : "Wrapped early.", w = t ? `आपने ${$(v)} तक ध्यान लगाया।` : s ? `Timer end hone se pehle tumne ${$(v)} focus kiya.` : `You put in ${$(v)} before ending the timer.`), {
    tier: p,
    completed: n,
    language: a,
    focusPct: P,
    elapsedMs: v,
    plannedMs: C,
    driftMs: _,
    driftCount: r,
    callsMade: l,
    acceptedCount: h,
    rejectedCount: f,
    breakUsed: b,
    driftedHosts: c,
    badge: y,
    headline: N,
    subtitle: w,
    theme: M
  };
}
async function ke(e) {
  const a = Date.now(), t = Math.round(Number(e.durationMin)), s = Number.isFinite(t) ? Math.min(i.sessionMaxMinutes, Math.max(i.sessionMinMinutes, t)) : i.sessionPresetMinutes[0], n = a + s * 6e4, l = {
    task: e.task.trim(),
    startedAt: a,
    durationMin: s,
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
  return await k(l), await K({}), await L(null), await u(null), await m({ lastCheck: null, pendingCelebration: !1 }), await d("WATCHING"), await z(), await chrome.alarms.clear(i.alarms.breakEnd), await chrome.alarms.clear(i.alarms.dwellRecheck), await chrome.alarms.clear(i.alarms.ringTimeout), await chrome.alarms.clear(i.alarms.answerTimeout), await chrome.alarms.clear(i.alarms.graceEnd), await chrome.alarms.clear(i.alarms.cooldownEnd), await chrome.alarms.create(i.alarms.sessionEnd, { when: n }), l;
}
let F = !1;
function j(e, a) {
  const t = e.driftMs ?? 0;
  if (typeof e.driftStartedAt != "number") return t;
  const s = Math.max(0, a - e.driftStartedAt);
  return t + s;
}
async function Ie(e) {
  const a = await o();
  if (!a.session) return;
  const t = Date.now(), s = e.trim().toLowerCase(), n = a.session.driftedHosts ?? [], l = s && !n.includes(s) && n.length < 10 ? [...n, s] : n;
  await k({
    ...a.session,
    driftCount: (a.session.driftCount ?? 0) + 1,
    driftMs: j(a.session, t),
    driftStartedAt: t,
    driftedHosts: l
  });
}
async function x() {
  const e = await o();
  if (!e.session || typeof e.session.driftStartedAt != "number") return;
  const a = Date.now(), t = {
    ...e.session,
    driftMs: j(e.session, a)
  };
  delete t.driftStartedAt, await k(t);
}
async function ve() {
  const a = (await o()).session;
  if (!a || typeof a.callPausedAt == "number") return;
  const t = Date.now(), s = Math.max(0, a.endsAt - t);
  await k({
    ...a,
    callPausedAt: t,
    callRemainingMs: s
  }), await chrome.alarms.clear(i.alarms.sessionEnd);
}
async function U() {
  const a = (await o()).session;
  if (!a || typeof a.callPausedAt != "number") return;
  const t = Date.now(), s = Math.max(0, t - a.callPausedAt), n = Math.max(
    1e3,
    typeof a.callRemainingMs == "number" ? a.callRemainingMs : Math.max(0, a.endsAt - a.callPausedAt)
  ), l = t + n, r = {
    ...a,
    endsAt: l,
    callPausedTotalMs: (a.callPausedTotalMs ?? 0) + s
  };
  delete r.callPausedAt, delete r.callRemainingMs, await k(r), await chrome.alarms.create(i.alarms.sessionEnd, { when: l });
}
async function ge(e) {
  const { theme: a } = Ce(e), t = a === "sea" ? "#2d8f8b" : a === "coral" ? "#c94a34" : "#0075de";
  await chrome.action.setBadgeBackgroundColor({ color: t }).catch(() => {
  }), await chrome.action.setBadgeText({ text: "✓" }).catch(() => {
  });
}
async function z() {
  await chrome.action.setBadgeText({ text: "" }).catch(() => {
  });
}
async function ye() {
  await m({ pendingCelebration: !1 }), await z();
}
async function S(e) {
  if (!F) {
    F = !0;
    try {
      const a = await o(), t = a.session, s = !!e?.completed;
      let n = null;
      if (t) {
        const r = Date.now(), c = typeof t.callPausedAt == "number" ? Math.max(0, r - t.callPausedAt) : 0, h = (t.callPausedTotalMs ?? 0) + c, f = s ? Math.min(r, t.endsAt) : r, b = j(t, f);
        n = {
          task: t.task,
          startedAt: t.startedAt,
          durationMin: t.durationMin,
          endedAt: f,
          language: t.language,
          completed: s,
          callsMade: t.callsMade,
          driftCount: t.driftCount ?? 0,
          driftMs: b,
          driftedHosts: t.driftedHosts ?? [],
          callPausedMs: h,
          breakUsed: t.breakUsed,
          excuses: t.excuses
        }, await me(n);
      }
      const l = a.activeCall?.callWindowId;
      await k(null), await L(null), await u(null), await K({}), await m({
        lastCheck: null,
        pendingCelebration: !!(n && s)
      }), await d("IDLE"), await chrome.alarms.clearAll(), l !== void 0 && await chrome.windows.remove(l).catch(() => {
      }), n && s ? await ge(n) : await z();
    } finally {
      F = !1;
    }
  }
}
async function Z() {
  const e = await o();
  if (!e.session)
    return { ok: !1, reason: "No active session" };
  if (e.session.breakUsed)
    return { ok: !1, reason: "Break already used this session" };
  const a = Date.now(), t = a + i.breakMs, s = typeof e.session.callPausedAt == "number", n = s ? Math.max(
    1e3,
    typeof e.session.callRemainingMs == "number" ? e.session.callRemainingMs : Math.max(0, e.session.endsAt - e.session.callPausedAt)
  ) : null, l = n !== null ? a + n : e.session.endsAt, r = s ? Math.max(0, a - e.session.callPausedAt) : 0, c = {
    ...e.session,
    endsAt: l,
    callPausedTotalMs: (e.session.callPausedTotalMs ?? 0) + r,
    driftMs: j(e.session, a),
    breakUsed: !0,
    pauseEndsAt: t
  };
  delete c.driftStartedAt, delete c.callPausedAt, delete c.callRemainingMs;
  const h = e.activeCall?.callWindowId;
  return await k(c), await L(null), await u(null), await d("PAUSED"), await chrome.alarms.clear(i.alarms.dwellRecheck), await chrome.alarms.clear(i.alarms.ringTimeout), await chrome.alarms.clear(i.alarms.answerTimeout), await chrome.alarms.create(i.alarms.breakEnd, { when: t }), s && await chrome.alarms.create(i.alarms.sessionEnd, { when: l }), h !== void 0 && await chrome.windows.remove(h).catch(() => {
  }), { ok: !0, pauseEndsAt: t };
}
async function le() {
  const e = await o();
  if (!e.session) {
    await d("IDLE");
    return;
  }
  if (typeof e.session.callPausedAt != "number" && Date.now() >= e.session.endsAt) {
    await S({ completed: !0 });
    return;
  }
  const a = { ...e.session };
  delete a.pauseEndsAt, await k(a), await d("WATCHING");
}
async function Ne(e) {
  const a = await o();
  if (!a.session) return;
  const t = Date.now() + i.graceMs, s = {
    ...a.session,
    grace: {
      ...a.session.grace,
      [e.toLowerCase()]: t
    }
  };
  await k(s), await chrome.alarms.create(i.alarms.graceEnd, { when: t });
}
async function H(e) {
  const a = await o();
  if (!a.session) return;
  const t = {
    at: Date.now(),
    text: e.text,
    host: e.host,
    verdict: e.verdict
  }, s = {
    ...a.session,
    excuses: [...a.session.excuses, t]
  };
  await k(s);
}
const ee = {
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
}, te = {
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
}, ae = {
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
}, se = {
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
function Ae() {
  return `call-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
}
async function Te(e) {
  const a = await o(), t = oe(a.profile);
  if (!a.session || !t || a.activeCall) return null;
  const s = Date.now(), n = a.session.callsMade + 1, l = {
    id: Ae(),
    tabId: e.tabId,
    windowId: e.windowId,
    tab: e.tab,
    task: a.session.task,
    language: a.session.language,
    callNumber: n,
    round: 1,
    ringDeadlineAt: s + i.ringTimeoutMs,
    phase: "RINGING"
  }, r = a.session.callsMade, c = a.session.lastCallAt;
  await x();
  const h = await o(), f = h.session;
  if (!f || h.activeCall) return null;
  await k({
    ...f,
    callsMade: n,
    lastCallAt: s
  }), await L(null), await u(l), await ve(), await d("RINGING"), await chrome.alarms.create(i.alarms.ringTimeout, { when: l.ringDeadlineAt }), await chrome.alarms.create(i.alarms.cooldownEnd, { when: s + i.cooldownMs });
  try {
    const b = await chrome.windows.create({
      url: chrome.runtime.getURL("call.html"),
      type: "popup",
      width: 390,
      height: 640,
      focused: !0
    });
    if (b?.id !== void 0) {
      const C = (await o()).activeCall;
      C && C.id === l.id && await u({ ...C, callWindowId: b.id });
    }
  } catch {
    await chrome.alarms.clear(i.alarms.ringTimeout), await chrome.alarms.clear(i.alarms.cooldownEnd), await u(null), await U();
    const b = (await o()).session;
    return b && await k({
      ...b,
      callsMade: r,
      lastCallAt: c
    }), await d("WATCHING"), null;
  }
  return (async () => {
    const b = await we({
      voice: t,
      language: a.session.language,
      tab: e.tab,
      task: a.session.task,
      callNumber: n,
      history: a.session.excuses
    });
    b.rateLimited && await m({ backoffUntil: Date.now() + i.backoffOn429Ms });
    const C = (await o()).activeCall;
    C && C.id === l.id && await u({ ...C, opening: b });
  })(), l;
}
async function Me() {
  const a = (await o()).activeCall;
  if (!a || a.phase !== "RINGING") return;
  await H({
    text: "(no answer)",
    host: a.tab.host,
    verdict: "reject"
  });
  const t = ee[a.language] ?? ee["en-IN"];
  await u({
    ...a,
    phase: "REJECT",
    verdict: "reject",
    reply: { text: t, audioB64: "", fallback: !0 },
    closeAt: Date.now() + i.rejectCountdownSec * 1e3
  }), await d("CLOSING");
}
async function ie(e) {
  const a = await o();
  a.activeCall && (e && a.activeCall.id !== e || (await chrome.alarms.clear(i.alarms.ringTimeout), await chrome.alarms.clear(i.alarms.answerTimeout), await x(), await u(null), await U(), await d(a.session ? "WATCHING" : "IDLE")));
}
async function Ee() {
  const a = (await o()).activeCall;
  if (!a || a.phase !== "LISTENING") return;
  await H({
    text: "(no answer)",
    host: a.tab.host,
    verdict: "reject"
  });
  const t = te[a.language] ?? te["en-IN"];
  await u({
    ...a,
    phase: "REJECT",
    verdict: "reject",
    reply: { text: t, audioB64: "", fallback: !0 },
    closeAt: Date.now() + i.rejectCountdownSec * 1e3,
    answerDeadlineAt: void 0
  }), await d("CLOSING");
}
function Se(e) {
  return ae[e] ?? ae["en-IN"];
}
async function Le(e) {
  const a = await o(), t = a.activeCall;
  if (!t || t.callWindowId !== e) return;
  if (await chrome.alarms.clear(i.alarms.ringTimeout), await chrome.alarms.clear(i.alarms.answerTimeout), t.phase === "ACCEPT" || !a.session) {
    await x(), await u(null), await U(), await d(a.session ? "WATCHING" : "IDLE");
    return;
  }
  const s = t.phase === "REJECT";
  s || await H({
    text: "(call closed)",
    host: t.tab.host,
    verdict: "reject"
  });
  const n = s && t.reply ? { ...t.reply, audioB64: "" } : { text: Se(t.language), audioB64: "", fallback: !0 }, l = {
    ...t,
    phase: "REJECT",
    verdict: "reject",
    reply: n,
    closeAt: Date.now() + i.rejectCountdownSec * 1e3,
    answerDeadlineAt: void 0,
    callWindowId: void 0
  };
  await u(l), await d("CLOSING");
  try {
    const c = await chrome.windows.create({
      url: chrome.runtime.getURL("call.html"),
      type: "popup",
      width: 390,
      height: 640,
      focused: !0
    });
    if (c?.id !== void 0) {
      const h = (await o()).activeCall;
      h && h.id === t.id && await u({ ...h, callWindowId: c.id });
      return;
    }
  } catch {
  }
  const r = await o();
  r.activeCall && r.activeCall.id === t.id && (await x(), await u(null), await U(), await d(r.session ? "WATCHING" : "IDLE"));
}
async function xe(e) {
  const t = (await o()).activeCall;
  !t || t.id !== e || t.phase !== "RINGING" || (await chrome.alarms.clear(i.alarms.ringTimeout), await u({ ...t, phase: "SPEAKING" }), await d("LISTENING"));
}
async function De(e) {
  const t = (await o()).activeCall;
  if (!t || t.id !== e || t.phase !== "RINGING") return;
  await chrome.alarms.clear(i.alarms.ringTimeout), await H({
    text: "(declined)",
    host: t.tab.host,
    verdict: "reject"
  });
  const s = se[t.language] ?? se["en-IN"];
  await u({
    ...t,
    phase: "REJECT",
    verdict: "reject",
    reply: { text: s, audioB64: "", fallback: !0 },
    closeAt: Date.now() + i.rejectCountdownSec * 1e3
  }), await d("CLOSING");
}
async function Pe(e) {
  const t = (await o()).activeCall;
  if (!t || t.id !== e.callId) return;
  if (await chrome.alarms.clear(i.alarms.answerTimeout), e.rateLimited && await m({ backoffUntil: Date.now() + i.backoffOn429Ms }), e.needsRepeat) {
    await u({
      ...t,
      phase: "SPEAKING",
      emptyRetried: !0,
      needsRepeat: !0,
      reply: e.reply,
      transcript: ""
    }), await d("PROBING");
    return;
  }
  if (e.verdict === "probe" && t.round === 1) {
    await u({
      ...t,
      phase: "SPEAKING",
      round: 2,
      needsRepeat: !1,
      verdict: "probe",
      repeated: !1,
      firstExcuse: e.transcript,
      probeQuestion: e.reply.text,
      transcript: e.transcript,
      reply: e.reply
    }), await d("PROBING");
    return;
  }
  const s = e.verdict === "accept" ? "accept" : "reject";
  await H({
    text: e.transcript || "(empty excuse)",
    host: t.tab.host,
    verdict: s
  }), s === "accept" ? (await Ne(t.tab.host), await u({
    ...t,
    phase: "ACCEPT",
    verdict: "accept",
    repeated: !1,
    needsRepeat: !1,
    transcript: e.transcript,
    reply: e.reply,
    answerDeadlineAt: void 0
  }), await d("GRACE")) : (await u({
    ...t,
    phase: "REJECT",
    verdict: "reject",
    repeated: e.repeated,
    needsRepeat: !1,
    transcript: e.transcript,
    reply: e.reply,
    answerDeadlineAt: void 0,
    closeAt: Date.now() + i.rejectCountdownSec * 1e3
  }), await d("CLOSING"));
}
async function Re(e) {
  const a = await o(), t = a.activeCall;
  if (!t || t.id !== e || t.phase !== "ACCEPT") return;
  const s = t.callWindowId;
  await chrome.alarms.clear(i.alarms.answerTimeout), await x(), await u(null), await U(), await d(a.session ? "WATCHING" : "IDLE"), s !== void 0 && await chrome.windows.remove(s).catch(() => {
  });
}
async function Ge(e) {
  const a = await o(), t = a.activeCall;
  if (!t || t.id !== e || t.phase !== "REJECT") return;
  const s = t.callWindowId;
  await chrome.alarms.clear(i.alarms.answerTimeout), await x(), await u(null), await U(), await d(a.session ? "WATCHING" : "IDLE"), await chrome.tabs.remove(t.tabId).catch(() => {
  }), s !== void 0 && await chrome.windows.remove(s).catch(() => {
  });
}
const We = [
  "chrome://",
  "chrome-extension://",
  "edge://",
  "about:",
  "devtools://",
  "view-source:",
  "chrome-search://"
];
function V(e) {
  if (!e) return null;
  const a = e.toLowerCase();
  if (We.some((t) => a.startsWith(t)))
    return null;
  try {
    const t = new URL(e);
    return t.protocol !== "http:" && t.protocol !== "https:" ? null : t.hostname.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  } catch {
    return null;
  }
}
function Ue(e) {
  const a = e.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  return a === "[::1]" || a === "::1" || /^127\.\d{1,3}\.\d{1,3}\.\d{1,3}$/.test(a) ? !0 : i.defaultAllowlist.some(
    (t) => a === t || a.endsWith(`.${t}`)
  );
}
function _e(e) {
  if (!e || e.id === void 0 || !e.url || e.incognito) return !1;
  const a = V(e.url);
  return !(!a || Ue(a));
}
function Be(e, a) {
  return `${a.host}::${a.title}::${e}`.toLowerCase();
}
function re(e, a, t = Date.now()) {
  const s = e.grace[a.toLowerCase()];
  return typeof s == "number" && s > t;
}
function ce(e, a = Date.now()) {
  return !(e.callsMade >= i.maxCallsPerSession || e.lastCallAt && a - e.lastCallAt < i.cooldownMs);
}
function G(e, a = Date.now()) {
  return e ? typeof e.callPausedAt == "number" ? !0 : e.endsAt > a : !1;
}
function O(e, a = Date.now()) {
  return typeof e.pauseEndsAt == "number" && e.pauseEndsAt > a;
}
let W, A;
function B() {
  W && (clearTimeout(W), W = void 0), A && (clearTimeout(A), A = void 0);
}
async function de() {
  const e = await o();
  if (e.activeCall) {
    const t = e.activeCall.callWindowId;
    t !== void 0 ? await chrome.windows.get(t).catch(() => null) || await ie(e.activeCall.id) : Date.now() > e.activeCall.ringDeadlineAt + 6e4 && await ie(e.activeCall.id);
  }
  const a = await o();
  a.session && (typeof a.session.pauseEndsAt == "number" && Date.now() >= a.session.pauseEndsAt ? await le() : G(a.session) || await S({ completed: !0 }));
}
async function I() {
  A && (clearTimeout(A), A = void 0), await chrome.alarms.clear(i.alarms.dwellRecheck);
  const e = await o();
  e.suspect && (await x(), await L(null)), e.appState === "SUSPECT" && e.session && await d("WATCHING");
}
async function Oe(e) {
  const a = V(e.url);
  if (!a) return null;
  try {
    const t = await chrome.tabs.sendMessage(e.id, { type: "ECHO_GET_CONTEXT" });
    if (t && typeof t.host == "string")
      return {
        host: t.host || a,
        title: (t.title || e.title || "").slice(0, 300),
        channel: t.channel
      };
  } catch {
  }
  return {
    host: a,
    title: (e.title || "").slice(0, 300)
  };
}
async function J() {
  const e = await o(), a = e.suspect;
  if (!a || !G(e.session) || O(e.session) || e.activeCall || !X(e.profile) || Date.now() - a.since < i.dwellMs - 200) return;
  const [t] = await chrome.tabs.query({ active: !0, lastFocusedWindow: !0 });
  if (!t || t.id !== a.tabId) {
    await I();
    return;
  }
  const s = await chrome.windows.get(t.windowId).catch(() => null);
  if (!s || !s.focused) {
    await I();
    return;
  }
  if (re(e.session, a.tab.host)) {
    await I();
    return;
  }
  if (!ce(e.session)) {
    await I();
    return;
  }
  await Te(a);
}
async function He() {
  const e = await o();
  if (!e.session) return;
  if (!G(e.session)) {
    await S({ completed: !0 });
    return;
  }
  if (O(e.session) || e.activeCall || Date.now() < e.backoffUntil || !X(e.profile)) return;
  const [a] = await chrome.tabs.query({ active: !0, lastFocusedWindow: !0 });
  if (!_e(a)) {
    await I();
    return;
  }
  const t = await chrome.windows.get(a.windowId).catch(() => null);
  if (!t || !t.focused) {
    await I();
    return;
  }
  const s = V(a.url);
  if (!s || re(e.session, s)) {
    await I();
    return;
  }
  const n = await Oe(a);
  if (!n) {
    await I();
    return;
  }
  const l = Be(e.session.task, n);
  let r = e.classifyCache[l]?.label, c = e.classifyCache[l]?.pDrift ?? 0, h = !1;
  if (r)
    console.info(`[echo] host=${n.host} label=${r} pDrift=${c.toFixed(2)} (cached)`);
  else {
    const g = await ue({
      task: e.session.task,
      tab: n
    });
    if (g.rateLimited) {
      await m({ backoffUntil: Date.now() + i.backoffOn429Ms });
      return;
    }
    const R = await o();
    if (!R.session || R.session.startedAt !== e.session.startedAt || !G(R.session) || O(R.session) || R.activeCall)
      return;
    r = g.label, c = g.pDrift, h = !!g.fallback, g.fallback || await K({
      ...R.classifyCache,
      [l]: { label: r, pDrift: c, at: Date.now() }
    }), console.info(`[echo] host=${n.host} label=${r} pDrift=${c.toFixed(2)}${g.fallback ? " (fallback)" : ""}`);
  }
  const f = await o();
  if (!f.session || f.session.startedAt !== e.session.startedAt || !G(f.session) || O(f.session) || f.activeCall)
    return;
  const b = f.session?.lastCallAt !== void 0 && Date.now() - f.session.lastCallAt < i.cooldownMs, C = (f.session?.callsMade ?? 0) >= i.maxCallsPerSession;
  let E;
  h ? E = "AI offline — failing open" : r === "drifting" && (C ? E = "Max calls reached" : b ? E = "Cooldown active" : E = "Calling in 20s");
  const v = typeof a.favIconUrl == "string" && (a.favIconUrl.startsWith("https://") || a.favIconUrl.startsWith("http://") || a.favIconUrl.startsWith("data:image/")) ? a.favIconUrl : void 0, _ = n.title ? n.title.slice(0, 80) : void 0, D = Date.now(), P = f.lastCheck?.history ?? [], p = P[P.length - 1], y = p && p.host === n.host && Math.abs(p.p - c) < 5e-3 && D - p.at < 2e3, N = h || y ? P : [
    ...P.slice(-23),
    {
      p: c,
      label: r,
      host: n.host,
      title: _,
      favIconUrl: v,
      at: D
    }
  ];
  if (await m({
    lastCheck: {
      host: n.host,
      title: _,
      favIconUrl: v,
      label: r,
      pDrift: c,
      at: D,
      note: E,
      fallback: h || void 0,
      history: N
    }
  }), r !== "drifting") {
    await I();
    return;
  }
  const w = await o();
  if (w.activeCall || !G(w.session) || O(w.session))
    return;
  if (!ce(w.session)) {
    await I();
    return;
  }
  if (w.suspect && w.suspect.tabId === a.id && w.suspect.tab.host === n.host) {
    (w.suspect.tab.title !== n.title || w.suspect.tab.channel !== n.channel || Math.abs(w.suspect.pDrift - c) >= 0.01) && await L({
      ...w.suspect,
      tab: n,
      pDrift: c
    }), Date.now() - w.suspect.since >= i.dwellMs && await J();
    return;
  }
  const M = {
    tabId: a.id,
    windowId: a.windowId,
    tab: n,
    since: Date.now(),
    pDrift: c
  };
  await Ie(n.host), await L(M), await d("SUSPECT"), A && clearTimeout(A), A = setTimeout(() => {
    J();
  }, i.dwellMs), await chrome.alarms.create(i.alarms.dwellRecheck, { delayInMinutes: 0.5 });
}
function T() {
  W && clearTimeout(W), W = setTimeout(() => {
    He();
  }, i.debounceMs);
}
function Y() {
  chrome.sidePanel?.setPanelBehavior({ openPanelOnActionClick: !0 }).catch(() => {
  });
}
Y();
chrome.runtime.onInstalled.addListener(Y);
chrome.runtime.onStartup.addListener(() => {
  Y(), de();
});
chrome.tabs.onActivated.addListener(() => {
  T();
});
chrome.tabs.onUpdated.addListener((e, a, t) => {
  t.active && (a.title !== void 0 || a.url !== void 0 || a.status === "complete") && T();
});
chrome.windows.onFocusChanged.addListener((e) => {
  if (e === chrome.windows.WINDOW_ID_NONE) {
    I();
    return;
  }
  T();
});
chrome.windows.onRemoved.addListener((e) => {
  Le(e).then(() => T());
});
chrome.alarms.onAlarm.addListener((e) => {
  e.name === i.alarms.sessionEnd ? S({ completed: !0 }) : e.name === i.alarms.breakEnd ? le().then(() => T()) : e.name === i.alarms.dwellRecheck ? J() : e.name === i.alarms.ringTimeout ? Me() : e.name === i.alarms.answerTimeout ? Ee() : (e.name === i.alarms.graceEnd || e.name === i.alarms.cooldownEnd) && T();
});
chrome.runtime.onMessage.addListener((e, a, t) => ((async () => {
  switch (e.type) {
    case "GET_STATE": {
      await de(), t(await o());
      return;
    }
    case "START_SESSION": {
      B();
      const s = await ke({
        task: e.task,
        durationMin: e.durationMin,
        language: e.language
      });
      T(), t({ ok: !0, session: s });
      return;
    }
    case "END_SESSION": {
      B(), await S(), t({ ok: !0 });
      return;
    }
    case "TAKE_BREAK": {
      B();
      const s = await Z();
      t(s);
      return;
    }
    case "CALL_ANSWERED": {
      await xe(e.callId), t({ ok: !0 });
      return;
    }
    case "CALL_DECLINED": {
      await De(e.callId), t({ ok: !0 });
      return;
    }
    case "CALL_BREAK": {
      const s = await Z();
      t(s);
      return;
    }
    case "CALL_PHASE": {
      const s = await o();
      if (s.activeCall && s.activeCall.id === e.callId)
        if (e.phase === "LISTENING") {
          const n = Date.now() + i.answerTimeoutMs;
          await chrome.alarms.create(i.alarms.answerTimeout, { when: n }), await m({
            activeCall: { ...s.activeCall, phase: e.phase, answerDeadlineAt: n }
          });
        } else
          await chrome.alarms.clear(i.alarms.answerTimeout), await m({
            activeCall: { ...s.activeCall, phase: e.phase, answerDeadlineAt: void 0 }
          });
      t({ ok: !0 });
      return;
    }
    case "CALL_JUDGE_RESULT": {
      await Pe({
        callId: e.callId,
        transcript: e.transcript,
        verdict: e.verdict,
        repeated: e.repeated,
        needsRepeat: e.needsRepeat,
        rateLimited: e.rateLimited,
        reply: e.reply
      }), t({ ok: !0 });
      return;
    }
    case "CALL_FINISH_ACCEPT": {
      await Re(e.callId), T(), t({ ok: !0 });
      return;
    }
    case "CALL_EXECUTE_REJECT": {
      await Ge(e.callId), T(), t({ ok: !0 });
      return;
    }
    case "DISMISS_CELEBRATION": {
      await ye(), t({ ok: !0 });
      return;
    }
    case "VOICE_DELETED": {
      if (e.onlyClone) {
        const n = { ...(await o()).profile };
        delete n.voiceId, delete n.consentAt, await Q(n), X(n) || (B(), await S());
      } else
        B(), await Q({}), await S();
      t({ ok: !0 });
      return;
    }
    default:
      t({ ok: !1, error: "Unknown message" });
  }
})(), !0));
