import { useLayoutEffect, type RefObject } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

gsap.registerPlugin(ScrollTrigger);

/**
 * Hero-style multi-plane scroll & subtle pointer parallax for framed `.dl-canvas` sections
 * (Download/Setup and Built-to-Think Features). Animates dedicated outer/atmospheric wrappers
 * so one-shot entrance timelines on inner nodes never collide with scrubbed scroll transforms.
 */
export function useDlParallax(
  sectionRef: RefObject<HTMLElement | null>,
  canvasRef: RefObject<HTMLDivElement | null>
) {
  useLayoutEffect(() => {
    const section = sectionRef.current;
    const canvas = canvasRef.current;
    if (!section || !canvas) return;

    const mm = gsap.matchMedia();

    mm.add(
      {
        motion: "(prefers-reduced-motion: no-preference)",
        desktop: "(min-width: 861px)",
        tall: "(min-height: 640px)",
      },
      (context) => {
        const { motion, desktop, tall } = context.conditions ?? {};
        if (!motion) return;

        const ctx = gsap.context(() => {
          // Total timeline duration is normalized to 1 so every plane scrubs across 0% -> 100%.
          const scrollTl = gsap.timeline({
            defaults: { ease: "none", duration: 1 },
            scrollTrigger: {
              trigger: section,
              start: "top bottom",
              end: "bottom top",
              scrub: 0.5,
              invalidateOnRefresh: true,
            },
          });

          // Outer rounded card settles into place on entry, stays crisp in the reading zone,
          // and tucks back slightly on exit — matching HeroSection and FooterSection.
          scrollTl
            .fromTo(
              canvas,
              { scale: desktop ? 0.968 : 0.985 },
              { scale: 1, duration: 0.34, ease: "none" },
              0
            )
            .to(
              canvas,
              { scale: desktop ? 0.968 : 0.985, duration: 0.32, ease: "none", immediateRender: false },
              0.68
            )
            // Deep sky horizon gradient lags gently behind the frame
            .fromTo(
              ".dl-parallax-bg",
              { yPercent: desktop ? -14 : -7, scale: desktop ? 1.12 : 1.06 },
              { yPercent: desktop ? 14 : 7, scale: desktop ? 1.12 : 1.06 },
              0
            )
            // Corner dot-matrix layer drifts at its own depth plane
            .fromTo(
              ".dl-parallax-dots",
              { yPercent: desktop ? -10 : -5, scale: desktop ? 1.08 : 1.04 },
              { yPercent: desktop ? 12 : 6, scale: desktop ? 1.08 : 1.04 },
              0
            )
            // Atmospheric halo rises behind the header & showcase for lighting depth
            .fromTo(
              ".dl-parallax-glow",
              { yPercent: 22, scale: 0.96, opacity: 0.42 },
              { yPercent: -26, scale: 1.28, opacity: 0.92 },
              0
            )
            // Headline & subtitle peel briskly upward and fade cleanly as they exit the viewport
            .fromTo(
              ".dl-header-parallax",
              { y: desktop ? 38 : 18, scale: 1 },
              { y: desktop ? -64 : -26, scale: desktop ? 0.94 : 0.97 },
              0
            )
            // Tab bar glides slightly slower than the headline for layered separation
            .fromTo(
              ".dl-tabs-parallax",
              { y: desktop ? 28 : 14 },
              { y: desktop ? -44 : -18 },
              0
            )
            // Product showcase & primary CTA peel upward on a mid-foreground plane
            .fromTo(
              ".dl-showcase-parallax",
              { y: desktop ? 44 : 20, scale: 1 },
              { y: desktop ? -52 : -22, scale: desktop ? 0.96 : 0.98 },
              0
            )
            // Foreground white card rises smoothly out of the sky canvas (bottom skirt prevents gaps)
            .fromTo(
              ".dl-card-parallax",
              { y: desktop ? 56 : 24, scale: desktop ? 0.976 : 0.988 },
              { y: desktop ? -20 : -8, scale: 1 },
              0
            );

          // Fade upper bands out only on sufficiently tall viewports so landscape phones stay legible
          if (tall) {
            scrollTl
              .to(
                ".dl-header-parallax",
                { opacity: 0, duration: 0.38, ease: "none", immediateRender: false },
                0.58
              )
              .to(
                ".dl-tabs-parallax",
                { opacity: 0, duration: 0.32, ease: "none", immediateRender: false },
                0.66
              )
              .to(
                ".dl-showcase-parallax",
                { opacity: 0, duration: 0.3, ease: "none", immediateRender: false },
                0.68
              );
          }

          // Opposing subtle column depth inside the side-by-side desktop card grid
          if (desktop) {
            const infoCols = gsap.utils.toArray<HTMLElement>(".dl-card-info");
            const cmdCols = gsap.utils.toArray<HTMLElement>(".dl-card-commands");
            if (infoCols.length) {
              scrollTl.fromTo(infoCols, { y: 14 }, { y: -10 }, 0);
            }
            if (cmdCols.length) {
              scrollTl.fromTo(cmdCols, { y: 26 }, { y: -16 }, 0);
            }
          }

          // Refresh triggers once web fonts finish loading so heights match exactly
          let disposed = false;
          const onFontsReady = () => {
            if (!disposed) ScrollTrigger.refresh();
          };
          if ("fonts" in document) {
            void document.fonts.ready.then(onFontsReady);
          }

          // Subtle pointer-reactive parallax on atmospheric layers only (keeps UI clicks rock-solid)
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
              glowX?.(nx * 28);
              glowY?.(ny * 20);
              dotsX?.(nx * -14);
              dotsY?.(ny * -10);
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
  }, [sectionRef, canvasRef]);
}
