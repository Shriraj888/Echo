import { useLayoutEffect, useRef, type CSSProperties } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { YouTubeIcon } from "./AppIcons";
import { ListeningWave } from "./ListeningWave";
import { ECHO_ORB_COLORS, SignalOrb } from "./SignalOrb";

gsap.registerPlugin(ScrollTrigger);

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

export function BentoFeaturesSection() {
  const sectionRef = useRef<HTMLElement | null>(null);
  const voiceTrackRef = useRef<HTMLDivElement | null>(null);
  const verdictTrackRef = useRef<HTMLDivElement | null>(null);
  const voiceStageRef = useRef<HTMLElement | null>(null);
  const verdictStageRef = useRef<HTMLElement | null>(null);
  const aquaScoreRef = useRef<HTMLSpanElement | null>(null);
  const coralScoreRef = useRef<HTMLSpanElement | null>(null);

  useLayoutEffect(() => {
    const section = sectionRef.current;
    const voiceTrack = voiceTrackRef.current;
    const verdictTrack = verdictTrackRef.current;
    const voiceStage = voiceStageRef.current;
    const verdictStage = verdictStageRef.current;
    if (!section) return;

    const mm = gsap.matchMedia();

    mm.add(
      {
        motion: "(prefers-reduced-motion: no-preference)",
        desktop: "(min-width: 901px) and (min-height: 541px)",
      },
      (context) => {
        const { motion, desktop } = context.conditions ?? {};
        if (!motion) return;

        const ctx = gsap.context(() => {
          // Section header entrance + parallax glide
          const headerIntro = gsap.timeline({
            defaults: { ease: "power3.out" },
            scrollTrigger: {
              trigger: ".features-header-parallax",
              start: "top 86%",
              once: true,
            },
          });

          headerIntro
            .from(".features-line", {
              yPercent: 112,
              opacity: 0,
              duration: 0.9,
              stagger: 0.1,
            })
            .from(
              ".features-lead",
              {
                y: 22,
                opacity: 0,
                duration: 0.75,
              },
              "-=0.5"
            );

          gsap.fromTo(
            ".features-header-parallax",
            { y: 42 },
            {
              y: -42,
              ease: "none",
              scrollTrigger: {
                trigger: ".features-header-parallax",
                start: "top bottom",
                end: "bottom top",
                scrub: 0.5,
                invalidateOnRefresh: true,
              },
            }
          );

          // Row 01 · Intent comparison copy & YouTube card parallax + meter fill animation
          const row01Intro = gsap.timeline({
            defaults: { ease: "power3.out" },
            scrollTrigger: {
              trigger: ".intent-row",
              start: "top 80%",
              once: true,
            },
          });

          row01Intro
            .from(".intent-copy-inner", {
              y: 28,
              opacity: 0,
              duration: 0.8,
            })
            .from(
              ".intent-meter-fill--aqua",
              {
                scaleX: 0,
                transformOrigin: "left center",
                duration: 0.9,
                ease: "power3.out",
              },
              "-=0.45"
            )
            .from(
              ".intent-meter-fill--coral",
              {
                scaleX: 0,
                transformOrigin: "left center",
                duration: 1.15,
                ease: "power3.out",
              },
              "-=0.75"
            );

          // Crisp numeric count-up for drift scores
          const scoreProxy = { aqua: 0, coral: 0 };
          row01Intro.to(
            scoreProxy,
            {
              aqua: 14,
              coral: 91,
              duration: 1.15,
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

          gsap.fromTo(
            ".intent-copy-parallax",
            { y: 46 },
            {
              y: -40,
              ease: "none",
              scrollTrigger: {
                trigger: ".intent-row",
                start: "top bottom",
                end: "bottom top",
                scrub: 0.5,
                invalidateOnRefresh: true,
              },
            }
          );

          gsap.fromTo(
            ".intent-card-depth",
            { y: desktop ? 56 : 30 },
            {
              y: desktop ? -46 : -26,
              ease: "none",
              scrollTrigger: {
                trigger: ".intent-row",
                start: "top bottom",
                end: "bottom top",
                scrub: 0.5,
                invalidateOnRefresh: true,
              },
            }
          );

          if (desktop) {
            gsap.fromTo(
              ".intent-card",
              { x: 96, rotate: 2.2, opacity: 0.2 },
              {
                x: 0,
                rotate: 0,
                opacity: 1,
                ease: "none",
                scrollTrigger: {
                  trigger: ".intent-row",
                  start: "top 92%",
                  end: "center 52%",
                  scrub: 0.55,
                  invalidateOnRefresh: true,
                },
              }
            );
          }

          // Rows 02 & 03 · Smooth GSAP-scrubbed sticky overlapping card stacks (desktop)
          if (desktop && voiceTrack && voiceStage) {
            const voiceTl = gsap.timeline({
              defaults: { ease: "power2.out" },
              scrollTrigger: {
                trigger: voiceTrack,
                start: "top 14%",
                end: "bottom 72%",
                scrub: 0.55,
                invalidateOnRefresh: true,
                onUpdate: (self) => {
                  const p = self.progress;
                  voiceStage.dataset.active = p > 0.68 ? "2" : p > 0.34 ? "1" : "0";
                },
              },
            });

            voiceTl
              // Card 1 slides in from LEFT
              .fromTo(
                ".stack-card--voice-1",
                { x: -112, opacity: 0, rotate: -2.2 },
                { x: 0, opacity: 1, rotate: 0, duration: 0.28 },
                0
              )
              // Card 2 rises upward to overlap Card 1
              .fromTo(
                ".stack-card--voice-2",
                { yPercent: 112, y: 12, opacity: 0, scale: 1.03 },
                { yPercent: 0, y: 12, opacity: 1, scale: 1, duration: 0.34 },
                0.28
              )
              .to(
                ".stack-card--voice-1",
                { y: -14, scale: 0.945, duration: 0.34, ease: "none" },
                0.28
              )
              // Card 3 rises upward to crown the stack
              .fromTo(
                ".stack-card--voice-3",
                { yPercent: 116, y: 24, opacity: 0, scale: 1.03 },
                { yPercent: 0, y: 24, opacity: 1, scale: 1, duration: 0.34 },
                0.62
              )
              .to(
                ".stack-card--voice-1",
                { y: -26, scale: 0.905, duration: 0.34, ease: "none" },
                0.62
              )
              .to(
                ".stack-card--voice-2",
                { y: -2, scale: 0.955, duration: 0.34, ease: "none" },
                0.62
              )
              // Subtle vertical parallax drift on sticky copy column
              .fromTo(
                ".voice-copy-parallax",
                { y: 30 },
                { y: -30, duration: 0.96, ease: "none" },
                0
              );
          }

          if (desktop && verdictTrack && verdictStage) {
            const verdictTl = gsap.timeline({
              defaults: { ease: "power2.out" },
              scrollTrigger: {
                trigger: verdictTrack,
                start: "top 14%",
                end: "bottom 72%",
                scrub: 0.55,
                invalidateOnRefresh: true,
                onUpdate: (self) => {
                  const p = self.progress;
                  verdictStage.dataset.active = p > 0.68 ? "2" : p > 0.34 ? "1" : "0";
                },
              },
            });

            verdictTl
              // Card 1 glides in from RIGHT
              .fromTo(
                ".stack-card--verdict-1",
                { x: 116, opacity: 0, rotate: 2.2 },
                { x: 0, opacity: 1, rotate: 0, duration: 0.3 },
                0
              )
              // Card 2 glides in from RIGHT to overlap Card 1
              .fromTo(
                ".stack-card--verdict-2",
                { xPercent: 110, y: 12, opacity: 0, scale: 1.03 },
                { xPercent: 0, y: 12, opacity: 1, scale: 1, duration: 0.34 },
                0.3
              )
              .to(
                ".stack-card--verdict-1",
                { y: -14, scale: 0.945, duration: 0.34, ease: "none" },
                0.3
              )
              // Card 3 glides in from RIGHT to crown the stack
              .fromTo(
                ".stack-card--verdict-3",
                { xPercent: 112, y: 24, opacity: 0, scale: 1.03 },
                { xPercent: 0, y: 24, opacity: 1, scale: 1, duration: 0.32 },
                0.64
              )
              .to(
                ".stack-card--verdict-1",
                { y: -26, scale: 0.905, duration: 0.32, ease: "none" },
                0.64
              )
              .to(
                ".stack-card--verdict-2",
                { y: -2, scale: 0.955, duration: 0.32, ease: "none" },
                0.64
              )
              // Subtle vertical parallax drift on sticky copy column
              .fromTo(
                ".verdict-copy-parallax",
                { y: 30 },
                { y: -30, duration: 0.96, ease: "none" },
                0
              );
          }
        }, section);

        return () => ctx.revert();
      }
    );

    return () => mm.revert();
  }, []);

  return (
    <section ref={sectionRef} id="features" className="container features-scroll-section" aria-labelledby="features-heading">
      <div className="features-header-parallax">
        <div className="section-header-center">
          <h2 id="features-heading" className="display-lg">
            <span className="features-line-mask">
              <span className="features-line">Built to think before it blocks.</span>
            </span>
          </h2>
          <p className="lead-copy features-lead">
            Scroll through Echo&apos;s three systems — intent, voice, and verdict.
          </p>
        </div>
      </div>

      <div className="editorial-features">
        {/* 01 · YouTube card glides in from RIGHT on scroll */}
        <article className="editorial-row intent-row">
          <div className="intent-copy-parallax">
            <div className="editorial-copy intent-copy-inner">
              <span className="editorial-num mono">01 · SARVAM PRISM</span>
              <h3 className="display-card">Same app. Two verdicts.</h3>
              <p className="body-copy">
                Reads host, title, and YouTube channel against your active task — tutorials stay open while detours trigger a call.
              </p>
              <div className="editorial-meta mono">
                41/42 eval tabs · 83 ms avg · 0 false drifts
              </div>
            </div>
          </div>

          <div className="intent-card-depth">
            <div
              className="scroll-card intent-card"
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
                    <span ref={aquaScoreRef} className="intent-meter-score tone-aqua tabular">
                      14%
                    </span>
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
                    <span ref={coralScoreRef} className="intent-meter-score tone-coral tabular">
                      91%
                    </span>
                  </div>
                  <div className="intent-meter-track">
                    <div className="intent-meter-fill intent-meter-fill--coral" style={{ width: "91%" }} />
                  </div>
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

            <div className="voice-copy-parallax">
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
            </div>
          </article>
        </div>

        {/* 03 · Verdict cards glide in from RIGHT on scroll and overlap */}
        <div ref={verdictTrackRef} className="stack-scroll-track">
          <article ref={verdictStageRef} className="stack-sticky-row" data-active="0">
            <div className="verdict-copy-parallax">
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
