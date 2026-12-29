import { CONFIG } from "../lib/config";
import { computeSummaryMetrics } from "../lib/summary";
import {
  getAllStorage,
  saveSession,
  setAppState,
  setStorage,
} from "../lib/storage";
import type { Excuse, LanguageCode, Session, SessionSummary, Verdict } from "../lib/types";

export async function startSession(params: {
  task: string;
  durationMin: number;
  language: LanguageCode;
}): Promise<Session> {
  const { auth } = await getAllStorage();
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
    syncEnabled: Boolean(auth && !auth.authPaused),
    activeCallDeviceId: null,
  };

  await setStorage({
    session,
    classifyCache: {},
    suspect: null,
    activeCall: null,
    lastCheck: null,
    pendingCelebration: false,
    appState: "WATCHING",
  });
  await clearCompletionBadge();

  await chrome.alarms.clear(CONFIG.alarms.breakEnd);
  await chrome.alarms.clear(CONFIG.alarms.dwellRecheck);
  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);
  await chrome.alarms.clear(CONFIG.alarms.rejectClose);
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

export function withDriftStart(session: Session, host: string, now = Date.now()): Session {
  const normalizedHost = host.trim().toLowerCase();
  const existingHosts = session.driftedHosts ?? [];
  const nextHosts =
    normalizedHost && !existingHosts.includes(normalizedHost) && existingHosts.length < 10
      ? [...existingHosts, normalizedHost]
      : existingHosts;

  return {
    ...session,
    driftCount: (session.driftCount ?? 0) + 1,
    driftMs: computeFlushedDriftMs(session, now),
    driftStartedAt: now,
    driftedHosts: nextHosts,
  };
}

export function withFlushedDrift(session: Session, now = Date.now()): Session {
  if (typeof session.driftStartedAt !== "number") return session;
  const updated: Session = {
    ...session,
    driftMs: computeFlushedDriftMs(session, now),
  };
  delete updated.driftStartedAt;
  return updated;
}

export function withPausedTimer(
  session: Session,
  now = Date.now()
): { session: Session; didPause: boolean } {
  if (typeof session.callPausedAt === "number") {
    return { session, didPause: false };
  }
  const remaining = Math.max(0, session.endsAt - now);
  return {
    session: {
      ...session,
      callPausedAt: now,
      callRemainingMs: remaining,
    },
    didPause: true,
  };
}

export function withResumedTimer(
  session: Session,
  now = Date.now()
): { session: Session; nextEndsAt: number | null } {
  if (typeof session.callPausedAt !== "number") {
    return { session, nextEndsAt: null };
  }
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

  return { session: updated, nextEndsAt };
}

export function withGrace(
  session: Session,
  host: string,
  now = Date.now()
): { session: Session; expiry: number } {
  const expiry = now + CONFIG.graceMs;
  return {
    session: {
      ...session,
      grace: {
        ...session.grace,
        [host.toLowerCase()]: expiry,
      },
    },
    expiry,
  };
}

export function withExcuse(
  session: Session,
  params: { text: string; host: string; verdict: Verdict; reply?: string },
  now = Date.now()
): Session {
  const entry: Excuse = {
    at: now,
    text: params.text,
    host: params.host,
    verdict: params.verdict,
    ...(params.reply ? { reply: params.reply.slice(0, 300) } : {}),
  };
  return {
    ...session,
    excuses: [...session.excuses, entry],
  };
}

export async function recordDriftStart(host: string): Promise<void> {
  const state = await getAllStorage();
  if (!state.session) return;
  await saveSession(withDriftStart(state.session, host));
}

export async function flushDriftSpan(): Promise<void> {
  const state = await getAllStorage();
  if (!state.session || typeof state.session.driftStartedAt !== "number") return;
  await saveSession(withFlushedDrift(state.session));
}

/**
 * Freeze the session countdown while a call is ongoing so the timer never
 * expires mid-conversation.
 */
export async function pauseTimerForCall(): Promise<void> {
  const state = await getAllStorage();
  const session = state.session;
  if (!session || typeof session.callPausedAt === "number") return;

  const { session: updated, didPause } = withPausedTimer(session);
  if (!didPause) return;
  await saveSession(updated);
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

  const { session: updated, nextEndsAt } = withResumedTimer(session);
  if (nextEndsAt === null) return;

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
    }

    const callWindowId = state.activeCall?.callWindowId;

    // Clear storage BEFORE removing the call window so chrome.windows.onRemoved
    // does not race and record a spurious "(call closed)" excuse or reset appState.
    await setStorage({
      ...(savedSummary ? { lastSummary: savedSummary } : {}),
      session: null,
      suspect: null,
      activeCall: null,
      classifyCache: {},
      lastCheck: null,
      pendingCelebration: Boolean(savedSummary && completed),
      appState: "IDLE",
    });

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
  await setStorage({
    session: updated,
    suspect: null,
    activeCall: null,
    appState: "PAUSED",
  });
  await chrome.alarms.clear(CONFIG.alarms.dwellRecheck);
  await chrome.alarms.clear(CONFIG.alarms.ringTimeout);
  await chrome.alarms.clear(CONFIG.alarms.answerTimeout);
  await chrome.alarms.clear(CONFIG.alarms.rejectClose);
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
  await setStorage({ session: updated, appState: "WATCHING" });
}

export async function grantGrace(host: string): Promise<void> {
  const state = await getAllStorage();
  if (!state.session) return;
  const { session: updated, expiry } = withGrace(state.session, host);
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
  await saveSession(withExcuse(state.session, params));
}
