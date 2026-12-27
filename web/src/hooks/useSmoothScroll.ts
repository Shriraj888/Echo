import { useEffect } from "react";

// Frame-rate independent exponential damping (rates in 1/s).
// Lower damping & multiplier = smoother, calmer, slightly slower scroll feel.
const WHEEL_DAMPING = 4.2;
const WHEEL_MULTIPLIER = 0.58;
const WHEEL_DELTA_CAP = 260;

const TOUCH_DRAG_DAMPING = 14;
const TOUCH_DRAG_MULTIPLIER = 0.72;
const TOUCH_COAST_DAMPING = 3.4;
const TOUCH_COAST_VELOCITY_SCALE = 0.8;
const MAX_FLING_SPEED = 2400; // px/s
const MIN_FLING_SPEED = 90; // px/s
const GESTURE_SLOP_PX = 5;
const VELOCITY_WINDOW_MS = 100;

const ANCHOR_DAMPING = 3.6;
const STOP_EPSILON = 0.35;
const MAX_DT = 0.05; // clamp tab-switch pauses to 50ms
const SCROLL_KEYS = new Set(["ArrowUp", "ArrowDown", "PageUp", "PageDown", "Home", "End", " "]);

type TouchGesture = "undecided" | "vertical" | "horizontal" | "native";
type TouchSample = { y: number; t: number };

function canScrollInternally(el: HTMLElement | null, deltaY: number): boolean {
  let node: HTMLElement | null = el;
  while (node && node !== document.body && node !== document.documentElement) {
    // Let open native popovers (e.g. mobile nav menu) handle their own scrolling.
    if (node.hasAttribute("popover")) {
      try {
        if (node.matches(":popover-open")) return true;
      } catch {
        // Ignore older browsers without :popover-open.
      }
    }

    const style = window.getComputedStyle(node);
    const overflowY = style.overflowY;
    const scrollable =
      (overflowY === "auto" || overflowY === "scroll" || overflowY === "overlay") &&
      node.scrollHeight > node.clientHeight + 1;

    if (scrollable) {
      const atTop = node.scrollTop <= 0.5;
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
  let dy = e.deltaY;
  if (e.deltaMode === 1) dy *= 16;
  else if (e.deltaMode === 2) dy *= window.innerHeight;
  return Math.sign(dy) * Math.min(Math.abs(dy), WHEEL_DELTA_CAP);
}

function getMaxScrollY(): number {
  return Math.max(0, document.documentElement.scrollHeight - window.innerHeight);
}

function getScrollPad(): number {
  return window.innerWidth >= 768 ? 84 : 76;
}

/**
 * Dependency-free, frame-rate-independent smooth & slightly weighted scroller
 * for both desktop (wheel/trackpad) and responsive touch devices (mobile/tablet).
 * - Respects prefers-reduced-motion: reduce (leaves scrolling fully native).
 * - Preserves horizontal table swipes, pinch-zoom, open popover menus, inner scrollers,
 *   pull-to-refresh at the top, keyboard navigation, and scrollbar drag.
 * - Glides in-page #anchor links calmly to the exact section offset.
 */
export function useSmoothScroll() {
  useEffect(() => {
    const motionQuery = window.matchMedia("(prefers-reduced-motion: reduce)");
    if (motionQuery.matches) return;

    const root = document.documentElement;
    root.classList.add("is-smooth-scroll");

    let currentY = window.scrollY;
    let targetY = window.scrollY;
    let activeDamping = WHEEL_DAMPING;
    let rafId = 0;
    let lastFrameTime = 0;
    let isAnimating = false;
    let ignoreScrollUntil = 0;
    let lastProgrammaticY = window.scrollY;

    // Touch gesture tracking
    let gesture: TouchGesture = "undecided";
    let startX = 0;
    let startY = 0;
    let lastTouchY = 0;
    let samples: TouchSample[] = [];

    const clampY = (y: number) => Math.max(0, Math.min(y, getMaxScrollY()));

    const stopLoop = () => {
      if (rafId) {
        cancelAnimationFrame(rafId);
        rafId = 0;
      }
      isAnimating = false;
      lastFrameTime = 0;
      currentY = window.scrollY;
      targetY = window.scrollY;
    };

    const applyScrollY = (y: number) => {
      ignoreScrollUntil = performance.now() + 140;
      window.scrollTo({ top: y, behavior: "instant" });
      lastProgrammaticY = window.scrollY;
    };

    const tick = (now: number) => {
      const dt = lastFrameTime ? Math.min(MAX_DT, Math.max(0.001, (now - lastFrameTime) / 1000)) : 1 / 60;
      lastFrameTime = now;

      // Clamp dynamically in case accordions/images changed document height mid-glide.
      targetY = clampY(targetY);
      const delta = targetY - currentY;

      if (Math.abs(delta) <= STOP_EPSILON) {
        currentY = targetY;
        applyScrollY(currentY);
        isAnimating = false;
        rafId = 0;
        lastFrameTime = 0;
        return;
      }

      const alpha = 1 - Math.exp(-activeDamping * dt);
      currentY += delta * alpha;
      applyScrollY(currentY);
      rafId = requestAnimationFrame(tick);
    };

    const startLoop = () => {
      if (!isAnimating) {
        isAnimating = true;
        lastFrameTime = 0;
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
      activeDamping = WHEEL_DAMPING;
      targetY = clampY(targetY + deltaY * WHEEL_MULTIPLIER);
      startLoop();
    };

    const recordTouchSample = (y: number, now: number) => {
      samples.push({ y, t: now });
      const cutoff = now - VELOCITY_WINDOW_MS;
      while (samples.length > 2 && samples[0]!.t < cutoff) {
        samples.shift();
      }
    };

    const onTouchStart = (e: TouchEvent) => {
      if (e.touches.length !== 1) {
        gesture = "native";
        samples = [];
        return;
      }

      const touch = e.touches[0]!;
      startX = touch.clientX;
      startY = touch.clientY;
      lastTouchY = touch.clientY;
      gesture = "undecided";
      samples = [{ y: touch.clientY, t: performance.now() }];

      // Catch active inertial coast naturally where the finger lands.
      if (isAnimating) {
        stopLoop();
      }
    };

    const onTouchMove = (e: TouchEvent) => {
      if (e.touches.length !== 1) {
        gesture = "native";
        return;
      }

      const touch = e.touches[0]!;
      const now = performance.now();

      if (gesture === "undecided") {
        const dx = touch.clientX - startX;
        const dy = touch.clientY - startY;
        if (Math.abs(dx) < GESTURE_SLOP_PX && Math.abs(dy) < GESTURE_SLOP_PX) {
          return;
        }

        if (Math.abs(dx) >= Math.abs(dy)) {
          gesture = "horizontal";
          return;
        }

        const stepY = lastTouchY - touch.clientY;
        const target = e.target instanceof HTMLElement ? e.target : null;
        if (canScrollInternally(target, stepY)) {
          gesture = "native";
          return;
        }

        const maxY = getMaxScrollY();
        // Preserve native pull-to-refresh at the top edge and bottom overscroll.
        if ((window.scrollY <= 0.5 && stepY < 0) || (window.scrollY >= maxY - 0.5 && stepY > 0)) {
          gesture = "native";
          return;
        }

        gesture = "vertical";
        currentY = window.scrollY;
        targetY = window.scrollY;
        activeDamping = TOUCH_DRAG_DAMPING;
      }

      if (gesture !== "vertical") {
        lastTouchY = touch.clientY;
        return;
      }

      if (e.cancelable) {
        e.preventDefault();
      }

      const stepY = lastTouchY - touch.clientY;
      lastTouchY = touch.clientY;
      recordTouchSample(touch.clientY, now);

      if (stepY !== 0) {
        activeDamping = TOUCH_DRAG_DAMPING;
        targetY = clampY(targetY + stepY * TOUCH_DRAG_MULTIPLIER);
        startLoop();
      }
    };

    const onTouchEnd = () => {
      if (gesture === "vertical" && samples.length >= 2) {
        const oldest = samples[0]!;
        const newest = samples[samples.length - 1]!;
        const dtMs = newest.t - oldest.t;

        if (dtMs >= 12) {
          const rawVelocity = ((oldest.y - newest.y) / dtMs) * 1000; // px/s, + = down
          if (Math.abs(rawVelocity) > MIN_FLING_SPEED) {
            const clampedV = Math.max(-MAX_FLING_SPEED, Math.min(rawVelocity, MAX_FLING_SPEED));
            activeDamping = TOUCH_COAST_DAMPING;
            targetY = clampY(targetY + (clampedV * TOUCH_COAST_VELOCITY_SCALE) / TOUCH_COAST_DAMPING);
            startLoop();
          }
        }
      }

      gesture = "undecided";
      samples = [];
    };

    const onTouchCancel = () => {
      gesture = "undecided";
      samples = [];
    };

    const onScroll = () => {
      if (performance.now() < ignoreScrollUntil) return;
      if (isAnimating && Math.abs(window.scrollY - lastProgrammaticY) <= 10) return;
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
      const scrollPad = getScrollPad();
      const nextY = hash === "#top" ? 0 : dest.getBoundingClientRect().top + window.scrollY - scrollPad;
      currentY = window.scrollY;
      targetY = clampY(nextY);
      activeDamping = ANCHOR_DAMPING;
      ignoreScrollUntil = performance.now() + 200;
      history.replaceState(null, "", hash);
      startLoop();
    };

    const onResize = () => {
      targetY = clampY(targetY);
      currentY = clampY(currentY);
    };

    const cleanup = () => {
      root.classList.remove("is-smooth-scroll");
      if (rafId) cancelAnimationFrame(rafId);
      window.removeEventListener("wheel", onWheel);
      window.removeEventListener("touchstart", onTouchStart);
      window.removeEventListener("touchmove", onTouchMove);
      window.removeEventListener("touchend", onTouchEnd);
      window.removeEventListener("touchcancel", onTouchCancel);
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", onResize);
      window.removeEventListener("pointerdown", onUserInterrupt);
      window.removeEventListener("keydown", onUserInterrupt);
      document.removeEventListener("click", onAnchorClick);
    };

    const onMotionChange = () => {
      if (motionQuery.matches) cleanup();
    };

    window.addEventListener("wheel", onWheel, { passive: false });
    window.addEventListener("touchstart", onTouchStart, { passive: true });
    window.addEventListener("touchmove", onTouchMove, { passive: false });
    window.addEventListener("touchend", onTouchEnd, { passive: true });
    window.addEventListener("touchcancel", onTouchCancel, { passive: true });
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onResize, { passive: true });
    window.addEventListener("pointerdown", onUserInterrupt, { passive: true });
    window.addEventListener("keydown", onUserInterrupt, { passive: true });
    document.addEventListener("click", onAnchorClick);
    motionQuery.addEventListener("change", onMotionChange);

    return () => {
      motionQuery.removeEventListener("change", onMotionChange);
      cleanup();
    };
  }, []);
}
