import {
  useCallback,
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
  type KeyboardEvent,
} from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { useDlParallax } from "../hooks/useDlParallax";
import { YouTubeIcon } from "./AppIcons";
import { GlobeIcon, MicIcon, PlayIcon, ShieldIcon, SparkIcon } from "./Icons";
import { ListeningWave } from "./ListeningWave";
import { ECHO_ORB_COLORS, SignalOrb } from "./SignalOrb";

gsap.registerPlugin(ScrollTrigger);

type PillarId = "intent" | "voice" | "verdict";

type PillarInfo = {
  id: PillarId;
  tabLabel: string;
  headline: string;
  modelBadge: string;
  ctaLabel: string;
  ctaHref: string;
  metaLine: string;
  metaLinkLabel?: string;
  metaLinkHref?: string;
  secondaryLabel: string;
  cardHeading: string;
  cardBadge: string;
  cardDesc: string;
  specs: ReadonlyArray<{ label: string; value: string }>;
};

const PILLARS: readonly PillarInfo[] = [
  {
    id: "intent",
    tabLabel: "Intent",
    headline: "Same app. Two verdicts.",
    modelBadge: "sarvam-prism",
    ctaLabel: "Watch Echo call",
    ctaHref: "#demo",
    metaLine: "41/42 Stage-1 eval (2026-12-27) · 83 ms avg · 0 false drifts",
    metaLinkLabel: "Read eval notes",
    metaLinkHref: "#tech",
    secondaryLabel: "Jump to scoring breakdown ↓",
    cardHeading: "Sarvam Prism",
    cardBadge: "Intent scoring",
    cardDesc:
      "Scores app or tab context against your active task — tutorials stay open while detours trigger a call.",
    specs: [
      { label: "Watches", value: "Task, host, title, YouTube channel & compact DOM snippet" },
      { label: "Trigger", value: "pDrift ≥ 0.65 (Stage-2 Token Factory verifies borderline tabs)" },
      { label: "Eval", value: "41/42 Stage-1 eval (2026-12-27) · 83 ms avg · 0 false drifts" },
      { label: "Privacy", value: "Bounded ≤360-char excerpt — never full DOM, URLs, or forms" },
    ],
  },
  {
    id: "voice",
    tabLabel: "Voice",
    headline: "Your own voice calls.",
    modelBadge: "Clone + Saaras v4",
    ctaLabel: "Explore 12 languages",
    ctaHref: "#voices",
    metaLine: "24 kHz mono WAV · 8 Bulbul v3 voices · saaras:v4 code-mix",
    secondaryLabel: "Jump to voice preview ↓",
    cardHeading: "Voice & Language",
    cardBadge: "Consent-first",
    cardDesc:
      "One consented recording, 8 Bulbul v3 fallback voices, and 12 Indian language modes.",
    specs: [
      { label: "Clone", value: "24 kHz mono WAV · Instant Voice Cloning" },
      { label: "Fallback", value: "bulbul:v3 · Shubh, Priya, Rahul & 5 more" },
      { label: "Transcribe", value: "saaras:v4 · en-IN, Hinglish & 10 Indic languages" },
      { label: "Privacy", value: "Consented once, deletable anytime, in-memory only" },
    ],
  },
  {
    id: "verdict",
    tabLabel: "Verdict",
    headline: "Excuses have consequences.",
    modelBadge: "Sarvam 105B + Memory",
    ctaLabel: "Inspect eval thresholds",
    ctaHref: "#tech",
    metaLine: "solidAccept ≥ 0.60 · repeatedReject ≥ 0.70 · 4/4 round-2",
    secondaryLabel: "Jump to verdict rules ↓",
    cardHeading: "Verdict & Memory",
    cardBadge: "Session-aware",
    cardDesc:
      "Solid reasons earn breathing room. Reuse an excuse in the same session and Echo remembers.",
    specs: [
      { label: "Solid", value: "solidAccept ≥ 0.60 grants 5 min quiet grace" },
      { label: "Borderline", value: "One follow-up probe · Round 2 (4/4 eval)" },
      { label: "Repeated", value: "repeatedReject ≥ 0.70 · 2/2 repeats caught" },
      { label: "Safety", value: "Max 4 calls/session · API errors fail open" },
    ],
  },
] as const;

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

function PillarIcon({ id, size = 17 }: { id: PillarId; size?: number }) {
  if (id === "intent") return <SparkIcon size={size} />;
  if (id === "voice") return <MicIcon size={size} />;
  return <ShieldIcon size={size} />;
}

function PillarCtaIcon({ id }: { id: PillarId }) {
  if (id === "intent") return <PlayIcon size={14} />;
  if (id === "voice") return <GlobeIcon size={16} />;
  return <ShieldIcon size={16} />;
}

export function BentoFeaturesSection() {
  const [selectedId, setSelectedId] = useState<PillarId>("intent");
  const [voiceIndex, setVoiceIndex] = useState(0);
  const [activeVerdictId, setActiveVerdictId] = useState<string>("reject");
  const [indicator, setIndicator] = useState<{ left: number; width: number }>({
    left: 0,
    width: 0,
  });

  const sectionRef = useRef<HTMLElement | null>(null);
  const canvasRef = useRef<HTMLDivElement | null>(null);
  const tabListRef = useRef<HTMLDivElement | null>(null);
  const tabRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const voiceTabRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const aquaScoreRef = useRef<HTMLSpanElement | null>(null);
  const coralScoreRef = useRef<HTMLSpanElement | null>(null);
  const didMountRef = useRef(false);

  useDlParallax(sectionRef, canvasRef);

  const selectedIndex = Math.max(
    0,
    PILLARS.findIndex((p) => p.id === selectedId)
  );
  const selectedPillar = PILLARS[selectedIndex] ?? PILLARS[0];
  const activeVoice = VOICE_MODES[voiceIndex] ?? VOICE_MODES[0];

  const measureIndicator = useCallback(() => {
    const activeEl = tabRefs.current[selectedIndex];
    const listEl = tabListRef.current;
    if (!activeEl || !listEl) return;
    setIndicator({
      left: activeEl.offsetLeft,
      width: activeEl.offsetWidth,
    });
  }, [selectedIndex]);

  useLayoutEffect(() => {
    measureIndicator();
  }, [measureIndicator]);

  useEffect(() => {
    const listEl = tabListRef.current;
    if (!listEl) return;

    const ro = new ResizeObserver(() => measureIndicator());
    ro.observe(listEl);
    tabRefs.current.forEach((btn) => {
      if (btn) ro.observe(btn);
    });
    window.addEventListener("resize", measureIndicator);

    return () => {
      ro.disconnect();
      window.removeEventListener("resize", measureIndicator);
    };
  }, [measureIndicator]);

  useEffect(() => {
    if (!didMountRef.current) {
      didMountRef.current = true;
      return;
    }
    const rafId = requestAnimationFrame(() => {
      ScrollTrigger.refresh();
    });
    return () => cancelAnimationFrame(rafId);
  }, [selectedId]);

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
          .from(".dl-title", { y: 26, opacity: 0, duration: 0.78 })
          .from(".dl-subtitle", { y: 14, opacity: 0, duration: 0.6 }, "-=0.52")
          .from(".dl-tabs-wrap", { y: 14, opacity: 0, duration: 0.56 }, "-=0.45")
          .from(".dl-showcase", { y: 20, opacity: 0, duration: 0.64 }, "-=0.42")
          .from(".dl-cli-card", { y: 34, opacity: 0, duration: 0.76 }, "-=0.46");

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

  const handlePillarKeyDown = (event: KeyboardEvent<HTMLButtonElement>, index: number) => {
    const count = PILLARS.length;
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
      const current = PILLARS[index];
      if (current) setSelectedId(current.id);
      return;
    }

    if (nextIndex >= 0) {
      event.preventDefault();
      const target = PILLARS[nextIndex];
      if (target) {
        setSelectedId(target.id);
        tabRefs.current[nextIndex]?.focus();
      }
    }
  };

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
      className="dl-wrap bf-wrap"
      aria-labelledby="features-heading"
    >
      <div ref={canvasRef} className="dl-canvas">
        <div className="dl-parallax-bg" aria-hidden="true" />
        <div className="dl-parallax-dots" aria-hidden="true">
          <div className="dl-dots-pointer" />
        </div>
        <div className="dl-parallax-glow" aria-hidden="true">
          <div className="dl-glow-pointer" />
        </div>

        <div className="dl-header-parallax">
          <div className="dl-header">
            <h2 id="features-heading" className="dl-title">
              Built to think before it blocks.
            </h2>
            <p className="dl-subtitle">
              Intent, voice, and verdict — working together before Echo ever interrupts.
            </p>
          </div>
        </div>

        <div className="dl-tabs-parallax">
          <div className="dl-tabs-wrap">
            <div
              ref={tabListRef}
              className="dl-tabs"
              role="tablist"
              aria-label="How Echo decides"
            >
              {PILLARS.map((pillar, idx) => {
                const isSelected = pillar.id === selectedId;
                return (
                  <button
                    key={pillar.id}
                    ref={(el) => {
                      tabRefs.current[idx] = el;
                    }}
                    id={`bf-tab-${pillar.id}`}
                    type="button"
                    role="tab"
                    className="dl-tab"
                    aria-selected={isSelected}
                    aria-controls={`bf-panel-${pillar.id}`}
                    tabIndex={isSelected ? 0 : -1}
                    onClick={() => setSelectedId(pillar.id)}
                    onFocus={() => setSelectedId(pillar.id)}
                    onKeyDown={(event) => handlePillarKeyDown(event, idx)}
                  >
                    <span className="dl-tab-icon" aria-hidden="true">
                      <PillarIcon id={pillar.id} size={16} />
                    </span>
                    <span>{pillar.tabLabel}</span>
                  </button>
                );
              })}
              <span
                className="dl-tab-indicator"
                aria-hidden="true"
                style={{
                  width: `${indicator.width}px`,
                  transform: `translateX(${indicator.left}px)`,
                  opacity: indicator.width > 0 ? 1 : 0,
                }}
              />
            </div>
          </div>
        </div>

        {selectedPillar && (
          <div className="dl-showcase-parallax">
            <div className="dl-showcase">
              <div className="dl-product-row">
                <span className="dl-product-name">{selectedPillar.headline}</span>
                <span className="dl-pill-badge">{selectedPillar.modelBadge}</span>
              </div>

              <a href={selectedPillar.ctaHref} className="dl-primary-btn">
                <span className="dl-primary-btn-icon" aria-hidden="true">
                  <PillarCtaIcon id={selectedPillar.id} />
                </span>
                <span>{selectedPillar.ctaLabel}</span>
              </a>

              <p className="dl-req-line">
                <span>{selectedPillar.metaLine}</span>
                {selectedPillar.metaLinkHref && selectedPillar.metaLinkLabel && (
                  <>
                    <span className="dl-req-sep" aria-hidden="true">
                      ·
                    </span>
                    <a href={selectedPillar.metaLinkHref} className="dl-inline-link">
                      {selectedPillar.metaLinkLabel}
                    </a>
                  </>
                )}
              </p>

              <a href="#think-details" className="dl-secondary-link">
                {selectedPillar.secondaryLabel}
              </a>
            </div>
          </div>
        )}

        <div className="dl-card-parallax">
          <div id="think-details" className="dl-cli-card">
          {PILLARS.map((pillar) => {
            const isSelected = pillar.id === selectedId;

            return (
              <div
                key={pillar.id}
                id={`bf-panel-${pillar.id}`}
                role="tabpanel"
                aria-labelledby={`bf-tab-${pillar.id}`}
                hidden={!isSelected}
                className="dl-tabpanel"
              >
                <div className="dl-card-grid">
                  <div className="dl-card-info">
                    <div className="dl-card-title-row">
                      <h3 className="dl-card-title">{pillar.cardHeading}</h3>
                      <span className="dl-pill-badge dl-pill-badge--card">
                        {pillar.cardBadge}
                      </span>
                    </div>
                    <p className="dl-card-desc">{pillar.cardDesc}</p>
                    <dl className="dl-specs">
                      {pillar.specs.map((spec) => (
                        <div key={spec.label} className="dl-spec-row">
                          <dt>{spec.label}</dt>
                          <dd>{spec.value}</dd>
                        </div>
                      ))}
                    </dl>
                  </div>

                  <div className="dl-card-commands">
                    {pillar.id === "intent" && (
                      <>
                        <div className="bf-context-strip">
                          <div className="bf-context-id">
                            <YouTubeIcon size={26} />
                            <div className="bf-context-text">
                              <span className="bf-context-host">youtube.com</span>
                              <span className="bf-context-task">
                                Task: “fix React login bug”
                              </span>
                            </div>
                          </div>
                          <span className="dl-pill-badge dl-pill-badge--card">
                            trigger ≥ 0.65
                          </span>
                        </div>

                        <div
                          className="bf-meter-list"
                          aria-label="YouTube tutorial vs gaming edit drift comparison"
                        >
                          {INTENT_CASES.map((item) => (
                            <div key={item.id} className="dl-cmd-group">
                              <div className="bf-meter-label-row">
                                <span className="dl-cmd-label">{item.title}</span>
                                <span
                                  className={`bf-verdict-pill bf-verdict-pill--${item.tone}`}
                                >
                                  {item.badge}
                                </span>
                              </div>
                              <div
                                className={`bf-meter-box bf-meter-box--${item.tone}`}
                              >
                                <div className="bf-meter-track" aria-hidden="true">
                                  <div
                                    className={`bf-meter-fill bf-meter-fill--${item.tone}`}
                                    style={{ width: `${item.score}%` }}
                                  />
                                  <span
                                    className="bf-meter-trigger"
                                    style={{ left: "65%" }}
                                  />
                                </div>
                                <span
                                  ref={
                                    item.tone === "aqua"
                                      ? aquaScoreRef
                                      : coralScoreRef
                                  }
                                  className={`bf-meter-score bf-tone-${item.tone} tabular`}
                                >
                                  {item.score}%
                                </span>
                              </div>
                              <p className="dl-cmd-note">
                                {item.channel} · {item.reason}
                              </p>
                            </div>
                          ))}
                        </div>
                      </>
                    )}

                    {pillar.id === "voice" && (
                      <div className="dl-cmd-group">
                        <div className="bf-voice-bar">
                          <span className="dl-cmd-label">
                            <span className="dl-cmd-label-icon" aria-hidden="true">
                              <MicIcon size={14} />
                            </span>
                            <span>Preview mode</span>
                          </span>
                          <div
                            className="bf-voice-tabs"
                            role="tablist"
                            aria-label="Echo voice modes"
                          >
                            {VOICE_MODES.map((mode, idx) => {
                              const isModeSelected = idx === voiceIndex;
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
                                  aria-selected={isModeSelected}
                                  aria-controls={`bf-voice-panel-${mode.id}`}
                                  tabIndex={isModeSelected ? 0 : -1}
                                  onClick={() => setVoiceIndex(idx)}
                                  onFocus={() => setVoiceIndex(idx)}
                                  onKeyDown={(event) => handleVoiceKeyDown(event, idx)}
                                >
                                  {mode.label}
                                </button>
                              );
                            })}
                          </div>
                        </div>

                        <div
                          id={`bf-voice-panel-${activeVoice.id}`}
                          role="tabpanel"
                          aria-labelledby={`bf-voice-tab-${activeVoice.id}`}
                          className="bf-voice-box"
                          data-tone={activeVoice.tone}
                        >
                          <div className="bf-voice-stage-top">
                            <span className="bf-stage-step mono">{activeVoice.step}</span>
                          </div>

                          <div className="voice-stage-top">
                            <div className="voice-orb-halo">
                              <SignalOrb
                                state={activeVoice.orbState}
                                size={82}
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
                            <ListeningWave theme="light" />
                          </div>

                          <div className="bf-voice-copy">
                            <p
                              className={`bf-voice-quote${
                                activeVoice.id === "modes" ? " indic" : ""
                              }`}
                            >
                              {activeVoice.quote}
                            </p>
                            <p className="bf-voice-sub">{activeVoice.sub}</p>
                          </div>
                        </div>

                        <p className="dl-cmd-note mono">{activeVoice.meta}</p>
                      </div>
                    )}

                    {pillar.id === "verdict" && (
                      <div
                        className="bf-verdict-list"
                        role="group"
                        aria-label="Verdict outcomes"
                      >
                        {VERDICT_OUTCOMES.map((item) => {
                          const isActive = activeVerdictId === item.id;
                          return (
                            <button
                              key={item.id}
                              type="button"
                              className={`bf-verdict-row bf-verdict-row--${item.tone}${
                                isActive ? " is-active" : ""
                              }`}
                              aria-pressed={isActive}
                              onClick={() => setActiveVerdictId(item.id)}
                            >
                              <span
                                className="bf-verdict-accent"
                                aria-hidden="true"
                              />
                              <div className="bf-verdict-body">
                                <div className="bf-verdict-top">
                                  <span
                                    className={`bf-verdict-label bf-tone-${item.tone} mono`}
                                  >
                                    {item.step}
                                  </span>
                                  <span className="bf-verdict-metric-wrap">
                                    <strong
                                      className={`bf-verdict-metric bf-tone-${item.tone} tabular`}
                                    >
                                      {item.metric}
                                    </strong>
                                    <span className="bf-verdict-unit">
                                      {item.unit}
                                    </span>
                                  </span>
                                </div>

                                <p className="bf-verdict-excuse">{item.excuse}</p>

                                {isActive && (
                                  <div className="bf-verdict-detail">
                                    <p className="bf-verdict-reply">{item.reply}</p>
                                    <span className="bf-verdict-meta mono">
                                      {item.meta}
                                    </span>
                                  </div>
                                )}
                              </div>
                            </button>
                          );
                        })}
                      </div>
                    )}
                  </div>
                </div>
              </div>
            );
          })}
          </div>
        </div>
      </div>
    </section>
  );
}
