import { useRef, useState } from "react";
import { HERO_LINKS } from "../data/echoData";
import { ArrowRightIcon, CheckIcon } from "./Icons";

const SETUP_CMD = "git clone https://github.com/Shriraj888/Echo.git && cd Echo && npm run setup";

export function FooterSection() {
  const [status, setStatus] = useState<"" | "copied" | "failed">("");
  const timerRef = useRef<number | null>(null);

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
    <footer className="poster-footer-wrap">
      <div className="poster-footer reveal-on-scroll">
        <div className="poster-footer-top">
          <div className="poster-wordmark" aria-hidden="true">
            ECHO
          </div>
          <p className="poster-tagline">Built for focus</p>
        </div>

        <div className="poster-footer-grid">
          <nav className="poster-col" aria-label="Product links">
            <h3 className="poster-heading">Product</h3>
            <a href="#features">Features</a>
            <a href="#playground">Live call demo</a>
            <a href="#voices">Voices &amp; languages</a>
          </nav>

          <nav className="poster-col" aria-label="Engineering links">
            <h3 className="poster-heading">Engineering</h3>
            <a href="#tech">Architecture</a>
            <a href="#tech">Privacy &amp; safety</a>
            <a href="#setup">Quick start</a>
          </nav>

          <nav className="poster-col" aria-label="Project links">
            <h3 className="poster-heading">Project</h3>
            <a href={HERO_LINKS.repo} target="_blank" rel="noreferrer">
              GitHub
            </a>
            <a href={HERO_LINKS.demoVideo} target="_blank" rel="noreferrer">
              Demo video
            </a>
            <a href="#top">Back to top</a>
          </nav>

          <div className="poster-action-col">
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

        <div className="poster-footer-base">
          <span>Track 05 · Stop Procrastinating</span>
          <span>Sarvam AI Hackathon</span>
          <span>MIT License · © 2026 Echo</span>
          <span>Runs locally on 127.0.0.1:8787 · Zero audio stored.</span>
        </div>
      </div>
    </footer>
  );
}
