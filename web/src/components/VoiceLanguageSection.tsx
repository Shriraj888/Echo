import { useLayoutEffect, useRef } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { LANGUAGE_DETAILS } from "../data/echoData";

gsap.registerPlugin(ScrollTrigger);

export function VoiceLanguageSection() {
  const sectionRef = useRef<HTMLElement | null>(null);
  const canvasRef = useRef<HTMLDivElement | null>(null);

  useLayoutEffect(() => {
    const section = sectionRef.current;
    const canvas = canvasRef.current;
    if (!section || !canvas) return;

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

          parallax
            // Match Features/Setup framed card tuck-in/out and atmospheric background drift
            .fromTo(
              canvas,
              { scale: desktop ? 0.972 : 0.986 },
              { scale: 1, duration: 0.36, ease: "none" },
              0
            )
            .to(
              canvas,
              {
                scale: desktop ? 0.972 : 0.986,
                duration: 0.32,
                ease: "none",
                immediateRender: false,
              },
              0.68
            )
            .fromTo(
              ".dl-parallax-bg",
              { yPercent: desktop ? -12 : -6, scale: desktop ? 1.12 : 1.06 },
              { yPercent: desktop ? 12 : 6, scale: desktop ? 1.12 : 1.06 },
              0
            )
            .fromTo(
              ".dl-parallax-dots",
              { yPercent: desktop ? -10 : -5, scale: desktop ? 1.08 : 1.04 },
              { yPercent: desktop ? 10 : 5, scale: desktop ? 1.08 : 1.04 },
              0
            )
            .fromTo(
              ".dl-parallax-glow",
              { yPercent: 20, scale: 0.96, opacity: 0.45 },
              { yPercent: -24, scale: 1.24, opacity: 0.9 },
              0
            )
            .fromTo(
              ".lang-title-parallax",
              { y: desktop ? 12 : 8, x: desktop ? -12 : 0 },
              { y: desktop ? -12 : -8, x: desktop ? 8 : 0 },
              0
            );

          // Symmetric per-column depth across the multilingual grid so resting center stays level
          const items = gsap.utils.toArray<HTMLElement>(".lang-wordmark");
          items.forEach((item, index) => {
            const drift = desktop ? 14 + (index % 3) * 8 : 10;
            parallax.fromTo(
              item,
              { y: drift },
              { y: -drift },
              0
            );
          });

          let disposed = false;
          const onFontsReady = () => {
            if (!disposed) ScrollTrigger.refresh();
          };
          if ("fonts" in document) {
            void document.fonts.ready.then(onFontsReady);
          }

          let cleanupPointer: (() => void) | undefined;
          if (window.matchMedia("(pointer: fine)").matches) {
            const glowPointer = canvas.querySelector<HTMLElement>(".dl-glow-pointer");
            const dotsPointer = canvas.querySelector<HTMLElement>(".dl-dots-pointer");

            const glowX = glowPointer
              ? gsap.quickTo(glowPointer, "x", { duration: 1.0, ease: "power3.out" })
              : null;
            const glowY = glowPointer
              ? gsap.quickTo(glowPointer, "y", { duration: 1.0, ease: "power3.out" })
              : null;
            const dotsX = dotsPointer
              ? gsap.quickTo(dotsPointer, "x", { duration: 1.2, ease: "power3.out" })
              : null;
            const dotsY = dotsPointer
              ? gsap.quickTo(dotsPointer, "y", { duration: 1.2, ease: "power3.out" })
              : null;

            const onPointerMove = (e: PointerEvent) => {
              const rect = canvas.getBoundingClientRect();
              if (!rect.width || !rect.height) return;
              const nx = (e.clientX - rect.left) / rect.width - 0.5;
              const ny = (e.clientY - rect.top) / rect.height - 0.5;
              glowX?.(nx * 24);
              glowY?.(ny * 18);
              dotsX?.(nx * -12);
              dotsY?.(ny * -8);
            };

            const onPointerLeave = () => {
              glowX?.(0);
              glowY?.(0);
              dotsX?.(0);
              dotsY?.(0);
            };

            canvas.addEventListener("pointermove", onPointerMove, { passive: true });
            canvas.addEventListener("pointerleave", onPointerLeave, { passive: true });

            cleanupPointer = () => {
              canvas.removeEventListener("pointermove", onPointerMove);
              canvas.removeEventListener("pointerleave", onPointerLeave);
            };
          }

          return () => {
            disposed = true;
            cleanupPointer?.();
          };
        }, section);

        return () => ctx.revert();
      }
    );

    return () => mm.revert();
  }, []);

  return (
    <section
      ref={sectionRef}
      id="voices"
      className="dl-wrap"
      aria-labelledby="voices-heading"
    >
      <div ref={canvasRef} className="dl-canvas dl-canvas--compact">
        <div className="dl-parallax-bg" aria-hidden="true" />
        <div className="dl-parallax-dots" aria-hidden="true">
          <div className="dl-dots-pointer" />
        </div>
        <div className="dl-parallax-glow" aria-hidden="true">
          <div className="dl-glow-pointer" />
        </div>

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
      </div>
    </section>
  );
}
