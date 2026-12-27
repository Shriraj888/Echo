import { useEffect, useRef, type CSSProperties } from "react";
import { YouTubeIcon } from "./AppIcons";
import { ListeningWave } from "./ListeningWave";
import { ECHO_ORB_COLORS, SignalOrb } from "./SignalOrb";

const VOICE_STACK = [
  {
    id: "clone",
    step: "01 / 03 · CLONE",
    label: "Clone",
    tone: "sky" as const,
    orbState: "speaking" as const,
    title: "Your own voice, three hours ahead.",
    sub: "Recorded once with explicit consent and deletable anytime.",
    meta: "24 kHz mono WAV · Instant Voice Cloning",
  },
  {
    id: "bulbul",
    step: "02 / 03 · BULBUL V3",
    label: "Bulbul v3",
    tone: "aqua" as const,
    orbState: "listening" as const,
    title: "“Give me a concrete reason, or let's close this.”",
    sub: "Skip the mic with 8 natural voices — plus automatic fallback.",
    meta: "bulbul:v3 · Shubh, Priya, Rahul & 5 more",
  },
  {
    id: "modes",
    step: "03 / 03 · 12 MODES",
    label: "12 Modes",
    tone: "sky" as const,
    orbState: "listening" as const,
    title: "“अरे फिर से मैं... honestly बताओ, इसका task से क्या connection है?”",
    sub: "Transcribes spoken excuses in code-mix mode across India.",
    meta: "saaras:v4 · en-IN · Hinglish · 10 Indic languages",
  },
];

const VERDICT_STACK = [
  {
    id: "accept",
    step: "SOLID",
    metric: "5 min",
    unit: "grace granted",
    tone: "aqua" as const,
    excuse: "“It shows the hook I'm debugging at 4:10.”",
    reply: "Specific and tied to your task. Five quiet minutes.",
    meta: "solidAccept ≥ 0.60",
  },
  {
    id: "probe",
    step: "BORDERLINE",
    metric: "1",
    unit: "follow-up probe",
    tone: "sky" as const,
    excuse: "“It's related, trust me.”",
    reply: "Which exact part of the login flow does this help fix?",
    meta: "Round 2 · 4/4 eval",
  },
  {
    id: "reject",
    step: "WEAK OR REPEATED",
    metric: "10 s",
    unit: "close countdown",
    tone: "coral" as const,
    excuse: "“Just watching one short video to reset.”",
    reply: "You already tried that excuse earlier. Closing this tab.",
    meta: "repeatedReject ≥ 0.70 · 2/2",
  },
];

function clamp01(n: number): number {
  return n < 0 ? 0 : n > 1 ? 1 : n;
}

function easeOutCubic(t: number): number {
  const k = 1 - clamp01(t);
  return 1 - k * k * k;
}

/** Reads scroll progress (0..1) inside a sticky track and writes compositor transform variables directly. */
function useStackScrollProgress(
  trackRef: React.RefObject<HTMLDivElement | null>,
  apply: (progress: number) => void
) {
  useEffect(() => {
    const track = trackRef.current;
    if (!track) return;

    const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    if (reduceMotion) {
      apply(1);
      return;
    }

    let rafId = 0;
    const update = () => {
      rafId = 0;
      const rect = track.getBoundingClientRect();
      const scrollable = Math.max(1, rect.height - window.innerHeight * 0.72);
      const passed = -rect.top + window.innerHeight * 0.14;
      apply(clamp01(passed / scrollable));
    };

    const onScroll = () => {
      if (!rafId) rafId = requestAnimationFrame(update);
    };

    update();
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onScroll, { passive: true });
    return () => {
      if (rafId) cancelAnimationFrame(rafId);
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", onScroll);
    };
  }, [trackRef, apply]);
}

export function BentoFeaturesSection() {
  const voiceTrackRef = useRef<HTMLDivElement | null>(null);
  const verdictTrackRef = useRef<HTMLDivElement | null>(null);
  const voiceStageRef = useRef<HTMLDivElement | null>(null);
  const verdictStageRef = useRef<HTMLDivElement | null>(null);

  const applyVoiceProgress = useRef((p: number) => {
    const el = voiceStageRef.current;
    if (!el) return;
    // Card 1 enters from left (0..0.28), Card 2 overlaps (0.28..0.62), Card 3 overlaps (0.62..0.94)
    const e1 = easeOutCubic(p / 0.28);
    const e2 = easeOutCubic((p - 0.28) / 0.34);
    const e3 = easeOutCubic((p - 0.62) / 0.32);

    el.style.setProperty("--c1-x", `${((1 - e1) * -84).toFixed(2)}px`);
    el.style.setProperty("--c1-o", e1.toFixed(3));
    el.style.setProperty("--c1-s", (1 - e2 * 0.045 - e3 * 0.035).toFixed(3));

    el.style.setProperty("--c2-y", `${((1 - e2) * 112).toFixed(2)}%`);
    el.style.setProperty("--c2-o", clamp01(e2 * 2.2).toFixed(3));
    el.style.setProperty("--c2-s", (1 - e3 * 0.04).toFixed(3));

    el.style.setProperty("--c3-y", `${((1 - e3) * 116).toFixed(2)}%`);
    el.style.setProperty("--c3-o", clamp01(e3 * 2.2).toFixed(3));

    const activeIdx = e3 > 0.35 ? 2 : e2 > 0.35 ? 1 : 0;
    el.dataset.active = String(activeIdx);
  }).current;

  const applyVerdictProgress = useRef((p: number) => {
    const el = verdictStageRef.current;
    if (!el) return;
    // Verdict cards slide in from right sequentially and overlap neatly
    const e1 = easeOutCubic(p / 0.3);
    const e2 = easeOutCubic((p - 0.3) / 0.34);
    const e3 = easeOutCubic((p - 0.62) / 0.32);

    el.style.setProperty("--v1-x", `${((1 - e1) * 96).toFixed(2)}px`);
    el.style.setProperty("--v1-o", e1.toFixed(3));
    el.style.setProperty("--v1-s", (1 - e2 * 0.045 - e3 * 0.035).toFixed(3));

    el.style.setProperty("--v2-x", `${((1 - e2) * 110).toFixed(2)}%`);
    el.style.setProperty("--v2-o", clamp01(e2 * 2.2).toFixed(3));
    el.style.setProperty("--v2-s", (1 - e3 * 0.04).toFixed(3));

    el.style.setProperty("--v3-x", `${((1 - e3) * 112).toFixed(2)}%`);
    el.style.setProperty("--v3-o", clamp01(e3 * 2.2).toFixed(3));

    const activeIdx = e3 > 0.35 ? 2 : e2 > 0.35 ? 1 : 0;
    el.dataset.active = String(activeIdx);
  }).current;

  useStackScrollProgress(voiceTrackRef, applyVoiceProgress);
  useStackScrollProgress(verdictTrackRef, applyVerdictProgress);

  return (
    <section id="features" className="container features-scroll-section" aria-labelledby="features-heading">
      <div className="section-header-center reveal-on-scroll">
        <h2 id="features-heading" className="display-lg">
          Built to think before it blocks.
        </h2>
        <p className="lead-copy">
          Scroll through Echo&apos;s three systems — intent, voice, and verdict.
        </p>
      </div>

      <div className="editorial-features">
        {/* 01 · YouTube card glides in from RIGHT on scroll */}
        <article className="editorial-row">
          <div className="editorial-copy reveal-on-scroll">
            <span className="editorial-num mono">01 · SARVAM PRISM</span>
            <h3 className="display-card">Same app. Two verdicts.</h3>
            <p className="body-copy">
              Reads host, title, and YouTube channel against your active task — tutorials stay open while detours trigger a call.
            </p>
            <div className="editorial-meta mono">
              41/42 eval tabs · 83 ms avg · 0 false drifts
            </div>
          </div>

          <div
            className="scroll-card scroll-slide-right intent-card"
            aria-label="YouTube tutorial vs gaming edit drift comparison"
          >
            <div className="intent-meter-header">
              <YouTubeIcon size={42} />
              <div>
                <div className="intent-meter-domain">youtube.com</div>
                <div className="caption-meta">Task: “fix React login bug”</div>
              </div>
            </div>

            <div className="intent-meter-list">
              <div className="intent-meter-item">
                <div className="intent-meter-top">
                  <div>
                    <div className="intent-meter-title">useEffect Loop Explained</div>
                    <div className="caption-meta">Web Dev Simplified · Passes</div>
                  </div>
                  <span className="intent-meter-score tone-aqua tabular">14%</span>
                </div>
                <div className="intent-meter-track">
                  <div className="intent-meter-fill intent-meter-fill--aqua" style={{ width: "14%" }} />
                </div>
              </div>

              <div className="intent-meter-item">
                <div className="intent-meter-top">
                  <div>
                    <div className="intent-meter-title">GTA 6 Insane Edit 4K</div>
                    <div className="caption-meta">EditZone · Triggers call</div>
                  </div>
                  <span className="intent-meter-score tone-coral tabular">91%</span>
                </div>
                <div className="intent-meter-track">
                  <div className="intent-meter-fill intent-meter-fill--coral" style={{ width: "91%" }} />
                </div>
              </div>
            </div>
          </div>
        </article>

        {/* 02 · Clone from LEFT → overlapped by Bulbul v3 → overlapped by 12 Modes */}
        <div ref={voiceTrackRef} className="stack-scroll-track">
          <article ref={voiceStageRef} className="stack-sticky-row stack-sticky-row--voice" data-active="0">
            <div className="stack-deck stack-deck--voice" aria-label="Voice cloning, Bulbul v3, and 12 language modes">
              {VOICE_STACK.map((card, idx) => (
                <div
                  key={card.id}
                  className={`scroll-card stack-card stack-card--voice-${idx + 1}`}
                  data-tone={card.tone}
                  style={{ zIndex: idx + 1 } as CSSProperties}
                >
                  <div className="stack-card-top">
                    <span className="caption-meta mono stack-step">{card.step}</span>
                  </div>

                  <div className="voice-stage-top">
                    <div className="voice-orb-halo">
                      <SignalOrb
                        state={card.orbState}
                        size={92}
                        color={card.tone === "aqua" ? ECHO_ORB_COLORS.accept.color : ECHO_ORB_COLORS.speaking.color}
                        highlight={card.tone === "aqua" ? ECHO_ORB_COLORS.accept.highlight : ECHO_ORB_COLORS.speaking.highlight}
                        ariaLabel={`Echo voice orb in ${card.label} mode`}
                      />
                    </div>
                    <ListeningWave />
                  </div>

                  <div className="verdict-dialogue">
                    <p className={`verdict-excuse${card.id === "modes" ? " indic" : ""}`}>{card.title}</p>
                    <p className="verdict-reply">{card.sub}</p>
                  </div>

                  <div className="verdict-meta mono">{card.meta}</div>
                </div>
              ))}
            </div>

            <div className="editorial-copy">
              <span className="editorial-num mono">02 · VOICE CLONING &amp; SAARAS V4</span>
              <h3 className="display-card">Your own voice calls.</h3>
              <p className="body-copy">
                Clone yourself from one consented clip — or pick from 8 Bulbul v3 voices across 10 Indian languages, English, and Hinglish.
              </p>
              <div className="stack-progress-labels" aria-hidden="true">
                {VOICE_STACK.map((card, idx) => (
                  <span key={card.id} className={`stack-progress-label stack-progress-label--${idx}`}>
                    {card.label}
                  </span>
                ))}
              </div>
            </div>
          </article>
        </div>

        {/* 03 · Verdict cards glide in from RIGHT on scroll and overlap */}
        <div ref={verdictTrackRef} className="stack-scroll-track">
          <article ref={verdictStageRef} className="stack-sticky-row" data-active="0">
            <div className="editorial-copy">
              <span className="editorial-num mono">03 · SARVAM 105B &amp; MEMORY</span>
              <h3 className="display-card">Excuses have consequences.</h3>
              <p className="body-copy">
                Solid reasons earn breathing room. Reuse an excuse in the same session and Echo remembers.
              </p>
              <div className="stack-progress-labels" aria-hidden="true">
                {VERDICT_STACK.map((card, idx) => (
                  <span key={card.id} className={`stack-progress-label stack-progress-label--${idx}`}>
                    {card.step}
                  </span>
                ))}
              </div>
            </div>

            <div className="stack-deck stack-deck--verdict" aria-label="Scroll verdict outcomes">
              {VERDICT_STACK.map((card, idx) => (
                <div
                  key={card.id}
                  className={`scroll-card stack-card stack-card--verdict-${idx + 1}`}
                  data-tone={card.tone}
                  style={{ zIndex: idx + 1 } as CSSProperties}
                >
                  <div className="stack-card-top">
                    <span className="caption-meta mono stack-step">{card.step}</span>
                  </div>

                  <div className="verdict-big-row">
                    <span className={`verdict-big tone-${card.tone} tabular`}>{card.metric}</span>
                    <span className="verdict-unit">{card.unit}</span>
                  </div>

                  <div className="verdict-dialogue">
                    <p className="verdict-excuse">{card.excuse}</p>
                    <p className="verdict-reply">{card.reply}</p>
                  </div>

                  <div className="verdict-meta mono">{card.meta}</div>
                </div>
              ))}
            </div>
          </article>
        </div>
      </div>
    </section>
  );
}
