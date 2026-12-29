import { useLayoutEffect, useRef } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { EVAL_HIGHLIGHTS } from "../data/echoData";

gsap.registerPlugin(ScrollTrigger);

function LaurelGlyph({ flip }: { flip?: boolean }) {
  return (
    <svg
      width="22"
      height="38"
      viewBox="0 0 22 38"
      fill="none"
      aria-hidden="true"
      style={flip ? { transform: "scaleX(-1)" } : undefined}
    >
      <path
        d="M17 34C10 29 6 20 8 8"
        stroke="currentColor"
        strokeWidth="1.4"
        strokeLinecap="round"
        opacity="0.55"
      />
      <ellipse cx="9" cy="28" rx="3.2" ry="1.6" transform="rotate(-35 9 28)" fill="currentColor" opacity="0.48" />
      <ellipse cx="7" cy="22" rx="3.2" ry="1.6" transform="rotate(-20 7 22)" fill="currentColor" opacity="0.48" />
      <ellipse cx="7.2" cy="15.5" rx="3.1" ry="1.5" transform="rotate(-8 7.2 15.5)" fill="currentColor" opacity="0.48" />
      <ellipse cx="9.2" cy="9.5" rx="2.9" ry="1.4" transform="rotate(14 9.2 9.5)" fill="currentColor" opacity="0.48" />
    </svg>
  );
}

export function ProofStatementSection() {
  const sectionRef = useRef<HTMLElement>(null);

  useLayoutEffect(() => {
    const section = sectionRef.current;
    if (!section) return;

    const mm = gsap.matchMedia();

    mm.add(
      {
        motion: "(prefers-reduced-motion: no-preference)",
        desktop: "(min-width: 1024px)",
      },
      (context) => {
        const { motion, desktop } = context.conditions ?? {};
        if (!motion) return;

        const ctx = gsap.context(() => {
          // Staggered editorial entrance (animates inner nodes only so parallax never conflicts)
          const intro = gsap.timeline({
            defaults: { ease: "power3.out" },
            scrollTrigger: {
              trigger: section,
              start: "top 84%",
              once: true,
            },
          });

          intro
            .from(".laurel-item", {
              y: 24,
              scale: 0.94,
              opacity: 0,
              duration: 0.72,
              stagger: 0.12,
            })
            .from(
              ".statement-line",
              {
                yPercent: 112,
                opacity: 0,
                duration: 0.9,
                stagger: 0.12,
              },
              "-=0.45"
            )
            .from(
              ".statement-lead",
              {
                y: 22,
                opacity: 0,
                duration: 0.75,
              },
              "-=0.5"
            );

          // Multi-plane parallax depth across viewport travel
          const parallax = gsap.timeline({
            defaults: { ease: "none", duration: 1 },
            scrollTrigger: {
              trigger: section,
              start: "top bottom",
              end: "bottom top",
              scrub: 0.5,
              invalidateOnRefresh: true,
            },
          });

          const xDrift = desktop ? 24 : 0;

          parallax
            .fromTo(
              ".laurel-parallax-left",
              { x: -xDrift, y: desktop ? 40 : 20 },
              { x: desktop ? 10 : 0, y: desktop ? -40 : -20 },
              0
            )
            .fromTo(
              ".laurel-parallax-right",
              { x: xDrift, y: desktop ? 40 : 20 },
              { x: desktop ? -10 : 0, y: desktop ? -40 : -20 },
              0
            )
            .fromTo(
              ".statement-headline-parallax",
              { y: desktop ? 58 : 28, scale: desktop ? 0.965 : 0.985 },
              { y: desktop ? -54 : -26, scale: desktop ? 1.03 : 1.01 },
              0
            )
            .fromTo(
              ".statement-lead-parallax",
              { y: desktop ? 80 : 34 },
              { y: desktop ? -36 : -18 },
              0
            );
        }, section);

        return () => ctx.revert();
      }
    );

    return () => mm.revert();
  }, []);

  return (
    <section ref={sectionRef} className="container statement-section" aria-labelledby="statement-heading">
      <div className="laurel-pair" aria-label="Live Sarvam API evaluation highlights">
        <div className="laurel-parallax-left">
          <div className="laurel-item">
            <LaurelGlyph />
            <div className="laurel-text">
              <span className="laurel-score">{EVAL_HIGHLIGHTS.tabs.score}</span>
              <span className="laurel-label">Chrome tab eval · 83 ms</span>
            </div>
            <LaurelGlyph flip />
          </div>
        </div>

        <div className="laurel-parallax-right">
          <div className="laurel-item">
            <LaurelGlyph />
            <div className="laurel-text">
              <span className="laurel-score">2/2 · 4/4</span>
              <span className="laurel-label">Tab-eval repeats &amp; round-2</span>
            </div>
            <LaurelGlyph flip />
          </div>
        </div>
      </div>

      <div className="statement-headline-parallax">
        <h2 id="statement-heading" className="display-lg statement-headline">
          <span className="statement-line-mask">
            <span className="statement-line">Blockers lock doors.</span>
          </span>
          <span className="statement-line-mask">
            <span className="statement-line">Echo asks why you&apos;re there.</span>
          </span>
        </h2>
      </div>

      <div className="statement-lead-parallax">
        <p className="lead-copy statement-lead" style={{ maxWidth: 620 }}>
          A React tutorial and a gaming montage share the same domain. Echo reads intent, hears your reason, and only steps in on weak detours.
        </p>
      </div>
    </section>
  );
}
