import { useEffect } from "react";

const LERP_FACTOR = 0.078;
const WHEEL_MULTIPLIER = 0.78;
const STOP_EPSILON = 0.4;
const SCROLL_KEYS = new Set(["ArrowUp", "ArrowDown", "PageUp", "PageDown", "Home", "End", " "]);

function canScrollInternally(el: HTMLElement | null, deltaY: number): boolean {
  let node: HTMLElement | null = el;
  while (node && node !== document.body && node !== document.documentElement) {
    const style = window.getComputedStyle(node);
    const overflowY = style.overflowY;
    const scrollable =
      (overflowY === "auto" || overflowY === "scroll" || overflowY === "overlay") &&
      node.scrollHeight > node.clientHeight + 1;

    if (scrollable) {
      const atTop = node.scrollTop <= 0;
      const atBottom = node.scrollTop + node.clientHeight >= node.scrollHeight - 1;
      if ((deltaY < 0 && !atTop) || (deltaY > 0 && !atBottom)) {
        return true;
      }
    }
    node = node.parentElement;
  }
  return false;
}

function getNormalizedDeltaY(e: WheelEvent): number {
  if (e.deltaMode === 1) return e.deltaY * 16;
  if (e.deltaMode === 2) return e.deltaY * window.innerHeight;
  return e.deltaY;
}

function getMaxScrollY(): number {
  return Math.max(0, document.documentElement.scrollHeight - window.innerHeight);
}

/**
 * Lightweight, dependency-free smooth & slightly weighted wheel scroller.
 * - Active only on fine-pointer desktop devices with no reduced-motion preference.
 * - Leaves touch scrolling, scrollbar drag, keyboard navigation, and inner scrollers native.
 * - Glides in-page #anchor links cleanly without cancelling on DPR-rounded scroll events.
 */
export function useSmoothScroll() {
  useEffect(() => {
    const prefersReduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const isFinePointer = window.matchMedia("(pointer: fine)").matches;
    if (prefersReduced || !isFinePointer) return;

    const root = document.documentElement;
    root.classList.add("is-smooth-scroll");

    let currentY = window.scrollY;
    let targetY = window.scrollY;
    let rafId = 0;
    let isAnimating = false;
    let ignoreScrollUntil = 0;
    let lastProgrammaticY = window.scrollY;

    const clampY = (y: number) => Math.max(0, Math.min(y, getMaxScrollY()));

    const stopLoop = () => {
      if (rafId) {
        cancelAnimationFrame(rafId);
        rafId = 0;
      }
      isAnimating = false;
      currentY = window.scrollY;
      targetY = window.scrollY;
    };

    const tick = () => {
      const delta = targetY - currentY;
      if (Math.abs(delta) <= STOP_EPSILON) {
        currentY = targetY;
        ignoreScrollUntil = performance.now() + 120;
        window.scrollTo({ top: currentY, behavior: "instant" });
        lastProgrammaticY = window.scrollY;
        isAnimating = false;
        rafId = 0;
        return;
      }

      currentY += delta * LERP_FACTOR;
      ignoreScrollUntil = performance.now() + 120;
      window.scrollTo({ top: currentY, behavior: "instant" });
      lastProgrammaticY = window.scrollY;
      rafId = requestAnimationFrame(tick);
    };

    const startLoop = () => {
      if (!isAnimating) {
        isAnimating = true;
        rafId = requestAnimationFrame(tick);
      }
    };

    const onWheel = (e: WheelEvent) => {
      if (e.ctrlKey || e.metaKey) return;
      if (Math.abs(e.deltaX) > Math.abs(e.deltaY)) return;

      const deltaY = getNormalizedDeltaY(e);
      if (deltaY === 0) return;

      const target = e.target instanceof HTMLElement ? e.target : null;
      if (canScrollInternally(target, deltaY)) return;

      e.preventDefault();
      if (!isAnimating) {
        currentY = window.scrollY;
        targetY = window.scrollY;
      }
      targetY = clampY(targetY + deltaY * WHEEL_MULTIPLIER);
      startLoop();
    };

    const onScroll = () => {
      if (performance.now() < ignoreScrollUntil) return;
      if (isAnimating && Math.abs(window.scrollY - lastProgrammaticY) <= 8) return;
      stopLoop();
    };

    const onUserInterrupt = (e: PointerEvent | KeyboardEvent) => {
      if (e instanceof KeyboardEvent) {
        const tag = (e.target as HTMLElement | null)?.tagName;
        if (tag === "INPUT" || tag === "TEXTAREA" || tag === "SELECT") return;
        if (SCROLL_KEYS.has(e.key)) stopLoop();
        return;
      }
      // Pointer down on the right-edge scrollbar cancels programmatic glide cleanly.
      if (e.clientX >= document.documentElement.clientWidth - 2) {
        stopLoop();
      }
    };

    const onAnchorClick = (e: MouseEvent) => {
      if (e.defaultPrevented || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) {
        return;
      }
      const el = e.target instanceof HTMLElement ? e.target.closest("a[href^='#']") : null;
      if (!(el instanceof HTMLAnchorElement)) return;
      const hash = el.getAttribute("href");
      if (!hash || hash === "#") return;

      const dest = hash === "#top" ? document.body : document.getElementById(hash.slice(1));
      if (!dest) return;

      e.preventDefault();
      const scrollPad = 84;
      const nextY = hash === "#top" ? 0 : dest.getBoundingClientRect().top + window.scrollY - scrollPad;
      currentY = window.scrollY;
      targetY = clampY(nextY);
      ignoreScrollUntil = performance.now() + 180;
      history.replaceState(null, "", hash);
      startLoop();
    };

    const onResize = () => {
      targetY = clampY(targetY);
      currentY = clampY(currentY);
    };

    window.addEventListener("wheel", onWheel, { passive: false });
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onResize, { passive: true });
    window.addEventListener("pointerdown", onUserInterrupt, { passive: true });
    window.addEventListener("keydown", onUserInterrupt, { passive: true });
    document.addEventListener("click", onAnchorClick);

    return () => {
      root.classList.remove("is-smooth-scroll");
      if (rafId) cancelAnimationFrame(rafId);
      window.removeEventListener("wheel", onWheel);
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", onResize);
      window.removeEventListener("pointerdown", onUserInterrupt);
      window.removeEventListener("keydown", onUserInterrupt);
      document.removeEventListener("click", onAnchorClick);
    };
  }, []);
}
