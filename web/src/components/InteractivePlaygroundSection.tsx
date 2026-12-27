import { useEffect, useMemo, useState, type CSSProperties } from "react";
import {
  CALL_SCENARIOS,
  CELEBRATION_PRESETS,
  INTENT_SCENARIOS,
  type TabLabel,
} from "../data/echoData";
import { ActivityRibbon, type ActivityPoint } from "./ActivityRibbon";
import { CelebrationCanvas } from "./CelebrationCanvas";
import {
  EchoMark,
  PauseIcon,
  PhoneIcon,
  PhoneOffIcon,
  PlayIcon,
  RefreshIcon,
  SparkIcon,
} from "./Icons";
import { ECHO_ORB_COLORS, SignalOrb, type SignalOrbPhase } from "./SignalOrb";

type PlaygroundMode = "call" | "intent" | "recap";
type CallPhase = "RINGING" | "SPEAKING" | "LISTENING" | "JUDGING" | "VERDICT";

const PHASE_ORDER: CallPhase[] = ["RINGING", "SPEAKING", "LISTENING", "JUDGING", "VERDICT"];
const RING_RADIUS = 40;
const RING_CIRCUMFERENCE = 2 * Math.PI * RING_RADIUS;
const EQ_WEIGHTS = [0.35, 0.62, 0.9, 1, 0.78, 0.56, 0.38];

function labelToneClass(label: TabLabel): string {
  if (label === "on_task") return "tone-text tone-aqua";
  if (label === "drifting") return "tone-text tone-coral";
  return "tone-text tone-sky";
}

function labelDisplay(label: TabLabel): string {
  return label === "on_task" ? "on task" : label;
}

function colorForLabel(label: TabLabel): string {
  if (label === "drifting") return "#f64932";
  if (label === "on_task") return "#5fc4bc";
  return "#62aef0";
}

export function InteractivePlaygroundSection() {
  const [mode, setMode] = useState<PlaygroundMode>("call");

  // Call simulator state
  const [scenarioId, setScenarioId] = useState(CALL_SCENARIOS[2]!.id);
  const [phase, setPhase] = useState<CallPhase>("RINGING");
  const [countdown, setCountdown] = useState(10);
  const [countdownRunning, setCountdownRunning] = useState(true);

  // Intent demo state
  const [intentIdx, setIntentIdx] = useState(0);
  const [tabIdx, setTabIdx] = useState(3);

  // Recap state
  const [tierIdx, setTierIdx] = useState(0);
  const [burstKey, setBurstKey] = useState(0);

  const scenario = CALL_SCENARIOS.find((s) => s.id === scenarioId) ?? CALL_SCENARIOS[0]!;
  const intentScenario = INTENT_SCENARIOS[intentIdx] ?? INTENT_SCENARIOS[0]!;
  const safeTabIdx = Math.min(tabIdx, intentScenario.tabs.length - 1);
  const activeTab = intentScenario.tabs[safeTabIdx] ?? intentScenario.tabs[0]!;
  const preset = CELEBRATION_PRESETS[tierIdx] ?? CELEBRATION_PRESETS[0]!;

  useEffect(() => {
    if (mode !== "call" || phase !== "VERDICT" || scenario.verdict !== "reject" || !countdownRunning) {
      return;
    }
    if (countdown <= 0) return;
    const id = window.setInterval(() => setCountdown((p) => (p <= 1 ? 0 : p - 1)), 1000);
    return () => window.clearInterval(id);
  }, [mode, phase, scenario.verdict, countdownRunning, countdown]);

  const ribbonData = useMemo<ActivityPoint[]>(
    () =>
      intentScenario.tabs.map((t, i) => ({
        label: `Tab ${i + 1}`,
        value: Math.round(t.pDrift * 100),
      })),
    [intentScenario]
  );

  const payloadJson = JSON.stringify(
    {
      task: intentScenario.task,
      tab: {
        host: activeTab.host,
        title: activeTab.title,
        ...(activeTab.channel ? { channel: activeTab.channel } : {}),
      },
    },
    null,
    2
  );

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
  let orbColors: { color: string; highlight: string } = ECHO_ORB_COLORS.listening;
  let frameAccent: "sky" | "aqua" | "coral" = "sky";
  let statusText = "Incoming call";
  let statusTone = "tone-sky";

  if (phase === "SPEAKING") {
    orbState = "speaking";
    orbColors = ECHO_ORB_COLORS.speaking;
    statusText = "Future you";
  } else if (phase === "LISTENING") {
    orbState = "listening";
    orbColors = ECHO_ORB_COLORS.listening;
    statusText = "Listening";
  } else if (phase === "JUDGING") {
    orbState = "thinking";
    orbColors = ECHO_ORB_COLORS.thinking;
    statusText = "Judging";
    statusTone = "tone-muted";
  } else if (phase === "VERDICT") {
    if (scenario.verdict === "accept") {
      mockTone = "sea";
      orbState = "speaking";
      orbColors = ECHO_ORB_COLORS.accept;
      frameAccent = "aqua";
      statusText = "5 min granted";
      statusTone = "tone-aqua";
    } else if (scenario.verdict === "probe") {
      mockTone = "sky";
      orbState = "speaking";
      orbColors = ECHO_ORB_COLORS.thinking;
      statusText = "Follow-up · Round 2";
    } else {
      mockTone = "coral";
      orbState = "idle";
      orbColors = ECHO_ORB_COLORS.reject;
      frameAccent = "coral";
      statusText = scenario.repeated ? "Repeat caught" : "Closing tab";
      statusTone = "tone-coral";
    }
  }

  const ringOffset = RING_CIRCUMFERENCE * (1 - Math.max(0, Math.min(1, countdown / 10)));
  const celRadius = 56;
  const celCirc = 2 * Math.PI * celRadius;
  const celOffset = celCirc * (1 - preset.focusPct / 100);
  const celOrb =
    preset.theme === "sea"
      ? ECHO_ORB_COLORS.accept
      : preset.theme === "coral"
        ? ECHO_ORB_COLORS.reject
        : ECHO_ORB_COLORS.default;

  const segIndex = mode === "call" ? 0 : mode === "intent" ? 1 : 2;

  return (
    <section id="playground" className="container reveal-on-scroll" aria-labelledby="playground-heading">
      <div className="section-header-center">
        <h2 id="playground-heading" className="display-lg">
          Try it before you install.
        </h2>
        <p className="lead-copy">
          Walk through a call, inspect the exact payload sent to Prism, or preview the session recap.
        </p>
      </div>

      <div className="playground-switch">
        <div
          className="segmented"
          role="tablist"
          aria-label="Interactive Echo preview mode"
          style={{ "--seg-count": 3, "--seg-index": segIndex } as CSSProperties}
        >
          <span className="segmented-thumb" aria-hidden="true" />
          <button
            type="button"
            role="tab"
            aria-selected={mode === "call"}
            className="seg-tab"
            onClick={() => setMode("call")}
          >
            Live call
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={mode === "intent"}
            className="seg-tab"
            onClick={() => setMode("intent")}
          >
            Intent check
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={mode === "recap"}
            className="seg-tab"
            onClick={() => {
              setMode("recap");
              setBurstKey((k) => k + 1);
            }}
          >
            Session recap
          </button>
        </div>
      </div>

      {mode === "call" && (
        <div className="sim-grid">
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

          <div className="call-mock" data-tone={mockTone} aria-live="polite">
            <div className="call-mock-header">
              <div className="brand-row" style={{ marginBottom: 4 }}>
                <EchoMark size={22} />
                <span className="brand-word" style={{ fontSize: 15 }}>Echo</span>
              </div>
              <span className={`tone-text ${statusTone}`}>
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
                  size={phase === "RINGING" ? 112 : 94}
                  color={orbColors.color}
                  highlight={orbColors.highlight}
                  ariaLabel={`Call simulator orb in ${phase} state`}
                />
              </div>

              {phase === "RINGING" && (
                <p className="caption-box">
                  Task: “{scenario.task}”
                  <span style={{ display: "block", fontSize: 13, fontWeight: 400, color: "var(--ink-60)", marginTop: 4 }}>
                    {scenario.tabTitle}
                  </span>
                </p>
              )}

              {phase === "SPEAKING" && <p className="caption-box">{scenario.openingLine}</p>}

              {phase === "LISTENING" && (
                <div className="call-mock-panel">
                  <div className="eq-bars" data-active="true" aria-hidden="true">
                    {EQ_WEIGHTS.map((w, i) => (
                      <span
                        key={i}
                        className="eq-bar"
                        style={{ "--i": i, height: `${Math.round(12 + w * 16)}px` } as CSSProperties}
                      />
                    ))}
                  </div>
                  <span style={{ fontSize: 15, color: "var(--ink)" }}>“{scenario.userExcuse}”</span>
                </div>
              )}

              {phase === "JUDGING" && (
                <div className="call-mock-panel">
                  <div className="thinking-dots" aria-hidden="true">
                    <span className="thinking-dot" style={{ "--i": 0 } as CSSProperties} />
                    <span className="thinking-dot" style={{ "--i": 1 } as CSSProperties} />
                    <span className="thinking-dot" style={{ "--i": 2 } as CSSProperties} />
                  </div>
                  <span style={{ fontSize: 14, color: "var(--ink-90)" }}>Prism scoring excuse &amp; repeats…</span>
                </div>
              )}

              {phase === "VERDICT" && scenario.verdict === "accept" && (
                <p className="caption-box">{scenario.finalReply}</p>
              )}

              {phase === "VERDICT" && scenario.verdict === "probe" && (
                <p className="caption-box">{scenario.probeQuestion}</p>
              )}

              {phase === "VERDICT" && scenario.verdict === "reject" && (
                <>
                  <p className="caption-box">{scenario.finalReply}</p>
                  <div className="countdown-ring-wrap" aria-label={`Closing in ${countdown} seconds`}>
                    <svg className="countdown-ring-svg" viewBox="0 0 88 88" aria-hidden="true">
                      <circle className="countdown-ring-track" cx="44" cy="44" r={RING_RADIUS} />
                      <circle
                        className="countdown-ring-fill"
                        cx="44"
                        cy="44"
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
                    className="pill-btn pill-btn--coral pill-btn--sm"
                    onClick={() => {
                      setPhase("VERDICT");
                      setCountdown(10);
                      setCountdownRunning(true);
                    }}
                  >
                    <PhoneOffIcon size={14} />
                    Decline
                  </button>
                  <button type="button" className="pill-btn pill-btn--primary pill-btn--sm" onClick={advancePhase}>
                    <PhoneIcon size={14} />
                    Answer
                  </button>
                </>
              ) : phase !== "VERDICT" ? (
                <button type="button" className="pill-btn pill-btn--primary pill-btn--sm" onClick={advancePhase}>
                  Next step
                </button>
              ) : (
                <>
                  {scenario.verdict === "reject" && (
                    <button
                      type="button"
                      className="pill-btn pill-btn--mist-ghost pill-btn--sm"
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
                          <RefreshIcon size={13} /> Restart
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
                    className="pill-btn pill-btn--dark pill-btn--sm"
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
      )}

      {mode === "intent" && (
        <div>
          <div className="intent-task-row" role="group" aria-label="Choose active focus task">
            {INTENT_SCENARIOS.map((sc, idx) => (
              <button
                key={sc.id}
                type="button"
                className="text-tab"
                aria-pressed={intentIdx === idx}
                onClick={() => {
                  setIntentIdx(idx);
                  setTabIdx(sc.tabs.length - 1);
                }}
              >
                “{sc.task}”
              </button>
            ))}
          </div>

          <div className="intent-layout">
            <div className="intent-tab-list" role="group" aria-label="Inspect simulated browser tabs">
              {intentScenario.tabs.map((tab, idx) => (
                <button
                  key={tab.id}
                  type="button"
                  className="intent-tab-card"
                  aria-pressed={safeTabIdx === idx}
                  onClick={() => setTabIdx(idx)}
                >
                  <div className="intent-tab-meta">
                    <span className="intent-tab-host">
                      {tab.host}
                      {tab.channel ? ` · ${tab.channel}` : ""}
                    </span>
                    <span className="intent-tab-title">{tab.title}</span>
                  </div>
                  <span className={labelToneClass(tab.expected)}>{labelDisplay(tab.expected)}</span>
                </button>
              ))}
            </div>

            <div className="intent-inspector">
              <div className="bento-card" style={{ padding: 24 }}>
                <ActivityRibbon
                  data={ribbonData}
                  index={safeTabIdx}
                  onIndexChange={(idx) => setTabIdx(idx)}
                  color={colorForLabel(activeTab.expected)}
                  ariaLabel="Simulated drift percentage across task tabs"
                  height={92}
                  maxValue={100}
                  threshold={65}
                  invertDelta
                  unit={labelDisplay(activeTab.expected)}
                  subtitle={activeTab.host}
                  showGrid
                  showDelta={safeTabIdx > 0}
                  showRange
                  headerContent={<span>{activeTab.host}</span>}
                />
                <div className="ribbon-dwell-note">
                  {activeTab.pDrift >= 0.65
                    ? "Crosses 65% → starts 20s dwell timer before ringing."
                    : activeTab.expected === "unsure"
                      ? "Ambiguous title → stays silent."
                      : "Matches active task → zero interruption."}
                </div>
              </div>

              <div className="payload-box">
                <div className="caption-meta" style={{ marginBottom: 8 }}>
                  POST /api/classify — never sends URLs or page body
                </div>
                <pre>{payloadJson}</pre>
              </div>
            </div>
          </div>
        </div>
      )}

      {mode === "recap" && (
        <div style={{ display: "flex", flexDirection: "column", gap: 20 }}>
          <div className="lang-row" role="group" aria-label="Choose session recap tier">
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
              <div className="sum-orb-wrap" style={{ marginBottom: 8 }}>
                <svg className="sum-progress-ring" width={140} height={140} viewBox="0 0 140 140" aria-hidden="true">
                  <circle className="sum-ring-track" cx="70" cy="70" r={celRadius} strokeWidth="5" />
                  <circle
                    className="sum-ring-fill"
                    data-tone={preset.theme}
                    cx="70"
                    cy="70"
                    r={celRadius}
                    strokeWidth="5"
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

              <h3 className="display-card" style={{ color: "var(--ink)" }}>{preset.headline}</h3>
              <p style={{ margin: 0, fontSize: 15, color: "var(--ink-90)" }}>{preset.subtitle}</p>
              <button
                type="button"
                className="pill-btn pill-btn--ghost pill-btn--sm"
                style={{ marginTop: 6 }}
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
    </section>
  );
}
