import { useLayoutEffect, useRef } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

gsap.registerPlugin(ScrollTrigger);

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
            .from(".statement-line", {
              yPercent: 112,
              opacity: 0,
              duration: 0.9,
              stagger: 0.12,
            })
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

          parallax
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
