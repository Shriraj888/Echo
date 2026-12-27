import { useEffect, useLayoutEffect, useRef, useState, type SyntheticEvent } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { DEMO_VIDEO } from "../data/echoData";
import { ArrowRightIcon, PlayIcon } from "./Icons";

gsap.registerPlugin(ScrollTrigger);

const THUMB_MAXRES = `https://i.ytimg.com/vi/${DEMO_VIDEO.id}/maxresdefault.jpg`;
const THUMB_HQ = `https://i.ytimg.com/vi/${DEMO_VIDEO.id}/hqdefault.jpg`;

export function DemoVideoSection() {
  const [playing, setPlaying] = useState(false);
  const [thumbSrc, setThumbSrc] = useState(THUMB_MAXRES);
  const sectionRef = useRef<HTMLElement | null>(null);
  const iframeRef = useRef<HTMLIFrameElement | null>(null);

  useEffect(() => {
    if (playing) {
      iframeRef.current?.focus();
    }
  }, [playing]);

  useLayoutEffect(() => {
    const section = sectionRef.current;
    if (!section) return;

    const mm = gsap.matchMedia();

    mm.add(
      {
        motion: "(prefers-reduced-motion: no-preference)",
        desktop: "(min-width: 768px)",
      },
      (context) => {
        const { motion, desktop } = context.conditions ?? {};
        if (!motion) return;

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
          .from(".demo-line", {
            yPercent: 112,
            opacity: 0,
            duration: 0.9,
          })
          .from(
            ".demo-lead",
            {
              y: 22,
              opacity: 0,
              duration: 0.72,
            },
            "-=0.5"
          )
          .from(
            ".demo-frame-entrance",
            {
              y: 36,
              scale: 0.95,
              opacity: 0,
              duration: 0.9,
              ease: "power2.out",
            },
            "-=0.45"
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
          .fromTo(".demo-header-parallax", { y: desktop ? 44 : 20 }, { y: desktop ? -42 : -20 }, 0)
          .fromTo(
            ".demo-frame-parallax",
            { y: desktop ? 56 : 24, scale: desktop ? 0.945 : 0.975 },
            { y: desktop ? -38 : -18, scale: desktop ? 1.02 : 1.01 },
            0
          )
          .fromTo(".demo-caption-parallax", { y: desktop ? 34 : 16 }, { y: desktop ? -22 : -10 }, 0);

        const thumbParallax = section.querySelector<HTMLElement>(".demo-thumb-parallax");
        if (thumbParallax) {
          parallax.fromTo(
            thumbParallax,
            { yPercent: -6, scale: 1.14 },
            { yPercent: 6, scale: 1.14 },
            0
          );
        }
      }, section);

        return () => ctx.revert();
      }
    );

    return () => mm.revert();
  }, []);

  const fallbackThumb = () => {
    if (thumbSrc !== THUMB_HQ) {
      setThumbSrc(THUMB_HQ);
    }
  };

  const handleThumbLoad = (e: SyntheticEvent<HTMLImageElement>) => {
    // YouTube returns a 120×90 placeholder image when maxresdefault is unavailable.
    if (e.currentTarget.naturalWidth <= 120) {
      fallbackThumb();
    }
  };

  return (
    <section ref={sectionRef} id="demo" className="container" aria-labelledby="demo-heading">
      <div className="demo-header-parallax">
        <div className="section-header-center">
          <h2 id="demo-heading" className="display-lg">
            <span className="echo-line-mask">
              <span className="demo-line echo-line">See Echo in action.</span>
            </span>
          </h2>
          <p className="lead-copy demo-lead">
            Watch a walkthrough of tab drift detection, the live voice call, and the session recap.
          </p>
        </div>
      </div>

      <div className="demo-video-shell">
        <div className="demo-frame-parallax">
          <div className="demo-frame-entrance">
            <div className="demo-video-frame">
              {playing ? (
                <iframe
                  ref={iframeRef}
                  className="demo-video-iframe"
                  src={`https://www.youtube-nocookie.com/embed/${DEMO_VIDEO.id}?autoplay=1&rel=0`}
                  title={DEMO_VIDEO.title}
                  allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
                  referrerPolicy="strict-origin-when-cross-origin"
                  allowFullScreen
                />
              ) : (
                <button
                  type="button"
                  className="demo-video-facade"
                  onClick={() => setPlaying(true)}
                  aria-label={`Play ${DEMO_VIDEO.title}`}
                >
                  <span className="demo-thumb-parallax" aria-hidden="true">
                    <img
                      src={thumbSrc}
                      alt="Echo demo video preview thumbnail"
                      className="demo-video-thumb"
                      loading="lazy"
                      decoding="async"
                      onLoad={handleThumbLoad}
                      onError={fallbackThumb}
                    />
                  </span>
                  <span className="demo-video-scrim" aria-hidden="true" />
                  <span className="demo-video-play" aria-hidden="true">
                    <PlayIcon size={28} />
                  </span>
                </button>
              )}
            </div>
          </div>
        </div>

        <div className="demo-caption-parallax">
          <div className="demo-video-caption">
            <span className="caption-meta">
              Privacy-enhanced YouTube embed · loads only when you press play
            </span>
            <a
              href={DEMO_VIDEO.url}
              target="_blank"
              rel="noreferrer"
              className="demo-video-external"
            >
              Watch on YouTube
              <ArrowRightIcon size={14} />
            </a>
          </div>
        </div>
      </div>
    </section>
  );
}
