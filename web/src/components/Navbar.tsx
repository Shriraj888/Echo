import { useEffect, useRef, useState } from "react";
import { NAV_LINKS } from "../data/echoData";
import { EchoMark, MenuIcon } from "./Icons";

export function Navbar() {
  const anchorRef = useRef<HTMLDivElement | null>(null);
  const headerRef = useRef<HTMLElement | null>(null);
  const innerRef = useRef<HTMLDivElement | null>(null);
  const menuRef = useRef<HTMLUListElement | null>(null);
  const [activeId, setActiveId] = useState<string>("");

  // Adaptive wide/collapsed measurement without a hard-coded breakpoint.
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
            // Ignore unsupported popover edge cases.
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

  // Scroll-direction hide fallback for browsers lacking CSS scroll-state queries.
  useEffect(() => {
    if (typeof CSS !== "undefined" && CSS.supports("container-type", "scroll-state")) {
      return;
    }
    const bar = anchorRef.current;
    if (!bar) return;

    let lastY = window.scrollY;
    const onScroll = () => {
      const maxY = document.documentElement.scrollHeight - window.innerHeight;
      const y = Math.max(0, Math.min(window.scrollY, maxY));
      if (y === lastY) return;
      bar.classList.toggle("is-hidden", y > lastY && y > bar.offsetHeight + 16);
      lastY = y;
    };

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
    <div ref={anchorRef} className="nav-anchor">
      <header ref={headerRef} className="site-header">
        <div ref={innerRef} className="header-inner">
          <a href="#top" className="brand-row">
            <EchoMark size={26} />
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

            <ul ref={menuRef} id="site-menu" className="site-menu" popover="auto">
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
                <a
                  href="#setup"
                  className="pill-btn pill-btn--primary pill-btn--sm"
                  style={{ width: "100%" }}
                  onClick={closeMenuIfPopover}
                >
                  Run locally
                </a>
              </li>
            </ul>

            <a href="#setup" className="pill-btn pill-btn--primary pill-btn--sm header-cta-desktop">
              Run locally
            </a>
          </nav>
        </div>
      </header>
    </div>
  );
}
