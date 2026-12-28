import {
  useCallback,
  useEffect,
  useId,
  useLayoutEffect,
  useMemo,
  useRef,
  useState,
  type KeyboardEvent,
} from "react";
import { LANGUAGE_OPTIONS, type LanguageCode, type LanguageOption } from "../lib/types";

type LanguageSelectProps = {
  value: LanguageCode;
  onChange: (language: LanguageCode) => void;
  ariaLabel: string;
  variant?: "compact" | "wide";
  disabled?: boolean;
  id?: string;
  name?: string;
};

type MenuState = "closed" | "opening" | "open" | "closing";

type Placement = {
  top: number;
  left: number;
  origin: string;
};

type HighlightRect = {
  x: number;
  y: number;
  w: number;
  h: number;
  visible: boolean;
};

const CLOSE_MS = 140;
const CONFIRM_DELAY_MS = 45;
const GRID_COLS = 2;

const PREFERRED_ORDER: readonly LanguageCode[] = [
  "en-IN",
  "hinglish",
  "hi-IN",
  "bn-IN",
  "gu-IN",
  "kn-IN",
  "ml-IN",
  "mr-IN",
  "od-IN",
  "pa-IN",
  "ta-IN",
  "te-IN",
];

function buildOrderedOptions(): readonly LanguageOption[] {
  const byCode = new Map(LANGUAGE_OPTIONS.map((o) => [o.code, o]));
  const ordered = PREFERRED_ORDER.map((code) => byCode.get(code)).filter(
    (o): o is LanguageOption => Boolean(o)
  );
  for (const opt of LANGUAGE_OPTIONS) {
    if (!PREFERRED_ORDER.includes(opt.code)) ordered.push(opt);
  }
  return ordered;
}

const ORDERED_OPTIONS = buildOrderedOptions();

function prefersReducedMotion(): boolean {
  return (
    typeof window !== "undefined" &&
    window.matchMedia("(prefers-reduced-motion: reduce)").matches
  );
}

/**
 * Quiet, editorial 2-column language menu styled to sit naturally inside Echo's
 * frosted glass UI. Uses damped native motion, a single gliding hover surface,
 * and full keyboard + screen-reader listbox navigation.
 */
export function LanguageSelect({
  value,
  onChange,
  ariaLabel,
  variant = "compact",
  disabled = false,
  id,
  name = "language",
}: LanguageSelectProps) {
  const listboxId = useId();
  const triggerRef = useRef<HTMLButtonElement | null>(null);
  const popoverRef = useRef<HTMLDivElement | null>(null);
  const listRef = useRef<HTMLDivElement | null>(null);
  const optionRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const closeTimerRef = useRef<number | null>(null);
  const confirmTimerRef = useRef<number | null>(null);
  const rafOpenRef = useRef<number | null>(null);
  const typeaheadRef = useRef<{ buffer: string; timer: number | null }>({
    buffer: "",
    timer: null,
  });

  const [menuState, setMenuState] = useState<MenuState>("closed");
  const [activeIndex, setActiveIndex] = useState<number>(() =>
    Math.max(0, ORDERED_OPTIONS.findIndex((o) => o.code === value))
  );
  const [placement, setPlacement] = useState<Placement>({
    top: 0,
    left: 0,
    origin: "bottom left",
  });
  const [highlight, setHighlight] = useState<HighlightRect>({
    x: 0,
    y: 0,
    w: 0,
    h: 0,
    visible: false,
  });

  const primaryGroup = useMemo(() => ORDERED_OPTIONS.slice(0, 2), []);
  const indicGroup = useMemo(() => ORDERED_OPTIONS.slice(2), []);

  const isMounted = menuState !== "closed";
  const isOpen = menuState === "open";
  const selectedIndex = Math.max(
    0,
    ORDERED_OPTIONS.findIndex((o) => o.code === value)
  );
  const activeOption = ORDERED_OPTIONS[selectedIndex] ?? ORDERED_OPTIONS[0]!;

  const clearTimers = useCallback(() => {
    if (closeTimerRef.current !== null) {
      window.clearTimeout(closeTimerRef.current);
      closeTimerRef.current = null;
    }
    if (confirmTimerRef.current !== null) {
      window.clearTimeout(confirmTimerRef.current);
      confirmTimerRef.current = null;
    }
    if (rafOpenRef.current !== null) {
      window.cancelAnimationFrame(rafOpenRef.current);
      rafOpenRef.current = null;
    }
  }, []);

  const hideNativePopover = useCallback(() => {
    const el = popoverRef.current;
    if (!el) return;
    try {
      if (typeof el.hidePopover === "function" && el.matches(":popover-open")) {
        el.hidePopover();
      }
    } catch {
      // Browsers without Popover API fall back to fixed positioning.
    }
  }, []);

  const computePlacement = useCallback(() => {
    const trigger = triggerRef.current;
    const popover = popoverRef.current;
    if (!trigger || !popover) return;

    const tr = trigger.getBoundingClientRect();
    // Use untransformed layout dimensions so entry scale() never skews placement.
    const pw = popover.offsetWidth;
    const ph = popover.offsetHeight;
    const vw = window.innerWidth;
    const vh = window.innerHeight;
    const pad = 12;
    const gap = 8;

    const spaceAbove = tr.top - pad - gap;
    const spaceBelow = vh - tr.bottom - pad - gap;
    const openUp = spaceAbove >= ph || spaceAbove >= spaceBelow;

    let top = openUp ? tr.top - gap - ph : tr.bottom + gap;
    top = Math.max(pad, Math.min(vh - ph - pad, top));

    let left = tr.left;
    if (left + pw > vw - pad) {
      left = Math.max(pad, tr.right - pw);
    }
    left = Math.max(pad, Math.min(vw - pw - pad, left));

    const triggerCenterX = tr.left + tr.width / 2;
    const originX = Math.max(18, Math.min(pw - 18, triggerCenterX - left));
    const originY = openUp ? "100%" : "0%";

    setPlacement({
      top: Math.round(top),
      left: Math.round(left),
      origin: `${Math.round(originX)}px ${originY}`,
    });
  }, []);

  const syncHighlight = useCallback((idx: number) => {
    const container = listRef.current;
    const item = optionRefs.current[idx];
    if (!container || !item) return;

    // Walk offsetParent chain to .ld-list for exact untransformed layout coordinates.
    let x = 0;
    let y = 0;
    let el: HTMLElement | null = item;
    while (el && el !== container) {
      x += el.offsetLeft;
      y += el.offsetTop;
      el = el.offsetParent as HTMLElement | null;
    }

    setHighlight({
      x,
      y,
      w: item.offsetWidth,
      h: item.offsetHeight,
      visible: true,
    });
  }, []);

  const closeMenu = useCallback(
    (restoreFocus = false) => {
      if (menuState === "closed" || menuState === "closing") return;
      clearTimers();

      if (prefersReducedMotion()) {
        hideNativePopover();
        setMenuState("closed");
        if (restoreFocus) triggerRef.current?.focus();
        return;
      }

      setMenuState("closing");
      closeTimerRef.current = window.setTimeout(() => {
        hideNativePopover();
        setMenuState("closed");
        if (restoreFocus) triggerRef.current?.focus();
      }, CLOSE_MS);
    },
    [clearTimers, hideNativePopover, menuState]
  );

  const openMenu = useCallback(() => {
    if (disabled) return;
    clearTimers();
    const startIdx = Math.max(
      0,
      ORDERED_OPTIONS.findIndex((o) => o.code === value)
    );
    setActiveIndex(startIdx);
    setHighlight((prev) => ({ ...prev, visible: false }));
    setMenuState("opening");
  }, [clearTimers, disabled, value]);

  const toggleMenu = useCallback(() => {
    if (menuState === "open" || menuState === "opening") {
      closeMenu(true);
    } else {
      openMenu();
    }
  }, [closeMenu, menuState, openMenu]);

  const commitSelection = useCallback(
    (opt: LanguageOption) => {
      clearTimers();
      onChange(opt.code);
      if (prefersReducedMotion()) {
        hideNativePopover();
        setMenuState("closed");
        triggerRef.current?.focus();
        return;
      }
      confirmTimerRef.current = window.setTimeout(() => {
        closeMenu(true);
      }, CONFIRM_DELAY_MS);
    },
    [clearTimers, closeMenu, hideNativePopover, onChange]
  );

  useLayoutEffect(() => {
    if (menuState !== "opening") return;
    const popover = popoverRef.current;
    if (!popover) return;

    try {
      if (typeof popover.showPopover === "function" && !popover.matches(":popover-open")) {
        popover.showPopover();
      }
    } catch {
      // Fallback browsers render via position: fixed.
    }

    computePlacement();
    syncHighlight(activeIndex);

    rafOpenRef.current = window.requestAnimationFrame(() => {
      rafOpenRef.current = window.requestAnimationFrame(() => {
        setMenuState("open");
        optionRefs.current[activeIndex]?.focus({ preventScroll: true });
      });
    });
  }, [activeIndex, computePlacement, menuState, syncHighlight]);

  useLayoutEffect(() => {
    if (!isMounted) return;
    syncHighlight(activeIndex);
  }, [activeIndex, isMounted, syncHighlight]);

  useEffect(() => {
    if (disabled && isMounted) {
      clearTimers();
      hideNativePopover();
      setMenuState("closed");
    }
  }, [clearTimers, disabled, hideNativePopover, isMounted]);

  useEffect(() => {
    if (!isMounted) return;

    function onPointerDown(e: PointerEvent) {
      const target = e.target as Node | null;
      if (!target) return;
      if (triggerRef.current?.contains(target)) return;
      if (popoverRef.current?.contains(target)) return;
      closeMenu(false);
    }

    function onReposition() {
      computePlacement();
      syncHighlight(activeIndex);
    }

    function onScroll(e: Event) {
      const target = e.target;
      if (target instanceof Node && popoverRef.current?.contains(target)) return;
      onReposition();
    }

    document.addEventListener("pointerdown", onPointerDown, true);
    window.addEventListener("resize", onReposition);
    window.addEventListener("scroll", onScroll, true);
    return () => {
      document.removeEventListener("pointerdown", onPointerDown, true);
      window.removeEventListener("resize", onReposition);
      window.removeEventListener("scroll", onScroll, true);
    };
  }, [activeIndex, closeMenu, computePlacement, isMounted, syncHighlight]);

  useEffect(() => {
    return () => {
      clearTimers();
      if (typeaheadRef.current.timer !== null) {
        window.clearTimeout(typeaheadRef.current.timer);
      }
    };
  }, [clearTimers]);

  function moveFocus(nextIndex: number) {
    const count = ORDERED_OPTIONS.length;
    const wrapped = ((nextIndex % count) + count) % count;
    setActiveIndex(wrapped);
    optionRefs.current[wrapped]?.focus({ preventScroll: true });
  }

  function handleTriggerKeyDown(e: KeyboardEvent<HTMLButtonElement>) {
    if (disabled) return;
    if ((e.key === "Enter" || e.key === " ") && menuState === "opening") {
      e.preventDefault();
      return;
    }
    if (e.key === "ArrowUp" || e.key === "ArrowDown") {
      e.preventDefault();
      if (!isMounted) openMenu();
    } else if (e.key === "Escape" && isMounted) {
      e.preventDefault();
      closeMenu(true);
    }
  }

  function handleListKeyDown(e: KeyboardEvent<HTMLDivElement>) {
    const count = ORDERED_OPTIONS.length;
    if (e.key === "Escape") {
      e.preventDefault();
      closeMenu(true);
      return;
    }
    if (e.key === "Tab") {
      closeMenu(false);
      return;
    }
    if (e.key === "ArrowRight") {
      e.preventDefault();
      moveFocus(activeIndex + 1);
      return;
    }
    if (e.key === "ArrowLeft") {
      e.preventDefault();
      moveFocus(activeIndex - 1);
      return;
    }
    if (e.key === "ArrowDown") {
      e.preventDefault();
      const next = activeIndex + GRID_COLS;
      moveFocus(next < count ? next : activeIndex % GRID_COLS);
      return;
    }
    if (e.key === "ArrowUp") {
      e.preventDefault();
      const prev = activeIndex - GRID_COLS;
      if (prev >= 0) {
        moveFocus(prev);
      } else {
        const col = activeIndex % GRID_COLS;
        const lastInCol = col + Math.floor((count - 1 - col) / GRID_COLS) * GRID_COLS;
        moveFocus(lastInCol);
      }
      return;
    }
    if (e.key === "Home") {
      e.preventDefault();
      moveFocus(0);
      return;
    }
    if (e.key === "End") {
      e.preventDefault();
      moveFocus(count - 1);
      return;
    }
    if (e.key === "Enter" || e.key === " ") {
      e.preventDefault();
      const opt = ORDERED_OPTIONS[activeIndex];
      if (opt) commitSelection(opt);
      return;
    }
    if (e.key.length === 1 && !e.ctrlKey && !e.metaKey && !e.altKey) {
      const store = typeaheadRef.current;
      store.buffer += e.key.toLowerCase();
      if (store.timer !== null) window.clearTimeout(store.timer);
      store.timer = window.setTimeout(() => {
        store.buffer = "";
      }, 600);
      const match = ORDERED_OPTIONS.findIndex(
        (o) =>
          o.label.toLowerCase().startsWith(store.buffer) ||
          o.nativeLabel.toLowerCase().startsWith(store.buffer)
      );
      if (match >= 0) moveFocus(match);
    }
  }

  function renderOption(opt: LanguageOption, idx: number) {
    const selected = opt.code === value;
    const active = idx === activeIndex;
    const showNative = opt.nativeLabel !== opt.label;
    return (
      <button
        key={opt.code}
        ref={(el) => {
          optionRefs.current[idx] = el;
        }}
        type="button"
        role="option"
        tabIndex={active ? 0 : -1}
        aria-selected={selected}
        className="ld-item"
        data-selected={selected ? "true" : "false"}
        onPointerEnter={() => setActiveIndex(idx)}
        onFocus={() => setActiveIndex(idx)}
        onClick={() => commitSelection(opt)}
      >
        <span className="ld-item-check" aria-hidden="true">
          <svg
            viewBox="0 0 14 14"
            width="11"
            height="11"
            fill="none"
            stroke="currentColor"
            strokeWidth="1.9"
            strokeLinecap="round"
            strokeLinejoin="round"
          >
            <path d="M2.5 7.4 5.5 10.3 11.5 3.9" />
          </svg>
        </span>
        <span className="ld-item-name">{opt.label}</span>
        {showNative && <span className="ld-item-native">{opt.nativeLabel}</span>}
      </button>
    );
  }

  const hasNative = activeOption.nativeLabel !== activeOption.label;
  const triggerTitle = hasNative
    ? `${activeOption.label} · ${activeOption.nativeLabel}`
    : activeOption.label;

  return (
    <>
      {name && <input type="hidden" name={name} value={value} />}

      <button
        ref={triggerRef}
        id={id}
        type="button"
        className={`ld-trigger ${variant === "wide" ? "ld-trigger-wide" : "ld-trigger-compact"}`}
        aria-haspopup="listbox"
        aria-expanded={isOpen || menuState === "opening"}
        aria-controls={isMounted ? listboxId : undefined}
        aria-label={`${ariaLabel}: ${triggerTitle}`}
        title={triggerTitle}
        disabled={disabled}
        data-open={isOpen || menuState === "opening" ? "true" : "false"}
        onClick={toggleMenu}
        onKeyDown={handleTriggerKeyDown}
      >
        <span key={activeOption.code} className="ld-trigger-label">
          {variant === "compact" ? (
            <>
              <span className="ld-trigger-code">{activeOption.shortLabel}</span>
              <span className="ld-trigger-text">{activeOption.nativeLabel}</span>
            </>
          ) : (
            <>
              <span className="ld-trigger-text ld-trigger-text-strong">
                {activeOption.label}
              </span>
              {hasNative && (
                <span className="ld-trigger-sub">{activeOption.nativeLabel}</span>
              )}
            </>
          )}
        </span>

        <svg
          className="ld-trigger-chevron"
          width="11"
          height="11"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="2.1"
          strokeLinecap="round"
          strokeLinejoin="round"
          aria-hidden="true"
        >
          <path d="m6 9 6 6 6-6" />
        </svg>
      </button>

      {isMounted && (
        <div
          ref={popoverRef}
          {...({ popover: "manual" } as Record<string, string>)}
          className="ld-menu"
          data-state={menuState}
          style={{
            top: `${placement.top}px`,
            left: `${placement.left}px`,
            transformOrigin: placement.origin,
          }}
        >
          <div
            ref={listRef}
            id={listboxId}
            role="listbox"
            aria-label={ariaLabel}
            className="ld-list"
            onKeyDown={handleListKeyDown}
          >
            <span
              className="ld-highlight"
              aria-hidden="true"
              data-visible={highlight.visible ? "true" : "false"}
              style={{
                width: `${highlight.w}px`,
                height: `${highlight.h}px`,
                transform: `translate3d(${highlight.x}px, ${highlight.y}px, 0)`,
              }}
            />

            <div className="ld-group">
              {primaryGroup.map((opt, idx) => renderOption(opt, idx))}
            </div>

            <div className="ld-divider" role="presentation" />

            <div className="ld-group">
              {indicGroup.map((opt, offset) => renderOption(opt, primaryGroup.length + offset))}
            </div>
          </div>
        </div>
      )}
    </>
  );
}
