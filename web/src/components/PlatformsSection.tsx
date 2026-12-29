import {
  useCallback,
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
  type KeyboardEvent,
} from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { useDlParallax } from "../hooks/useDlParallax";
import {
  BACKEND_SETUP_STEPS,
  PLATFORMS,
  type PlatformId,
  type PlatformInfo,
  type PlatformInstallStep,
} from "../data/echoData";
import {
  AndroidIcon,
  CheckIcon,
  ChromeIcon,
  CopyIcon,
  WindowsIcon,
} from "./Icons";

gsap.registerPlugin(ScrollTrigger);

type PlatformsSectionProps = {
  activePlatform?: PlatformId;
  onPlatformChange?: (id: PlatformId) => void;
};

const CARD_META: Record<PlatformId, { heading: string; badge: string }> = {
  android: { heading: "Android App", badge: "App-level" },
  windows: { heading: "Windows App", badge: "Apps + Bridge" },
  chrome: { heading: "Chrome Extension", badge: "Local-first" },
};

const COMPACT_REQUIREMENTS: Record<PlatformId, string> = {
  android: "Flutter 3.47+ · Android SDK (API 36) · Device or emulator",
  windows: "Flutter 3.47+ · Visual Studio C++ desktop workload",
  chrome: "Node.js 20+ · Google Chrome · Sarvam AI key",
};

function PlatformIcon({ id, size = 18 }: { id: PlatformId; size?: number }) {
  if (id === "android") return <AndroidIcon size={size} />;
  if (id === "windows") return <WindowsIcon size={Math.max(13, size - 2)} />;
  return <ChromeIcon size={size} />;
}

function TerminalGlyph() {
  return (
    <svg
      width={14}
      height={14}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d="m4 17 6-6-6-6" />
      <path d="M12 19h8" />
    </svg>
  );
}

type CommandRowProps = {
  step: PlatformInstallStep;
  copyKey: string;
  copiedState: "" | "ok" | "err" | undefined;
  icon: React.ReactNode;
  onCopy: (key: string, text: string, label: string) => void;
};

function CommandRow({ step, copyKey, copiedState, icon, onCopy }: CommandRowProps) {
  const isOk = copiedState === "ok";
  const isErr = copiedState === "err";

  return (
    <div className="dl-cmd-group">
      <div className="dl-cmd-label">
        <span className="dl-cmd-label-icon" aria-hidden="true">
          {icon}
        </span>
        <span>{step.title}</span>
      </div>
      <div className="dl-cmd-box">
        <pre className="dl-cmd-pre">
          <code>{step.code}</code>
        </pre>
        <button
          type="button"
          className="dl-copy-btn"
          data-state={copiedState || undefined}
          aria-label={isOk ? `Copied ${step.copyLabel}` : `Copy ${step.copyLabel}`}
          title={isOk ? "Copied" : isErr ? "Copy failed" : "Copy command"}
          onClick={() => onCopy(copyKey, step.code, step.copyLabel)}
        >
          {isOk ? <CheckIcon size={16} /> : <CopyIcon size={15} />}
        </button>
      </div>
      <p className="dl-cmd-note">{step.note}</p>
    </div>
  );
}

function PlatformSpecs({ platform }: { platform: PlatformInfo }) {
  return (
    <dl className="dl-specs">
      <div className="dl-spec-row">
        <dt>Watches</dt>
        <dd>{platform.watches}</dd>
      </div>
      <div className="dl-spec-row">
        <dt>On reject</dt>
        <dd>{platform.onReject}</dd>
      </div>
      <div className="dl-spec-row">
        <dt>Permissions</dt>
        <dd>{platform.permissionsNote}</dd>
      </div>
      <div className="dl-spec-row">
        <dt>Backend</dt>
        <dd>{platform.backendNote}</dd>
      </div>
    </dl>
  );
}

export function PlatformsSection({
  activePlatform,
  onPlatformChange,
}: PlatformsSectionProps) {
  const [internalId, setInternalId] = useState<PlatformId>("chrome");
  const selectedId = activePlatform ?? internalId;
  const selectedIndex = Math.max(
    0,
    PLATFORMS.findIndex((p) => p.id === selectedId)
  );
  const selectedPlatform = PLATFORMS[selectedIndex] ?? PLATFORMS[0];

  const [copied, setCopied] = useState<Record<string, "" | "ok" | "err">>({});
  const [announcement, setAnnouncement] = useState("");
  const [indicator, setIndicator] = useState<{ left: number; width: number }>({
    left: 0,
    width: 0,
  });

  const sectionRef = useRef<HTMLElement | null>(null);
  const canvasRef = useRef<HTMLDivElement | null>(null);
  const tabListRef = useRef<HTMLDivElement | null>(null);
  const tabRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const timersRef = useRef<Record<string, number>>({});
  const didMountRef = useRef(false);

  useDlParallax(sectionRef, canvasRef);

  const selectPlatform = (id: PlatformId) => {
    if (activePlatform === undefined) {
      setInternalId(id);
    }
    onPlatformChange?.(id);
  };

  const measureIndicator = useCallback(() => {
    const activeEl = tabRefs.current[selectedIndex];
    const listEl = tabListRef.current;
    if (!activeEl || !listEl) return;
    setIndicator({
      left: activeEl.offsetLeft,
      width: activeEl.offsetWidth,
    });
  }, [selectedIndex]);

  useLayoutEffect(() => {
    measureIndicator();
  }, [measureIndicator]);

  useEffect(() => {
    const listEl = tabListRef.current;
    if (!listEl) return;

    const ro = new ResizeObserver(() => measureIndicator());
    ro.observe(listEl);
    tabRefs.current.forEach((btn) => {
      if (btn) ro.observe(btn);
    });
    window.addEventListener("resize", measureIndicator);

    return () => {
      ro.disconnect();
      window.removeEventListener("resize", measureIndicator);
    };
  }, [measureIndicator]);

  useEffect(() => {
    if (!didMountRef.current) {
      didMountRef.current = true;
      return;
    }
    const rafId = requestAnimationFrame(() => {
      ScrollTrigger.refresh();
    });
    return () => cancelAnimationFrame(rafId);
  }, [selectedId]);

  useEffect(() => {
    const timers = timersRef.current;
    return () => {
      Object.values(timers).forEach((timerId) => window.clearTimeout(timerId));
    };
  }, []);

  useLayoutEffect(() => {
    const section = sectionRef.current;
    if (!section) return;

    const mm = gsap.matchMedia();

    mm.add("(prefers-reduced-motion: no-preference)", () => {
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
          .from(".dl-title", { y: 26, opacity: 0, duration: 0.78 })
          .from(".dl-subtitle", { y: 14, opacity: 0, duration: 0.6 }, "-=0.52")
          .from(".dl-tabs-wrap", { y: 14, opacity: 0, duration: 0.56 }, "-=0.45")
          .from(".dl-showcase", { y: 20, opacity: 0, duration: 0.64 }, "-=0.42")
          .from(".dl-cli-card", { y: 34, opacity: 0, duration: 0.76 }, "-=0.46");
      }, section);

      return () => ctx.revert();
    });

    return () => mm.revert();
  }, []);

  const handleTabKeyDown = (event: KeyboardEvent<HTMLButtonElement>, index: number) => {
    const count = PLATFORMS.length;
    let nextIndex = -1;

    if (event.key === "ArrowRight") {
      nextIndex = (index + 1) % count;
    } else if (event.key === "ArrowLeft") {
      nextIndex = (index - 1 + count) % count;
    } else if (event.key === "Home") {
      nextIndex = 0;
    } else if (event.key === "End") {
      nextIndex = count - 1;
    } else if (event.key === "Enter" || event.key === " ") {
      event.preventDefault();
      const current = PLATFORMS[index];
      if (current) selectPlatform(current.id);
      return;
    }

    if (nextIndex >= 0) {
      event.preventDefault();
      const target = PLATFORMS[nextIndex];
      if (target) {
        selectPlatform(target.id);
        tabRefs.current[nextIndex]?.focus();
      }
    }
  };

  const copyText = (key: string, text: string, label: string) => {
    void (async () => {
      let ok = true;
      try {
        await navigator.clipboard.writeText(text);
      } catch {
        ok = false;
      }

      const prev = timersRef.current[key];
      if (prev) window.clearTimeout(prev);

      setCopied((prevState) => ({ ...prevState, [key]: ok ? "ok" : "err" }));
      setAnnouncement(ok ? `Copied ${label}` : `Failed to copy ${label}`);

      timersRef.current[key] = window.setTimeout(() => {
        setCopied((prevState) => ({ ...prevState, [key]: "" }));
        setAnnouncement("");
      }, 2000);
    })();
  };

  const hasDownload = selectedPlatform
    ? selectedPlatform.downloadUrl.trim().length > 0
    : false;

  return (
    <section
      ref={sectionRef}
      id="platforms"
      className="dl-wrap"
      aria-labelledby="platforms-heading"
    >
      <div ref={canvasRef} className="dl-canvas">
        <div className="dl-parallax-bg" aria-hidden="true" />
        <div className="dl-parallax-dots" aria-hidden="true">
          <div className="dl-dots-pointer" />
        </div>
        <div className="dl-parallax-glow" aria-hidden="true">
          <div className="dl-glow-pointer" />
        </div>

        <div className="dl-header-parallax">
          <div className="dl-header">
            <h2 id="platforms-heading" className="dl-title">
              Download Echo
            </h2>
            <p className="dl-subtitle">Echo, wherever you drift.</p>
          </div>
        </div>

        <div className="dl-tabs-parallax">
          <div className="dl-tabs-wrap">
            <div
              ref={tabListRef}
              className="dl-tabs"
              role="tablist"
              aria-label="Choose a platform"
            >
              {PLATFORMS.map((platform, idx) => {
                const isSelected = platform.id === selectedId;
                return (
                  <button
                    key={platform.id}
                    ref={(el) => {
                      tabRefs.current[idx] = el;
                    }}
                    id={`dl-tab-${platform.id}`}
                    type="button"
                    role="tab"
                    className="dl-tab"
                    aria-selected={isSelected}
                    aria-controls={`dl-panel-${platform.id}`}
                    tabIndex={isSelected ? 0 : -1}
                    onClick={() => selectPlatform(platform.id)}
                    onFocus={() => selectPlatform(platform.id)}
                    onKeyDown={(event) => handleTabKeyDown(event, idx)}
                  >
                    <span className="dl-tab-icon" aria-hidden="true">
                      <PlatformIcon id={platform.id} size={17} />
                    </span>
                    <span>{platform.name}</span>
                  </button>
                );
              })}
              <span
                className="dl-tab-indicator"
                aria-hidden="true"
                style={{
                  width: `${indicator.width}px`,
                  transform: `translateX(${indicator.left}px)`,
                  opacity: indicator.width > 0 ? 1 : 0,
                }}
              />
            </div>
          </div>
        </div>

        {selectedPlatform && (
          <div className="dl-showcase-parallax">
            <div className="dl-showcase">
              <div className="dl-product-row">
                <span className="dl-product-name">Echo for {selectedPlatform.name}</span>
                <span className="dl-pill-badge">{selectedPlatform.builtWith}</span>
              </div>

              {hasDownload ? (
                <a
                  href={selectedPlatform.downloadUrl}
                  className="dl-primary-btn"
                >
                  <span className="dl-primary-btn-icon" aria-hidden="true">
                    <PlatformIcon id={selectedPlatform.id} size={20} />
                  </span>
                  <span>{selectedPlatform.ctaLabel}</span>
                </a>
              ) : (
                <button
                  type="button"
                  className="dl-primary-btn dl-primary-btn--disabled"
                  disabled
                >
                  <span className="dl-primary-btn-icon" aria-hidden="true">
                    <PlatformIcon id={selectedPlatform.id} size={20} />
                  </span>
                  <span>{selectedPlatform.ctaLabel}</span>
                </button>
              )}

              <p className="dl-req-line">
                <span>{COMPACT_REQUIREMENTS[selectedPlatform.id]}</span>
                {selectedPlatform.footerLinkHref && selectedPlatform.footerLinkLabel && (
                  <>
                    <span className="dl-req-sep" aria-hidden="true">
                      ·
                    </span>
                    <a
                      href={selectedPlatform.footerLinkHref}
                      target="_blank"
                      rel="noreferrer"
                      className="dl-inline-link"
                    >
                      {selectedPlatform.footerLinkLabel}
                    </a>
                  </>
                )}
              </p>

              <a href="#setup" className="dl-secondary-link">
                {selectedPlatform.id === "chrome"
                  ? "Jump to setup commands ↓"
                  : "Run from source instructions ↓"}
              </a>
            </div>
          </div>
        )}

        <div className="dl-card-parallax">
          <div id="setup" className="dl-cli-card">
          {PLATFORMS.map((platform) => {
            const isSelected = platform.id === selectedId;
            const meta = CARD_META[platform.id];
            const needsSeparateBackend = platform.id !== "chrome";

            return (
              <div
                key={platform.id}
                id={`dl-panel-${platform.id}`}
                role="tabpanel"
                aria-labelledby={`dl-tab-${platform.id}`}
                hidden={!isSelected}
                className="dl-tabpanel"
              >
                <div className="dl-card-grid">
                  <div className="dl-card-info">
                    <div className="dl-card-title-row">
                      <h3 className="dl-card-title">{meta.heading}</h3>
                      <span className="dl-pill-badge dl-pill-badge--card">
                        {meta.badge}
                      </span>
                    </div>
                    <p className="dl-card-desc">{platform.shortDescription}</p>
                    <PlatformSpecs platform={platform} />
                  </div>

                  <div className="dl-card-commands">
                    {platform.installSteps.map((step) => (
                      <CommandRow
                        key={step.id}
                        step={step}
                        copyKey={step.id}
                        copiedState={copied[step.id]}
                        icon={<PlatformIcon id={platform.id} size={14} />}
                        onCopy={copyText}
                      />
                    ))}
                  </div>
                </div>

                {needsSeparateBackend && (
                  <div className="dl-card-divider">
                    <div className="dl-card-grid">
                      <div className="dl-card-info">
                        <div className="dl-card-title-row">
                          <h3 className="dl-card-title">Echo Backend</h3>
                          <span className="dl-pill-badge dl-pill-badge--card">
                            Self-host
                          </span>
                        </div>
                        <p className="dl-card-desc">
                          Optional if you already have a live Echo backend URL to enter in
                          Settings. Starts locally on <code>http://127.0.0.1:8787</code>.
                        </p>
                      </div>

                      <div className="dl-card-commands">
                        {BACKEND_SETUP_STEPS.map((step) => {
                          const key = `${platform.id}-${step.id}`;
                          return (
                            <CommandRow
                              key={key}
                              step={step}
                              copyKey={key}
                              copiedState={copied[key]}
                              icon={<TerminalGlyph />}
                              onCopy={copyText}
                            />
                          );
                        })}
                      </div>
                    </div>
                  </div>
                )}
              </div>
            );
          })}
          </div>
        </div>

        <span className="dl-sr-status" role="status" aria-live="polite">
          {announcement}
        </span>
      </div>
    </section>
  );
}
