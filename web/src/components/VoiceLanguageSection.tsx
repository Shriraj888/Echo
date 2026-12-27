import { useLayoutEffect, useRef } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { LANGUAGE_DETAILS } from "../data/echoData";

gsap.registerPlugin(ScrollTrigger);

export function VoiceLanguageSection() {
  const sectionRef = useRef<HTMLElement | null>(null);

  useLayoutEffect(() => {
    const section = sectionRef.current;
    if (!section) return;

    const mm = gsap.matchMedia();

    mm.add(
      {
        motion: "(prefers-reduced-motion: no-preference)",
        desktop: "(min-width: 821px)",
      },
      (context) => {
        const { motion, desktop } = context.conditions ?? {};
        if (!motion) return;

        const ctx = gsap.context(() => {
          const intro = gsap.timeline({
            defaults: { ease: "power3.out" },
            scrollTrigger: {
              trigger: section,
              start: "top 84%",
              once: true,
            },
          });

          intro
            .from(".lang-line", {
              yPercent: 112,
              opacity: 0,
              duration: 0.85,
              stagger: 0.1,
            })
            .from(
              ".lang-wordmark-inner",
              {
                y: 22,
                opacity: 0,
                duration: 0.65,
                stagger: { each: 0.04, from: "start" },
                clearProps: "opacity",
              },
              "-=0.5"
            );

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

          parallax.fromTo(
            ".lang-title-parallax",
            { y: 46, x: desktop ? -18 : 0 },
            { y: -44, x: desktop ? 14 : 0 },
            0
          );

          // Per-column staggered depth across the multilingual grid
          const items = gsap.utils.toArray<HTMLElement>(".lang-wordmark");
          items.forEach((item, index) => {
            const colOffset = desktop ? (index % 3) * 18 : 0;
            parallax.fromTo(
              item,
              { y: 34 + colOffset },
              { y: -32 - colOffset * 0.65 },
              0
            );
          });
        }, section);

        return () => ctx.revert();
      }
    );

    return () => mm.revert();
  }, []);

  return (
    <section ref={sectionRef} id="voices" className="container" aria-labelledby="voices-heading">
      <div className="lang-split">
        <div className="lang-title-parallax">
          <h2 id="voices-heading" className="lang-split-title">
            <span className="echo-line-mask">
              <span className="lang-line echo-line">Supported</span>
            </span>
            <span className="echo-line-mask">
              <span className="lang-line echo-line">languages</span>
            </span>
          </h2>
        </div>

        <ul className="lang-wordmarks" aria-label="Supported languages">
          {LANGUAGE_DETAILS.map((item) => {
            const isLatin = item.code === "en-IN" || item.code === "hinglish";
            return (
              <li
                key={item.code}
                className={`lang-wordmark${isLatin ? "" : " indic"}`}
                lang={item.code === "hinglish" ? undefined : item.code}
              >
                <span className="lang-wordmark-inner">{item.nativeLabel}</span>
              </li>
            );
          })}
        </ul>
      </div>
    </section>
  );
}
