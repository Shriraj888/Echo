import { useEffect, useLayoutEffect, useRef, useState } from "react";
import { HERO_LINKS, NAV_LINKS } from "../data/echoData";
import { EchoMark, GitHubIcon, MenuIcon } from "./Icons";

export function Navbar() {
  const anchorRef = useRef<HTMLDivElement | null>(null);
  const headerRef = useRef<HTMLElement | null>(null);
  const innerRef = useRef<HTMLDivElement | null>(null);
  const menuRef = useRef<HTMLUListElement | null>(null);
  const [activeId, setActiveId] = useState<string>("");
  const [isScrolled, setIsScrolled] = useState(false);

  // Adaptive inline/collapsed switch — runs before paint to avoid nav flash on mobile.
  useLayoutEffect(() => {
    const header = headerRef.current;
    const inner = innerRef.current;
    const menu = menuRef.current;
    if (!header || !inner || !menu) return;

    let rafId = 0;

    const syncLayout = () => {
      rafId = 0;
      const wasWide = header.classList.contains("is-wide");
      const wasOpen =
        !wasWide &&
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
        if (wasOpen && typeof menu.showPopover === "function") {
          try {
            menu.showPopover();
          } catch {
            // Ignore unsupported popover edge cases.
          }
        }
      }

      requestAnimationFrame(() => header.classList.remove("is-measuring"));
    };

    const scheduleSync = () => {
      if (!rafId) rafId = requestAnimationFrame(syncLayout);
    };

    syncLayout();
    const ro = new ResizeObserver(scheduleSync);
    ro.observe(header);
    window.addEventListener("resize", scheduleSync, { passive: true });
    if (document.fonts?.ready) {
      void document.fonts.ready.then(scheduleSync);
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
        bar.classList.toggle("is-hidden", y > lastY && y > bar.offsetHeight + 48);
      }
      lastY = y;
    };

    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  // Track visible section for aria-current state.
  useEffect(() => {
    const ids = NAV_LINKS.map((l) => l.href.slice(1));
    const sections = ids
      .map((id) => document.getElementById(id))
      .filter((el): el is HTMLElement => el !== null);
    if (!sections.length || typeof IntersectionObserver === "undefined") return;

    const io = new IntersectionObserver(
      (entries) => {
        const visible = entries
          .filter((e) => e.isIntersecting)
          .sort((a, b) => b.intersectionRatio - a.intersectionRatio);
        if (visible[0]?.target.id) {
          setActiveId(`#${visible[0].target.id}`);
        }
      },
      { rootMargin: "-20% 0px -55% 0px", threshold: [0.1, 0.35, 0.6] }
    );
    sections.forEach((s) => io.observe(s));
    return () => io.disconnect();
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
      <header ref={headerRef} className={`site-header is-wide${isScrolled ? " is-scrolled" : ""}`}>
        <div ref={innerRef} className="header-inner">
          <a href="#top" className="brand-row header-brand">
            <EchoMark size={36} />
            <span className="header-brand-word">Echo</span>
          </a>

          <nav className="site-nav" aria-label="Primary">
            <button
              type="button"
              className="menu-button"
              aria-controls="site-menu"
              popoverTarget="site-menu"
              popoverTargetAction="toggle"
            >
              <MenuIcon size={15} />
              <span>Menu</span>
            </button>

            <ul ref={menuRef} id="site-menu" className="site-menu">
              {NAV_LINKS.map((link) => (
                <li key={link.href}>
                  <a
                    href={link.href}
                    aria-current={activeId === link.href ? "true" : undefined}
                    onClick={closeMenuIfPopover}
                  >
                    {link.label}
                  </a>
                </li>
              ))}
              <li className="header-cta-mobile header-mobile-actions">
                <a
                  href={HERO_LINKS.repo}
                  target="_blank"
                  rel="noreferrer"
                  className="header-icon-btn"
                  aria-label="Echo on GitHub"
                  title="GitHub"
                  onClick={closeMenuIfPopover}
                >
                  <GitHubIcon size={22} />
                </a>
                <a
                  href="#platforms"
                  className="pill-btn pill-btn--primary pill-btn--sm header-mobile-cta"
                  onClick={closeMenuIfPopover}
                >
                  Get Echo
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
              title="GitHub"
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
