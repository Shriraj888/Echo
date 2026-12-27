import { useState } from "react";
import { AlibiMark, ArrowRightIcon, PhoneIcon } from "./Icons";
import { ALIBI_ORB_COLORS, SignalOrb, type SignalOrbPhase } from "./SignalOrb";

type HeroPreviewState = {
  id: string;
  label: string;
  tone: "sky" | "sea" | "coral";
  statusText: string;
  statusTone: "tone-sky" | "tone-aqua" | "tone-coral";
  orbState: SignalOrbPhase;
  orbColors: { color: string; highlight: string };
  frameAccent: "sky" | "aqua" | "coral";
  timer?: string;
  host: string;
  caption: string;
  dockLeft: string;
  dockRight: string;
  pulsing?: boolean;
};

const HERO_STATES: HeroPreviewState[] = [
  {
    id: "watching",
    label: "Watching",
    tone: "sky",
    statusText: "Watching",
    statusTone: "tone-sky",
    orbState: "idle",
    orbColors: ALIBI_ORB_COLORS.default,
    frameAccent: "sky",
    timer: "24:18",
    host: "react.dev · on task",
    caption: "Official docs match your task.",
    dockLeft: "en-IN · Bulbul v3",
    dockRight: "Break ready",
    pulsing: true,
  },
  {
    id: "ringing",
    label: "Ringing",
    tone: "sky",
    statusText: "Incoming call",
    statusTone: "tone-sky",
    orbState: "listening",
    orbColors: ALIBI_ORB_COLORS.listening,
    frameAccent: "sky",
    host: "youtube.com · drifting",
    caption: "You (3 Hours From Now) is calling about GTA 6 Insane Edit.",
    dockLeft: "Decline",
    dockRight: "Answer →",
    pulsing: true,
  },
  {
    id: "listening",
    label: "Listening",
    tone: "sky",
    statusText: "Listening",
    statusTone: "tone-sky",
    orbState: "listening",
    orbColors: ALIBI_ORB_COLORS.listening,
    frameAccent: "sky",
    host: "saaras:v4 · codemix",
    caption: "Explain your reason in 11 Indian languages or Hinglish.",
    dockLeft: "Type fallback",
    dockRight: "Round 1 of 2",
    pulsing: true,
  },
  {
    id: "accept",
    label: "Accept",
    tone: "sea",
    statusText: "5 min granted",
    statusTone: "tone-aqua",
    orbState: "speaking",
    orbColors: ALIBI_ORB_COLORS.accept,
    frameAccent: "aqua",
    host: "youtube.com · grace",
    caption: "Specific reason tied to your task. Five minutes granted.",
    dockLeft: "Grace active",
    dockRight: "5:00 left",
  },
  {
    id: "reject",
    label: "Reject",
    tone: "coral",
    statusText: "Closing tab",
    statusTone: "tone-coral",
    orbState: "idle",
    orbColors: ALIBI_ORB_COLORS.reject,
    frameAccent: "coral",
    timer: "0:10",
    host: "instagram.com · weak",
    caption: "Weak excuse. Closing this tab in 10 seconds.",
    dockLeft: "Countdown",
    dockRight: "Cancel",
  },
];

export function HeroSection() {
  const [selectedId, setSelectedId] = useState<string>("ringing");
  const current = HERO_STATES.find((s) => s.id === selectedId) ?? HERO_STATES[1]!;

  return (
    <section id="top" data-slide="" className="hero">
      <div
        className="slide-glow slide-glow--sky"
        data-parallax-bg="78"
        style={{ top: "10%", right: "-8%" }}
        aria-hidden="true"
      />
      <div
        className="slide-glow slide-glow--aqua"
        data-parallax-bg="-54"
        style={{ bottom: "6%", left: "-10%" }}
        aria-hidden="true"
      />
      <div className="container slide-content">
        <div className="hero-grid">
          <div className="hero-copy">
            <p className="hero-kicker" data-hero-enter="">Sarvam AI Year-End Hackathon · Resolution 05</p>

            <h1 className="hero-title" data-hero-enter="">
              Your own voice, <span className="hero-accent">calling you</span> back.
            </h1>

            <p className="hero-pitch" data-hero-enter="">Blockers judge websites. Echo judges excuses.</p>

            <p className="hero-desc" data-hero-enter="">
              When a tab drifts from your task, Echo rings you in your cloned voice, hears your
              reason out loud, and closes weak detours after a 10s countdown.
            </p>

            <div className="hero-actions" data-hero-enter="">
              <a href="#call-sim" className="btn btn-primary btn-pill">
                <PhoneIcon size={15} />
                Try Call Simulator
              </a>
              <a href="#quick-start" className="btn btn-ghost-wash btn-pill">
                Run Locally
                <ArrowRightIcon size={15} />
              </a>
            </div>

            <p className="hero-meta-line" data-hero-enter="">
              Chrome MV3 · 5 Sarvam AI models · 11 Indian languages + Hinglish · Zero audio stored
            </p>
          </div>

          <div data-parallax-fg="-34">
            <div className="hero-device-wrap" data-hero-device="">
              <div className="hero-device" data-tone={current.tone} aria-live="polite">
                <div className="hero-device-top">
                  <span className="brand-row">
                    <span className="brand-mark" style={{ width: 26, height: 26 }}>
                      <AlibiMark size={26} />
                    </span>
                    <span className="brand-word" style={{ fontSize: 15 }}>Echo</span>
                  </span>
                  <span className={`tone-text ${current.statusTone}`}>
                    {current.pulsing && <span className="live-dot live-dot-pulse" aria-hidden="true" />}
                    {current.statusText}
                  </span>
                </div>

                <div className="hero-device-stage">
                  <div className="hero-device-orb">
                    {current.id === "ringing" && (
                      <>
                        <div className="orb-ring orb-ring-pulse" aria-hidden="true" />
                        <div className="orb-ring orb-ring-delayed orb-ring-pulse-delayed" aria-hidden="true" />
                      </>
                    )}
                    <div className="orb-frame-ring" data-accent={current.frameAccent} aria-hidden="true" />
                    <SignalOrb
                      state={current.orbState}
                      size={122}
                      color={current.orbColors.color}
                      highlight={current.orbColors.highlight}
                      ariaLabel={`Echo preview orb in ${current.label} state`}
                    />
                  </div>

                  {current.timer && <div className="hero-device-timer">{current.timer}</div>}
                  <span className="hero-device-host">{current.host}</span>
                  <p className="hero-device-caption">{current.caption}</p>
                </div>

                <div className="hero-device-dock">
                  <span>{current.dockLeft}</span>
                  <span>{current.dockRight}</span>
                </div>
              </div>

              <div className="text-tab-row" role="group" aria-label="Preview Echo extension states">
                {HERO_STATES.map((state) => (
                  <button
                    key={state.id}
                    type="button"
                    className="text-tab"
                    aria-pressed={selectedId === state.id}
                    onClick={() => setSelectedId(state.id)}
                  >
                    {state.label}
                  </button>
                ))}
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
