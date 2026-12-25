import { useEffect, useState, type RefObject } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

gsap.registerPlugin(ScrollTrigger);

export type SlideMeta = {
  id: string;
  label: string;
};

/**
 * Orchestrates Echo's keynote slide-deck experience using GSAP + ScrollTrigger:
 * - Immediate Hero entrance timeline (Slide 01)
 * - Scrubbed top progress bar spanning the full deck
 * - Active slide tracking synced with right-edge indicator dots
 * - Subtle multi-layer parallax drift on background glows and showcase frames
 * - Scroll-to-reveal staggered entrances for each slide's heading & cards
 * - Automatic ScrollTrigger.refresh() when <details> disclosures expand/collapse
 * - Full prefers-reduced-motion compliance via gsap.matchMedia()
 */
export function useSlideDeck(rootRef: RefObject<HTMLElement | null>, slides: readonly SlideMeta[]) {
  const [activeIndex, setActiveIndex] = useState(0);

  useEffect(() => {
    const root = rootRef.current;
    if (!root) return;

    const slideEls = Array.from(root.querySelectorAll<HTMLElement>("[data-slide]"));
    if (!slideEls.length) return;

    // Active slide tracking works even when reduced motion is enabled.
    const trackers = slideEls.map((el, index) =>
      ScrollTrigger.create({
        trigger: el,
        start: "top 52%",
        end: "bottom 52%",
        onEnter: () => setActiveIndex(index),
        onEnterBack: () => setActiveIndex(index),
      })
    );

    // Subtle deck progress bar scrubbed linearly across full document height.
    const progressEl = root.querySelector<HTMLElement>(".deck-progress-fill");
    const progressTween = progressEl
      ? gsap.fromTo(
          progressEl,
          { scaleX: 0 },
          {
            scaleX: 1,
            ease: "none",
            scrollTrigger: {
              trigger: root,
              start: "top top",
              end: "bottom bottom",
              scrub: 0.25,
            },
          }
        )
      : null;

    // Motion-sensitive animations wrapped in matchMedia so reduced-motion users stay static.
    const mm = gsap.matchMedia();
    mm.add("(prefers-reduced-motion: no-preference)", () => {
      // 1. Slide 01 — immediate orchestrated Hero entrance timeline.
      const heroTargets = root.querySelectorAll<HTMLElement>("[data-hero-enter]");
      const heroDevice = root.querySelector<HTMLElement>("[data-hero-device]");
      const heroTl = gsap.timeline({ defaults: { ease: "power3.out" } });

      if (heroTargets.length) {
        heroTl.from(heroTargets, {
          y: 26,
          opacity: 0,
          duration: 0.78,
          stagger: 0.08,
          clearProps: "transform,opacity",
        });
      }
      if (heroDevice) {
        heroTl.from(
          heroDevice,
          {
            y: 38,
            scale: 0.96,
            opacity: 0,
            duration: 0.92,
            clearProps: "transform,opacity",
          },
          "-=0.58"
        );
      }

      // 2. Per-slide scroll-to-reveal choreography (Slides 02+).
      slideEls.forEach((slide, idx) => {
        if (idx === 0) return;
        const headerItems = slide.querySelectorAll<HTMLElement>("[data-slide-head]");
        const bodyItems = slide.querySelectorAll<HTMLElement>("[data-slide-item]");
        const allTargets = [...headerItems, ...bodyItems];
        if (!allTargets.length) return;

        gsap.set(allTargets, { willChange: "transform,opacity" });

        const tl = gsap.timeline({
          defaults: { ease: "power3.out" },
          scrollTrigger: {
            trigger: slide,
            start: "top 78%",
            once: true,
          },
        });

        if (headerItems.length) {
          tl.from(headerItems, {
            y: 24,
            opacity: 0,
            duration: 0.7,
            stagger: 0.09,
            clearProps: "transform,opacity,willChange",
          });
        }

        if (bodyItems.length) {
          tl.from(
            bodyItems,
            {
              y: 30,
              opacity: 0,
              duration: 0.76,
              stagger: 0.075,
              clearProps: "transform,opacity,willChange",
            },
            headerItems.length ? "-=0.45" : 0
          );
        }
      });

      // 3. Ambient depth parallax on soft glow orbs behind slides.
      root.querySelectorAll<HTMLElement>("[data-parallax-bg]").forEach((orb) => {
        const speed = Number(orb.dataset.parallaxBg ?? 60);
        const slide = orb.closest<HTMLElement>("[data-slide]") ?? orb;
        gsap.fromTo(
          orb,
          { y: -speed },
          {
            y: speed,
            ease: "none",
            scrollTrigger: {
              trigger: slide,
              start: "top bottom",
              end: "bottom top",
              scrub: true,
            },
          }
        );
      });

      // 4. Foreground subtle parallax drift on showcase mockups/visuals.
      root.querySelectorAll<HTMLElement>("[data-parallax-fg]").forEach((el) => {
        const shift = Number(el.dataset.parallaxFg ?? -28);
        const slide = el.closest<HTMLElement>("[data-slide]") ?? el;
        gsap.fromTo(
          el,
          { y: -shift * 0.55 },
          {
            y: shift,
            ease: "none",
            scrollTrigger: {
              trigger: slide,
              start: "top bottom",
              end: "bottom top",
              scrub: 0.6,
            },
          }
        );
      });
    });

    // Keyboard PPT navigation: ArrowDown/PageDown and ArrowUp/PageUp jump smoothly between slides.
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      const target = e.target as HTMLElement | null;
      if (
        target &&
        (target.tagName === "INPUT" ||
          target.tagName === "TEXTAREA" ||
          target.tagName === "SELECT" ||
          target.getAttribute("role") === "slider" ||
          target.isContentEditable)
      ) {
        return;
      }

      if (e.key === "PageDown" || (e.key === "ArrowDown" && target === document.body)) {
        const nextIdx = Math.min(slideEls.length - 1, activeIndexRef.current + 1);
        const nextEl = slideEls[nextIdx];
        if (nextEl) {
          e.preventDefault();
          nextEl.scrollIntoView({ behavior: "smooth", block: "start" });
        }
      } else if (e.key === "PageUp" || (e.key === "ArrowUp" && target === document.body)) {
        const prevIdx = Math.max(0, activeIndexRef.current - 1);
        const prevEl = slideEls[prevIdx];
        if (prevEl) {
          e.preventDefault();
          prevEl.scrollIntoView({ behavior: "smooth", block: "start" });
        }
      }
    };

    const activeIndexRef = { current: 0 };
    const syncRef = () => {
      const mid = window.innerHeight * 0.45;
      let best = 0;
      for (let i = 0; i < slideEls.length; i++) {
        const rect = slideEls[i]!.getBoundingClientRect();
        if (rect.top <= mid) best = i;
      }
      activeIndexRef.current = best;
    };
    window.addEventListener("scroll", syncRef, { passive: true });
    window.addEventListener("keydown", onKeyDown);

    // Refresh ScrollTrigger measurements when <details> expand/collapse or layout shifts.
    const onToggle = () => {
      window.setTimeout(() => ScrollTrigger.refresh(), 80);
    };
    const detailsEls = Array.from(root.querySelectorAll<HTMLDetailsElement>("details"));
    detailsEls.forEach((d) => d.addEventListener("toggle", onToggle));

    // Also refresh after fonts finish loading.
    if (document.fonts?.ready) {
      void document.fonts.ready.then(() => ScrollTrigger.refresh());
    }

    return () => {
      trackers.forEach((t) => t.kill());
      progressTween?.kill();
      mm.revert();
      window.removeEventListener("scroll", syncRef);
      window.removeEventListener("keydown", onKeyDown);
      detailsEls.forEach((d) => d.removeEventListener("toggle", onToggle));
    };
  }, [rootRef, slides]);

  const jumpToSlide = (index: number) => {
    const slide = slides[index];
    if (!slide) return;
    const el = document.getElementById(slide.id);
    if (!el) return;
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    el.scrollIntoView({ behavior: reduced ? "auto" : "smooth", block: "start" });
  };

  return { activeIndex, jumpToSlide };
}
