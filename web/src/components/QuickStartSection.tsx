import { useLayoutEffect, useRef, useState } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { HERO_LINKS } from "../data/echoData";

gsap.registerPlugin(ScrollTrigger);

type CopyKey = "install" | "dev" | "chrome";

const INSTALL_CMD = "git clone https://github.com/Shriraj888/Echo.git\ncd Echo && npm run setup";
const DEV_CMD = "npm run dev";
const CHROME_EXT_URL = "chrome://extensions";

export function QuickStartSection() {
  const [copied, setCopied] = useState<Record<CopyKey, "" | "ok" | "err">>({
    install: "",
    dev: "",
    chrome: "",
  });
  const [announcement, setAnnouncement] = useState("");
  const sectionRef = useRef<HTMLElement | null>(null);
  const timersRef = useRef<Partial<Record<CopyKey, number>>>({});

  useLayoutEffect(() => {
    const section = sectionRef.current;
    if (!section) return;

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
          const intro = gsap.timeline({
            defaults: { ease: "power3.out" },
            scrollTrigger: {
              trigger: section,
              start: "top 82%",
              once: true,
            },
          });

          intro
            .from(".qs-line", {
              yPercent: 112,
              opacity: 0,
              duration: 0.88,
            })
            .from(
              ".qs-lead",
              {
                y: 20,
                opacity: 0,
                duration: 0.7,
              },
              "-=0.48"
            )
            .from(
              ".qs-step-inner",
              {
                y: 28,
                opacity: 0,
                duration: 0.72,
                stagger: 0.12,
              },
              "-=0.42"
            )
            .from(
              ".qs-footer-inner",
              {
                y: 16,
                opacity: 0,
                duration: 0.6,
              },
              "-=0.35"
            );

          const parallax = gsap.timeline({
            defaults: { ease: "none", duration: 1 },
            scrollTrigger: {
              trigger: section,
              start: "top bottom",
              end: "bottom top",
              scrub: 0.3,
              invalidateOnRefresh: true,
            },
          });

          parallax.fromTo(".qs-header-parallax", { y: 42 }, { y: -40 }, 0);

          const steps = gsap.utils.toArray<HTMLElement>(".qs-step-parallax");
          steps.forEach((step, idx) => {
            if (desktop) {
              const startY = 34 + idx * 24;
              const endY = -30 - idx * 14;
              parallax.fromTo(step, { y: startY }, { y: endY }, 0);
            } else {
              parallax.fromTo(step, { y: 20 }, { y: -18 }, 0);
            }
          });
        }, section);

        return () => ctx.revert();
      }
    );

    return () => mm.revert();
  }, []);

  const copyText = async (key: CopyKey, text: string, label: string) => {
    let ok = true;
    try {
      await navigator.clipboard.writeText(text);
    } catch {
      ok = false;
    }

    const prev = timersRef.current[key];
    if (prev) window.clearTimeout(prev);

    setCopied((s) => ({ ...s, [key]: ok ? "ok" : "err" }));
    setAnnouncement(ok ? `Copied ${label}` : `Failed to copy ${label}`);

    timersRef.current[key] = window.setTimeout(() => {
      setCopied((s) => ({ ...s, [key]: "" }));
      setAnnouncement("");
    }, 2000);
  };

  const renderCopyLabel = (state: "" | "ok" | "err") =>
    state === "ok" ? "Copied" : state === "err" ? "Failed" : "Copy";

  return (
    <section ref={sectionRef} id="setup" className="container" aria-labelledby="setup-heading">
      <div className="qs-header-parallax">
        <div className="section-header-center qs-header">
          <h2 id="setup-heading" className="display-lg">
            <span className="echo-line-mask">
              <span className="qs-line echo-line">Run locally in minutes.</span>
            </span>
          </h2>
          <p className="lead-copy qs-lead">
            Requires Node 20+, Google Chrome, and a Sarvam AI API key.
          </p>
        </div>
      </div>

      <ol className="qs-row-grid">
        <li className="qs-step qs-step-parallax">
          <div className="qs-step-inner">
            <div className="qs-step-meta">
              <span className="qs-num" aria-hidden="true">01</span>
              <button
                type="button"
                className="qs-copy-link"
                data-state={copied.install || undefined}
                aria-label="Copy clone and setup commands"
                onClick={() => void copyText("install", INSTALL_CMD, "install commands")}
              >
                {renderCopyLabel(copied.install)}
              </button>
            </div>
            <h3 className="qs-step-title">Clone and install</h3>
            <pre className="qs-cmd-block">
              <code>{INSTALL_CMD}</code>
            </pre>
            <p className="qs-note">
              Installs dependencies, builds the extension, and creates <code>server/.env</code>.
            </p>
          </div>
        </li>

        <li className="qs-step qs-step-parallax">
          <div className="qs-step-inner">
            <div className="qs-step-meta">
              <span className="qs-num" aria-hidden="true">02</span>
              <button
                type="button"
                className="qs-copy-link"
                data-state={copied.dev || undefined}
                aria-label="Copy npm run dev command"
                onClick={() => void copyText("dev", DEV_CMD, "npm run dev")}
              >
                {renderCopyLabel(copied.dev)}
              </button>
            </div>
            <h3 className="qs-step-title">Add your key and start</h3>
            <pre className="qs-cmd-block">
              <code>{DEV_CMD}</code>
            </pre>
            <p className="qs-note">
              Set <code>SARVAM_API_KEY</code> in <code>server/.env</code> first. Serves on{" "}
              <code>127.0.0.1:8787</code>.
            </p>
          </div>
        </li>

        <li className="qs-step qs-step-parallax">
          <div className="qs-step-inner">
            <div className="qs-step-meta">
              <span className="qs-num" aria-hidden="true">03</span>
              <button
                type="button"
                className="qs-copy-link"
                data-state={copied.chrome || undefined}
                aria-label="Copy chrome://extensions URL"
                onClick={() => void copyText("chrome", CHROME_EXT_URL, "chrome://extensions")}
              >
                {renderCopyLabel(copied.chrome)}
              </button>
            </div>
            <h3 className="qs-step-title">Load the extension</h3>
            <pre className="qs-cmd-block">
              <code>{CHROME_EXT_URL}</code>
            </pre>
            <p className="qs-note">
              Turn on Developer mode, choose Load unpacked, and select <code>extension/dist</code>.
            </p>
          </div>
        </li>
      </ol>

      <div className="qs-footer qs-footer-inner">
        <a
          href={`${HERO_LINKS.repo}#quick-start`}
          target="_blank"
          rel="noreferrer"
          className="qs-text-link"
        >
          Read the full guide on GitHub
        </a>
      </div>

      <span className="qs-sr-status" role="status" aria-live="polite">
        {announcement}
      </span>
    </section>
  );
}
