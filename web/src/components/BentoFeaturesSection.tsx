import {
  useLayoutEffect,
  useRef,
  useState,
  type KeyboardEvent,
} from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { YouTubeIcon } from "./AppIcons";
import { ListeningWave } from "./ListeningWave";
import { ECHO_ORB_COLORS, SignalOrb } from "./SignalOrb";

gsap.registerPlugin(ScrollTrigger);

const INTENT_CASES = [
  {
    id: "tutorial",
    title: "useEffect Loop Explained",
    channel: "Web Dev Simplified",
    score: 14,
    tone: "aqua" as const,
    badge: "Stays open",
    reason: "Below 0.65 trigger · fits active task",
  },
  {
    id: "detour",
    title: "GTA 6 Insane Edit 4K",
    channel: "EditZone",
    score: 91,
    tone: "coral" as const,
    badge: "20 s dwell → Call",
    reason: "Above 0.65 trigger · unrelated detour",
  },
] as const;

const VOICE_MODES = [
  {
    id: "clone",
    step: "01 / 03 · CLONE",
    label: "Clone",
    tone: "sky" as const,
    orbState: "speaking" as const,
    quote: "Your own voice, three hours ahead.",
    sub: "Recorded once with explicit consent and deletable anytime.",
    meta: "24 kHz mono WAV · Instant Voice Cloning",
  },
  {
    id: "bulbul",
    step: "02 / 03 · BULBUL V3",
    label: "Bulbul v3",
    tone: "aqua" as const,
    orbState: "listening" as const,
    quote: "“Give me a concrete reason, or let's close this.”",
    sub: "Skip the mic with 8 natural voices — plus automatic fallback.",
    meta: "bulbul:v3 · Shubh, Priya, Rahul & 5 more",
  },
  {
    id: "modes",
    step: "03 / 03 · 12 MODES",
    label: "12 Modes",
    tone: "sky" as const,
    orbState: "listening" as const,
    quote: "“अरे फिर से मैं... honestly बताओ, इसका task से क्या connection है?”",
    sub: "Transcribes spoken excuses in code-mix mode across India.",
    meta: "saaras:v4 · en-IN · Hinglish · 10 Indic languages",
  },
] as const;

const VERDICT_OUTCOMES = [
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
    unit: "close countdown / reminder",
    tone: "coral" as const,
    excuse: "“Just watching one short video to reset.”",
    reply: "You already tried that excuse earlier. Time to step back to your task.",
    meta: "repeatedReject ≥ 0.70 · 2/2",
  },
] as const;

export function BentoFeaturesSection() {
  const [voiceIndex, setVoiceIndex] = useState(0);
  const [activeVerdictId, setActiveVerdictId] = useState<string>("reject");
  const sectionRef = useRef<HTMLElement | null>(null);
  const voiceTabRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const aquaScoreRef = useRef<HTMLSpanElement | null>(null);
  const coralScoreRef = useRef<HTMLSpanElement | null>(null);

  const activeVoice = VOICE_MODES[voiceIndex] ?? VOICE_MODES[0];

  useLayoutEffect(() => {
    const section = sectionRef.current;
    if (!section) return;

    const mm = gsap.matchMedia();

    mm.add("(prefers-reduced-motion: no-preference)", () => {
      const ctx = gsap.context(() => {
        const intro = gsap.timeline({
          defaults: { ease: "power3.out" },
          scrollTrigger: {
            trigger: section,
            start: "top 82%",
            once: true,
          },
        });

        intro
          .from(".bf-line", {
            yPercent: 112,
            opacity: 0,
            duration: 0.85,
          })
          .from(
            ".bf-lead",
            {
              y: 18,
              opacity: 0,
              duration: 0.65,
            },
            "-=0.48"
          )
          .from(
            ".bf-card",
            {
              y: 28,
              opacity: 0,
              duration: 0.72,
              stagger: 0.1,
            },
            "-=0.38"
          );

        const barsIntro = gsap.timeline({
          defaults: { ease: "power3.out" },
          scrollTrigger: {
            trigger: ".bf-meter-list",
            start: "top 88%",
            once: true,
          },
        });

        barsIntro
          .from(".bf-meter-fill--aqua", {
            scaleX: 0,
            transformOrigin: "left center",
            duration: 0.85,
          })
          .from(
            ".bf-meter-fill--coral",
            {
              scaleX: 0,
              transformOrigin: "left center",
              duration: 1.05,
            },
            "-=0.72"
          );

        const scoreProxy = { aqua: 0, coral: 0 };
        barsIntro.to(
          scoreProxy,
          {
            aqua: 14,
            coral: 91,
            duration: 1.05,
            ease: "power2.out",
            onUpdate: () => {
              if (aquaScoreRef.current) {
                aquaScoreRef.current.textContent = `${Math.round(scoreProxy.aqua)}%`;
              }
              if (coralScoreRef.current) {
                coralScoreRef.current.textContent = `${Math.round(scoreProxy.coral)}%`;
              }
            },
          },
          "<"
        );
      }, section);

      return () => ctx.revert();
    });

    return () => mm.revert();
  }, []);

  const handleVoiceKeyDown = (event: KeyboardEvent<HTMLButtonElement>, index: number) => {
    const count = VOICE_MODES.length;
    let nextIndex = -1;

    if (event.key === "ArrowRight") {
      nextIndex = (index + 1) % count;
    } else if (event.key === "ArrowLeft") {
      nextIndex = (index - 1 + count) % count;
    } else if (event.key === "Home") {
      nextIndex = 0;
    } else if (event.key === "End") {
      nextIndex = count - 1;
    } else if (event.key === "Enter" || event.key === " ") {
      event.preventDefault();
      setVoiceIndex(index);
      return;
    }

    if (nextIndex >= 0) {
      event.preventDefault();
      setVoiceIndex(nextIndex);
      voiceTabRefs.current[nextIndex]?.focus();
    }
  };

  return (
    <section
      ref={sectionRef}
      id="features"
      className="container bf-section"
      aria-labelledby="features-heading"
    >
      <div className="section-header-center bf-header">
        <h2 id="features-heading" className="display-lg">
          <span className="echo-line-mask">
            <span className="bf-line echo-line">Built to think before it blocks.</span>
          </span>
        </h2>
        <p className="lead-copy bf-lead">
          Intent, voice, and verdict — working together before Echo ever interrupts.
        </p>
      </div>

      <div className="bf-grid">
        {/* 01 · Flagship full-width intent comparison bento */}
        <article className="bento-card bf-card bf-card--wide">
          <div className="bf-wide-grid">
            <div className="bf-copy">
              <span className="bf-eyebrow mono">01 · SARVAM PRISM</span>
              <h3 className="display-card">Same app. Two verdicts.</h3>
              <p className="body-copy bf-body">
                Scores app or tab context against your active task — tutorials stay open while detours trigger a call.
              </p>
              <div className="bf-eval-pills mono" aria-label="Chrome tab evaluation summary">
                <span className="bf-chip">41/42 Chrome tab eval</span>
                <span className="bf-chip">83 ms avg</span>
                <span className="bf-chip">0 false drifts</span>
              </div>
            </div>

            <div className="bf-inset bf-intent-stage" aria-label="YouTube tutorial vs gaming edit drift comparison">
              <div className="bf-context-bar">
                <YouTubeIcon size={34} />
                <div className="bf-context-text">
                  <span className="bf-context-host">youtube.com</span>
                  <span className="caption-meta">Task: “fix React login bug”</span>
                </div>
                <span className="bf-threshold-chip mono">trigger ≥ 0.65</span>
              </div>

              <div className="bf-meter-list">
                {INTENT_CASES.map((item) => (
                  <div
                    key={item.id}
                    className={`bf-meter-card bf-meter-card--${item.tone}`}
                  >
                    <div className="bf-meter-head">
                      <div className="bf-meter-meta">
                        <div className="bf-meter-title">{item.title}</div>
                        <div className="caption-meta">
                          {item.channel} · {item.reason}
                        </div>
                      </div>
                      <div className="bf-meter-right">
                        <span className={`bf-verdict-pill bf-verdict-pill--${item.tone}`}>
                          {item.badge}
                        </span>
                        <span
                          ref={item.tone === "aqua" ? aquaScoreRef : coralScoreRef}
                          className={`bf-meter-score tone-${item.tone} tabular`}
                        >
                          {item.score}%
                        </span>
                      </div>
                    </div>

                    <div className="bf-meter-track" aria-hidden="true">
                      <div
                        className={`bf-meter-fill bf-meter-fill--${item.tone}`}
                        style={{ width: `${item.score}%` }}
                      />
                      <span className="bf-meter-trigger" style={{ left: "65%" }} />
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </article>

        {/* 02 · Interactive voice cloning / Bulbul v3 / 12 language modes */}
        <article className="bento-card bf-card bf-card--voice">
          <div className="bf-card-head">
            <span className="bf-eyebrow mono">02 · VOICE CLONING &amp; SAARAS V4</span>
            <h3 className="display-card">Your own voice calls.</h3>
            <p className="body-copy bf-body">
              One consented recording, 8 Bulbul v3 fallback voices, and 12 Indian language modes.
            </p>
          </div>

          <div
            className="bf-voice-tabs"
            role="tablist"
            aria-label="Echo voice modes"
          >
            {VOICE_MODES.map((mode, idx) => {
              const isSelected = idx === voiceIndex;
              return (
                <button
                  key={mode.id}
                  ref={(el) => {
                    voiceTabRefs.current[idx] = el;
                  }}
                  id={`bf-voice-tab-${mode.id}`}
                  type="button"
                  role="tab"
                  className="bf-voice-tab"
                  aria-selected={isSelected}
                  aria-controls={`bf-voice-panel-${mode.id}`}
                  tabIndex={isSelected ? 0 : -1}
                  onClick={() => setVoiceIndex(idx)}
                  onFocus={() => setVoiceIndex(idx)}
                  onKeyDown={(event) => handleVoiceKeyDown(event, idx)}
                >
                  {mode.label}
                </button>
              );
            })}
          </div>

          <div
            id={`bf-voice-panel-${activeVoice.id}`}
            role="tabpanel"
            aria-labelledby={`bf-voice-tab-${activeVoice.id}`}
            className="bf-inset bf-voice-stage"
            data-tone={activeVoice.tone}
          >
            <div className="bf-voice-stage-top">
              <span className="bf-stage-step mono">{activeVoice.step}</span>
            </div>

            <div className="voice-stage-top">
              <div className="voice-orb-halo">
                <SignalOrb
                  state={activeVoice.orbState}
                  size={86}
                  color={
                    activeVoice.tone === "aqua"
                      ? ECHO_ORB_COLORS.accept.color
                      : ECHO_ORB_COLORS.speaking.color
                  }
                  highlight={
                    activeVoice.tone === "aqua"
                      ? ECHO_ORB_COLORS.accept.highlight
                      : ECHO_ORB_COLORS.speaking.highlight
                  }
                  ariaLabel={`Echo voice orb in ${activeVoice.label} mode`}
                />
              </div>
              <ListeningWave />
            </div>

            <div className="bf-voice-copy">
              <p className={`bf-voice-quote${activeVoice.id === "modes" ? " indic" : ""}`}>
                {activeVoice.quote}
              </p>
              <p className="bf-voice-sub">{activeVoice.sub}</p>
            </div>

            <div className="bf-stage-meta mono">{activeVoice.meta}</div>
          </div>
        </article>

        {/* 03 · All three verdicts visible & interactive */}
        <article className="bento-card bf-card bf-card--verdict">
          <div className="bf-card-head">
            <span className="bf-eyebrow mono">03 · SARVAM 105B &amp; MEMORY</span>
            <h3 className="display-card">Excuses have consequences.</h3>
            <p className="body-copy bf-body">
              Solid reasons earn breathing room. Reuse an excuse in the same session and Echo remembers.
            </p>
          </div>

          <div className="bf-verdict-list" role="group" aria-label="Verdict outcomes">
            {VERDICT_OUTCOMES.map((item) => {
              const isActive = activeVerdictId === item.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  className={`bf-verdict-row bf-verdict-row--${item.tone}${isActive ? " is-active" : ""}`}
                  aria-pressed={isActive}
                  onClick={() => setActiveVerdictId(item.id)}
                >
                  <span className="bf-verdict-accent" aria-hidden="true" />
                  <div className="bf-verdict-body">
                    <div className="bf-verdict-top">
                      <span className={`bf-verdict-label tone-${item.tone} mono`}>
                        {item.step}
                      </span>
                      <span className="bf-verdict-metric-wrap">
                        <strong className={`bf-verdict-metric tone-${item.tone} tabular`}>
                          {item.metric}
                        </strong>
                        <span className="bf-verdict-unit">{item.unit}</span>
                      </span>
                    </div>

                    <p className="bf-verdict-excuse">{item.excuse}</p>

                    {isActive && (
                      <div className="bf-verdict-detail">
                        <p className="bf-verdict-reply">{item.reply}</p>
                        <span className="bf-verdict-meta mono">{item.meta}</span>
                      </div>
                    )}
                  </div>
                </button>
              );
            })}
          </div>
        </article>
      </div>
    </section>
  );
}
