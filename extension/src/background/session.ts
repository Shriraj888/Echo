import { CONFIG } from "../lib/config";
import { computeSummaryMetrics } from "../lib/summary";
import {
  getAllStorage,
  saveActiveCall,
  saveCache,
  saveLastSummary,
  saveSession,
  saveSuspect,
  setAppState,
  setStorage,
} from "../lib/storage";
import type { Excuse, LanguageCode, Session, SessionSummary, Verdict } from "../lib/types";

export async function startSession(params: {
  task: string;
  durationMin: number;
  language: LanguageCode;
}): Promise<Session> {
  const now = Date.now();
  const parsed = Math.round(Number(params.durationMin));
  const durationMin = Number.isFinite(parsed)
    ? Math.min(CONFIG.sessionMaxMinutes, Math.max(CONFIG.sessionMinMinutes, parsed))
    : CONFIG.sessionPresetMinutes[0];
  const endsAt = now + durationMin * 60_000;
  const session: Session = {
    task: params.task.trim(),
    startedAt: now,
    durationMin,
    endsAt,
    language: params.language,
    callsMade: 0,
    driftCount: 0,
    driftMs: 0,
    driftedHosts: [],
    breakUsed: false,
    excuses: [],
    grace: {},
  };

  await saveSession(session);
  await saveCache({});
  await saveSuspect(null);
  await saveActiveCall(null);
  await setStorage({ lastCheck: null, pendingCelebration: false });
  await setAppState("WATCHING");
  await clearCompletionBadge();

  await chrome.alarms.clear(CONFIG.alarms.breakEnd);
  await chrome.alarms.clear(CONFIG.alarms.dwellRecheck);
  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);
  await chrome.alarms.clear(CONFIG.alarms.graceEnd);
  await chrome.alarms.clear(CONFIG.alarms.cooldownEnd);
  await chrome.alarms.create(CONFIG.alarms.sessionEnd, { when: endsAt });

  return session;
}

let endInFlight = false;

function computeFlushedDriftMs(session: Session, now: number): number {
  const base = session.driftMs ?? 0;
  if (typeof session.driftStartedAt !== "number") return base;
  const delta = Math.max(0, now - session.driftStartedAt);
  return base + delta;
}

export async function recordDriftStart(host: string): Promise<void> {
  const state = await getAllStorage();
  if (!state.session) return;
  const now = Date.now();
  const normalizedHost = host.trim().toLowerCase();
  const existingHosts = state.session.driftedHosts ?? [];
  const nextHosts =
    normalizedHost && !existingHosts.includes(normalizedHost) && existingHosts.length < 10
      ? [...existingHosts, normalizedHost]
      : existingHosts;

  await saveSession({
    ...state.session,
    driftCount: (state.session.driftCount ?? 0) + 1,
    driftMs: computeFlushedDriftMs(state.session, now),
    driftStartedAt: now,
    driftedHosts: nextHosts,
  });
}

export async function flushDriftSpan(): Promise<void> {
  const state = await getAllStorage();
  if (!state.session || typeof state.session.driftStartedAt !== "number") return;
  const now = Date.now();
  const updated: Session = {
    ...state.session,
    driftMs: computeFlushedDriftMs(state.session, now),
  };
  delete updated.driftStartedAt;
  await saveSession(updated);
}

/**
 * Freeze the session countdown while a call is ongoing so the timer never
 * expires mid-conversation.
 */
export async function pauseTimerForCall(): Promise<void> {
  const state = await getAllStorage();
  const session = state.session;
  if (!session || typeof session.callPausedAt === "number") return;

  const now = Date.now();
  const remaining = Math.max(0, session.endsAt - now);
  await saveSession({
    ...session,
    callPausedAt: now,
    callRemainingMs: remaining,
  });
  await chrome.alarms.clear(CONFIG.alarms.sessionEnd);
}

/**
 * Resume the session countdown when a call ends, shifting `endsAt` forward
 * by the exact time spent in the call. Safe to call multiple times (idempotent).
 */
export async function resumeTimerFromCall(): Promise<void> {
  const state = await getAllStorage();
  const session = state.session;
  if (!session || typeof session.callPausedAt !== "number") return;

  const now = Date.now();
  const pausedDuration = Math.max(0, now - session.callPausedAt);
  const remaining = Math.max(
    1_000,
    typeof session.callRemainingMs === "number"
      ? session.callRemainingMs
      : Math.max(0, session.endsAt - session.callPausedAt)
  );
  const nextEndsAt = now + remaining;

  const updated: Session = {
    ...session,
    endsAt: nextEndsAt,
    callPausedTotalMs: (session.callPausedTotalMs ?? 0) + pausedDuration,
  };
  delete updated.callPausedAt;
  delete updated.callRemainingMs;

  await saveSession(updated);
  await chrome.alarms.create(CONFIG.alarms.sessionEnd, { when: nextEndsAt });
}

async function setCompletionBadge(summary: SessionSummary): Promise<void> {
  const { theme } = computeSummaryMetrics(summary);
  const color =
    theme === "sea" ? "#2d8f8b" : theme === "coral" ? "#c94a34" : "#0075de";
  await chrome.action.setBadgeBackgroundColor({ color }).catch(() => {});
  await chrome.action.setBadgeText({ text: "✓" }).catch(() => {});
}

export async function clearCompletionBadge(): Promise<void> {
  await chrome.action.setBadgeText({ text: "" }).catch(() => {});
}

export async function dismissCelebration(): Promise<void> {
  await setStorage({ pendingCelebration: false });
  await clearCompletionBadge();
}

export async function endSession(options?: { completed?: boolean }): Promise<void> {
  if (endInFlight) return;
  endInFlight = true;
  try {
    const state = await getAllStorage();
    const session = state.session;
    const completed = Boolean(options?.completed);
    let savedSummary: SessionSummary | null = null;

    if (session) {
      const now = Date.now();
      const pausedExtra =
        typeof session.callPausedAt === "number" ? Math.max(0, now - session.callPausedAt) : 0;
      const totalCallPausedMs = (session.callPausedTotalMs ?? 0) + pausedExtra;
      const effectiveEnd = completed ? Math.min(now, session.endsAt) : now;
      const finalDriftMs = computeFlushedDriftMs(session, effectiveEnd);

      savedSummary = {
        task: session.task,
        startedAt: session.startedAt,
        durationMin: session.durationMin,
        endedAt: effectiveEnd,
        language: session.language,
        completed,
        callsMade: session.callsMade,
        driftCount: session.driftCount ?? 0,
        driftMs: finalDriftMs,
        driftedHosts: session.driftedHosts ?? [],
        callPausedMs: totalCallPausedMs,
        breakUsed: session.breakUsed,
        excuses: session.excuses,
      };
      await saveLastSummary(savedSummary);
    }

    const callWindowId = state.activeCall?.callWindowId;

    // Clear storage BEFORE removing the call window so chrome.windows.onRemoved
    // does not race and record a spurious "(call closed)" excuse or reset appState.
    await saveSession(null);
    await saveSuspect(null);
    await saveActiveCall(null);
    await saveCache({});
    await setStorage({
      lastCheck: null,
      pendingCelebration: Boolean(savedSummary && completed),
    });
    await setAppState("IDLE");

    await chrome.alarms.clearAll();

    // Close call window if still open
    if (callWindowId !== undefined) {
      await chrome.windows.remove(callWindowId).catch(() => {});
    }

    if (savedSummary && completed) {
      await setCompletionBadge(savedSummary);
    } else {
      await clearCompletionBadge();
    }
  } finally {
    endInFlight = false;
  }
}

export async function takeBreak(): Promise<{ ok: boolean; reason?: string; pauseEndsAt?: number }> {
  const state = await getAllStorage();
  if (!state.session) {
    return { ok: false, reason: "No active session" };
  }
  if (state.session.breakUsed) {
    return { ok: false, reason: "Break already used this session" };
  }

  const now = Date.now();
  const pauseEndsAt = now + CONFIG.breakMs;
  const wasInCall = typeof state.session.callPausedAt === "number";
  const restoredRemaining = wasInCall
    ? Math.max(
        1_000,
        typeof state.session.callRemainingMs === "number"
          ? state.session.callRemainingMs
          : Math.max(0, state.session.endsAt - state.session.callPausedAt!)
      )
    : null;
  const nextEndsAt = restoredRemaining !== null ? now + restoredRemaining : state.session.endsAt;
  const extraPaused = wasInCall ? Math.max(0, now - state.session.callPausedAt!) : 0;

  const updated: Session = {
    ...state.session,
    endsAt: nextEndsAt,
    callPausedTotalMs: (state.session.callPausedTotalMs ?? 0) + extraPaused,
    driftMs: computeFlushedDriftMs(state.session, now),
    breakUsed: true,
    pauseEndsAt,
  };
  delete updated.driftStartedAt;
  delete updated.callPausedAt;
  delete updated.callRemainingMs;

  const callWindowId = state.activeCall?.callWindowId;

  // Clear activeCall and persist PAUSED state BEFORE closing the call window so
  // chrome.windows.onRemoved does not record "(call closed)" or revert appState to WATCHING.
  await saveSession(updated);
  await saveSuspect(null);
  await saveActiveCall(null);
  await setAppState("PAUSED");
  await chrome.alarms.clear(CONFIG.alarms.dwellRecheck);
  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);
  await chrome.alarms.create(CONFIG.alarms.breakEnd, { when: pauseEndsAt });
  if (wasInCall) {
    await chrome.alarms.create(CONFIG.alarms.sessionEnd, { when: nextEndsAt });
  }

  if (callWindowId !== undefined) {
    await chrome.windows.remove(callWindowId).catch(() => {});
  }

  return { ok: true, pauseEndsAt };
}

export async function resumeFromBreak(): Promise<void> {
  const state = await getAllStorage();
  if (!state.session) {
    await setAppState("IDLE");
    return;
  }
  if (typeof state.session.callPausedAt !== "number" && Date.now() >= state.session.endsAt) {
    await endSession({ completed: true });
    return;
  }

  const updated: Session = { ...state.session };
  delete updated.pauseEndsAt;
  await saveSession(updated);
  await setAppState("WATCHING");
}

export async function grantGrace(host: string): Promise<void> {
  const state = await getAllStorage();
  if (!state.session) return;
  const expiry = Date.now() + CONFIG.graceMs;
  const updated: Session = {
    ...state.session,
    grace: {
      ...state.session.grace,
      [host.toLowerCase()]: expiry,
    },
  };
  await saveSession(updated);
  await chrome.alarms.create(CONFIG.alarms.graceEnd, { when: expiry });
}

export async function recordExcuse(params: {
  text: string;
  host: string;
  verdict: Verdict;
}): Promise<void> {
  const state = await getAllStorage();
  if (!state.session) return;
  const entry: Excuse = {
    at: Date.now(),
    text: params.text,
    host: params.host,
    verdict: params.verdict,
  };
  const updated: Session = {
    ...state.session,
    excuses: [...state.session.excuses, entry],
  };
  await saveSession(updated);
}
