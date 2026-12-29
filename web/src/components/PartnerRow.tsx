import { useLayoutEffect, useRef } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { SARVAM_MODELS } from "../data/echoData";

gsap.registerPlugin(ScrollTrigger);

export function PartnerRow() {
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
          // Smooth staggered entrance on reveal
          const intro = gsap.timeline({
            defaults: { ease: "power3.out" },
            scrollTrigger: {
              trigger: section,
              start: "top 86%",
              once: true,
            },
          });

          intro
            .from(".partner-heading", {
              y: 26,
              opacity: 0,
              duration: 0.78,
            })
            .from(
              ".partner-wordmark",
              {
                y: 22,
                opacity: 0,
                duration: 0.68,
                stagger: 0.075,
                // Let CSS hover opacity transition work normally once revealed
                clearProps: "opacity",
              },
              "-=0.45"
            );

          // Opposing vertical + subtle horizontal parallax glide as section scrolls through view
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

          const xShift = desktop ? 24 : 0;

          parallax
            .fromTo(
              ".partner-heading-parallax",
              { y: desktop ? 36 : 20, x: desktop ? -14 : 0 },
              { y: desktop ? -36 : -20, x: desktop ? 14 : 0 },
              0
            )
            .fromTo(
              ".partner-row-parallax",
              { y: desktop ? 54 : 28, x: xShift },
              { y: desktop ? -50 : -26, x: -xShift },
              0
            );
        }, section);

        return () => ctx.revert();
      }
    );

    return () => mm.revert();
  }, []);

  return (
    <section ref={sectionRef} className="container partner-section" aria-labelledby="models-heading">
      <div className="partner-heading-parallax">
        <h2 id="models-heading" className="section-label partner-heading">
          Powered by Sarvam AI &amp; Token Factory
        </h2>
      </div>

      <div className="partner-row-parallax">
        <div className="partner-row">
          {SARVAM_MODELS.map((item) => (
            <span key={item.name} className="partner-wordmark">
              {item.name}
            </span>
          ))}
        </div>
      </div>
    </section>
  );
}
