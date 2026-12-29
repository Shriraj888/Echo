import { useEffect, useLayoutEffect, useRef, useState } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { HERO_LINKS, PLATFORMS, type PlatformId } from "../data/echoData";
import { ArrowRightIcon, CheckIcon } from "./Icons";

gsap.registerPlugin(ScrollTrigger);

const SETUP_CMD = "git clone https://github.com/Shriraj888/Echo.git && cd Echo && npm run setup";
const WORDMARK_LETTERS = [
  { char: "E", y: 84 },
  { char: "C", y: 122 },
  { char: "H", y: 68 },
  { char: "O", y: 138 },
] as const;

type FooterSectionProps = {
  onSelectPlatform?: (id: PlatformId) => void;
};

export function FooterSection({ onSelectPlatform }: FooterSectionProps) {
  const [status, setStatus] = useState<"" | "copied" | "failed">("");
  const footerRef = useRef<HTMLElement | null>(null);
  const timerRef = useRef<number | null>(null);

  useEffect(() => {
    return () => {
      if (timerRef.current !== null) window.clearTimeout(timerRef.current);
    };
  }, []);

  useLayoutEffect(() => {
    const footer = footerRef.current;
    if (!footer) return;

    const mm = gsap.matchMedia();

    mm.add(
      {
        motion: "(prefers-reduced-motion: no-preference)",
        desktop: "(min-width: 901px)",
      },
      (context) => {
        const { motion, desktop } = context.conditions ?? {};
        if (!motion) return;

        const ctx = gsap.context(() => {
          const parallax = gsap.timeline({
            defaults: { ease: "none", duration: 1 },
            scrollTrigger: {
              trigger: footer,
              start: "top bottom",
              end: "bottom bottom",
              scrub: 0.55,
              invalidateOnRefresh: true,
            },
          });

          // Mirrors the hero tuck-back: expands smoothly into place as the page reaches bottom
          parallax
            .fromTo(
              ".poster-footer",
              { scale: desktop ? 0.96 : 0.985 },
              { scale: 1 },
              0
            )
            .fromTo(
              ".poster-footer-bg",
              { yPercent: desktop ? -18 : -6, scale: desktop ? 1.1 : 1.04 },
              { yPercent: 0, scale: 1 },
              0
            )
            .fromTo(
              ".poster-footer-glow",
              { yPercent: 28, scale: 1.24, opacity: 0.35 },
              { yPercent: 0, scale: 1, opacity: 0.85 },
              0
            )
            .fromTo(
              ".poster-tagline-parallax",
              { y: desktop ? 56 : 30, opacity: 0.15 },
              { y: 0, opacity: 1 },
              0
            )
            .fromTo(
              ".poster-footer-base-parallax",
              { y: 24, opacity: 0.3 },
              { y: 0, opacity: 1 },
              0
            );

          // Staggered per-letter vertical parallax locks into crisp "ECHO" at bottom
          const letters = gsap.utils.toArray<HTMLElement>(".poster-wordmark-letter");
          letters.forEach((letter, idx) => {
            const spec = WORDMARK_LETTERS[idx];
            const startY = spec ? (desktop ? spec.y : Math.round(spec.y * 0.45)) : 60;
            parallax.fromTo(
              letter,
              { y: startY, opacity: 0.35 },
              { y: 0, opacity: 1 },
              0
            );
          });

          // Stepped column parallax across Product / Engineering / Project / Quick start
          const cols = gsap.utils.toArray<HTMLElement>(".poster-col-parallax");
          cols.forEach((col, idx) => {
            const startY = desktop ? 30 + idx * 14 : 22;
            parallax.fromTo(
              col,
              { y: startY, opacity: 0.25 },
              { y: 0, opacity: 1 },
              0
            );
          });
        }, footer);

        return () => ctx.revert();
      }
    );

    return () => mm.revert();
  }, []);

  const handleCopyCommand = async () => {
    let ok = true;
    try {
      await navigator.clipboard.writeText(SETUP_CMD);
    } catch {
      ok = false;
    }

    if (timerRef.current) window.clearTimeout(timerRef.current);
    setStatus(ok ? "copied" : "failed");
    timerRef.current = window.setTimeout(() => setStatus(""), 2200);
  };

  return (
    <footer ref={footerRef} className="poster-footer-wrap">
      <div className="poster-footer">
        <div className="poster-footer-bg" aria-hidden="true" />
        <div className="poster-footer-glow" aria-hidden="true" />

        <div className="poster-footer-top">
          <div className="poster-wordmark" aria-hidden="true">
            {WORDMARK_LETTERS.map((item) => (
              <span key={item.char} className="poster-wordmark-letter">
                {item.char}
              </span>
            ))}
          </div>
          <div className="poster-tagline-parallax">
            <p className="poster-tagline">Built for focus</p>
          </div>
        </div>

        <div className="poster-footer-grid">
          <nav className="poster-col poster-col-parallax" aria-label="Platform links">
            <h3 className="poster-heading">Platforms</h3>
            {PLATFORMS.map((platform) => {
              const hasDownload = platform.downloadUrl.trim().length > 0;
              return (
                <a
                  key={platform.id}
                  href={hasDownload ? platform.downloadUrl : "#platforms"}
                  onClick={() => onSelectPlatform?.(platform.id)}
                >
                  {platform.name}
                  {!hasDownload && <span className="poster-link-meta">Soon</span>}
                </a>
              );
            })}
          </nav>

          <nav className="poster-col poster-col-parallax" aria-label="Product links">
            <h3 className="poster-heading">Product</h3>
            <a href="#features">Features</a>
            <a href="#demo">Watch demo</a>
            <a href="#voices">Voices &amp; languages</a>
          </nav>

          <nav className="poster-col poster-col-parallax" aria-label="Engineering links">
            <h3 className="poster-heading">Engineering</h3>
            <a href="#tech">Architecture</a>
            <a href="#tech">Privacy &amp; safety</a>
            <a href="#setup">Quick start</a>
          </nav>

          <nav className="poster-col poster-col-parallax" aria-label="Project links">
            <h3 className="poster-heading">Project</h3>
            <a href={HERO_LINKS.repo} target="_blank" rel="noreferrer">
              GitHub
            </a>
            <a href={HERO_LINKS.demoVideo} target="_blank" rel="noreferrer">
              YouTube
            </a>
            <a href="#top">Back to top</a>
          </nav>

          <div className="poster-action-col poster-col-parallax">
            <h3 className="poster-heading">Quick start</h3>
            <p className="poster-action-sub">Clone, install, and start locally</p>
            <button
              type="button"
              className="poster-underline-action"
              onClick={() => void handleCopyCommand()}
              aria-label="Copy Echo setup command to clipboard"
            >
              <span className="poster-action-value">
                {status === "copied"
                  ? "Copied to clipboard"
                  : status === "failed"
                    ? "Copy failed"
                    : "npm run setup"}
              </span>
              <span className="poster-action-arrow" aria-hidden="true">
                {status === "copied" ? <CheckIcon size={22} /> : <ArrowRightIcon size={24} />}
              </span>
            </button>
            <span className="poster-sr-status" role="status">
              {status === "copied" ? "Copied setup command" : status === "failed" ? "Copy failed" : ""}
            </span>
          </div>
        </div>

        <div className="poster-footer-base-parallax">
          <div className="poster-footer-base">
            <span>Track 05 · Stop Procrastinating</span>
            <span>Sarvam AI Hackathon</span>
            <span>MIT License · © 2026 Echo</span>
            <span>Self-host on 127.0.0.1:8787 · Zero audio stored.</span>
          </div>
        </div>
      </div>
    </footer>
  );
}
