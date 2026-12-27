import { useState } from "react";
import { HERO_LINKS } from "../data/echoData";
import { ArrowRightIcon, EchoMark, PhoneIcon } from "./Icons";
import { ECHO_ORB_COLORS, SignalOrb, type SignalOrbPhase } from "./SignalOrb";

type HeroPreviewState = {
  id: string;
  label: string;
  tone: "sky" | "sea" | "coral";
  statusText: string;
  statusTone: "tone-sky" | "tone-aqua" | "tone-coral";
  orbState: SignalOrbPhase;
  orbColors: { color: string; highlight: string };
  frameAccent: "sky" | "aqua" | "coral";
  host: string;
  caption: string;
  dockLeft: string;
  dockRight: string;
  driftPct: number;
  driftColor: string;
  sessionLeft: string;
};

const HERO_STATES: HeroPreviewState[] = [
  {
    id: "watching",
    label: "Watching",
    tone: "sky",
    statusText: "On task",
    statusTone: "tone-aqua",
    orbState: "idle",
    orbColors: ECHO_ORB_COLORS.default,
    frameAccent: "aqua",
    host: "react.dev · docs",
    caption: "Matches “fix React login bug”. Zero interruption.",
    dockLeft: "Bulbul v3 · en-IN",
    dockRight: "Break ready",
    driftPct: 8,
    driftColor: "var(--mocha)",
    sessionLeft: "24:18",
  },
  {
    id: "ringing",
    label: "Ringing",
    tone: "sky",
    statusText: "Incoming call",
    statusTone: "tone-sky",
    orbState: "listening",
    orbColors: ECHO_ORB_COLORS.listening,
    frameAccent: "sky",
    host: "youtube.com · drifting",
    caption: "You (3 Hours From Now) is calling about GTA 6 Insane Edit.",
    dockLeft: "Decline",
    dockRight: "Answer →",
    driftPct: 91,
    driftColor: "var(--coral)",
    sessionLeft: "18:42",
  },
  {
    id: "accept",
    label: "Accept",
    tone: "sea",
    statusText: "5 min grace",
    statusTone: "tone-aqua",
    orbState: "speaking",
    orbColors: ECHO_ORB_COLORS.accept,
    frameAccent: "aqua",
    host: "youtube.com · tutorial",
    caption: "Specific reason tied to your task. Five minutes granted.",
    dockLeft: "Grace active",
    dockRight: "5:00 left",
    driftPct: 14,
    driftColor: "var(--mocha)",
    sessionLeft: "17:55",
  },
  {
    id: "reject",
    label: "Reject",
    tone: "coral",
    statusText: "Closing in 10s",
    statusTone: "tone-coral",
    orbState: "idle",
    orbColors: ECHO_ORB_COLORS.reject,
    frameAccent: "coral",
    host: "instagram.com · weak",
    caption: "Weak excuse rejected. Closing this tab in 10 seconds.",
    dockLeft: "Countdown",
    dockRight: "Cancel",
    driftPct: 94,
    driftColor: "var(--coral)",
    sessionLeft: "12:04",
  },
];

export function HeroSection() {
  const [selectedId, setSelectedId] = useState<string>("ringing");
  const current = HERO_STATES.find((s) => s.id === selectedId) ?? HERO_STATES[1]!;

  return (
    <section id="top" className="hero-wrap">
      <div className="hero-field">
        <div className="hero-inner">
          <h1 className="display-hero">
            Your own voice,
            <br />
            calling you back.
          </h1>

          <p className="hero-lead">
            Blockers judge websites. Echo judges excuses — calling you in your cloned voice when tabs drift off task.
          </p>

          <div className="hero-actions">
            <a href="#playground" className="pill-btn pill-btn--primary pill-btn--lg">
              <PhoneIcon size={16} />
              Try live call
            </a>
            <a
              href={HERO_LINKS.demoVideo}
              target="_blank"
              rel="noreferrer"
              className="pill-btn pill-btn--ghost pill-btn--lg"
            >
              Watch demo
              <ArrowRightIcon size={15} />
            </a>
          </div>

          <div className="hero-proof-strip" aria-label="Key capabilities">
            <span className="hero-proof-item">Chrome MV3</span>
            <span className="hero-proof-item">5 Sarvam AI models</span>
            <span className="hero-proof-item">12 language modes</span>
            <span className="hero-proof-item">Zero audio stored</span>
          </div>
        </div>

        <div className="hero-stage">
          <div className="hero-devices">
            <aside className="hero-metric-card" aria-hidden="true">
              <span className="mini-card-label">Prism drift score</span>
              <span className="mini-card-val">{current.driftPct}%</span>
              <div className="mini-bar-track">
                <div
                  className="mini-bar-fill"
                  style={{ width: `${current.driftPct}%`, backgroundColor: current.driftColor }}
                />
              </div>
              <span className="caption-meta">Trigger at 65% · 20s dwell</span>
            </aside>

            <div className="hero-call-device" data-tone={current.tone} aria-live="polite">
              <div className="hero-device-top">
                <span className="brand-row">
                  <EchoMark size={22} />
                  <span className="brand-word" style={{ fontSize: 15 }}>Echo</span>
                </span>
                <span className={`tone-text ${current.statusTone}`}>
                  {current.statusText}
                </span>
              </div>

              <div className="hero-orb-slot">
                {current.id === "ringing" && (
                  <>
                    <div className="orb-ring orb-ring-pulse" aria-hidden="true" />
                    <div className="orb-ring orb-ring-delayed orb-ring-pulse-delayed" aria-hidden="true" />
                  </>
                )}
                <div className="orb-frame-ring" data-accent={current.frameAccent} aria-hidden="true" />
                <SignalOrb
                  state={current.orbState}
                  size={104}
                  color={current.orbColors.color}
                  highlight={current.orbColors.highlight}
                  ariaLabel={`Echo orb preview in ${current.label} state`}
                />
              </div>

              <div style={{ display: "flex", flexDirection: "column", gap: 6 }}>
                <span className="hero-device-host">{current.host}</span>
                <p className="hero-device-caption">{current.caption}</p>
              </div>

              <div className="hero-device-dock">
                <span>{current.dockLeft}</span>
                <span>{current.dockRight}</span>
              </div>
            </div>

            <aside className="hero-watch-card" aria-hidden="true">
              <span className="mini-card-label">Active session</span>
              <span className="mini-card-val">{current.sessionLeft}</span>
              <span style={{ fontSize: 13, color: "var(--ink-90)" }}>fix React login bug</span>
              <span className="caption-meta">saaras:v4 · codemix ready</span>
            </aside>
          </div>

          <div className="hero-state-tabs" role="group" aria-label="Preview Echo call states">
            {HERO_STATES.map((state) => (
              <button
                key={state.id}
                type="button"
                className="hero-state-btn"
                aria-pressed={selectedId === state.id}
                onClick={() => setSelectedId(state.id)}
              >
                {state.label}
              </button>
            ))}
          </div>
        </div>
      </div>
    </section>
  );
}
