import { useLayoutEffect, useRef } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { ArrowRightIcon, PlayIcon } from "./Icons";
import { ECHO_ORB_COLORS, SignalOrb } from "./SignalOrb";

gsap.registerPlugin(ScrollTrigger);

export function HeroSection() {
  const sectionRef = useRef<HTMLElement>(null);
  const fieldRef = useRef<HTMLDivElement>(null);

  useLayoutEffect(() => {
    const section = sectionRef.current;
    const field = fieldRef.current;
    if (!section || !field) return;

    const mm = gsap.matchMedia();

    mm.add("(prefers-reduced-motion: no-preference)", () => {
      const ctx = gsap.context(() => {
        // Staggered editorial entrance (animates inner nodes only so scroll-scrub never collides)
        const intro = gsap.timeline({
          defaults: { ease: "power3.out" },
        });

        intro
          .from(".hero-line", {
            yPercent: 110,
            opacity: 0,
            duration: 0.95,
            stagger: 0.12,
            clearProps: "willChange",
          })
          .from(
            ".hero-lead",
            {
              y: 22,
              opacity: 0,
              duration: 0.8,
            },
            "-=0.58"
          )
          .from(
            ".hero-actions",
            {
              y: 18,
              opacity: 0,
              duration: 0.72,
            },
            "-=0.52"
          )
          .from(
            ".hero-orb-entrance",
            {
              y: 30,
              scale: 0.86,
              opacity: 0,
              duration: 1.05,
              ease: "power2.out",
            },
            "-=0.68"
          )
          .from(
            ".hero-orb-copy-inner",
            {
              y: 20,
              opacity: 0,
              duration: 0.75,
            },
            "-=0.68"
          )
          .from(
            ".hero-mockup-entrance--phone",
            {
              x: -36,
              y: 34,
              scale: 0.94,
              opacity: 0,
              duration: 1.05,
              ease: "power3.out",
            },
            "-=0.88"
          )
          .from(
            ".hero-mockup-entrance--desktop",
            {
              x: 42,
              y: 28,
              scale: 0.94,
              opacity: 0,
              duration: 1.1,
              ease: "power3.out",
            },
            "-=0.96"
          );

        // Ambient breathing float on dedicated inner wrappers
        gsap.to(".hero-orb-float", {
          y: -10,
          scale: 1.028,
          duration: 2.8,
          ease: "sine.inOut",
          repeat: -1,
          yoyo: true,
        });

        gsap.to(".hero-mockup-float--phone", {
          y: -8,
          duration: 4.8,
          ease: "sine.inOut",
          repeat: -1,
          yoyo: true,
        });

        gsap.to(".hero-mockup-float--desktop", {
          y: -6,
          duration: 5.8,
          ease: "sine.inOut",
          repeat: -1,
          yoyo: true,
          delay: 0.7,
        });

        // Multi-plane scroll parallax synchronized smoothly with wheel & trackpad scroll
        // Total timeline duration is normalized to 1 so every plane scrubs across 0% -> 100%.
        const scrollTl = gsap.timeline({
          defaults: { ease: "none", duration: 1 },
          scrollTrigger: {
            trigger: section,
            start: "top top",
            end: "bottom top",
            scrub: 0.5,
            invalidateOnRefresh: true,
          },
        });

        scrollTl
          // Outer rounded card gently tucks back as the next section enters
          .to(
            field,
            {
              scale: 0.968,
            },
            0
          )
          // Deep horizon gradient lags slowly behind the frame
          .to(
            ".hero-parallax-bg",
            {
              yPercent: 20,
              scale: 1.12,
            },
            0
          )
          // Atmospheric halo drifts upward behind the orb for lighting depth
          .to(
            ".hero-parallax-glow",
            {
              yPercent: -26,
              scale: 1.28,
              opacity: 0.95,
            },
            0
          )
          // Phone mockup (left) glides upward on a mid-foreground plane
          .to(
            ".hero-mockup-parallax--phone",
            {
              y: () => (window.innerWidth > 760 ? -Math.round(section.offsetHeight * 0.13) : -Math.round(section.offsetHeight * 0.02)),
              x: () => (window.innerWidth > 760 ? -12 : 0),
              scale: () => (window.innerWidth > 760 ? 1.07 : 1),
              rotation: () => (window.innerWidth > 760 ? -1.4 : 0),
            },
            0
          )
          // Desktop mockup (right) drifts slower on a deeper plane for 3D separation
          .to(
            ".hero-mockup-parallax--desktop",
            {
              y: () => (window.innerWidth > 760 ? -Math.round(section.offsetHeight * 0.055) : -Math.round(section.offsetHeight * 0.015)),
              x: () => (window.innerWidth > 760 ? 26 : 0),
              scale: () => (window.innerWidth > 760 ? 1.08 : 1),
              rotation: () => (window.innerWidth > 760 ? 1.2 : 0),
            },
            0
          )
          // Headline, lead & CTAs peel briskly upward and fade out first
          .to(
            ".hero-inner",
            {
              y: () => -Math.round(section.offsetHeight * 0.19),
              scale: 0.92,
            },
            0
          )
          .to(
            ".hero-inner",
            {
              opacity: 0,
              duration: 0.78,
            },
            0
          )
          // Listening orb lingers lower in the viewport on desktop; stays clear of mockups on mobile
          .to(
            ".hero-orb-parallax",
            {
              y: () => (window.innerWidth > 760 ? Math.round(section.offsetHeight * 0.06) : 0),
              scale: () => (window.innerWidth > 760 ? 1.14 : 1.04),
            },
            0
          )
          // Orb caption separates downward on desktop; lifts slightly on mobile so it never overlaps mockups
          .to(
            ".hero-orb-copy",
            {
              y: () =>
                window.innerWidth > 760
                  ? Math.round(section.offsetHeight * 0.11)
                  : -Math.round(section.offsetHeight * 0.025),
            },
            0
          )
          .to(
            ".hero-orb-copy",
            {
              opacity: 0,
              duration: 0.68,
            },
            0
          );

        // Ensure ScrollTrigger positions stay exact once web fonts finish loading
        let disposed = false;
        const onFontsReady = () => {
          if (!disposed) ScrollTrigger.refresh();
        };
        if ("fonts" in document) {
          void document.fonts.ready.then(onFontsReady);
        }

        // Subtle pointer-reactive parallax depth for orb & mockups on fine-pointer desktops
        let cleanupPointer: (() => void) | undefined;
        if (window.matchMedia("(pointer: fine)").matches) {
          const pointerTarget = section.querySelector<HTMLElement>(".hero-orb-pointer");
          const phonePointer = section.querySelector<HTMLElement>(".hero-mockup-pointer--phone");
          const desktopPointer = section.querySelector<HTMLElement>(".hero-mockup-pointer--desktop");

          const orbX = pointerTarget
            ? gsap.quickTo(pointerTarget, "x", { duration: 0.9, ease: "power3.out" })
            : null;
          const orbY = pointerTarget
            ? gsap.quickTo(pointerTarget, "y", { duration: 0.9, ease: "power3.out" })
            : null;
          const phoneX = phonePointer
            ? gsap.quickTo(phonePointer, "x", { duration: 1.1, ease: "power3.out" })
            : null;
          const phoneY = phonePointer
            ? gsap.quickTo(phonePointer, "y", { duration: 1.1, ease: "power3.out" })
            : null;
          const desktopX = desktopPointer
            ? gsap.quickTo(desktopPointer, "x", { duration: 1.25, ease: "power3.out" })
            : null;
          const desktopY = desktopPointer
            ? gsap.quickTo(desktopPointer, "y", { duration: 1.25, ease: "power3.out" })
            : null;

          const onPointerMove = (e: PointerEvent) => {
            const rect = field.getBoundingClientRect();
            if (!rect.width || !rect.height) return;
            const nx = (e.clientX - rect.left) / rect.width - 0.5;
            const ny = (e.clientY - rect.top) / rect.height - 0.5;
            orbX?.(nx * 24);
            orbY?.(ny * 16);
            phoneX?.(nx * -18);
            phoneY?.(ny * -11);
            desktopX?.(nx * -11);
            desktopY?.(ny * -7);
          };

          const onPointerLeave = () => {
            orbX?.(0);
            orbY?.(0);
            phoneX?.(0);
            phoneY?.(0);
            desktopX?.(0);
            desktopY?.(0);
          };

          field.addEventListener("pointermove", onPointerMove, { passive: true });
          field.addEventListener("pointerleave", onPointerLeave, { passive: true });

          cleanupPointer = () => {
            field.removeEventListener("pointermove", onPointerMove);
            field.removeEventListener("pointerleave", onPointerLeave);
          };
        }

        return () => {
          disposed = true;
          cleanupPointer?.();
        };
      }, section);

      return () => ctx.revert();
    });

    return () => mm.revert();
  }, []);

  return (
    <section ref={sectionRef} id="top" className="hero-wrap">
      <div ref={fieldRef} className="hero-field">
        <div className="hero-parallax-bg" aria-hidden="true" />
        <div className="hero-parallax-glow" aria-hidden="true" />

        <div className="hero-inner">
          <h1 className="display-hero">
            <span className="hero-line-mask">
              <span className="hero-line">Your own voice,</span>
            </span>
            <span className="hero-line-mask">
              <span className="hero-line">calling you back.</span>
            </span>
          </h1>

          <p className="hero-lead">
            Blockers judge websites. Echo judges excuses, calling you in your cloned voice when your phone or computer drifts off task.
          </p>

          <div className="hero-actions">
            <a href="#platforms" className="pill-btn pill-btn--primary pill-btn--lg">
              Get Echo
              <ArrowRightIcon size={15} />
            </a>
            <a href="#demo" className="pill-btn pill-btn--ghost pill-btn--lg">
              <PlayIcon size={15} />
              Watch demo
            </a>
          </div>
        </div>

        <div className="hero-stage">
          <div className="hero-orb-parallax">
            <div className="hero-orb-entrance">
              <div className="hero-orb-pointer">
                <div className="hero-orb-float">
                  <div className="hero-orb-pure">
                    <SignalOrb
                      state="listening"
                      size={196}
                      speed={2.2}
                      sensitivity={1.85}
                      color={ECHO_ORB_COLORS.listening.color}
                      highlight={ECHO_ORB_COLORS.listening.highlight}
                      ariaLabel="Echo listening orb"
                    />
                  </div>
                </div>
              </div>
            </div>
          </div>

          <div className="hero-orb-copy">
            <div className="hero-orb-copy-inner">
              <p className="hero-orb-title">You, three hours from now</p>
              <p className="hero-orb-quote">
                “We promised to finish the login bug first — tell me honestly why this is open.”
              </p>
            </div>
          </div>
        </div>

        <div className="hero-mockups">
          <div className="hero-mockup hero-mockup--phone">
            <div className="hero-mockup-parallax hero-mockup-parallax--phone">
              <div className="hero-mockup-entrance hero-mockup-entrance--phone">
                <div className="hero-mockup-pointer hero-mockup-pointer--phone">
                  <div className="hero-mockup-float hero-mockup-float--phone">
                    <img
                      src="/phone-mockup.webp"
                      alt="Echo mobile Home and Focus screens"
                      width={1014}
                      height={1369}
                      className="hero-mockup-img hero-mockup-img--phone"
                      decoding="async"
                      fetchPriority="high"
                    />
                  </div>
                </div>
              </div>
            </div>
          </div>

          <div className="hero-mockup hero-mockup--desktop">
            <div className="hero-mockup-parallax hero-mockup-parallax--desktop">
              <div className="hero-mockup-entrance hero-mockup-entrance--desktop">
                <div className="hero-mockup-pointer hero-mockup-pointer--desktop">
                  <div className="hero-mockup-float hero-mockup-float--desktop">
                    <img
                      src="/desktop-mockup.webp"
                      alt="Echo desktop Focus Analytics dashboard"
                      width={1160}
                      height={1577}
                      className="hero-mockup-img hero-mockup-img--desktop"
                      decoding="async"
                      fetchPriority="high"
                    />
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>

        <div className="hero-mist-blend" aria-hidden="true" />
      </div>
    </section>
  );
}
