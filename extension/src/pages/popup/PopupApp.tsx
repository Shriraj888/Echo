import { useEffect, useRef, useState } from "react";
import {
  extractHost,
  getProtectedSiteCategory,
  type ProtectedSiteCategory,
} from "../../background/drift";
import { CelebrationView } from "../../components/CelebrationView";
import { DriftReadout } from "../../components/DriftSparkline";
import { AlertIcon, EchoMark, CoffeeIcon, ShieldIcon } from "../../components/Icons";
import { LanguageSelect } from "../../components/LanguageSelect";
import { ECHO_ORB_COLORS, SignalOrb } from "../../components/SignalOrb";
import { SyncStatusPill } from "../../components/SyncStatusPill";
import { AuthApp } from "../auth/AuthApp";
import { checkHealth, deleteVoiceApi } from "../../lib/api";
import { CONFIG } from "../../lib/config";
import { computeSummaryMetrics, formatDurationShort } from "../../lib/summary";
import {
  isLanguageCode,
  resolveVoice,
  type LanguageCode,
  type RuntimeMessage,
  type StorageShape,
  type Verdict,
} from "../../lib/types";

const SESSION_END_GRACE_MS = 10_000;

function formatRemaining(ms: number): string {
  const totalSec = Math.max(0, Math.ceil(ms / 1000));
  const h = Math.floor(totalSec / 3600);
  const m = Math.floor((totalSec % 3600) / 60);
  const s = totalSec % 60;
  if (h > 0) {
    return `${h}:${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`;
  }
  return `${m}:${String(s).padStart(2, "0")}`;
}

function formatClockTime(ts: number): string {
  return new Date(ts).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
}

function parseDurationMinutes(raw: string): { value: number | null; error: string | null } {
  const trimmed = raw.trim();
  if (!trimmed) {
    return {
      value: null,
      error: `Enter ${CONFIG.sessionMinMinutes}–${CONFIG.sessionMaxMinutes} min`,
    };
  }
  if (!/^\d+$/.test(trimmed)) {
    return {
      value: null,
      error: `Whole minutes only (${CONFIG.sessionMinMinutes}–${CONFIG.sessionMaxMinutes})`,
    };
  }
  const num = Number(trimmed);
  if (num < CONFIG.sessionMinMinutes || num > CONFIG.sessionMaxMinutes) {
    return {
      value: null,
      error: `Limit: ${CONFIG.sessionMinMinutes}–${CONFIG.sessionMaxMinutes} min`,
    };
  }
  return { value: num, error: null };
}

type ProtectedTabNotice = ProtectedSiteCategory | "incognito";

const PROTECTED_SITE_MESSAGES: Record<ProtectedTabNotice, string> = {
  banking: "Protected bank or payment site — your activity isn't accessed or tracked.",
  government: "Protected government site — your activity isn't accessed or tracked.",
  security: "Protected sign-in site — your activity isn't accessed or tracked.",
  email: "Protected email site — your activity isn't accessed or tracked.",
  health: "Protected health site — your activity isn't accessed or tracked.",
  local: "Local page — your activity isn't accessed or tracked.",
  important: "Protected site — your activity isn't accessed or tracked.",
  incognito: "Incognito tab — your activity isn't accessed or tracked.",
};

function verdictBadgeClass(verdict: Verdict): string {
  if (verdict === "accept") return "badge badge-mocha";
  if (verdict === "reject") return "badge badge-coral";
  return "badge badge-soft-marigold";
}

export function PopupApp() {
  const [state, setState] = useState<StorageShape | null>(null);
  const [task, setTask] = useState("");
  const [durationInput, setDurationInput] = useState<string>(String(CONFIG.sessionPresetMinutes[0]));
  const [language, setLanguage] = useState<LanguageCode>("en-IN");
  const [now, setNow] = useState(Date.now());
  const [busy, setBusy] = useState(false);
  const [statusError, setStatusError] = useState<string | null>(null);
  const [durationPop, setDurationPop] = useState(false);
  const [summaryOpen, setSummaryOpen] = useState(false);
  const [viewingRecap, setViewingRecap] = useState(false);
  const [serverStatus, setServerStatus] = useState<"checking" | "ok" | "offline" | "unconfigured">("checking");
  const [protectedNotice, setProtectedNotice] = useState<ProtectedTabNotice | null>(null);

  const deleteDialogRef = useRef<HTMLDialogElement | null>(null);
  const langInitializedRef = useRef(false);
  const serverStatusRef = useRef(serverStatus);
  serverStatusRef.current = serverStatus;

  async function refreshServerStatus() {
    const health = await checkHealth();
    const next = !health.ok ? "offline" : health.sarvamConfigured ? "ok" : "unconfigured";
    serverStatusRef.current = next;
    setServerStatus(next);
  }

  async function refresh() {
    const resp = (await chrome.runtime.sendMessage({ type: "GET_STATE" } satisfies RuntimeMessage)) as
      | StorageShape
      | undefined;
    if (!resp) return;
    setState(resp);
    if (!langInitializedRef.current && isLanguageCode(resp.profile?.language)) {
      langInitializedRef.current = true;
      setLanguage(resp.profile.language);
    }
  }

  useEffect(() => {
    void refresh().catch((err) => {
      setStatusError(err instanceof Error ? err.message : "Could not load extension state.");
    });
    let disposed = false;
    let healthTimer: number | undefined;
    const scheduleHealthPoll = () => {
      const delay = serverStatusRef.current === "ok" ? 60_000 : 30_000;
      healthTimer = window.setTimeout(() => {
        void refreshServerStatus().finally(() => {
          if (!disposed) scheduleHealthPoll();
        });
      }, delay);
    };
    void refreshServerStatus().finally(() => {
      if (!disposed) scheduleHealthPoll();
    });
    const onChanged = (
      changes: Record<string, chrome.storage.StorageChange>,
      areaName: string
    ) => {
      if (areaName !== "local") return;
      const keys = Object.keys(changes);
      if (keys.length === 0 || keys.every((k) => k === "classifyCache")) {
        return;
      }
      void refresh().catch(() => {});
    };
    let cancelled = false;
    const checkActiveTabProtection = async () => {
      try {
        const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
        if (cancelled) return;
        if (!tab) {
          setProtectedNotice(null);
          return;
        }
        if (tab.incognito) {
          setProtectedNotice("incognito");
          return;
        }
        const host = extractHost(tab.url);
        setProtectedNotice(host ? getProtectedSiteCategory(host) : null);
      } catch {
        if (!cancelled) setProtectedNotice(null);
      }
    };
    void checkActiveTabProtection();
    const onTabActivated = () => {
      void checkActiveTabProtection();
    };
    const onTabUpdated = (
      _tabId: number,
      changeInfo: { url?: string; status?: string },
      tab: chrome.tabs.Tab
    ) => {
      if (!tab.active) return;
      if (changeInfo.url || changeInfo.status === "complete") {
        void checkActiveTabProtection();
      }
    };
    const onFocus = () => {
      void refreshServerStatus();
      void checkActiveTabProtection();
    };
    chrome.tabs.onActivated.addListener(onTabActivated);
    chrome.tabs.onUpdated.addListener(onTabUpdated);
    chrome.storage.onChanged.addListener(onChanged);
    window.addEventListener("focus", onFocus);
    return () => {
      cancelled = true;
      disposed = true;
      if (healthTimer !== undefined) {
        window.clearTimeout(healthTimer);
      }
      chrome.tabs.onActivated.removeListener(onTabActivated);
      chrome.tabs.onUpdated.removeListener(onTabUpdated);
      chrome.storage.onChanged.removeListener(onChanged);
      window.removeEventListener("focus", onFocus);
    };
  }, []);

  const hasSession = Boolean(state?.session);
  useEffect(() => {
    if (!hasSession) return;
    setNow(Date.now());
    const interval = window.setInterval(() => setNow(Date.now()), 1000);
    return () => window.clearInterval(interval);
  }, [hasSession]);

  if (!state) {
    return (
      <div className="pop2-shell" style={{ alignItems: "center", justifyContent: "center" }}>
        <span className="brand-mark" style={{ width: 52, height: 52 }}>
          <EchoMark size={52} />
        </span>
      </div>
    );
  }

  // Require sign-up / sign-in before accessing the extension UI (never trap an active session).
  if (!state.auth && !state.session) {
    return (
      <AuthApp
        embedded
        defaultMode="signup"
        onAuthenticated={() => {
          void refresh().catch(() => {});
        }}
      />
    );
  }

  const activeVoice = resolveVoice(state.profile);
  const hasVoice = activeVoice !== null;
  const hasClonedVoice = Boolean(state.profile?.voiceId);
  const pendingDeleteVoiceId = state.profile?.pendingDeleteVoiceId;
  const activeVoiceLabel =
    activeVoice?.source === "bulbul"
      ? activeVoice.speakerName ||
        `${activeVoice.speaker.charAt(0).toUpperCase()}${activeVoice.speaker.slice(1)}`
      : null;
  const { value: durationMin, error: durationError } = parseDurationMinutes(durationInput);
  const inCall = Boolean(state.activeCall) || typeof state.session?.callPausedAt === "number";
  const rawSession = state.session;
  const sessionEnding = Boolean(
    rawSession && !inCall && rawSession.endsAt <= now && now - rawSession.endsAt < SESSION_END_GRACE_MS
  );
  const session =
    rawSession && (inCall || rawSession.endsAt > now || sessionEnding) ? rawSession : null;
  const paused = Boolean(!sessionEnding && session?.pauseEndsAt && session.pauseEndsAt > now);
  const frozenRemainingMs =
    session && inCall
      ? typeof session.callRemainingMs === "number"
        ? session.callRemainingMs
        : Math.max(0, session.endsAt - (session.callPausedAt ?? now))
      : null;
  const cooldownLeftMs = session?.lastCallAt
    ? Math.max(0, CONFIG.cooldownMs - (now - session.lastCallAt))
    : 0;
  const lastCheck = state.lastCheck;

  function triggerPop() {
    setDurationPop(false);
    window.requestAnimationFrame(() => setDurationPop(true));
  }

  function stepDuration(delta: number) {
    const base = durationMin ?? CONFIG.sessionPresetMinutes[0];
    const next = Math.min(
      CONFIG.sessionMaxMinutes,
      Math.max(CONFIG.sessionMinMinutes, base + delta)
    );
    setDurationInput(String(next));
    triggerPop();
  }

  async function handleStart(e: React.FormEvent) {
    e.preventDefault();
    if (!hasVoice || !task.trim() || durationMin === null) return;
    setStatusError(null);
    setBusy(true);
    try {
      const res = (await chrome.runtime.sendMessage({
        type: "START_SESSION",
        task: task.trim(),
        durationMin,
        language,
      } satisfies RuntimeMessage)) as { ok?: boolean; reason?: string } | undefined;
      if (!res) {
        setStatusError("No response from background worker. Please try again.");
        return;
      }
      if (res.ok === false) {
        setStatusError(res.reason || "Could not start session");
        return;
      }
      await refresh();
    } catch (err) {
      setStatusError(err instanceof Error ? err.message : "Could not start session");
    } finally {
      setBusy(false);
    }
  }

  async function handleBreak() {
    setStatusError(null);
    setBusy(true);
    try {
      const res = (await chrome.runtime.sendMessage({ type: "TAKE_BREAK" } satisfies RuntimeMessage)) as
        | { ok: boolean; reason?: string }
        | undefined;
      if (!res) {
        setStatusError("No response from background worker. Please try again.");
        return;
      }
      if (!res.ok) setStatusError(res.reason || "Could not start break");
      await refresh();
    } catch (err) {
      setStatusError(err instanceof Error ? err.message : "Could not start break");
    } finally {
      setBusy(false);
    }
  }

  async function handleEnd() {
    setStatusError(null);
    setBusy(true);
    try {
      const res = (await chrome.runtime.sendMessage({ type: "END_SESSION" } satisfies RuntimeMessage)) as
        | { ok?: boolean; reason?: string }
        | undefined;
      if (!res) {
        setStatusError("No response from background worker. Please try again.");
        return;
      }
      if (res.ok === false) {
        setStatusError(res.reason || "Could not end session");
        return;
      }
      await refresh();
    } catch (err) {
      setStatusError(err instanceof Error ? err.message : "Could not end session");
    } finally {
      setBusy(false);
    }
  }

  function openSetup() {
    void chrome.tabs.create({ url: chrome.runtime.getURL("setup.html") });
  }

  function openAccount() {
    void chrome.tabs.create({ url: chrome.runtime.getURL("auth.html") });
  }

  async function attemptDeleteVoice(voiceId: string | undefined, onlyClone: boolean) {
    setBusy(true);
    setStatusError(null);
    try {
      if (voiceId) {
        try {
          await deleteVoiceApi(voiceId);
        } catch (err) {
          const detail = err instanceof Error ? err.message : "Server unreachable";
          try {
            const failRes = (await chrome.runtime.sendMessage({
              type: "VOICE_DELETE_FAILED",
              voiceId,
              onlyClone,
            } satisfies RuntimeMessage)) as { ok?: boolean } | undefined;
            if (!failRes || failRes.ok === false) {
              setStatusError(
                `Could not delete voice on Sarvam (${detail}), and failed to save retry state.`
              );
              return;
            }
            await refresh();
          } catch (msgErr) {
            const msgDetail = msgErr instanceof Error ? msgErr.message : "Background error";
            setStatusError(
              `Could not delete voice on Sarvam (${detail}), and failed to save retry state (${msgDetail}).`
            );
            return;
          }
          setStatusError(
            `Could not delete voice on Sarvam (${detail}). Your voice ID was kept so you can retry when the server is back online.`
          );
          return;
        }
      }
      const res = (await chrome.runtime.sendMessage({
        type: "VOICE_DELETED",
        onlyClone,
      } satisfies RuntimeMessage)) as { ok?: boolean; reason?: string } | undefined;
      if (!res) {
        setStatusError("No response from background worker while updating voice settings.");
        return;
      }
      if (res.ok === false) {
        setStatusError(res.reason || "Could not update voice settings.");
        return;
      }
      await refresh();
    } catch (err) {
      setStatusError(err instanceof Error ? err.message : "Could not delete voice.");
    } finally {
      setBusy(false);
    }
  }

  async function confirmDeleteVoice() {
    const voiceId = state?.profile?.voiceId ?? state?.profile?.pendingDeleteVoiceId;
    const onlyClone = Boolean(voiceId && activeVoice?.source === "bulbul");
    deleteDialogRef.current?.close();
    await attemptDeleteVoice(voiceId, onlyClone);
  }

  async function handleRetryPendingDelete() {
    if (!pendingDeleteVoiceId) return;
    const onlyClone = Boolean(activeVoice?.source === "bulbul");
    await attemptDeleteVoice(pendingDeleteVoiceId, onlyClone);
  }

  const summary = state.lastSummary;
  const summaryExcuses = summary && Array.isArray(summary.excuses) ? summary.excuses : [];
  const summaryMetrics = summary ? computeSummaryMetrics(summary) : null;
  const survivedCount = summaryExcuses.filter((e) => e.verdict === "accept").length;

  async function handleDismissCelebration() {
    setViewingRecap(false);
    if (state?.pendingCelebration) {
      setStatusError(null);
      try {
        const res = (await chrome.runtime.sendMessage({
          type: "DISMISS_CELEBRATION",
        } satisfies RuntimeMessage)) as { ok?: boolean; reason?: string } | undefined;
        if (!res) {
          setStatusError("No response from background worker. Please try again.");
          return;
        }
        if (res.ok === false) {
          setStatusError(res.reason || "Could not dismiss recap.");
          return;
        }
        await refresh();
      } catch (err) {
        setStatusError(err instanceof Error ? err.message : "Could not dismiss recap.");
      }
    }
  }

  // Show the full inline celebration view inside the extension popup when a session
  // completes naturally or when the user clicks "Recap →".
  if (!session && summary && (state.pendingCelebration || viewingRecap)) {
    return (
      <CelebrationView
        summary={summary}
        celebrate={state.pendingCelebration || Boolean(summary.completed)}
        error={statusError}
        onDone={() => void handleDismissCelebration()}
      />
    );
  }

  let topStatusText = hasVoice
    ? activeVoiceLabel
      ? `Ready · ${activeVoiceLabel}`
      : "Voice ready"
    : "Setup needed";
  let topStatusTone: "idle" | "ready" | "active" | "warn" = hasVoice ? "ready" : "idle";
  if (session) {
    if (sessionEnding) {
      topStatusText = "Finishing…";
      topStatusTone = "active";
    } else if (inCall) {
      topStatusText = "In call · paused";
      topStatusTone = "warn";
    } else if (paused) {
      topStatusText = "On break";
      topStatusTone = "ready";
    } else if (protectedNotice) {
      topStatusText = "Private · safe";
      topStatusTone = "ready";
    } else if (state.appState === "SUSPECT") {
      topStatusText = "Checking tab";
      topStatusTone = "warn";
    } else {
      topStatusText = "Watching";
      topStatusTone = "active";
    }
  }

  return (
    <div className="pop2-shell">
      <header className="pop2-top">
        <div className="brand-row">
          <span className="brand-mark">
            <EchoMark size={40} />
          </span>
          <span className="brand-word">Echo</span>
        </div>

        <div style={{ display: "flex", alignItems: "center", gap: 6 }}>
          {state.auth && <SyncStatusPill status={state.syncStatus} />}
          <span className="pop2-status" data-tone={topStatusTone}>
            {session && (
              <span className={`live-dot${paused || inCall || sessionEnding ? "" : " live-dot-pulse"}`} aria-hidden="true" />
            )}
            {topStatusText}
          </span>
        </div>
      </header>

      {!session ? (
        <form onSubmit={(e) => void handleStart(e)} className="stack-md enter-rise" style={{ flex: 1, justifyContent: "space-between" }}>
          <div className="pop2-prompt-wrap">
            <label htmlFor="echo-task" className="pop2-prompt-label">
              What are you focusing on?
            </label>
            <input
              id="echo-task"
              className="pop2-task-input"
              placeholder="Fix the login bug…"
              maxLength={200}
              value={task}
              onChange={(e) => setTask(e.target.value)}
            />
          </div>

          <div className="pop2-dial-stage">
            <div className="pop2-dial-row">
              <button
                type="button"
                className="pop2-circle-step"
                aria-label="Decrease duration by 5 minutes"
                onClick={() => stepDuration(-5)}
              >
                −
              </button>

              <div className="pop2-dial-num-wrap" data-invalid={durationError !== null}>
                <input
                  id="echo-duration"
                  type="number"
                  inputMode="numeric"
                  className={durationPop ? "pop2-dial-input num-pop" : "pop2-dial-input"}
                  min={CONFIG.sessionMinMinutes}
                  max={CONFIG.sessionMaxMinutes}
                  step={1}
                  aria-label="Session duration in minutes"
                  aria-invalid={durationError !== null}
                  aria-describedby="echo-duration-meta"
                  value={durationInput}
                  onAnimationEnd={() => setDurationPop(false)}
                  onChange={(e) => setDurationInput(e.target.value)}
                />
                <span className="pop2-dial-unit">min</span>
              </div>

              <button
                type="button"
                className="pop2-circle-step"
                aria-label="Increase duration by 5 minutes"
                onClick={() => stepDuration(5)}
              >
                +
              </button>
            </div>

            <div className="pop2-preset-row" role="group" aria-label="Quick duration presets">
              {CONFIG.sessionPresetMinutes.map((min) => (
                <button
                  key={min}
                  type="button"
                  className="pop2-preset-chip"
                  aria-pressed={durationMin === min}
                  onClick={() => {
                    setDurationInput(String(min));
                    triggerPop();
                  }}
                >
                  {min}m
                </button>
              ))}
            </div>

            {durationError ? (
              <span id="echo-duration-meta" className="pop2-dial-error" role="alert">
                <AlertIcon size={12} /> {durationError}
              </span>
            ) : (
              <span id="echo-duration-meta" className="pop2-dial-hint">
                {CONFIG.sessionMinMinutes}–{CONFIG.sessionMaxMinutes} min · tap number to edit
              </span>
            )}
          </div>

          <div className="stack-sm">
            {!hasVoice && (
              <div className="pop2-setup-strip">
                <span className="small" style={{ fontWeight: 500 }}>
                  Choose or record a voice
                </span>
                <button
                  type="button"
                  className="popup-secondary-cream"
                  style={{ padding: "5px 12px", borderRadius: 9999, fontSize: 12 }}
                  onClick={openSetup}
                >
                  Set up →
                </button>
              </div>
            )}

            <div className="pop2-action-row">
              <LanguageSelect
                variant="compact"
                ariaLabel="Voice language"
                value={language}
                onChange={setLanguage}
              />

              <button
                type="submit"
                className="popup-cta-dark pop2-start-btn"
                disabled={!hasVoice || !task.trim() || durationMin === null || busy}
              >
                {busy && <span className="spinner-inline" aria-hidden="true" />}
                {busy ? "Starting…" : "Start session"}
              </button>
            </div>

            {summary && summaryMetrics && (
              <div className="pop2-summary">
                <div className="pop2-summary-head">
                  <button
                    type="button"
                    className="pop2-summary-toggle"
                    aria-expanded={summaryOpen}
                    onClick={() => setSummaryOpen((v) => !v)}
                  >
                    <span className="tabular">
                      Last: {summaryMetrics.focusPct}% focus · {summary.callsMade}{" "}
                      {summary.callsMade === 1 ? "call" : "calls"}
                      {summaryMetrics.driftCount > 0
                        ? ` · ${summaryMetrics.driftCount} ${summaryMetrics.driftCount === 1 ? "drift" : "drifts"}`
                        : " · clean"}
                    </span>
                    <span className="pop2-chevron" data-open={summaryOpen ? "true" : "false"} aria-hidden="true">
                      ▾
                    </span>
                  </button>
                  <button
                    type="button"
                    className="pop2-recap-btn"
                    onClick={() => setViewingRecap(true)}
                  >
                    Recap →
                  </button>
                </div>
                {summaryOpen && (
                  <div className="pop2-summary-list">
                    <div className="excuse-row small" style={{ ["--i" as string]: 0 }}>
                      <span className="muted">
                        {summaryMetrics.badge} · {formatDurationShort(summaryMetrics.elapsedMs)}
                        {summaryMetrics.driftMs > 0
                          ? ` · drifted ${formatDurationShort(summaryMetrics.driftMs)}`
                          : " · no drift"}
                        {summary.callsMade > 0 ? ` · ${survivedCount} survived` : ""}
                      </span>
                    </div>
                    {summaryExcuses.map((ex, i) => (
                      <div key={`${ex.at}-${i}`} className="excuse-row small" style={{ ["--i" as string]: i + 1 }}>
                        <span
                          className="muted"
                          style={{
                            overflow: "hidden",
                            textOverflow: "ellipsis",
                            whiteSpace: "nowrap",
                            maxWidth: 186,
                          }}
                          title={ex.text}
                        >
                          <span className="dim tabular">{formatClockTime(ex.at)}</span> · {ex.text}
                        </span>
                        <span className={verdictBadgeClass(ex.verdict)}>{ex.verdict}</span>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            )}
          </div>
        </form>
      ) : (
        <div className="stack-md enter-rise" style={{ flex: 1, justifyContent: "space-between" }}>
          <div className="pop2-active-hero">
            <SignalOrb
              state={
                sessionEnding || inCall || paused
                  ? "idle"
                  : state.appState === "SUSPECT"
                    ? "thinking"
                    : "listening"
              }
              level={sessionEnding || inCall || paused ? 0.08 : 0.22}
              size={76}
              color={
                inCall
                  ? ECHO_ORB_COLORS.speaking.color
                  : paused
                    ? ECHO_ORB_COLORS.accept.color
                    : ECHO_ORB_COLORS.default.color
              }
              highlight={
                inCall
                  ? ECHO_ORB_COLORS.speaking.highlight
                  : paused
                    ? ECHO_ORB_COLORS.accept.highlight
                    : ECHO_ORB_COLORS.default.highlight
              }
              ariaLabel={
                sessionEnding
                  ? "Finishing session"
                  : inCall
                    ? "Timer paused during call"
                    : paused
                      ? "Session paused for break"
                      : "Session active"
              }
            />

            <div className="pop2-active-timer">
              {sessionEnding
                ? "0:00"
                : inCall && frozenRemainingMs !== null
                  ? formatRemaining(frozenRemainingMs)
                  : paused && session.pauseEndsAt
                    ? formatRemaining(session.pauseEndsAt - now)
                    : formatRemaining(session.endsAt - now)}
            </div>

            <div className="pop2-active-task" title={session.task}>
              {session.task}
            </div>

            <div className="pop2-meta-line">
              <span>
                Calls {session.callsMade}/{CONFIG.maxCallsPerSession}
              </span>
              <span className="pop2-meta-dot" aria-hidden="true" />
              <span>
                {sessionEnding
                  ? "Finishing…"
                  : inCall
                    ? "Timer paused"
                    : paused
                      ? `Session ${formatRemaining(session.endsAt - now)}`
                      : cooldownLeftMs > 0
                        ? `Next in ${formatRemaining(cooldownLeftMs)}`
                        : "Ready"}
              </span>
            </div>

            {lastCheck && !protectedNotice && <DriftReadout lastCheck={lastCheck} />}
          </div>

          <div className="pop2-active-dock">
            <button
              type="button"
              className="popup-secondary-cream"
              onClick={() => void handleBreak()}
              disabled={session.breakUsed || paused || sessionEnding || busy}
            >
              <CoffeeIcon size={14} />
              {session.breakUsed ? "Break used" : "Break (5m)"}
            </button>
            <button
              type="button"
              className="popup-cta-dark"
              onClick={() => void handleEnd()}
              disabled={busy}
            >
              End
            </button>
          </div>
        </div>
      )}

      {protectedNotice && (
        <div className="status-note status-note-safe small" role="status" aria-live="polite">
          <ShieldIcon size={15} />
          <span>{PROTECTED_SITE_MESSAGES[protectedNotice]}</span>
        </div>
      )}

      {pendingDeleteVoiceId && (
        <div
          className="status-note status-note-coral small"
          role="alert"
          style={{ alignItems: "center", justifyContent: "space-between" }}
        >
          <div style={{ display: "flex", alignItems: "flex-start", gap: 8, minWidth: 0 }}>
            <AlertIcon size={14} />
            <span>Voice delete pending on Sarvam. Retry when server is online.</span>
          </div>
          <button
            type="button"
            className="btn-ghost-wash"
            disabled={busy}
            style={{ padding: "4px 10px", fontSize: 12, borderRadius: 9999, flexShrink: 0 }}
            onClick={() => void handleRetryPendingDelete()}
          >
            {busy ? "Retrying…" : "Retry"}
          </button>
        </div>
      )}

      {statusError && (
        <div className="status-note status-note-coral small" role="alert">
          <AlertIcon size={14} />
          <span>{statusError}</span>
        </div>
      )}

      {serverStatus === "offline" && (
        <div className="status-note status-note-coral small" role="alert">
          <AlertIcon size={14} />
          <span>
            Server offline at <code>{CONFIG.apiBaseUrl}</code> — failing open.
          </span>
        </div>
      )}

      {serverStatus === "unconfigured" && (
        <div className="status-note small" role="alert">
          <AlertIcon size={14} />
          <span>
            <code>SARVAM_API_KEY</code> missing on <code>backend-echo</code> (Render environment).
          </span>
        </div>
      )}

      <footer className="pop2-footer">
        <button type="button" className="pop2-footer-btn" onClick={openAccount}>
          {state.auth ? "Account" : "Sign in"}
        </button>
        <span className="pop2-footer-sep" aria-hidden="true" />
        <button type="button" className="pop2-footer-btn" onClick={openSetup}>
          {hasVoice ? "Change voice" : "Setup voice"}
        </button>
        <span className="pop2-footer-sep" aria-hidden="true" />
        <button
          type="button"
          className="pop2-footer-btn"
          disabled={busy || !hasVoice}
          onClick={() => deleteDialogRef.current?.showModal()}
        >
          {hasClonedVoice ? "Delete voice" : "Clear voice"}
        </button>
      </footer>

      <dialog
        ref={deleteDialogRef}
        className="echo-dialog"
        aria-labelledby="del-title"
        onClick={(e) => {
          if (e.target !== e.currentTarget || e.detail === 0) return;
          const rect = e.currentTarget.getBoundingClientRect();
          const inside =
            e.clientX >= rect.left &&
            e.clientX <= rect.right &&
            e.clientY >= rect.top &&
            e.clientY <= rect.bottom;
          if (!inside) {
            deleteDialogRef.current?.close();
          }
        }}
      >
        <h2 id="del-title" style={{ fontSize: 16, fontWeight: 600, margin: "0 0 8px", color: "var(--ink)" }}>
          {hasClonedVoice ? "Delete cloned voice?" : "Clear default voice?"}
        </h2>
        <p className="small muted" style={{ margin: "0 0 18px", lineHeight: 1.5 }}>
          {hasClonedVoice
            ? activeVoice?.source === "bulbul"
              ? `This permanently removes your voice clone from Sarvam. Your selected Bulbul voice (${activeVoiceLabel}) will stay active.`
              : "This permanently removes your voice clone from Sarvam and clears it from this browser. Any active session will stop."
            : "This clears your selected Bulbul voice from this browser and stops any active session. You can pick another voice any time."}
        </p>
        <div className="row-gap" style={{ justifyContent: "flex-end" }}>
          <button type="button" className="btn-ghost-wash" onClick={() => deleteDialogRef.current?.close()}>
            Cancel
          </button>
          <button type="button" className="btn-coral-solid" onClick={() => void confirmDeleteVoice()}>
            {hasClonedVoice ? "Delete voice" : "Clear voice"}
          </button>
        </div>
      </dialog>
    </div>
  );
}
