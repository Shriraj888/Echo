import { useEffect, useMemo, useRef } from "react";
import { computeSummaryMetrics, formatDurationShort, type CelebrationTier } from "../lib/summary";
import type { LanguageCode, SessionSummary, Verdict } from "../lib/types";
import { CelebrationCanvas } from "./CelebrationCanvas";
import { AlertIcon, EchoMark } from "./Icons";
import { ECHO_ORB_COLORS, SignalOrb } from "./SignalOrb";

function formatClockTime(ts: number): string {
  return new Date(ts).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
}

function verdictBadgeClass(verdict: Verdict): string {
  if (verdict === "accept") return "badge badge-mocha";
  if (verdict === "reject") return "badge badge-coral";
  return "badge badge-soft-marigold";
}

function playCompletionChime(tier: CelebrationTier): () => void {
  try {
    const AudioCtx =
      window.AudioContext ||
      (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
    if (!AudioCtx) return () => {};
    const ctx = new AudioCtx();
    if (ctx.state === "suspended") {
      void ctx.resume().catch(() => {});
    }
    const now = ctx.currentTime;

    const notes =
      tier === "locked_in"
        ? [523.25, 659.25, 783.99, 1046.5] // C5 E5 G5 C6
        : tier === "steady"
          ? [440, 554.37, 659.25] // A major
          : tier === "tested"
            ? [392, 493.88, 587.33] // G major
            : [293.66, 349.23]; // soft mellow bell

    notes.forEach((freq, idx) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = "sine";
      osc.frequency.setValueAtTime(freq, now + idx * 0.085);

      const peak = tier === "turbulent" ? 0.04 : 0.055;
      gain.gain.setValueAtTime(0.0001, now + idx * 0.085);
      gain.gain.exponentialRampToValueAtTime(peak, now + idx * 0.085 + 0.03);
      gain.gain.exponentialRampToValueAtTime(0.0001, now + idx * 0.085 + 0.85);

      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start(now + idx * 0.085);
      osc.stop(now + idx * 0.085 + 0.9);
    });

    const closeTimer = window.setTimeout(() => {
      void ctx.close().catch(() => {});
    }, 1700);

    return () => {
      window.clearTimeout(closeTimer);
      void ctx.close().catch(() => {});
    };
  } catch {
    // Autoplay may be blocked; visual celebration still plays.
    return () => {};
  }
}

function orbPaletteForTheme(theme: "sea" | "sky" | "coral") {
  if (theme === "sea") return ECHO_ORB_COLORS.accept;
  if (theme === "coral") return ECHO_ORB_COLORS.reject;
  return ECHO_ORB_COLORS.default;
}

type CelebrationCopy = {
  didntDial: string;
  passedAndClosed: (accepted: number, rejected: number) => string;
  tabsClosed: (rejected: number) => string;
  excusesPassed: (accepted: number) => string;
  answered: string;
  zeroDetours: string;
  driftTimes: (count: number) => string;
  timerCompleted: string;
  ofPlanned: (planned: string) => string;
  sessionStatsAria: string;
  focusedLabel: string;
  driftedLabel: string;
  callsMadeLabel: string;
  sessionLabel: string;
  breakUsed: string;
  driftedSitesAria: string;
  detouredTo: string;
  excusesLog: string;
  survived: string;
  cleanNote: string;
  startAnother: string;
};

const CELEBRATION_COPY: Record<LanguageCode, CelebrationCopy> = {
  "en-IN": {
    didntDial: "Didn't dial",
    passedAndClosed: (a, r) => `${a} passed · ${r} closed`,
    tabsClosed: (r) => `${r} ${r === 1 ? "tab" : "tabs"} closed`,
    excusesPassed: (a) => `${a} ${a === 1 ? "excuse" : "excuses"} passed`,
    answered: "Answered",
    zeroDetours: "Zero detours",
    driftTimes: (c) => `${c} ${c === 1 ? "time" : "times"}`,
    timerCompleted: "Timer completed",
    ofPlanned: (p) => `of ${p}`,
    sessionStatsAria: "Session stats",
    focusedLabel: "Focused",
    driftedLabel: "Drifted",
    callsMadeLabel: "Calls made",
    sessionLabel: "Session",
    breakUsed: "Break used",
    driftedSitesAria: "Drifted sites",
    detouredTo: "Detoured to",
    excusesLog: "Excuses log",
    survived: "survived",
    cleanNote: "Zero excuses needed. Pure, uninterrupted focus.",
    startAnother: "Start another",
  },
  "hi-IN": {
    didntDial: "एक भी नहीं",
    passedAndClosed: (a, r) => `${a} पास · ${r} बंद`,
    tabsClosed: (r) => `${r} टैब बंद`,
    excusesPassed: (a) => `${a} बहाना पास`,
    answered: "जवाब मिला",
    zeroDetours: "शून्य भटकाव",
    driftTimes: (c) => `${c} बार भटके`,
    timerCompleted: "पूरा समय",
    ofPlanned: (p) => `${p} में से`,
    sessionStatsAria: "सत्र के आँकड़े",
    focusedLabel: "फोकस",
    driftedLabel: "भटकाव",
    callsMadeLabel: "कॉल हुए",
    sessionLabel: "अवधि",
    breakUsed: "ब्रेक लिया",
    driftedSitesAria: "भटकी हुई साइटें",
    detouredTo: "जहाँ ध्यान भटका",
    excusesLog: "बहाने का लेखा-जोखा",
    survived: "पास",
    cleanNote: "कोई बहाना नहीं देना पड़ा। आज की रफ़्तार शानदार थी।",
    startAnother: "नया सत्र शुरू करें",
  },
  hinglish: {
    didntDial: "Call nahi aaya",
    passedAndClosed: (a, r) => `${a} pass · ${r} band`,
    tabsClosed: (r) => `${r} ${r === 1 ? "tab" : "tabs"} band`,
    excusesPassed: (a) => `${a} ${a === 1 ? "excuse" : "excuses"} pass`,
    answered: "Uthaya gaya",
    zeroDetours: "Zero detours",
    driftTimes: (c) => `${c} baar drift`,
    timerCompleted: "Poora time",
    ofPlanned: (p) => `${p} mein se`,
    sessionStatsAria: "Session stats",
    focusedLabel: "Focus",
    driftedLabel: "Drift",
    callsMadeLabel: "Calls",
    sessionLabel: "Duration",
    breakUsed: "Break liya",
    driftedSitesAria: "Drifted sites",
    detouredTo: "Yahan drift hue",
    excusesLog: "Excuses log",
    survived: "pass",
    cleanNote: "Ek bhi excuse nahi dena pada. Solid uninterrupted focus!",
    startAnother: "Naya session",
  },
  "bn-IN": {
    didntDial: "একটিও নয়",
    passedAndClosed: (a, r) => `${a} পাস · ${r} বন্ধ`,
    tabsClosed: (r) => `${r} ট্যাব বন্ধ`,
    excusesPassed: (a) => `${a} অজুহাত পাস`,
    answered: "উত্তর দিয়েছেন",
    zeroDetours: "কোনো বিচ্যুতি নেই",
    driftTimes: (c) => `${c} বার বিচ্যুত`,
    timerCompleted: "পূর্ণ সময়",
    ofPlanned: (p) => `${p}-এর মধ্যে`,
    sessionStatsAria: "সেশনের পরিসংখ্যান",
    focusedLabel: "ফোকাস",
    driftedLabel: "বিচ্যুতি",
    callsMadeLabel: "কল হয়েছে",
    sessionLabel: "সময়কাল",
    breakUsed: "বিরতি নিয়েছেন",
    driftedSitesAria: "বিচ্যুত সাইট",
    detouredTo: "যেখানে মনোযোগ সরেছে",
    excusesLog: "অজুহাতের তালিকা",
    survived: "পাস",
    cleanNote: "কোনো অজুহাতের দরকার পড়েনি। একটানা দারুণ ফোকাস!",
    startAnother: "নতুন সেশন",
  },
  "gu-IN": {
    didntDial: "એક પણ નહીં",
    passedAndClosed: (a, r) => `${a} પાસ · ${r} બંધ`,
    tabsClosed: (r) => `${r} ટેબ બંધ`,
    excusesPassed: (a) => `${a} બહાનું પાસ`,
    answered: "જવાબ મળ્યો",
    zeroDetours: "શૂન્ય ભટકાવ",
    driftTimes: (c) => `${c} વાર ભટક્યા`,
    timerCompleted: "પૂરો સમય",
    ofPlanned: (p) => `${p} માંથી`,
    sessionStatsAria: "સત્રના આંકડા",
    focusedLabel: "ફોકસ",
    driftedLabel: "ભટકાવ",
    callsMadeLabel: "કૉલ થયા",
    sessionLabel: "અવધિ",
    breakUsed: "બ્રેક લીધો",
    driftedSitesAria: "ભટકેલી સાઇટ્સ",
    detouredTo: "જ્યાં ધ્યાન ભટક્યું",
    excusesLog: "બહાનાની યાદી",
    survived: "પાસ",
    cleanNote: "કોઈ બહાનું આપવું પડ્યું નહીં. અખંડ અને સરસ ફોકસ!",
    startAnother: "નવું સત્ર",
  },
  "kn-IN": {
    didntDial: "ಒಂದೂ ಇಲ್ಲ",
    passedAndClosed: (a, r) => `${a} ಪಾಸ್ · ${r} ಮುಚ್ಚಿದೆ`,
    tabsClosed: (r) => `${r} ಟ್ಯಾಬ್ ಮುಚ್ಚಿದೆ`,
    excusesPassed: (a) => `${a} ನೆಪ ಪಾಸ್`,
    answered: "ಉತ್ತರಿಸಲಾಗಿದೆ",
    zeroDetours: "ಶೂನ್ಯ ತಿರುವುಗಳು",
    driftTimes: (c) => `${c} ಬಾರಿ ವಿಚಲಿತ`,
    timerCompleted: "ಸಮಯ ಪೂರ್ಣ",
    ofPlanned: (p) => `${p} ರಲ್ಲಿ`,
    sessionStatsAria: "ಸೆಷನ್ ಅಂಕಿಅಂಶ",
    focusedLabel: "ಫೋಕಸ್",
    driftedLabel: "ವಿಚಲನೆ",
    callsMadeLabel: "ಕರೆಗಳು",
    sessionLabel: "ಅವಧಿ",
    breakUsed: "ವಿರಾಮ ಬಳಸಲಾಗಿದೆ",
    driftedSitesAria: "ವಿಚಲಿತ ಸೈಟ್‌ಗಳು",
    detouredTo: "ಗಮನ ಹೋದ ಸ್ಥಳ",
    excusesLog: "ನೆಪಗಳ ಪಟ್ಟಿ",
    survived: "ಪಾಸ್",
    cleanNote: "ಒಂದು ನೆಪವೂ ಬೇಕಾಗಲಿಲ್ಲ. ಶುದ್ಧ, ಅಡೆತಡೆಯಿಲ್ಲದ ಫೋಕಸ್!",
    startAnother: "ಮತ್ತೊಂದು ಪ್ರಾರಂಭಿಸಿ",
  },
  "ml-IN": {
    didntDial: "വിളിച്ചില്ല",
    passedAndClosed: (a, r) => `${a} പാസ് · ${r} അടച്ചു`,
    tabsClosed: (r) => `${r} ടാബ് അടച്ചു`,
    excusesPassed: (a) => `${a} ഒഴികഴിവ് പാസ്`,
    answered: "മറുപടി നൽകി",
    zeroDetours: "വഴിതെറ്റലില്ല",
    driftTimes: (c) => `${c} തവണ മാറി`,
    timerCompleted: "സമയം പൂർത്തി",
    ofPlanned: (p) => `${p}-ൽ`,
    sessionStatsAria: "സെഷൻ കണക്കുകൾ",
    focusedLabel: "ഫോക്കസ്",
    driftedLabel: "വഴിതെറ്റൽ",
    callsMadeLabel: "കോളുകൾ",
    sessionLabel: "ദൈർഘ്യം",
    breakUsed: "ബ്രേക്ക് എടുത്തു",
    driftedSitesAria: "ശ്രദ്ധ മാറിയ സൈറ്റുകൾ",
    detouredTo: "ശ്രദ്ധ മാറിയത്",
    excusesLog: "ഒഴികഴിവുകളുടെ പട്ടിക",
    survived: "പാസ്",
    cleanNote: "ഒഴികഴിവുകളൊന്നും വേണ്ടിവന്നില്ല. തടസ്സമില്ലാത്ത ശുദ്ധ ഫോക്കസ്!",
    startAnother: "പുതിയ സെഷൻ",
  },
  "mr-IN": {
    didntDial: "एकही नाही",
    passedAndClosed: (a, r) => `${a} पास · ${r} बंद`,
    tabsClosed: (r) => `${r} टॅब बंद`,
    excusesPassed: (a) => `${a} बहाणे पास`,
    answered: "उत्तर दिले",
    zeroDetours: "शून्य भटकाव",
    driftTimes: (c) => `${c} वेळा भटकले`,
    timerCompleted: "वेळ पूर्ण",
    ofPlanned: (p) => `${p} पैकी`,
    sessionStatsAria: "सत्राची आकडेवारी",
    focusedLabel: "फोकस",
    driftedLabel: "भटकाव",
    callsMadeLabel: "कॉल झाले",
    sessionLabel: "कालावधी",
    breakUsed: "ब्रेक घेतला",
    driftedSitesAria: "भटकलेल्या साइट्स",
    detouredTo: "जिथे लक्ष भटकले",
    excusesLog: "बहाण्यांची नोंद",
    survived: "पास",
    cleanNote: "एकही बहाणा द्यावा लागला नाही. अखंड, उत्तम फोकस!",
    startAnother: "नवीन सत्र सुरू करा",
  },
  "od-IN": {
    didntDial: "ଗୋଟିଏ ବି ନୁହେଁ",
    passedAndClosed: (a, r) => `${a} ପାସ୍ · ${r} ବନ୍ଦ`,
    tabsClosed: (r) => `${r} ଟ୍ୟାବ୍ ବନ୍ଦ`,
    excusesPassed: (a) => `${a} ବାହାନା ପାସ୍`,
    answered: "ଉତ୍ତର ମିଳିଲା",
    zeroDetours: "ଶୂନ୍ୟ ଭଟକ",
    driftTimes: (c) => `${c} ଥର ଭଟକିଲେ`,
    timerCompleted: "ସମୟ ସମ୍ପୂର୍ଣ୍ଣ",
    ofPlanned: (p) => `${p} ମଧ୍ୟରୁ`,
    sessionStatsAria: "ସେସନ୍ ତଥ୍ୟ",
    focusedLabel: "ଫୋକସ୍",
    driftedLabel: "ଭଟକ",
    callsMadeLabel: "କଲ୍ ହୋଇଛି",
    sessionLabel: "ଅବଧି",
    breakUsed: "ବିରାମ ନିଆଗଲା",
    driftedSitesAria: "ଭଟକିଥିବା ସାଇଟ୍",
    detouredTo: "ଯେଉଁଠି ଧ୍ୟାନ ଗଲା",
    excusesLog: "ବାହାନା ତାଲିକା",
    survived: "ପାସ୍",
    cleanNote: "କୌଣସି ବାହାନା ଦରକାର ପଡ଼ିଲାନି। ନିରବିଚ୍ଛିନ୍ନ ଫୋକସ୍!",
    startAnother: "ନୂଆ ସେସନ୍",
  },
  "pa-IN": {
    didntDial: "ਇੱਕ ਵੀ ਨਹੀਂ",
    passedAndClosed: (a, r) => `${a} ਪਾਸ · ${r} ਬੰਦ`,
    tabsClosed: (r) => `${r} ਟੈਬ ਬੰਦ`,
    excusesPassed: (a) => `${a} ਬਹਾਨਾ ਪਾਸ`,
    answered: "ਜਵਾਬ ਮਿਲਿਆ",
    zeroDetours: "ਜ਼ੀਰੋ ਭਟਕਾਅ",
    driftTimes: (c) => `${c} ਵਾਰ ਭਟਕੇ`,
    timerCompleted: "ਪੂਰਾ ਸਮਾਂ",
    ofPlanned: (p) => `${p} ਵਿੱਚੋਂ`,
    sessionStatsAria: "ਸੈਸ਼ਨ ਅੰਕੜੇ",
    focusedLabel: "ਫੋਕਸ",
    driftedLabel: "ਭਟਕਾਅ",
    callsMadeLabel: "ਕਾਲਾਂ ਹੋਈਆਂ",
    sessionLabel: "ਮਿਆਦ",
    breakUsed: "ਬ੍ਰੇਕ ਲਿਆ",
    driftedSitesAria: "ਭਟਕੀਆਂ ਸਾਈਟਾਂ",
    detouredTo: "ਜਿੱਥੇ ਧਿਆਨ ਭਟਕਿਆ",
    excusesLog: "ਬਹਾਨਿਆਂ ਦੀ ਸੂਚੀ",
    survived: "ਪਾਸ",
    cleanNote: "ਕੋਈ ਬਹਾਨਾ ਨਹੀਂ ਦੇਣਾ ਪਿਆ। ਲਗਾਤਾਰ ਸ਼ਾਨਦਾਰ ਫੋਕਸ!",
    startAnother: "ਨਵਾਂ ਸੈਸ਼ਨ ਸ਼ੁਰੂ ਕਰੋ",
  },
  "ta-IN": {
    didntDial: "அழைக்கவில்லை",
    passedAndClosed: (a, r) => `${a} ஏற்பு · ${r} மூடப்பட்டது`,
    tabsClosed: (r) => `${r} தாவல் மூடப்பட்டது`,
    excusesPassed: (a) => `${a} சாக்கு ஏற்பு`,
    answered: "பதிலளிக்கப்பட்டது",
    zeroDetours: "பூஜ்ஜிய திசைதிருப்பல்",
    driftTimes: (c) => `${c} முறை சிதறல்`,
    timerCompleted: "நேரம் முடிந்தது",
    ofPlanned: (p) => `${p}-இல்`,
    sessionStatsAria: "அமர்வு புள்ளிவிவரம்",
    focusedLabel: "கவனம்",
    driftedLabel: "சிதறல்",
    callsMadeLabel: "அழைப்புகள்",
    sessionLabel: "கால அளவு",
    breakUsed: "இடைவேளை எடுத்தது",
    driftedSitesAria: "திசைமாறிய தளங்கள்",
    detouredTo: "கவனம் சென்ற இடம்",
    excusesLog: "சாக்குப் பதிவு",
    survived: "ஏற்பு",
    cleanNote: "ஒரு சாக்கும் தேவையில்லை. தடையற்ற, தூய கவனம்!",
    startAnother: "புதிய அமர்வு",
  },
  "te-IN": {
    didntDial: "కాల్ చేయలేదు",
    passedAndClosed: (a, r) => `${a} పాస్ · ${r} మూసివేశారు`,
    tabsClosed: (r) => `${r} ట్యాబ్ మూసివేశారు`,
    excusesPassed: (a) => `${a} సాకు పాస్`,
    answered: "సమాధానం ఇచ్చారు",
    zeroDetours: "సున్నా పక్కదారులు",
    driftTimes: (c) => `${c} సార్లు చెదరారు`,
    timerCompleted: "సమయం పూర్తయింది",
    ofPlanned: (p) => `${p} లో`,
    sessionStatsAria: "సెషన్ గణాంకాలు",
    focusedLabel: "ఫోకస్",
    driftedLabel: "పక్కదారి",
    callsMadeLabel: "కాల్స్",
    sessionLabel: "వ్యవధి",
    breakUsed: "బ్రేక్ తీసుకున్నారు",
    driftedSitesAria: "పక్కదారి పట్టిన సైట్లు",
    detouredTo: "దృష్టి మళ్లిన చోటు",
    excusesLog: "సాకుల జాబితా",
    survived: "పాస్",
    cleanNote: "ఒక్క సాకు కూడా అవసరం రాలేదు. స్వచ్ఛమైన, అంతరాయం లేని ఫోకస్!",
    startAnother: "మరొక సెషన్",
  },
};

export function CelebrationView({
  summary,
  celebrate,
  onDone,
  error,
}: {
  summary: SessionSummary;
  celebrate: boolean;
  onDone: () => void;
  error?: string | null;
}) {
  const metrics = useMemo(() => computeSummaryMetrics(summary), [summary]);
  const excuses = Array.isArray(summary.excuses) ? summary.excuses : [];
  const chimedRef = useRef(false);

  // Sync popup body horizon mesh tone with the session outcome while visible.
  useEffect(() => {
    document.body.dataset.tone = metrics.theme;
    return () => {
      delete document.body.dataset.tone;
    };
  }, [metrics.theme]);

  useEffect(() => {
    if (!celebrate || !metrics.completed || chimedRef.current) return;
    chimedRef.current = true;
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    if (reduced) return;
    const cleanup = playCompletionChime(metrics.tier);
    return () => {
      cleanup();
      chimedRef.current = false;
    };
  }, [celebrate, metrics.completed, metrics.tier]);

  const copy = CELEBRATION_COPY[metrics.language];
  const orb = orbPaletteForTheme(metrics.theme);
  const ringRadius = 46;
  const ringCircumference = 2 * Math.PI * ringRadius;
  const ringOffset = ringCircumference * (1 - metrics.focusPct / 100);

  const callsSub =
    metrics.callsMade === 0
      ? copy.didntDial
      : metrics.rejectedCount > 0 && metrics.acceptedCount > 0
        ? copy.passedAndClosed(metrics.acceptedCount, metrics.rejectedCount)
        : metrics.rejectedCount > 0
          ? copy.tabsClosed(metrics.rejectedCount)
          : metrics.acceptedCount > 0
            ? copy.excusesPassed(metrics.acceptedCount)
            : copy.answered;

  const driftSub =
    metrics.driftCount === 0
      ? copy.zeroDetours
      : copy.driftTimes(metrics.driftCount);

  const timeSub = metrics.completed
    ? copy.timerCompleted
    : copy.ofPlanned(formatDurationShort(metrics.plannedMs));

  return (
    <div className="pop2-shell pop-cel-shell">
      <CelebrationCanvas tier={metrics.tier} active={celebrate && metrics.completed} />

      <header className="pop2-top pop-cel-layer">
        <div className="brand-row">
          <span className="brand-mark">
            <EchoMark size={28} />
          </span>
          <span className="brand-word">Echo</span>
        </div>

        <span className="sum-tier-pill" data-tier={metrics.tier}>
          {metrics.badge}
        </span>
      </header>

      <div className="pop-cel-main pop-cel-layer enter-rise">
        <div className="pop-cel-orb-wrap">
          <svg
            className="sum-progress-ring"
            width={110}
            height={110}
            viewBox="0 0 110 110"
            aria-hidden="true"
          >
            <circle className="sum-ring-track" cx="55" cy="55" r={ringRadius} strokeWidth="3.5" />
            <circle
              className="sum-ring-fill pop-cel-ring-fill"
              data-tone={metrics.theme}
              cx="55"
              cy="55"
              r={ringRadius}
              strokeWidth="3.5"
              strokeDasharray={ringCircumference}
              style={{ ["--ring-target" as string]: ringOffset }}
            />
          </svg>

          <SignalOrb
            state={
              metrics.tier === "locked_in"
                ? "speaking"
                : metrics.tier === "turbulent"
                  ? "idle"
                  : "listening"
            }
            level={metrics.tier === "locked_in" ? 0.34 : 0.18}
            size={78}
            color={orb.color}
            highlight={orb.highlight}
            ariaLabel={`${metrics.focusPct}% focus score`}
          />

          <span className="sum-score-badge tabular">{metrics.focusPct}%</span>
        </div>

        <div className="pop-cel-hero">
          <h1 className="serif pop-cel-headline">{metrics.headline}</h1>
          <p className="pop-cel-sub">{metrics.subtitle}</p>
          <p className="sum-task" title={summary.task}>
            “{summary.task}”
          </p>
        </div>

        <section className="sum-stats-grid" aria-label={copy.sessionStatsAria}>
          <div className="sum-stat-card pop-cel-stat" style={{ ["--i" as string]: 0 }}>
            <span className="sum-stat-label">{copy.focusedLabel}</span>
            <span className="sum-stat-value tabular">{metrics.focusPct}%</span>
            <span className="sum-stat-sub">
              {formatDurationShort(metrics.elapsedMs - metrics.driftMs)}
            </span>
          </div>

          <div className="sum-stat-card pop-cel-stat" style={{ ["--i" as string]: 1 }}>
            <span className="sum-stat-label">{copy.driftedLabel}</span>
            <span className="sum-stat-value tabular">
              {metrics.driftMs < 1000 ? "0s" : formatDurationShort(metrics.driftMs)}
            </span>
            <span className="sum-stat-sub">{driftSub}</span>
          </div>

          <div className="sum-stat-card pop-cel-stat" style={{ ["--i" as string]: 2 }}>
            <span className="sum-stat-label">{copy.callsMadeLabel}</span>
            <span className="sum-stat-value tabular">{metrics.callsMade}</span>
            <span className="sum-stat-sub">{callsSub}</span>
          </div>

          <div className="sum-stat-card pop-cel-stat" style={{ ["--i" as string]: 3 }}>
            <span className="sum-stat-label">{copy.sessionLabel}</span>
            <span className="sum-stat-value tabular">{formatDurationShort(metrics.elapsedMs)}</span>
            <span className="sum-stat-sub">
              {metrics.breakUsed ? copy.breakUsed : timeSub}
            </span>
          </div>
        </section>

        {metrics.driftedHosts.length > 0 && (
          <div className="sum-hosts-wrap" aria-label={copy.driftedSitesAria}>
            <span className="sum-section-label">{copy.detouredTo}</span>
            <div className="sum-host-chips">
              {metrics.driftedHosts.slice(0, 5).map((host) => (
                <span key={host} className="sum-host-chip">
                  {host}
                </span>
              ))}
            </div>
          </div>
        )}

        {excuses.length > 0 ? (
          <div className="sum-excuses-card">
            <div className="sum-excuses-head">
              <span className="sum-section-label">{copy.excusesLog}</span>
              <span className="xs dim tabular">
                {metrics.acceptedCount}/{excuses.length} {copy.survived}
              </span>
            </div>
            <div className="sum-excuses-list pop-cel-excuses-list">
              {excuses.map((ex, i) => (
                <div key={`${ex.at}-${i}`} className="excuse-row small" style={{ ["--i" as string]: i }}>
                  <div className="sum-excuse-body">
                    <span className="sum-excuse-text" title={ex.text}>
                      {ex.text}
                    </span>
                    <span className="sum-excuse-meta tabular">
                      {formatClockTime(ex.at)} · {ex.host}
                    </span>
                  </div>
                  <span className={verdictBadgeClass(ex.verdict)}>{ex.verdict}</span>
                </div>
              ))}
            </div>
          </div>
        ) : (
          metrics.completed &&
          metrics.callsMade === 0 && (
            <div className="sum-clean-note">{copy.cleanNote}</div>
          )
        )}
      </div>

      {error && (
        <div
          className="status-note status-note-coral small pop-cel-layer"
          role="alert"
          style={{ width: "100%" }}
        >
          <AlertIcon size={15} />
          <span>{error}</span>
        </div>
      )}

      <footer className="sum-dock pop-cel-layer">
        <button type="button" className="popup-cta-dark sum-cta" onClick={onDone}>
          {copy.startAnother}
        </button>
      </footer>
    </div>
  );
}
