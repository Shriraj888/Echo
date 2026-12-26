import { fetchOpeningApi } from "../lib/api";
import { CONFIG } from "../lib/config";
import { getAllStorage, saveActiveCall, saveSession, saveSuspect, setAppState, setStorage } from "../lib/storage";
import { resolveVoice, type ActiveCall, type SuspectState } from "../lib/types";
import {
  flushDriftSpan,
  grantGrace,
  pauseTimerForCall,
  recordExcuse,
  resumeTimerFromCall,
} from "./session";

function makeCallId(): string {
  return `call-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
}

export async function initiateCall(suspect: SuspectState): Promise<ActiveCall | null> {
  const state = await getAllStorage();
  const voice = resolveVoice(state.profile);
  if (!state.session || !voice) return null;
  if (state.activeCall) return null;

  const now = Date.now();
  const callNumber = state.session.callsMade + 1;
  const call: ActiveCall = {
    id: makeCallId(),
    tabId: suspect.tabId,
    windowId: suspect.windowId,
    tab: suspect.tab,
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
  await flushDriftSpan();
  const afterFlush = await getAllStorage();
  const session = afterFlush.session;
  if (!session || afterFlush.activeCall) return null;

  // Increment session call count and lastCallAt immediately so limits hold even across SW restarts.
  await saveSession({
    ...session,
    callsMade: callNumber,
    lastCallAt: now,
  });
  await saveSuspect(null);
  await saveActiveCall(call);
  await pauseTimerForCall();
  await setAppState("RINGING");
  await chrome.alarms.create(CONFIG.alarms.ringTimeout, { when: call.ringDeadlineAt });
  await chrome.alarms.create(CONFIG.alarms.cooldownEnd, { when: now + CONFIG.cooldownMs });

  // Open the incoming call popup window
  try {
    const win = await chrome.windows.create({
      url: chrome.runtime.getURL("call.html"),
      type: "popup",
      width: 390,
      height: 640,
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
    await saveActiveCall(null);
    await resumeTimerFromCall();
    const rolledBack = (await getAllStorage()).session;
    if (rolledBack) {
      await saveSession({
        ...rolledBack,
        callsMade: prevCallsMade,
        lastCallAt: prevLastCallAt,
      });
    }
    await setAppState("WATCHING");
    return null;
  }

  // Pre-generate the opening line in parallel while ringing so Answer starts fast (< 2 s).
  void (async () => {
    const opening = await fetchOpeningApi({
      voice,
      language: state.session!.language,
      tab: suspect.tab,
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

  await recordExcuse({
    text: "(no answer)",
    host: call.tab.host,
    verdict: "reject",
  });

  const rejectText =
    call.language === "hi-IN"
      ? "कोई जवाब नहीं मिला। टैब बंद कर रहा हूँ।"
      : call.language === "hinglish"
        ? "कोई answer नहीं मिला। ये tab close कर रहा हूँ।"
        : "No answer. Closing it.";

  await saveActiveCall({
    ...call,
    phase: "REJECT",
    verdict: "reject",
    reply: { text: rejectText, audioB64: "", fallback: true },
    closeAt: Date.now() + CONFIG.rejectCountdownSec * 1000,
  });
  await setAppState("CLOSING");
}

export async function clearOrphanedCall(callId?: string): Promise<void> {
  const state = await getAllStorage();
  if (!state.activeCall) return;
  if (callId && state.activeCall.id !== callId) return;
  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);
  await flushDriftSpan();
  await saveActiveCall(null);
  await resumeTimerFromCall();
  await setAppState(state.session ? "WATCHING" : "IDLE");
}

export async function handleAnswerTimeout(): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.phase !== "LISTENING") return;

  await recordExcuse({
    text: "(no answer)",
    host: call.tab.host,
    verdict: "reject",
  });

  const rejectText =
    call.language === "hi-IN"
      ? "जवाब देने का समय खत्म हो गया। टैब बंद कर रहा हूँ।"
      : call.language === "hinglish"
        ? "Answer करने का time खत्म हो गया। ये tab close कर रहा हूँ।"
        : "Time's up. Closing it.";

  await saveActiveCall({
    ...call,
    phase: "REJECT",
    verdict: "reject",
    reply: { text: rejectText, audioB64: "", fallback: true },
    closeAt: Date.now() + CONFIG.rejectCountdownSec * 1000,
    answerDeadlineAt: undefined,
  });
  await setAppState("CLOSING");
}

function getCallClosedText(language: ActiveCall["language"]): string {
  return language === "hi-IN"
    ? "कॉल बंद कर दिया। टैब बंद कर रहा हूँ।"
    : language === "hinglish"
      ? "Call close कर दिया। ये tab close कर रहा हूँ।"
      : "Call closed. Closing it.";
}

export async function handleCallWindowClosed(windowId: number): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.callWindowId !== windowId) return;

  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);

  if (call.phase === "ACCEPT" || !state.session) {
    await flushDriftSpan();
    await saveActiveCall(null);
    await resumeTimerFromCall();
    await setAppState(state.session ? "WATCHING" : "IDLE");
    return;
  }

  // Closing the call window in RINGING/SPEAKING/LISTENING/JUDGING records the
  // reject once, switches to REJECT, and reopens the window with a 10 s countdown.
  // Closing during REJECT reopens it and restarts the countdown without recording
  // a second excuse.
  const alreadyReject = call.phase === "REJECT";
  if (!alreadyReject) {
    await recordExcuse({
      text: "(call closed)",
      host: call.tab.host,
      verdict: "reject",
    });
  }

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

  await saveActiveCall(nextCall);
  await setAppState("CLOSING");

  try {
    const win = await chrome.windows.create({
      url: chrome.runtime.getURL("call.html"),
      type: "popup",
      width: 390,
      height: 640,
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
    await flushDriftSpan();
    await saveActiveCall(null);
    await resumeTimerFromCall();
    await setAppState(fallbackState.session ? "WATCHING" : "IDLE");
  }
}

export async function handleCallAnswered(callId: string): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.id !== callId || call.phase !== "RINGING") return;
  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
  await saveActiveCall({ ...call, phase: "SPEAKING" });
  await setAppState("LISTENING");
}

export async function handleCallDeclined(callId: string): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.id !== callId || call.phase !== "RINGING") return;
  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);

  await recordExcuse({
    text: "(declined)",
    host: call.tab.host,
    verdict: "reject",
  });

  const rejectText =
    call.language === "hi-IN"
      ? "कॉल काट दिया। टैब बंद कर रहा हूँ।"
      : call.language === "hinglish"
        ? "Call cut कर दिया। ये tab close कर रहा हूँ।"
        : "Call declined. Closing it.";

  await saveActiveCall({
    ...call,
    phase: "REJECT",
    verdict: "reject",
    reply: { text: rejectText, audioB64: "", fallback: true },
    closeAt: Date.now() + CONFIG.rejectCountdownSec * 1000,
  });
  await setAppState("CLOSING");
}

export async function handleCallJudgeResult(params: {
  callId: string;
  transcript: string;
  verdict: ActiveCall["verdict"];
  repeated: boolean;
  needsRepeat?: boolean;
  rateLimited?: boolean;
  reply: NonNullable<ActiveCall["reply"]>;
}): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.id !== params.callId) return;

  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);

  if (params.rateLimited) {
    await setStorage({ backoffUntil: Date.now() + CONFIG.backoffOn429Ms });
  }

  if (params.needsRepeat) {
    await saveActiveCall({
      ...call,
      phase: "SPEAKING",
      emptyRetried: true,
      needsRepeat: true,
      reply: params.reply,
      transcript: "",
    });
    await setAppState("PROBING");
    return;
  }

  if (params.verdict === "probe" && call.round === 1) {
    await saveActiveCall({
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
    });
    await setAppState("PROBING");
    return;
  }

  const finalVerdict = params.verdict === "accept" ? "accept" : "reject";
  await recordExcuse({
    text: params.transcript || "(empty excuse)",
    host: call.tab.host,
    verdict: finalVerdict,
  });

  if (finalVerdict === "accept") {
    await grantGrace(call.tab.host);
    await saveActiveCall({
      ...call,
      phase: "ACCEPT",
      verdict: "accept",
      repeated: false,
      needsRepeat: false,
      transcript: params.transcript,
      reply: params.reply,
      answerDeadlineAt: undefined,
    });
    await setAppState("GRACE");
  } else {
    await saveActiveCall({
      ...call,
      phase: "REJECT",
      verdict: "reject",
      repeated: params.repeated,
      needsRepeat: false,
      transcript: params.transcript,
      reply: params.reply,
      answerDeadlineAt: undefined,
      closeAt: Date.now() + CONFIG.rejectCountdownSec * 1000,
    });
    await setAppState("CLOSING");
  }
}

export async function finishAcceptCall(callId: string): Promise<void> {
  const state = await getAllStorage();
  const call = state.activeCall;
  if (!call || call.id !== callId || call.phase !== "ACCEPT") return;
  const callWindowId = call.callWindowId;

  // Clear storage BEFORE removing the window to avoid racing windows.onRemoved.
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);
  await flushDriftSpan();
  await saveActiveCall(null);
  await resumeTimerFromCall();
  await setAppState(state.session ? "WATCHING" : "IDLE");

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
  await flushDriftSpan();
  await saveActiveCall(null);
  await resumeTimerFromCall();
  await setAppState(state.session ? "WATCHING" : "IDLE");

  // Close the drifting tab (only called after the visible 10 s countdown finishes)
  await chrome.tabs.remove(call.tabId).catch(() => {});
  if (callWindowId !== undefined) {
    await chrome.windows.remove(callWindowId).catch(() => {});
  }
}
