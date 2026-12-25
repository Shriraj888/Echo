import { useEffect, useState, type CSSProperties } from "react";
import { CALL_SCENARIOS, CELEBRATION_PRESETS } from "../data/echoData";
import { CelebrationCanvas } from "./CelebrationCanvas";
import {
  AlibiMark,
  PauseIcon,
  PhoneIcon,
  PhoneOffIcon,
  PlayIcon,
  RefreshIcon,
  SparkIcon,
} from "./Icons";
import { ALIBI_ORB_COLORS, SignalOrb, type SignalOrbPhase } from "./SignalOrb";

type CallPhase = "RINGING" | "SPEAKING" | "LISTENING" | "JUDGING" | "VERDICT";

const PHASE_ORDER: CallPhase[] = ["RINGING", "SPEAKING", "LISTENING", "JUDGING", "VERDICT"];
const RING_RADIUS = 42;
const RING_CIRCUMFERENCE = 2 * Math.PI * RING_RADIUS;
const EQ_WEIGHTS = [0.35, 0.62, 0.9, 1, 0.78, 0.56, 0.38];

export function CallSimulatorSection() {
  const [viewMode, setViewMode] = useState<"call" | "recap">("call");
  const [scenarioId, setScenarioId] = useState(CALL_SCENARIOS[2]!.id);
  const [phase, setPhase] = useState<CallPhase>("RINGING");
  const [countdown, setCountdown] = useState(10);
  const [countdownRunning, setCountdownRunning] = useState(true);
  const [tierIdx, setTierIdx] = useState(0);
  const [burstKey, setBurstKey] = useState(0);

  const scenario = CALL_SCENARIOS.find((s) => s.id === scenarioId) ?? CALL_SCENARIOS[0]!;
  const preset = CELEBRATION_PRESETS[tierIdx] ?? CELEBRATION_PRESETS[0]!;

  useEffect(() => {
    if (viewMode !== "call" || phase !== "VERDICT" || scenario.verdict !== "reject" || !countdownRunning) {
      return;
    }
    if (countdown <= 0) return;
    const id = window.setInterval(() => setCountdown((p) => (p <= 1 ? 0 : p - 1)), 1000);
    return () => window.clearInterval(id);
  }, [viewMode, phase, scenario.verdict, countdownRunning, countdown]);

  const selectScenario = (id: string) => {
    setScenarioId(id);
    setPhase("RINGING");
    setCountdown(10);
    setCountdownRunning(true);
  };

  const advancePhase = () => {
    const next = PHASE_ORDER[PHASE_ORDER.indexOf(phase) + 1] ?? "VERDICT";
    setPhase(next);
    if (next === "VERDICT") {
      setCountdown(10);
      setCountdownRunning(true);
    }
  };

  let mockTone: "sky" | "sea" | "coral" = "sky";
  let orbState: SignalOrbPhase = "listening";
  let orbColors: { color: string; highlight: string } = ALIBI_ORB_COLORS.listening;
  let frameAccent: "sky" | "aqua" | "coral" = "sky";
  let statusText = "Incoming call";
  let statusTone = "tone-sky";

  if (phase === "SPEAKING") {
    orbState = "speaking";
    orbColors = ALIBI_ORB_COLORS.speaking;
    statusText = "Future you";
  } else if (phase === "LISTENING") {
    orbState = "listening";
    orbColors = ALIBI_ORB_COLORS.listening;
    statusText = "Listening";
  } else if (phase === "JUDGING") {
    orbState = "thinking";
    orbColors = ALIBI_ORB_COLORS.thinking;
    statusText = "Thinking";
    statusTone = "tone-muted";
  } else if (phase === "VERDICT") {
    if (scenario.verdict === "accept") {
      mockTone = "sea";
      orbState = "speaking";
      orbColors = ALIBI_ORB_COLORS.accept;
      frameAccent = "aqua";
      statusText = "5 min granted";
      statusTone = "tone-aqua";
    } else if (scenario.verdict === "probe") {
      mockTone = "sky";
      orbState = "speaking";
      orbColors = ALIBI_ORB_COLORS.thinking;
      statusText = "Follow-up · Round 2";
    } else {
      mockTone = "coral";
      orbState = "idle";
      orbColors = ALIBI_ORB_COLORS.reject;
      frameAccent = "coral";
      statusText = scenario.repeated ? "Repeated excuse" : "Closing tab";
      statusTone = "tone-coral";
    }
  }

  const ringOffset = RING_CIRCUMFERENCE * (1 - Math.max(0, Math.min(1, countdown / 10)));
  const celRadius = 56;
  const celCirc = 2 * Math.PI * celRadius;
  const celOffset = celCirc * (1 - preset.focusPct / 100);
  const celOrb =
    preset.theme === "sea"
      ? ALIBI_ORB_COLORS.accept
      : preset.theme === "coral"
        ? ALIBI_ORB_COLORS.reject
        : ALIBI_ORB_COLORS.default;

  return (
    <section id="call-sim" data-slide="" className="section">
      <div
        className="slide-glow slide-glow--coral"
        data-parallax-bg="68"
        style={{ top: "12%", right: "-8%" }}
        aria-hidden="true"
      />
      <div className="container slide-content">
        <div className="section-header">
          <p className="section-kicker" data-slide-head="">Interactive Preview</p>
          <h2 className="section-title" data-slide-head="">Step inside the call.</h2>
          <p className="section-sub" data-slide-head="">
            Try every excuse outcome — or preview how a finished session feels.
          </p>
        </div>

        <div className="sim-mode-switch" data-slide-item="">
          <div
            className="segmented"
            role="tablist"
            aria-label="Choose interactive preview"
            style={{ "--seg-count": 2, "--seg-index": viewMode === "call" ? 0 : 1 } as CSSProperties}
          >
            <span className="segmented-thumb" aria-hidden="true" />
            <button
              type="button"
              role="tab"
              aria-selected={viewMode === "call"}
              className="pill-tab"
              onClick={() => setViewMode("call")}
            >
              Call Window
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={viewMode === "recap"}
              className="pill-tab"
              onClick={() => {
                setViewMode("recap");
                setBurstKey((k) => k + 1);
              }}
            >
              Session Recap
            </button>
          </div>
        </div>

        {viewMode === "call" ? (
          <div className="sim-grid" data-slide-item="">
            <div className="sim-scenarios" role="group" aria-label="Choose excuse scenario">
              {CALL_SCENARIOS.map((sc) => {
                const outcomeTone =
                  sc.verdict === "accept"
                    ? "tone-aqua"
                    : sc.verdict === "reject"
                      ? "tone-coral"
                      : "tone-sky";
                return (
                  <button
                    key={sc.id}
                    type="button"
                    className="sim-scenario-btn"
                    aria-pressed={scenarioId === sc.id}
                    onClick={() => selectScenario(sc.id)}
                  >
                    <div className="sim-scenario-head">
                      <span className="sim-scenario-title">{sc.label}</span>
                      <span className={`tone-text ${outcomeTone}`}>{sc.outcomeText}</span>
                    </div>
                    <span className="sim-scenario-quote">“{sc.userExcuse}”</span>
                  </button>
                );
              })}
            </div>

            <div className="call-mock" data-tone={mockTone} data-parallax-fg="-22" aria-live="polite">
              <div className="call-mock-header">
                <div className="brand-row" style={{ marginBottom: 2 }}>
                  <span className="brand-mark" style={{ width: 24, height: 24 }}>
                    <AlibiMark size={24} />
                  </span>
                  <span className="brand-word" style={{ fontSize: 14 }}>Echo</span>
                </div>
                <span className={`tone-text ${statusTone}`}>
                  {phase === "RINGING" || phase === "LISTENING" ? (
                    <span className="live-dot live-dot-pulse" aria-hidden="true" />
                  ) : null}
                  {statusText}
                </span>
                <h3 className="call-mock-title">You (3 Hours From Now)</h3>
                <span className="call-mock-host">{scenario.host}</span>
              </div>

              <div className="call-mock-stage">
                <div className="call-mock-orb-wrap">
                  {phase === "RINGING" && (
                    <>
                      <div className="orb-ring orb-ring-pulse" aria-hidden="true" />
                      <div className="orb-ring orb-ring-delayed orb-ring-pulse-delayed" aria-hidden="true" />
                    </>
                  )}
                  <div className="orb-frame-ring" data-accent={frameAccent} aria-hidden="true" />
                  <SignalOrb
                    state={orbState}
                    size={phase === "RINGING" ? 122 : 98}
                    color={orbColors.color}
                    highlight={orbColors.highlight}
                    ariaLabel={`Call simulator orb: ${phase}`}
                  />
                </div>

                {phase === "RINGING" && (
                  <p className="caption-box" style={{ margin: 0 }}>
                    “{scenario.task}”
                    <span style={{ display: "block", fontSize: 13, fontFamily: "var(--font)", color: "var(--ink-60)", marginTop: 4 }}>
                      {scenario.tabTitle}
                    </span>
                  </p>
                )}

                {phase === "SPEAKING" && <p className="caption-box" style={{ margin: 0 }}>{scenario.openingLine}</p>}

                {phase === "LISTENING" && (
                  <div className="call-mock-panel">
                    <div className="eq-bars" data-active="true" aria-hidden="true">
                      {EQ_WEIGHTS.map((w, i) => (
                        <span
                          key={i}
                          className="eq-bar"
                          style={{ "--i": i, height: `${Math.round(14 + w * 16)}px` } as CSSProperties}
                        />
                      ))}
                    </div>
                    <span className="serif" style={{ fontSize: 16, color: "var(--ink)" }}>
                      “{scenario.userExcuse}”
                    </span>
                  </div>
                )}

                {phase === "JUDGING" && (
                  <div className="call-mock-panel">
                    <div className="thinking-dots" aria-hidden="true">
                      <span className="thinking-dot" style={{ "--i": 0 } as CSSProperties} />
                      <span className="thinking-dot" style={{ "--i": 1 } as CSSProperties} />
                      <span className="thinking-dot" style={{ "--i": 2 } as CSSProperties} />
                    </div>
                    <span className="serif" style={{ fontSize: 16, color: "var(--ink-90)" }}>
                      Thinking about that…
                    </span>
                  </div>
                )}

                {phase === "VERDICT" && scenario.verdict === "accept" && (
                  <p className="caption-box" style={{ margin: 0 }}>{scenario.finalReply}</p>
                )}

                {phase === "VERDICT" && scenario.verdict === "probe" && (
                  <p className="caption-box" style={{ margin: 0 }}>{scenario.probeQuestion}</p>
                )}

                {phase === "VERDICT" && scenario.verdict === "reject" && (
                  <>
                    <p className="caption-box" style={{ margin: 0 }}>{scenario.finalReply}</p>
                    <div className="countdown-ring-wrap" aria-label={`Closing in ${countdown} seconds`}>
                      <svg className="countdown-ring-svg" viewBox="0 0 96 96" aria-hidden="true">
                        <circle className="countdown-ring-track" cx="48" cy="48" r={RING_RADIUS} />
                        <circle
                          className="countdown-ring-fill"
                          cx="48"
                          cy="48"
                          r={RING_RADIUS}
                          strokeDasharray={RING_CIRCUMFERENCE}
                          strokeDashoffset={ringOffset}
                        />
                      </svg>
                      <span className="countdown-num">{countdown}</span>
                    </div>
                  </>
                )}
              </div>

              <div className="call-mock-dock">
                {phase === "RINGING" ? (
                  <>
                    <button
                      type="button"
                      className="btn btn-coral-soft btn-pill"
                      onClick={() => {
                        setPhase("VERDICT");
                        setCountdown(10);
                        setCountdownRunning(true);
                      }}
                    >
                      <PhoneOffIcon size={15} />
                      Decline
                    </button>
                    <button type="button" className="btn btn-primary btn-pill" onClick={advancePhase}>
                      <PhoneIcon size={15} />
                      Answer
                    </button>
                  </>
                ) : phase !== "VERDICT" ? (
                  <button type="button" className="btn btn-primary btn-pill" onClick={advancePhase}>
                    Next
                  </button>
                ) : (
                  <>
                    {scenario.verdict === "reject" && (
                      <button
                        type="button"
                        className="btn popup-secondary-cream btn-pill btn-sm"
                        onClick={() => {
                          if (countdown === 0) {
                            setCountdown(10);
                            setCountdownRunning(true);
                          } else {
                            setCountdownRunning((r) => !r);
                          }
                        }}
                      >
                        {countdown === 0 ? (
                          <>
                            <RefreshIcon size={13} /> Restart 10s
                          </>
                        ) : countdownRunning ? (
                          <>
                            <PauseIcon size={13} /> Pause
                          </>
                        ) : (
                          <>
                            <PlayIcon size={13} /> Resume
                          </>
                        )}
                      </button>
                    )}
                    <button
                      type="button"
                      className="btn popup-cta-dark btn-pill btn-sm"
                      onClick={() => selectScenario(scenario.id)}
                    >
                      <RefreshIcon size={13} />
                      Replay
                    </button>
                  </>
                )}
              </div>
            </div>
          </div>
        ) : (
          <div style={{ display: "flex", flexDirection: "column", gap: 20 }}>
            <div className="text-tab-row" role="group" aria-label="Choose session outcome">
              {CELEBRATION_PRESETS.map((p, idx) => (
                <button
                  key={p.tier}
                  type="button"
                  className="text-tab"
                  aria-pressed={tierIdx === idx}
                  onClick={() => {
                    setTierIdx(idx);
                    setBurstKey((k) => k + 1);
                  }}
                >
                  {p.label}
                </button>
              ))}
            </div>

            <div className="cel-preview" data-tone={preset.theme} aria-live="polite">
              <CelebrationCanvas tier={preset.tier} burstKey={burstKey} />

              <div className="cel-ring-stage">
                <div className="sum-orb-wrap" style={{ marginBottom: 18 }}>
                  <svg className="sum-progress-ring" width={140} height={140} viewBox="0 0 140 140" aria-hidden="true">
                    <circle className="sum-ring-track" cx="70" cy="70" r={celRadius} strokeWidth="4.5" />
                    <circle
                      className="sum-ring-fill"
                      data-tone={preset.theme}
                      cx="70"
                      cy="70"
                      r={celRadius}
                      strokeWidth="4.5"
                      strokeDasharray={celCirc}
                      strokeDashoffset={celOffset}
                    />
                  </svg>
                  <SignalOrb
                    state={preset.tier === "locked_in" ? "speaking" : preset.tier === "turbulent" ? "idle" : "listening"}
                    size={98}
                    color={celOrb.color}
                    highlight={celOrb.highlight}
                    ariaLabel={`${preset.focusPct}% focus score`}
                  />
                  <span className="sum-score-num tabular">{preset.focusPct}%</span>
                </div>

                <h3 className="serif" style={{ margin: 0, fontSize: 32, lineHeight: 1.08, color: "var(--ink)" }}>
                  {preset.headline}
                </h3>
                <p style={{ margin: 0, color: "var(--ink-90)", fontSize: 14.5 }}>{preset.subtitle}</p>
                <button
                  type="button"
                  className="btn btn-ghost-wash btn-pill btn-sm"
                  onClick={() => setBurstKey((k) => k + 1)}
                >
                  <SparkIcon size={14} />
                  Replay burst
                </button>
              </div>

              <div className="cel-stats-grid">
                <div className="cel-stat-card">
                  <span className="cel-stat-label">Focused</span>
                  <span className="cel-stat-value tabular">{preset.focusPct}%</span>
                </div>
                <div className="cel-stat-card">
                  <span className="cel-stat-label">Drifted</span>
                  <span className="cel-stat-value tabular">{preset.driftTime}</span>
                </div>
                <div className="cel-stat-card">
                  <span className="cel-stat-label">Calls</span>
                  <span className="cel-stat-value tabular">{preset.callsMade}</span>
                </div>
                <div className="cel-stat-card">
                  <span className="cel-stat-label">Session</span>
                  <span className="cel-stat-value tabular">{preset.sessionTime}</span>
                </div>
              </div>
            </div>
          </div>
        )}
      </div>
    </section>
  );
}
