import { useEffect, useRef, useState } from "react";
import { NAV_LINKS } from "../data/echoData";
import { AlibiMark, MenuIcon } from "./Icons";

export function Navbar() {
  const stickyRef = useRef<HTMLDivElement | null>(null);
  const headerRef = useRef<HTMLElement | null>(null);
  const innerRef = useRef<HTMLDivElement | null>(null);
  const menuRef = useRef<HTMLUListElement | null>(null);
  const [activeId, setActiveId] = useState<string>("");
  const [isStuck, setIsStuck] = useState(false);

  // Adaptive wide/collapsed measurement matching modern navbar pattern.
  useEffect(() => {
    const header = headerRef.current;
    const inner = innerRef.current;
    const menu = menuRef.current;
    if (!header || !inner || !menu) return;

    let lastHeaderWidth = 0;

    const syncLayout = (force = false) => {
      const nextWidth = header.clientWidth;
      const wasWide = header.classList.contains("is-wide");
      if (!force && !wasWide && nextWidth <= lastHeaderWidth) return;
      lastHeaderWidth = nextWidth;

      const wasOpen =
        !wasWide &&
        typeof menu.matches === "function" &&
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

      const fits = inner.scrollWidth <= inner.clientWidth + 1;
      if (!fits) {
        header.classList.remove("is-wide");
        menu.setAttribute("popover", "auto");
        if (wasOpen && typeof menu.showPopover === "function") {
          try {
            menu.showPopover();
          } catch {
            // Ignore if browser doesn't support popover API.
          }
        }
      }

      requestAnimationFrame(() => header.classList.remove("is-measuring"));
    };

    syncLayout(true);
    const ro = new ResizeObserver(() => syncLayout(false));
    ro.observe(header);
    ro.observe(menu);

    return () => ro.disconnect();
  }, []);

  // Scroll-state fallback for browsers without CSS scroll-state queries.
  useEffect(() => {
    const onScroll = () => setIsStuck(window.scrollY > 12);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  // Track visible section for aria-current indicator.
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
    <div ref={stickyRef} className={`site-header-sticky${isStuck ? " is-stuck" : ""}`}>
      <header ref={headerRef} className="site-header">
        <div className="container">
          <div ref={innerRef} className="header-inner">
            <a href="#top" className="brand-row">
              <span className="brand-mark">
                <AlibiMark size={30} />
              </span>
              <span className="brand-word">Echo</span>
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

              <ul
                ref={menuRef}
                id="site-menu"
                className="site-menu"
                popover="auto"
              >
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
                <li className="header-cta-mobile">
                  <a href="#quick-start" className="btn btn-primary btn-pill btn-sm" style={{ width: "100%" }} onClick={closeMenuIfPopover}>
                    Quick Start
                  </a>
                </li>
              </ul>

              <a href="#quick-start" className="btn btn-primary btn-pill btn-sm header-cta-desktop">
                Quick Start
              </a>
            </nav>
          </div>
        </div>
        <div className="deck-progress-track" aria-hidden="true">
          <div className="deck-progress-fill" />
        </div>
      </header>
    </div>
  );
}
