import { fetchOpeningApi } from "../lib/api";
import { CONFIG } from "../lib/config";
import { getAllStorage, saveActiveCall, setStorage } from "../lib/storage";
import { resolveVoice, type ActiveCall, type LanguageCode, type SuspectState } from "../lib/types";
import { isAllowlistedHost, isInspectableTab } from "./drift";
import {
  withExcuse,
  withFlushedDrift,
  withGrace,
  withPausedTimer,
  withResumedTimer,
} from "./session";

const ALLOWED_CALL_PHASE_TRANSITIONS: Record<
  ActiveCall["phase"],
  readonly ActiveCall["phase"][]
> = {
  RINGING: ["SPEAKING", "LISTENING", "ACCEPT", "REJECT"],
  SPEAKING: ["SPEAKING", "LISTENING", "JUDGING", "REJECT"],
  LISTENING: ["LISTENING", "JUDGING", "REJECT"],
  JUDGING: ["SPEAKING", "LISTENING", "ACCEPT", "REJECT"],
  ACCEPT: [],
  REJECT: [],
};

/**
 * Pure phase transition guard.
 * Terminal phases ("ACCEPT", "REJECT") cannot transition to any other phase (or back to themselves).
 */
export function canTransitionCallPhase(
  from: ActiveCall["phase"],
  to: ActiveCall["phase"]
): boolean {
  return ALLOWED_CALL_PHASE_TRANSITIONS[from].includes(to);
}

async function scheduleRejectCloseBackupAlarm(): Promise<void> {
  // MV3 alarms have a 30 s minimum floor; this backup guarantees a dead/throttled
  // call popup cannot leave activeCall stuck in REJECT indefinitely.
  await chrome.alarms.create(CONFIG.alarms.rejectClose, { delayInMinutes: 0.5 });
}

const NO_ANSWER_TEXT: Record<LanguageCode, string> = {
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
  "te-IN": "సమాధానం లేదు. ట్యాబ్ క్లోజ్ చేస్తున్నా.",
};

const TIME_UP_TEXT: Record<LanguageCode, string> = {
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
  "te-IN": "సమయం అయిపోయింది. ట్యాబ్ క్లోజ్ చేస్తున్నా.",
};

const CALL_CLOSED_TEXT: Record<LanguageCode, string> = {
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
  "te-IN": "కాల్ క్లోజ్ చేశారు. ట్యాబ్ క్లోజ్ చేస్తున్నా.",
};

const CALL_DECLINED_TEXT: Record<LanguageCode, string> = {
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
  "te-IN": "కాల్ కట్ చేశారు. ట్యాబ్ క్లోజ్ చేస్తున్నా.",
};

function makeCallId(): string {
  return `call-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
}

export async function initiateCall(suspect: SuspectState): Promise<ActiveCall | null> {
  if (isAllowlistedHost(suspect.tab.host)) return null;
  const state = await getAllStorage();
  const voice = resolveVoice(state.profile);
  if (!state.session || !voice) return null;
  if (state.activeCall) return null;

  const now = Date.now();
  const callNumber = state.session.callsMade + 1;
  const { dom: _dom, ...tabWithoutDom } = suspect.tab;
  const call: ActiveCall = {
    id: makeCallId(),
    tabId: suspect.tabId,
    windowId: suspect.windowId,
    tab: tabWithoutDom,
    task: state.session.task,
    language: state.session.language,
    callNumber,
    round: 1,
    ringDeadlineAt: now + CONFIG.ringTimeoutMs,
    phase: "RINGING",
  };

  const prevCallsMade = state.session.callsMade;
  const prevLastCallAt = state.session.lastCallAt;

  // Flush drift duration BEFORE freezing the timer for the call so call time
  // is never double-counted as drift time in the session summary.
  const flushedSession = withFlushedDrift(state.session, now);
  const { session: pausedSession, didPause } = withPausedTimer(
    {
      ...flushedSession,
      callsMade: callNumber,
      lastCallAt: now,
    },
    now
  );

  // Batch all transition state into a single atomic storage write.
  await setStorage({
    session: pausedSession,
    suspect: null,
    activeCall: call,
    appState: "RINGING",
  });
  if (didPause) {
    await chrome.alarms.clear(CONFIG.alarms.sessionEnd);
  }
  await chrome.alarms.create(CONFIG.alarms.ringTimeout, { when: call.ringDeadlineAt });
  await chrome.alarms.create(CONFIG.alarms.cooldownEnd, { when: now + CONFIG.cooldownMs });

  // Open the incoming call popup window
  try {
    const win = await chrome.windows.create({
      url: chrome.runtime.getURL("call.html"),
      type: "popup",
      width: 390,
      height: 680,
      focused: true,
    });
    if (win?.id !== undefined) {
      const latest = (await getAllStorage()).activeCall;
      if (latest && latest.id === call.id) {
        await saveActiveCall({ ...latest, callWindowId: win.id });
      }
    }
  } catch {
    await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
    await chrome.alarms.clear(CONFIG.alarms.cooldownEnd);
    const rolledBack = (await getAllStorage()).session;
    if (rolledBack) {
      const { session: resumedSession, nextEndsAt } = withResumedTimer({
        ...rolledBack,
        callsMade: prevCallsMade,
        lastCallAt: prevLastCallAt,
      });
      await setStorage({
        activeCall: null,
        session: resumedSession,
        appState: "WATCHING",
      });
      if (nextEndsAt !== null) {
        await chrome.alarms.create(CONFIG.alarms.sessionEnd, { when: nextEndsAt });
      }
    } else {
      await setStorage({
        activeCall: null,
        appState: "WATCHING",
      });
    }
    return null;
  }

  // Pre-generate the opening line in parallel while ringing so Answer starts fast (< 2 s).
  void (async () => {
    const opening = await fetchOpeningApi({
      voice,
      language: state.session!.language,
      tab: tabWithoutDom,
      task: state.session!.task,
      callNumber,
      history: state.session!.excuses,
    });

    if (opening.rateLimited) {
      await setStorage({ backoffUntil: Date.now() + CONFIG.backoffOn429Ms });
    }

    const current = (await getAllStorage()).activeCall;
    if (current && current.id === call.id) {
      await saveActiveCall({ ...current, opening });
    }
  })();

  return call;
}

export async function handleRingTimeout(): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.phase !== "RINGING") return;

  const rejectText = NO_ANSWER_TEXT[call.language] ?? NO_ANSWER_TEXT["en-IN"];
  const closeAt = Date.now() + CONFIG.rejectCountdownSec * 1000;
  const nextSession = state.session
    ? withExcuse(state.session, {
        text: "(no answer)",
        host: call.tab.host,
        verdict: "reject",
      })
    : undefined;

  await setStorage({
    ...(nextSession ? { session: nextSession } : {}),
    activeCall: {
      ...call,
      phase: "REJECT",
      verdict: "reject",
      reply: { text: rejectText, audioB64: "", fallback: true },
      closeAt,
    },
    appState: "CLOSING",
  });
  await scheduleRejectCloseBackupAlarm();
}

export async function clearOrphanedCall(callId?: string): Promise<void> {
  const state = await getAllStorage();
  if (!state.activeCall) return;
  if (callId && state.activeCall.id !== callId) return;
  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);
  await chrome.alarms.clear(CONFIG.alarms.rejectClose);

  let nextSession = state.session;
  let nextEndsAt: number | null = null;
  if (nextSession) {
    const resumed = withResumedTimer(withFlushedDrift(nextSession));
    nextSession = resumed.session;
    nextEndsAt = resumed.nextEndsAt;
  }

  await setStorage({
    activeCall: null,
    ...(nextSession ? { session: nextSession } : {}),
    appState: state.session ? "WATCHING" : "IDLE",
  });
  if (nextEndsAt !== null) {
    await chrome.alarms.create(CONFIG.alarms.sessionEnd, { when: nextEndsAt });
  }
}

export async function handleAnswerTimeout(): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.phase !== "LISTENING") return;

  const rejectText = TIME_UP_TEXT[call.language] ?? TIME_UP_TEXT["en-IN"];
  const closeAt = Date.now() + CONFIG.rejectCountdownSec * 1000;
  const nextSession = state.session
    ? withExcuse(state.session, {
        text: "(no answer)",
        host: call.tab.host,
        verdict: "reject",
      })
    : undefined;

  await setStorage({
    ...(nextSession ? { session: nextSession } : {}),
    activeCall: {
      ...call,
      phase: "REJECT",
      verdict: "reject",
      reply: { text: rejectText, audioB64: "", fallback: true },
      closeAt,
      answerDeadlineAt: undefined,
    },
    appState: "CLOSING",
  });
  await scheduleRejectCloseBackupAlarm();
}

function getCallClosedText(language: ActiveCall["language"]): string {
  return CALL_CLOSED_TEXT[language] ?? CALL_CLOSED_TEXT["en-IN"];
}

export async function handleCallWindowClosed(windowId: number): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.callWindowId !== windowId) return;

  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);

  if (call.phase === "ACCEPT" || !state.session) {
    await chrome.alarms.clear(CONFIG.alarms.rejectClose);
    let nextSession = state.session;
    let nextEndsAt: number | null = null;
    if (nextSession) {
      const resumed = withResumedTimer(withFlushedDrift(nextSession));
      nextSession = resumed.session;
      nextEndsAt = resumed.nextEndsAt;
    }
    await setStorage({
      activeCall: null,
      ...(nextSession ? { session: nextSession } : {}),
      appState: state.session ? "WATCHING" : "IDLE",
    });
    if (nextEndsAt !== null) {
      await chrome.alarms.create(CONFIG.alarms.sessionEnd, { when: nextEndsAt });
    }
    return;
  }

  // Closing the call window in RINGING/SPEAKING/LISTENING/JUDGING records the
  // reject once, switches to REJECT, and reopens the window with a 10 s countdown.
  // Closing during REJECT reopens it and restarts the countdown without recording
  // a second excuse.
  const alreadyReject = call.phase === "REJECT";
  const nextSession = alreadyReject
    ? undefined
    : withExcuse(state.session, {
        text: "(call closed)",
        host: call.tab.host,
        verdict: "reject",
      });

  const nextReply =
    alreadyReject && call.reply
      ? { ...call.reply, audioB64: "" }
      : { text: getCallClosedText(call.language), audioB64: "", fallback: true };

  const nextCall: ActiveCall = {
    ...call,
    phase: "REJECT",
    verdict: "reject",
    reply: nextReply,
    closeAt: Date.now() + CONFIG.rejectCountdownSec * 1000,
    answerDeadlineAt: undefined,
    callWindowId: undefined,
  };

  await setStorage({
    ...(nextSession ? { session: nextSession } : {}),
    activeCall: nextCall,
    appState: "CLOSING",
  });
  await scheduleRejectCloseBackupAlarm();

  try {
    const win = await chrome.windows.create({
      url: chrome.runtime.getURL("call.html"),
      type: "popup",
      width: 390,
      height: 680,
      focused: true,
    });
    if (win?.id !== undefined) {
      const latest = (await getAllStorage()).activeCall;
      if (latest && latest.id === call.id) {
        await saveActiveCall({ ...latest, callWindowId: win.id });
      }
      return;
    }
  } catch {
    // Fail open: never close a tab without a visible countdown.
  }

  const fallbackState = await getAllStorage();
  if (fallbackState.activeCall && fallbackState.activeCall.id === call.id) {
    await chrome.alarms.clear(CONFIG.alarms.rejectClose);
    let nextFallbackSession = fallbackState.session;
    let nextEndsAt: number | null = null;
    if (nextFallbackSession) {
      const resumed = withResumedTimer(withFlushedDrift(nextFallbackSession));
      nextFallbackSession = resumed.session;
      nextEndsAt = resumed.nextEndsAt;
    }
    await setStorage({
      activeCall: null,
      ...(nextFallbackSession ? { session: nextFallbackSession } : {}),
      appState: fallbackState.session ? "WATCHING" : "IDLE",
    });
    if (nextEndsAt !== null) {
      await chrome.alarms.create(CONFIG.alarms.sessionEnd, { when: nextEndsAt });
    }
  }
}

export async function handleCallAnswered(callId: string): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.id !== callId || call.phase !== "RINGING") return;
  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
  await setStorage({
    activeCall: { ...call, phase: "SPEAKING" },
    appState: "LISTENING",
  });
}

export async function handleCallDeclined(callId: string): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.id !== callId || call.phase !== "RINGING") return;
  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);

  const rejectText = CALL_DECLINED_TEXT[call.language] ?? CALL_DECLINED_TEXT["en-IN"];
  const closeAt = Date.now() + CONFIG.rejectCountdownSec * 1000;
  const nextSession = state.session
    ? withExcuse(state.session, {
        text: "(declined)",
        host: call.tab.host,
        verdict: "reject",
      })
    : undefined;

  await setStorage({
    ...(nextSession ? { session: nextSession } : {}),
    activeCall: {
      ...call,
      phase: "REJECT",
      verdict: "reject",
      reply: { text: rejectText, audioB64: "", fallback: true },
      closeAt,
    },
    appState: "CLOSING",
  });
  await scheduleRejectCloseBackupAlarm();
}

const REJECT_PLAYBACK_SAFETY_MS = 25_000;

export function computeRejectCloseAt(params: {
  hasAudio: boolean;
  now?: number;
  countdownSec?: number;
}): { closeAt: number; replyFinishedAt?: number } {
  const now = params.now ?? Date.now();
  const countdownMs = (params.countdownSec ?? CONFIG.rejectCountdownSec) * 1000;
  if (params.hasAudio) {
    // Allow full spoken reply to finish before CallApp triggers CALL_REPLY_FINISHED
    // and starts the real countdown; keep a generous safety deadline if the popup dies.
    return { closeAt: now + REJECT_PLAYBACK_SAFETY_MS + countdownMs };
  }
  return { closeAt: now + countdownMs, replyFinishedAt: now };
}

export async function markRejectReplyFinished(callId: string): Promise<number | null> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.id !== callId || call.phase !== "REJECT") return null;
  if (typeof call.replyFinishedAt === "number" && typeof call.closeAt === "number") {
    return call.closeAt;
  }
  const now = Date.now();
  const closeAt = now + CONFIG.rejectCountdownSec * 1000;
  await saveActiveCall({
    ...call,
    replyFinishedAt: now,
    closeAt,
  });
  await scheduleRejectCloseBackupAlarm();
  return closeAt;
}

export async function handleCallJudgeResult(params: {
  callId: string;
  transcript: string;
  verdict: ActiveCall["verdict"];
  repeated: boolean;
  needsRepeat?: boolean;
  rateLimited?: boolean;
  reply: NonNullable<ActiveCall["reply"]>;
  analysis?: ActiveCall["analysis"];
}): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.id !== params.callId) return;
  if (call.phase !== "JUDGING") {
    console.warn(
      `[echo] Ignoring stale CALL_JUDGE_RESULT for ${params.callId}: expected phase JUDGING, got ${call.phase}`
    );
    return;
  }

  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);

  const backoffPatch = params.rateLimited
    ? { backoffUntil: Date.now() + CONFIG.backoffOn429Ms }
    : {};

  if (params.needsRepeat) {
    await setStorage({
      ...backoffPatch,
      activeCall: {
        ...call,
        phase: "SPEAKING",
        emptyRetried: true,
        needsRepeat: true,
        reply: params.reply,
        transcript: "",
      },
      appState: "PROBING",
    });
    return;
  }

  if (params.verdict === "probe" && call.round === 1) {
    await setStorage({
      ...backoffPatch,
      activeCall: {
        ...call,
        phase: "SPEAKING",
        round: 2,
        needsRepeat: false,
        verdict: "probe",
        repeated: false,
        firstExcuse: params.transcript,
        probeQuestion: params.reply.text,
        transcript: params.transcript,
        reply: params.reply,
        analysis: params.analysis,
      },
      appState: "PROBING",
    });
    return;
  }

  const finalVerdict = params.verdict === "accept" ? "accept" : "reject";
  const excuseSession = state.session
    ? withExcuse(state.session, {
        text: params.transcript || "(empty excuse)",
        host: call.tab.host,
        verdict: finalVerdict,
        reply: params.reply.text,
      })
    : undefined;

  if (finalVerdict === "accept") {
    const graced = excuseSession ? withGrace(excuseSession, call.tab.host) : undefined;
    await setStorage({
      ...backoffPatch,
      ...(graced ? { session: graced.session } : {}),
      activeCall: {
        ...call,
        phase: "ACCEPT",
        verdict: "accept",
        repeated: false,
        needsRepeat: false,
        transcript: params.transcript,
        reply: params.reply,
        analysis: params.analysis,
        answerDeadlineAt: undefined,
      },
      appState: "GRACE",
    });
    if (graced) {
      await chrome.alarms.create(CONFIG.alarms.graceEnd, { when: graced.expiry });
    }
  } else {
    const { closeAt, replyFinishedAt } = computeRejectCloseAt({
      hasAudio: Boolean(params.reply.audioB64),
    });
    await setStorage({
      ...backoffPatch,
      ...(excuseSession ? { session: excuseSession } : {}),
      activeCall: {
        ...call,
        phase: "REJECT",
        verdict: "reject",
        repeated: params.repeated,
        needsRepeat: false,
        transcript: params.transcript,
        reply: params.reply,
        analysis: params.analysis,
        answerDeadlineAt: undefined,
        closeAt,
        replyFinishedAt,
      },
      appState: "CLOSING",
    });
    await scheduleRejectCloseBackupAlarm();
  }
}

export async function finishAcceptCall(callId: string): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.id !== callId || call.phase !== "ACCEPT") return;
  const callWindowId = call.callWindowId;

  // Clear storage BEFORE removing the window to avoid racing windows.onRemoved.
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);
  await chrome.alarms.clear(CONFIG.alarms.rejectClose);
  let nextSession = state.session;
  let nextEndsAt: number | null = null;
  if (nextSession) {
    const resumed = withResumedTimer(withFlushedDrift(nextSession));
    nextSession = resumed.session;
    nextEndsAt = resumed.nextEndsAt;
  }
  await setStorage({
    activeCall: null,
    ...(nextSession ? { session: nextSession } : {}),
    appState: state.session ? "WATCHING" : "IDLE",
  });
  if (nextEndsAt !== null) {
    await chrome.alarms.create(CONFIG.alarms.sessionEnd, { when: nextEndsAt });
  }

  if (callWindowId !== undefined) {
    await chrome.windows.remove(callWindowId).catch(() => {});
  }
}

export async function executeRejectClose(callId: string): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.id !== callId || call.phase !== "REJECT") return;
  const callWindowId = call.callWindowId;

  // Clear storage BEFORE removing the call window to avoid racing windows.onRemoved.
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);
  await chrome.alarms.clear(CONFIG.alarms.rejectClose);
  let nextSession = state.session;
  let nextEndsAt: number | null = null;
  if (nextSession) {
    const resumed = withResumedTimer(withFlushedDrift(nextSession));
    nextSession = resumed.session;
    nextEndsAt = resumed.nextEndsAt;
  }
  await setStorage({
    activeCall: null,
    ...(nextSession ? { session: nextSession } : {}),
    appState: state.session ? "WATCHING" : "IDLE",
  });
  if (nextEndsAt !== null) {
    await chrome.alarms.create(CONFIG.alarms.sessionEnd, { when: nextEndsAt });
  }

  // Defense in depth: never close a tab if it is now on a sensitive, allowlisted, incognito, or restricted page.
  const currentTab = await chrome.tabs.get(call.tabId).catch(() => null);
  const canCloseTab =
    !isAllowlistedHost(call.tab.host) &&
    currentTab !== null &&
    isInspectableTab(currentTab);
  if (canCloseTab) {
    await chrome.tabs.remove(call.tabId).catch(() => {});
  } else if (currentTab !== null) {
    console.info(
      `[echo] Skipping tab close for protected/allowlisted tab ${call.tabId}`
    );
  }
  if (callWindowId !== undefined) {
    await chrome.windows.remove(callWindowId).catch(() => {});
  }
}
