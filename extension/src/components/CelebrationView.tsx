import { useEffect, useMemo, useRef } from "react";
import { computeSummaryMetrics, formatDurationShort, type CelebrationTier } from "../lib/summary";
import type { SessionSummary, Verdict } from "../lib/types";
import { CelebrationCanvas } from "./CelebrationCanvas";
import { AlibiMark } from "./Icons";
import { ALIBI_ORB_COLORS, SignalOrb } from "./SignalOrb";

function formatClockTime(ts: number): string {
  return new Date(ts).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
}

function verdictBadgeClass(verdict: Verdict): string {
  if (verdict === "accept") return "badge badge-mocha";
  if (verdict === "reject") return "badge badge-coral";
  return "badge badge-soft-marigold";
}

function playCompletionChime(tier: CelebrationTier): void {
  try {
    const AudioCtx =
      window.AudioContext ||
      (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
    if (!AudioCtx) return;
    const ctx = new AudioCtx();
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

    window.setTimeout(() => {
      void ctx.close().catch(() => {});
    }, 1700);
  } catch {
    // Autoplay may be blocked; visual celebration still plays.
  }
}

function orbPaletteForTheme(theme: "sea" | "sky" | "coral") {
  if (theme === "sea") return ALIBI_ORB_COLORS.accept;
  if (theme === "coral") return ALIBI_ORB_COLORS.reject;
  return ALIBI_ORB_COLORS.default;
}

export function CelebrationView({
  summary,
  celebrate,
  onDone,
}: {
  summary: SessionSummary;
  celebrate: boolean;
  onDone: () => void;
}) {
  const metrics = useMemo(() => computeSummaryMetrics(summary), [summary]);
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
    if (!reduced) {
      playCompletionChime(metrics.tier);
    }
  }, [celebrate, metrics.completed, metrics.tier]);

  const hi = metrics.language === "hi-IN";
  const hg = metrics.language === "hinglish";
  const orb = orbPaletteForTheme(metrics.theme);
  const ringRadius = 46;
  const ringCircumference = 2 * Math.PI * ringRadius;
  const ringOffset = ringCircumference * (1 - metrics.focusPct / 100);

  const callsSub =
    metrics.callsMade === 0
      ? hi
        ? "एक भी नहीं"
        : "Didn't dial"
      : metrics.rejectedCount > 0 && metrics.acceptedCount > 0
        ? hi
          ? `${metrics.acceptedCount} पास · ${metrics.rejectedCount} बंद`
          : `${metrics.acceptedCount} passed · ${metrics.rejectedCount} closed`
        : metrics.rejectedCount > 0
          ? hi
            ? `${metrics.rejectedCount} टैब बंद`
            : `${metrics.rejectedCount} ${metrics.rejectedCount === 1 ? "tab" : "tabs"} closed`
          : metrics.acceptedCount > 0
            ? hi
              ? `${metrics.acceptedCount} बहाना पास`
              : `${metrics.acceptedCount} ${metrics.acceptedCount === 1 ? "excuse" : "excuses"} passed`
            : hi
              ? "जवाब मिला"
              : "Answered";

  const driftSub =
    metrics.driftCount === 0
      ? hi
        ? "शून्य भटकाव"
        : "Zero detours"
      : hi
        ? `${metrics.driftCount} बार भटके`
        : `${metrics.driftCount} ${metrics.driftCount === 1 ? "time" : "times"}`;

  const timeSub = metrics.completed
    ? hi
      ? "पूरा समय"
      : "Timer completed"
    : hi
      ? `${formatDurationShort(metrics.plannedMs)} में से`
      : `of ${formatDurationShort(metrics.plannedMs)}`;

  return (
    <div className="pop2-shell pop-cel-shell">
      <CelebrationCanvas tier={metrics.tier} active={celebrate && metrics.completed} />

      <header className="pop2-top pop-cel-layer">
        <div className="brand-row">
          <span className="brand-mark">
            <AlibiMark size={28} />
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

        <section className="sum-stats-grid" aria-label={hi ? "सत्र के आँकड़े" : "Session stats"}>
          <div className="sum-stat-card pop-cel-stat" style={{ ["--i" as string]: 0 }}>
            <span className="sum-stat-label">{hi ? "फोकस" : "Focused"}</span>
            <span className="sum-stat-value tabular">{metrics.focusPct}%</span>
            <span className="sum-stat-sub">
              {formatDurationShort(metrics.elapsedMs - metrics.driftMs)}
            </span>
          </div>

          <div className="sum-stat-card pop-cel-stat" style={{ ["--i" as string]: 1 }}>
            <span className="sum-stat-label">{hi ? "भटकाव" : "Drifted"}</span>
            <span className="sum-stat-value tabular">
              {metrics.driftMs < 1000 ? "0s" : formatDurationShort(metrics.driftMs)}
            </span>
            <span className="sum-stat-sub">{driftSub}</span>
          </div>

          <div className="sum-stat-card pop-cel-stat" style={{ ["--i" as string]: 2 }}>
            <span className="sum-stat-label">{hi ? "कॉल हुए" : "Calls made"}</span>
            <span className="sum-stat-value tabular">{metrics.callsMade}</span>
            <span className="sum-stat-sub">{callsSub}</span>
          </div>

          <div className="sum-stat-card pop-cel-stat" style={{ ["--i" as string]: 3 }}>
            <span className="sum-stat-label">{hi ? "अवधि" : "Session"}</span>
            <span className="sum-stat-value tabular">{formatDurationShort(metrics.elapsedMs)}</span>
            <span className="sum-stat-sub">
              {metrics.breakUsed ? (hi ? "ब्रेक लिया" : "Break used") : timeSub}
            </span>
          </div>
        </section>

        {metrics.driftedHosts.length > 0 && (
          <div className="sum-hosts-wrap" aria-label={hi ? "भटकी हुई साइटें" : "Drifted sites"}>
            <span className="sum-section-label">{hi ? "जहाँ ध्यान भटका" : "Detoured to"}</span>
            <div className="sum-host-chips">
              {metrics.driftedHosts.slice(0, 5).map((host) => (
                <span key={host} className="sum-host-chip">
                  {host}
                </span>
              ))}
            </div>
          </div>
        )}

        {summary.excuses.length > 0 ? (
          <div className="sum-excuses-card">
            <div className="sum-excuses-head">
              <span className="sum-section-label">
                {hi ? "बहाने का लेखा-जोखा" : "Excuses log"}
              </span>
              <span className="xs dim tabular">
                {metrics.acceptedCount}/{summary.excuses.length} {hi ? "पास" : "survived"}
              </span>
            </div>
            <div className="sum-excuses-list pop-cel-excuses-list">
              {summary.excuses.map((ex, i) => (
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
            <div className="sum-clean-note">
              {hi
                ? "कोई बहाना नहीं देना पड़ा। आज की रफ़्तार शानदार थी।"
                : hg
                  ? "Ek bhi excuse nahi dena pada. Solid uninterrupted focus!"
                  : "Zero excuses needed. Pure, uninterrupted focus."}
            </div>
          )
        )}
      </div>

      <footer className="sum-dock pop-cel-layer">
        <button type="button" className="popup-cta-dark sum-cta" onClick={onDone}>
          {hi ? "नया सत्र शुरू करें" : "Start another"}
        </button>
      </footer>
    </div>
  );
}
