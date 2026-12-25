import type { LanguageCode, SessionSummary } from "./types";

export type CelebrationTier = "locked_in" | "steady" | "tested" | "turbulent";

export type SummaryMetrics = {
  tier: CelebrationTier;
  completed: boolean;
  language: LanguageCode;
  focusPct: number;
  elapsedMs: number;
  plannedMs: number;
  driftMs: number;
  driftCount: number;
  callsMade: number;
  acceptedCount: number;
  rejectedCount: number;
  breakUsed: boolean;
  driftedHosts: string[];
  badge: string;
  headline: string;
  subtitle: string;
  theme: "sea" | "sky" | "coral";
};

export function formatDurationShort(ms: number): string {
  const totalSec = Math.max(0, Math.round(ms / 1000));
  if (totalSec < 60) return `${totalSec}s`;
  const h = Math.floor(totalSec / 3600);
  const m = Math.floor((totalSec % 3600) / 60);
  const s = totalSec % 60;
  if (h > 0) return m > 0 ? `${h}h ${m}m` : `${h}h`;
  return s > 0 && m < 5 ? `${m}m ${s}s` : `${m}m`;
}

export function computeSummaryMetrics(summary: SessionSummary): SummaryMetrics {
  const language: LanguageCode =
    summary.language === "hi-IN" || summary.language === "hinglish"
      ? summary.language
      : "en-IN";
  const hi = language === "hi-IN";
  const hg = language === "hinglish";
  const completed = summary.completed !== false;

  const callsMade = Math.max(0, summary.callsMade || 0);
  const driftCount = Math.max(summary.driftCount ?? 0, callsMade);
  const driftedHosts = summary.driftedHosts ?? [];
  const acceptedCount = summary.excuses.filter((e) => e.verdict === "accept").length;
  const rejectedCount = summary.excuses.filter((e) => e.verdict === "reject").length;
  const breakUsed = Boolean(summary.breakUsed);

  const plannedMs = Math.max(60_000, (summary.durationMin ?? 25) * 60_000);
  const rawElapsedMs =
    summary.startedAt !== undefined && summary.endedAt >= summary.startedAt
      ? Math.max(1_000, summary.endedAt - summary.startedAt)
      : plannedMs;
  const elapsedMs = Math.max(1_000, rawElapsedMs - Math.max(0, summary.callPausedMs ?? 0));

  const driftMs = Math.min(elapsedMs, Math.max(0, summary.driftMs ?? 0));
  const driftRatio = elapsedMs > 0 ? driftMs / elapsedMs : 0;
  const focusPct = Math.round(Math.max(0, Math.min(100, (1 - driftRatio) * 100)));

  let tier: CelebrationTier;
  if (callsMade === 0 && driftCount === 0) {
    tier = "locked_in";
  } else if (callsMade >= 3 || rejectedCount >= 2 || driftRatio >= 0.25) {
    tier = "turbulent";
  } else if (callsMade === 0 || (callsMade === 1 && rejectedCount === 0)) {
    tier = "steady";
  } else {
    tier = "tested";
  }

  let badge = "";
  let headline = "";
  let subtitle = "";
  let theme: "sea" | "sky" | "coral" = "sky";

  if (!completed) {
    theme = tier === "turbulent" ? "coral" : tier === "locked_in" ? "sea" : "sky";
    badge = hi ? "सत्र समाप्त" : hg ? "Ended early" : "Ended early";
    headline = hi ? "जल्दी विराम लिया।" : hg ? "Jaldi wrap kar diya." : "Wrapped early.";
    subtitle = hi
      ? `आपने ${formatDurationShort(elapsedMs)} तक ध्यान लगाया।`
      : hg
        ? `Timer end hone se pehle tumne ${formatDurationShort(elapsedMs)} focus kiya.`
        : `You put in ${formatDurationShort(elapsedMs)} before ending the timer.`;
  } else if (tier === "locked_in") {
    theme = "sea";
    badge = hi ? "बेदाग फोकस" : hg ? "Clean sweep" : "Clean sweep";
    headline = hi ? "एक बार भी नहीं भटके।" : hg ? "Bina drift ke." : "Untouched.";
    subtitle = hi
      ? "भविष्य वाले आपको कॉल तक नहीं करना पड़ा। शानदार फोकस!"
      : hg
        ? "Ek bhi detour nahi. Future you ko dial hi nahi karna pada!"
        : "Not a single drift. Future you didn't even have to dial.";
  } else if (tier === "steady") {
    theme = "sky";
    if (callsMade === 0) {
      badge = hi ? "खुद संभले" : hg ? "Self-corrected" : "Self-corrected";
      headline = hi ? "खुद को वापस खींच लिया।" : hg ? "Khud hi sambhal gaye." : "Caught yourself.";
      subtitle = hi
        ? "थोड़ा भटके, लेकिन कॉल बजने से पहले ही वापस काम पर आ गए।"
        : hg
          ? "Thoda drift hue, par call bajne se pehle hi track pe wapas aa gaye."
          : "You drifted briefly, then pulled right back before the phone rang.";
    } else {
      badge = hi ? "सधा हुआ फोकस" : hg ? "Steady focus" : "Steady focus";
      headline = hi ? "बस हल्की सी झलक।" : hg ? "Solid focus tha." : "Barely rattled.";
      subtitle = hi
        ? "सिर्फ एक कॉल और आपने पूरा फोकस बनाए रखा।"
        : hg
          ? "Bas ek check-in call, aur tumne poora session hold kar liya."
          : "One check-in, and you stayed right on track.";
    }
  } else if (tier === "tested") {
    theme = "sky";
    badge = hi ? "लक्ष्य पूरा" : hg ? "Finish line" : "Finish line";
    headline = hi ? "आख़िरकार पार कर गए।" : hg ? "Finally cross kar liya." : "You made it through.";
    subtitle = hi
      ? "कुछ भटकाव, कुछ बहाने—फिर भी समय पूरा कर लिया।"
      : hg
        ? "Thode detours, thode excuses — phir bhi timer finish kar hi liya."
        : "A few detours, a few excuses — still crossed the finish line.";
  } else {
    theme = "coral";
    badge = hi ? "कठिन सफर" : hg ? "Survived" : "Survived";
    headline = hi ? "काफ़ी मशक्कत रही।" : hg ? "Future you thak gaya." : "Future you is exhausted.";
    subtitle = hi
      ? "ध्यान बार-बार भटका, पर टाइमर पूरा हुआ। अगली बार और बेहतर होगा।"
      : hg
        ? "Rough ride tha, par timer zero pe aa gaya. Next round tumhara hai!"
        : "Rough ride, but the timer hit zero. Next round is yours.";
  }

  return {
    tier,
    completed,
    language,
    focusPct,
    elapsedMs,
    plannedMs,
    driftMs,
    driftCount,
    callsMade,
    acceptedCount,
    rejectedCount,
    breakUsed,
    driftedHosts,
    badge,
    headline,
    subtitle,
    theme,
  };
}
