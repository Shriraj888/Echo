import { useEffect, useLayoutEffect, useRef, useState } from "react";
import { HERO_LINKS, NAV_LINKS } from "../data/echoData";
import { ArrowRightIcon, EchoMark, GitHubIcon } from "./Icons";

export function Navbar() {
  const anchorRef = useRef<HTMLDivElement | null>(null);
  const headerRef = useRef<HTMLElement | null>(null);
  const innerRef = useRef<HTMLDivElement | null>(null);
  const menuRef = useRef<HTMLUListElement | null>(null);
  const menuButtonRef = useRef<HTMLButtonElement | null>(null);
  const [activeId, setActiveId] = useState<string>("");
  const [isScrolled, setIsScrolled] = useState(false);
  const [isWide, setIsWide] = useState(true);
  const [menuOpen, setMenuOpen] = useState(false);
  const menuOpenRef = useRef(false);

  useEffect(() => {
    menuOpenRef.current = menuOpen;
    if (menuOpen) {
      anchorRef.current?.classList.remove("is-hidden");
    }
  }, [menuOpen]);

  const syncMenuFallbackTop = () => {
    const btn = menuButtonRef.current;
    const menu = menuRef.current;
    if (!btn || !menu) return;
    const bottom = Math.ceil(btn.getBoundingClientRect().bottom);
    if (bottom > 0) {
      menu.style.setProperty("--menu-fallback-top", `${bottom}px`);
    }
  };

  // Adaptive inline/collapsed switch — runs before paint to avoid nav flash on mobile.
  useLayoutEffect(() => {
    const header = headerRef.current;
    const inner = innerRef.current;
    const menu = menuRef.current;
    if (!header || !inner || !menu) return;

    let rafId = 0;
    let lastMeasuredWidth = -1;

    const syncLayout = (force = false) => {
      rafId = 0;
      const currentWidth = Math.round(header.getBoundingClientRect().width);
      // Ignore vertical/padding transitions so scrolling never flickers or re-toggles the popover.
      if (!force && currentWidth === lastMeasuredWidth) return;
      lastMeasuredWidth = currentWidth;

      const hadWideClass = header.classList.contains("is-wide");
      const wasOpen =
        !hadWideClass &&
        (() => {
          try {
            return menu.matches(":popover-open");
          } catch {
            return false;
          }
        })();

      header.classList.add("is-measuring");
      header.classList.add("is-wide");
      menu.removeAttribute("popover");

      void inner.offsetWidth;
      const fits = inner.scrollWidth <= inner.clientWidth + 2;

      if (!fits) {
        header.classList.remove("is-wide");
        menu.setAttribute("popover", "auto");
        syncMenuFallbackTop();
        if (wasOpen && typeof menu.showPopover === "function") {
          try {
            menu.showPopover();
          } catch {
            // Ignore unsupported popover edge cases.
          }
        }
      } else if (wasOpen) {
        setMenuOpen(false);
      }

      setIsWide((prev) => (prev === fits ? prev : fits));
      requestAnimationFrame(() => header.classList.remove("is-measuring"));
    };

    const scheduleSync = () => {
      if (!rafId) rafId = requestAnimationFrame(() => syncLayout(false));
    };

    syncLayout(true);
    const ro = new ResizeObserver(scheduleSync);
    ro.observe(header);
    window.addEventListener("resize", scheduleSync, { passive: true });
    if (document.fonts?.ready) {
      void document.fonts.ready.then(() => syncLayout(true));
    }

    return () => {
      if (rafId) cancelAnimationFrame(rafId);
      ro.disconnect();
      window.removeEventListener("resize", scheduleSync);
    };
  }, []);

  // Efficient scroll handler: updates React state only when crossing the 32px threshold.
  useEffect(() => {
    const supportsScrollState =
      typeof CSS !== "undefined" && CSS.supports("container-type", "scroll-state");
    const bar = anchorRef.current;
    let lastY = window.scrollY;
    let scrolledState = lastY > 32;
    setIsScrolled(scrolledState);

    const onScroll = () => {
      const maxY = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
      const y = Math.max(0, Math.min(window.scrollY, maxY));

      const nextScrolled = y > 32;
      if (nextScrolled !== scrolledState) {
        scrolledState = nextScrolled;
        setIsScrolled(nextScrolled);
      }

      if (!supportsScrollState && bar && y !== lastY) {
        if (menuOpenRef.current) {
          bar.classList.remove("is-hidden");
        } else {
          bar.classList.toggle("is-hidden", y > lastY && y > bar.offsetHeight + 48);
        }
      }
      lastY = y;
    };

    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  // Track visible section in page order for aria-current state; clears above the first section.
  useEffect(() => {
    const sections = NAV_LINKS.map((link) => ({
      href: link.href,
      el: document.getElementById(link.href.slice(1)),
    })).filter((item): item is { href: (typeof NAV_LINKS)[number]["href"]; el: HTMLElement } => item.el !== null);
    if (!sections.length) return;

    let rafId = 0;

    const updateActive = () => {
      rafId = 0;
      const probeY = Math.min(260, window.innerHeight * 0.34);
      let nextActive = "";

      if (window.scrollY + window.innerHeight >= document.documentElement.scrollHeight - 24) {
        nextActive = sections[sections.length - 1]!.href;
      } else {
        for (const item of sections) {
          const rect = item.el.getBoundingClientRect();
          if (rect.top <= probeY && rect.bottom > probeY) {
            nextActive = item.href;
            break;
          }
        }
      }

      setActiveId((prev) => (prev === nextActive ? prev : nextActive));
    };

    const scheduleUpdate = () => {
      if (!rafId) rafId = requestAnimationFrame(updateActive);
    };

    updateActive();
    window.addEventListener("scroll", scheduleUpdate, { passive: true });
    window.addEventListener("resize", scheduleUpdate, { passive: true });

    return () => {
      if (rafId) cancelAnimationFrame(rafId);
      window.removeEventListener("scroll", scheduleUpdate);
      window.removeEventListener("resize", scheduleUpdate);
    };
  }, []);

  // Keep React aria-expanded / visual state synced with native popover toggle events.
  useEffect(() => {
    const menu = menuRef.current;
    if (!menu) return;

    const onToggle = (e: Event) => {
      const open = (e as ToggleEvent).newState === "open";
      setMenuOpen(open);
      if (open) syncMenuFallbackTop();
    };

    menu.addEventListener("toggle", onToggle);
    return () => menu.removeEventListener("toggle", onToggle);
  }, []);

  const closeMenuIfPopover = () => {
    const menu = menuRef.current;
    if (!menu || headerRef.current?.classList.contains("is-wide")) return;
    if (typeof menu.hidePopover === "function") {
      try {
        menu.hidePopover();
      } catch {
        // Ignore when already closed.
      }
    }
  };

  return (
    <div ref={anchorRef} className="nav-anchor">
      <header
        ref={headerRef}
        className={`site-header${isWide ? " is-wide" : ""}${isScrolled ? " is-scrolled" : ""}`}
      >
        <div ref={innerRef} className="header-inner">
          <a href="#top" className="brand-row header-brand">
            <EchoMark size={36} alt="" />
            <span className="header-brand-word">Echo</span>
          </a>

          <nav className="site-nav" aria-label="Primary">
            <button
              ref={menuButtonRef}
              type="button"
              className={`menu-button${menuOpen ? " is-open" : ""}`}
              aria-label={menuOpen ? "Close menu" : "Open menu"}
              aria-expanded={menuOpen}
              aria-controls="site-menu"
              popoverTarget="site-menu"
              popoverTargetAction="toggle"
              onClick={syncMenuFallbackTop}
            >
              <span className="menu-toggle-lines" aria-hidden="true">
                <span className="menu-toggle-line" />
                <span className="menu-toggle-line" />
              </span>
            </button>

            <ul
              ref={menuRef}
              id="site-menu"
              className="site-menu"
              {...(!isWide ? { popover: "auto" } : {})}
            >
              <li className="menu-sheet-header" style={{ "--menu-i": 0 } as React.CSSProperties}>
                <span className="brand-row menu-sheet-brand">
                  <EchoMark size={26} alt="" />
                  <span className="menu-sheet-title">Echo</span>
                </span>
                <button
                  type="button"
                  className="menu-sheet-close"
                  aria-label="Close menu"
                  popoverTarget="site-menu"
                  popoverTargetAction="hide"
                >
                  <span className="menu-sheet-close-lines" aria-hidden="true" />
                </button>
              </li>
              {NAV_LINKS.map((link, index) => (
                <li
                  key={link.href}
                  className="site-menu-item"
                  style={{ "--menu-i": index + 1 } as React.CSSProperties}
                >
                  <a
                    href={link.href}
                    aria-current={activeId === link.href ? "location" : undefined}
                    onClick={closeMenuIfPopover}
                  >
                    <span className="menu-item-index" aria-hidden="true">
                      0{index + 1}
                    </span>
                    <span className="menu-item-label">{link.label}</span>
                    <span className="menu-item-arrow" aria-hidden="true">
                      <ArrowRightIcon size={15} />
                    </span>
                  </a>
                </li>
              ))}
              <li
                className="header-cta-mobile header-mobile-actions"
                style={{ "--menu-i": NAV_LINKS.length + 1 } as React.CSSProperties}
              >
                <a
                  href={HERO_LINKS.repo}
                  target="_blank"
                  rel="noreferrer"
                  className="header-icon-btn header-mobile-icon"
                  aria-label="Echo on GitHub"
                  onClick={closeMenuIfPopover}
                >
                  <GitHubIcon size={20} />
                </a>
                <a
                  href="#platforms"
                  className="pill-btn pill-btn--primary header-mobile-cta"
                  onClick={closeMenuIfPopover}
                >
                  <span>Get Echo</span>
                  <ArrowRightIcon size={15} />
                </a>
              </li>
            </ul>
          </nav>

          <div className="header-actions-desktop">
            <a
              href={HERO_LINKS.repo}
              target="_blank"
              rel="noreferrer"
              className="header-icon-btn"
              aria-label="Echo on GitHub"
            >
              <GitHubIcon size={22} />
            </a>
            <a href="#platforms" className="pill-btn pill-btn--primary pill-btn--sm">
              Get Echo
            </a>
          </div>
        </div>
      </header>
    </div>
  );
}
