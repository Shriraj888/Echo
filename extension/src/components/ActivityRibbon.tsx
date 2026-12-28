import {
  useState,
  useRef,
  useEffect,
  useLayoutEffect,
  useId,
  useMemo,
  type CSSProperties,
  type PointerEvent,
  type ReactNode,
} from "react";
import "./ActivityRibbon.css";

export type ActivityPoint = { label: string; value: number };

export interface ActivityRibbonProps {
  data: ActivityPoint[];
  headerContent?: ReactNode;
  unit?: string;
  subtitle?: string;
  index?: number;
  defaultIndex?: number;
  onIndexChange?: (index: number, point: ActivityPoint) => void;
  formatValue?: (value: number) => string;
  color?: string;
  ariaLabel?: string;
  height?: number;
  strokeWidth?: number;
  showGrid?: boolean;
  showDelta?: boolean;
  rounded?: boolean;
  showRange?: boolean;
  /** Optional fixed ceiling (e.g. 100 for percentages) so low values stay low and spikes read honestly. */
  maxValue?: number;
  /** Zoom Y-axis smoothly around the series so both subtle waves and big spikes read clearly. */
  autoDomain?: boolean;
  /** Minimum vertical span when autoDomain is enabled (default 40). */
  minSpan?: number;
  /** Optional horizontal dashed threshold line (same unit as values, e.g. 65 for drift trigger). */
  threshold?: number;
  /** Optional label positioned at the right end of the threshold line (e.g. "65%"). */
  thresholdLabel?: string;
  /** Curve wave smoothness (0 = straight segments, 0.35–0.5 = flowing wavy spikes/dips). */
  waveTension?: number;
  /** Invert delta sentiment (true for drift: rising value is worse/coral, falling is better/aqua). */
  invertDelta?: boolean;
  className?: string;
}

const defaultFormat = (v: number) => `${Math.round(v)}%`;
const clamp = (i: number, n: number) => Math.max(0, Math.min(n - 1, Math.round(i)));
const clampY = (val: number) => Math.max(2, Math.min(98, val));

function Readout({ text, index, measure }: { text: string; index: number; measure: string }) {
  const [roll, setRoll] = useState({
    from: { text, index },
    to: { text, index },
    direction: 1,
    position: 0,
    velocity: 0,
  });
  const target = useRef({ text, index });
  const start = useRef(() => {});

  useLayoutEffect(() => {
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)");
    const wheel = {
      from: target.current,
      to: target.current,
      direction: 1,
      position: 0,
      velocity: 0,
    };
    let frame = 0;
    let last = 0;

    function settle() {
      cancelAnimationFrame(frame);
      frame = 0;
      wheel.from = wheel.to = target.current;
      wheel.position = wheel.velocity = 0;
      setRoll({ ...wheel });
    }

    function tick(now: number) {
      const goal = target.current;
      const reverse = (goal.index - wheel.from.index) * wheel.direction < 0;
      const dest =
        goal.text === wheel.from.text
          ? 0
          : goal.text === wheel.to.text
            ? 1
            : reverse
              ? -1
              : 2;
      const dt = Math.max(0, Math.min((now - last) / 1000, 0.05));
      last = now;
      const rate = dest === 2 || dest === -1 ? 16 : 24;
      const distance = wheel.position - dest;
      const slope = wheel.velocity + rate * distance;
      const decay = Math.exp(-rate * dt);
      wheel.position = dest + (distance + slope * dt) * decay;
      wheel.velocity = (wheel.velocity - rate * slope * dt) * decay;
      if (dest === 2 && wheel.position >= 1) {
        wheel.from = wheel.to;
        wheel.to = goal;
        wheel.position -= 1;
      } else if (dest === -1 && wheel.position <= 0) {
        wheel.to = wheel.from;
        wheel.from = goal;
        wheel.position += 1;
      }
      if ((dest === 0 && wheel.position < 0.002) || (dest === 1 && wheel.position > 0.998)) {
        settle();
        return;
      }
      setRoll({ ...wheel });
      frame = requestAnimationFrame(tick);
    }

    start.current = () => {
      const next = target.current;
      if (reduced.matches) {
        settle();
        return;
      }
      if (frame) {
        if (wheel.position < 0.03 && (next.index - wheel.from.index) * wheel.direction > 0) {
          wheel.to = next;
        }
        return;
      }
      if (next.text === wheel.from.text) {
        wheel.from = next;
        return;
      }
      wheel.direction = next.index >= wheel.from.index ? 1 : -1;
      wheel.to = next;
      last = performance.now();
      frame = requestAnimationFrame(tick);
    };

    reduced.addEventListener("change", settle);
    return () => {
      cancelAnimationFrame(frame);
      reduced.removeEventListener("change", settle);
    };
  }, []);

  useLayoutEffect(() => {
    target.current = { text, index };
    start.current();
  }, [text, index]);

  const before = Array.from(roll.from.text);
  const after = Array.from(roll.to.text);
  const aligned = before.length === after.length;
  const blur = Math.min(1.05, Math.abs(roll.velocity) * 0.072);
  const style = (offset: number): CSSProperties => {
    const y = (offset - roll.position) * roll.direction;
    return {
      transform: `translateY(${y * 84}%) scaleY(${1 - y * y * 0.15})`,
      opacity: Math.min(1, (1 - Math.abs(y)) * 2.5),
      filter: blur > 0.1 ? `blur(${blur.toFixed(2)}px)` : undefined,
    };
  };

  return (
    <span className="activity-ribbon__number" data-measure={measure}>
      <span className="activity-ribbon__digits">
        {(aligned ? before : [roll.from.text]).map((char, i) => {
          const next = aligned ? after[i] : roll.to.text;
          return (
            <span className="activity-ribbon__glyph" key={i}>
              {char === next ? (
                char
              ) : (
                <>
                  <span className="activity-ribbon__digit" style={style(0)}>
                    {char}
                  </span>
                  <span className="activity-ribbon__ghost" style={style(1)} data-in={next} />
                </>
              )}
            </span>
          );
        })}
      </span>
    </span>
  );
}

function computeDomain(
  values: number[],
  maxValue: number | undefined,
  autoDomain: boolean,
  minSpan: number
) {
  const ceiling = typeof maxValue === "number" && maxValue > 0 ? maxValue : undefined;
  if (!autoDomain) {
    if (ceiling !== undefined) return { min: 0, max: ceiling };
    const peak = values.reduce((m, v) => Math.max(m, v), 0) || 1;
    const order = 10 ** Math.floor(Math.log10(peak));
    return { min: 0, max: Math.ceil(peak / order) * order };
  }

  const dataMin = values.reduce((m, v) => Math.min(m, v), Infinity);
  const dataMax = values.reduce((m, v) => Math.max(m, v), -Infinity);
  if (!Number.isFinite(dataMin) || !Number.isFinite(dataMax)) {
    return { min: 0, max: ceiling ?? 100 };
  }

  const rawSpan = dataMax - dataMin;
  const pad = Math.max(8, rawSpan * 0.16);
  let min = dataMin - pad;
  let max = dataMax + pad;

  if (max - min < minSpan) {
    const mid = (min + max) / 2;
    min = mid - minSpan / 2;
    max = mid + minSpan / 2;
  }

  if (min < 0) {
    max = Math.min(ceiling ?? max + -min, max + -min);
    min = 0;
  }
  if (ceiling !== undefined && max > ceiling) {
    min = Math.max(0, min - (max - ceiling));
    max = ceiling;
  }

  min = Math.max(0, Math.floor(min / 5) * 5);
  max = Math.ceil(max / 5) * 5;
  if (ceiling !== undefined) max = Math.min(ceiling, max);
  if (max <= min) max = min + minSpan;

  return { min, max };
}

type BezierSeg = { y0: number; c1y: number; c2y: number; y1: number };

/** Builds a flowing Catmull-Rom-to-cubic-Bezier path from normalized SVG Y coordinates. */
function buildWaveFromY(y: number[], rounded: boolean, waveTension: number) {
  const last = y.length - 1;
  const step = 1000 / Math.max(1, last);
  const tension = rounded ? Math.max(0, Math.min(0.6, waveTension)) : 0;

  const segments: BezierSeg[] = [];
  const dParts: string[] = [];

  if (last <= 0) {
    const flatY = y[0] ?? 50;
    dParts.push(`M0 ${flatY.toFixed(2)}H1000`);
  } else {
    dParts.push(`M0 ${y[0]!.toFixed(2)}`);
    for (let i = 0; i < last; i++) {
      const p0 = y[Math.max(0, i - 1)]!;
      const p1 = y[i]!;
      const p2 = y[i + 1]!;
      const p3 = y[Math.min(last, i + 2)]!;

      const x0 = i * step;
      const x1 = (i + 1) * step;

      if (!rounded || tension === 0) {
        segments.push({ y0: p1, c1y: p1, c2y: p2, y1: p2 });
        dParts.push(`L${x1.toFixed(2)} ${p2.toFixed(2)}`);
      } else {
        const c1y = clampY(p1 + ((p2 - p0) / 6) * (tension / 0.35));
        const c2y = clampY(p2 - ((p3 - p1) / 6) * (tension / 0.35));
        const c1x = x0 + step / 3;
        const c2x = x1 - step / 3;
        segments.push({ y0: p1, c1y, c2y, y1: p2 });
        dParts.push(
          `C${c1x.toFixed(2)} ${c1y.toFixed(2)} ${c2x.toFixed(2)} ${c2y.toFixed(2)} ${x1.toFixed(2)} ${p2.toFixed(2)}`
        );
      }
    }
  }

  const sampleY = (f: number) => {
    if (last < 1) return y[0] ?? 50;
    const clampedF = Math.max(0, Math.min(1, f));
    const i = Math.min(Math.floor(clampedF * last), last - 1);
    const u = clampedF * last - i;
    const seg = segments[i];
    if (!seg) return y[0] ?? 50;
    if (!rounded || tension === 0) return seg.y0 + (seg.y1 - seg.y0) * u;
    const mu = 1 - u;
    return (
      mu * mu * mu * seg.y0 +
      3 * mu * mu * u * seg.c1y +
      3 * mu * u * u * seg.c2y +
      u * u * u * seg.y1
    );
  };

  return { d: dParts.join(""), sampleY };
}

/** Resamples a Y-array smoothly to a target length so curve morphs never pop when points arrive. */
function resampleY(src: number[], targetLen: number): number[] {
  if (targetLen <= 0) return [];
  if (src.length === 0) return new Array<number>(targetLen).fill(92);
  if (src.length === targetLen) return src.slice();
  if (src.length === 1) return new Array<number>(targetLen).fill(src[0]!);

  const out = new Array<number>(targetLen);
  const srcLast = src.length - 1;
  const dstLast = Math.max(1, targetLen - 1);
  for (let i = 0; i < targetLen; i++) {
    const pos = (i / dstLast) * srcLast;
    const lo = Math.floor(pos);
    const hi = Math.min(srcLast, lo + 1);
    const t = pos - lo;
    out[i] = src[lo]! + (src[hi]! - src[lo]!) * t;
  }
  return out;
}

export function ActivityRibbon({
  data,
  headerContent,
  unit = "",
  subtitle,
  index,
  defaultIndex,
  onIndexChange,
  formatValue = defaultFormat,
  color = "#62aef0",
  ariaLabel = "Drift history",
  height = 74,
  strokeWidth = 2.25,
  rounded = true,
  showGrid = true,
  showDelta = true,
  showRange = true,
  maxValue = 100,
  autoDomain = false,
  minSpan = 40,
  threshold,
  thresholdLabel,
  waveTension = 0.44,
  invertDelta = false,
  className = "",
}: ActivityRibbonProps) {
  const n = data.length;
  const [cursor, setCursor] = useState(defaultIndex ?? Math.max(0, n - 1));
  const selected = clamp(index ?? cursor, n);
  const [engaged, setEngaged] = useState(false);

  const domain = useMemo(() => {
    const values = data.map((p) => Math.max(0, p.value));
    return computeDomain(values, maxValue, autoDomain, minSpan);
  }, [data, maxValue, autoDomain, minSpan]);

  const targetY = useMemo(() => {
    const span = Math.max(1, domain.max - domain.min);
    const yPad = 4;
    const ySpan = 100 - yPad * 2;
    return data.map((p) => {
      const norm = Math.max(0, Math.min(1, (Math.max(0, p.value) - domain.min) / span));
      return yPad + (1 - norm) * ySpan;
    });
  }, [data, domain]);

  const valueToY = (val: number) => {
    const span = Math.max(1, domain.max - domain.min);
    const norm = (val - domain.min) / span;
    if (norm < 0 || norm > 1) return null;
    return 4 + (1 - norm) * 92;
  };

  const initialGraphic = useMemo(
    () => buildWaveFromY(targetY, rounded, waveTension),
    // Initial path string for SSR/first paint; live morphing writes directly to refs below.
    // eslint-disable-next-line react-hooks/exhaustive-deps
    []
  );

  const measure = useMemo(
    () =>
      data.reduce((widest, p) => {
        const next = formatValue(p.value);
        return next.length > widest.length ? next : widest;
      }, "100%"),
    [data, formatValue]
  );

  const id = useId().replace(/:/g, "");
  const plotRef = useRef<HTMLDivElement>(null);
  const bgPathRef = useRef<SVGPathElement>(null);
  const fgPathRef = useRef<SVGPathElement>(null);
  const areaPathRef = useRef<SVGPathElement>(null);

  const fraction = n > 1 ? selected / (n - 1) : 0.5;
  const layoutLabelsRef = useRef<(f: number) => void>(() => {});

  // Single ref-driven 60 fps animation engine for entrance sweep, curve morphing, and dot glide.
  const animRef = useRef<{
    currentY: number[];
    targetY: number[];
    progress: number;
    targetX: number;
    rounded: boolean;
    waveTension: number;
    mounted: boolean;
    rafId: number;
    lastTime: number;
  }>({
    // Start wave gently near the baseline on mount so it blooms upward organically.
    currentY: targetY.map(() => 92),
    targetY,
    progress: 0,
    targetX: fraction,
    rounded,
    waveTension,
    mounted: false,
    rafId: 0,
    lastTime: 0,
  });

  const kickAnimRef = useRef<() => void>(() => {});

  useEffect(() => {
    const plotEl = plotRef.current;
    if (!plotEl) return;
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)");

    const applyFrame = (yArr: number[], xFrac: number) => {
      const state = animRef.current;
      const wave = buildWaveFromY(yArr, state.rounded, state.waveTension);
      bgPathRef.current?.setAttribute("d", wave.d);
      fgPathRef.current?.setAttribute("d", wave.d);
      areaPathRef.current?.setAttribute("d", `${wave.d}L1000 100H0Z`);
      plotEl.style.setProperty("--ac-x", `${(xFrac * 100).toFixed(3)}%`);
      plotEl.style.setProperty("--ac-y", `${wave.sampleY(xFrac).toFixed(3)}%`);
      layoutLabelsRef.current(xFrac);
    };

    const tick = (now: number) => {
      const state = animRef.current;
      state.rafId = 0;

      const dt = state.lastTime ? Math.max(0, Math.min((now - state.lastTime) / 1000, 0.05)) : 0.016;
      state.lastTime = now;

      if (reduced.matches) {
        state.currentY = state.targetY.slice();
        state.progress = state.targetX;
        applyFrame(state.currentY, state.progress);
        return;
      }

      // Smooth exponential damping: snappy for scrubbing X, velvety for blooming/morphing Y.
      const kX = 1 - Math.exp(-dt * (state.mounted ? 18 : 6.5));
      const kY = 1 - Math.exp(-dt * (state.mounted ? 10 : 7.5));

      let maxDiff = 0;
      const cur = state.currentY;
      const tgt = state.targetY;
      for (let i = 0; i < tgt.length; i++) {
        const diff = tgt[i]! - (cur[i] ?? tgt[i]!);
        cur[i] = (cur[i] ?? tgt[i]!) + diff * kY;
        const abs = Math.abs(diff);
        if (abs > maxDiff) maxDiff = abs;
      }

      const dx = state.targetX - state.progress;
      state.progress += dx * kX;
      const xSettled = Math.abs(dx) < 0.0008;
      const ySettled = maxDiff < 0.08;

      if (xSettled) state.progress = state.targetX;
      if (ySettled) state.currentY = state.targetY.slice();

      applyFrame(state.currentY, state.progress);

      if (!xSettled || !ySettled) {
        state.rafId = requestAnimationFrame(tick);
      } else {
        state.mounted = true;
        state.lastTime = 0;
      }
    };

    kickAnimRef.current = () => {
      const state = animRef.current;
      if (reduced.matches) {
        if (state.rafId) {
          cancelAnimationFrame(state.rafId);
          state.rafId = 0;
        }
        state.mounted = true;
        state.currentY = state.targetY.slice();
        state.progress = state.targetX;
        applyFrame(state.currentY, state.progress);
        return;
      }
      if (!state.rafId) {
        state.lastTime = 0;
        state.rafId = requestAnimationFrame(tick);
      }
    };

    // Start entrance wave bloom & left-to-right ribbon sweep on mount.
    kickAnimRef.current();

    const onReduceChange = () => kickAnimRef.current();
    reduced.addEventListener("change", onReduceChange);
    return () => {
      reduced.removeEventListener("change", onReduceChange);
      if (animRef.current.rafId) {
        cancelAnimationFrame(animRef.current.rafId);
        animRef.current.rafId = 0;
      }
      kickAnimRef.current = () => {};
    };
  }, []);

  // Update morph targets whenever data/domain/options change.
  useEffect(() => {
    const state = animRef.current;
    state.rounded = rounded;
    state.waveTension = waveTension;
    if (state.currentY.length !== targetY.length) {
      state.currentY = resampleY(state.currentY, targetY.length);
    }
    state.targetY = targetY;
    kickAnimRef.current();
  }, [targetY, rounded, waveTension]);

  // Update scrubber X target smoothly whenever selected index changes.
  useEffect(() => {
    animRef.current.targetX = fraction;
    kickAnimRef.current();
  }, [fraction]);

  useEffect(() => {
    const el = plotRef.current;
    const stamp = el?.querySelector<HTMLElement>("[data-stamp]");
    if (!el || !stamp || !showRange) return;
    const ticks = Array.from(el.querySelectorAll<HTMLElement>("[data-tick]"));
    const resize = () => {
      const width = el.clientWidth;
      const half = stamp.offsetWidth / 2;
      const boxes = ticks.map((tick) => {
        const left = Number(tick.dataset.tick) * (width - tick.offsetWidth);
        return { tick, left, right: left + tick.offsetWidth };
      });
      layoutLabelsRef.current = (f) => {
        const x = Math.min(width - 16, Math.max(16, width * f));
        for (const { tick, left, right } of boxes) {
          const gap = Math.max(left - x, x - right) - half;
          tick.style.opacity = String(Math.max(0, Math.min(1, (gap - 4) / 10)));
        }
      };
      layoutLabelsRef.current(animRef.current.progress);
    };
    const observer = new ResizeObserver(resize);
    [el, stamp, ...ticks].forEach((target) => observer.observe(target));
    resize();
    return () => {
      observer.disconnect();
      layoutLabelsRef.current = () => {};
    };
  }, [n, showRange]);

  const current = data[selected];
  if (!current) return null;

  const choose = (i: number) => {
    const next = clamp(i, n);
    if (selected === next) return;
    if (index === undefined) setCursor(next);
    const point = data[next];
    if (point) onIndexChange?.(next, point);
  };

  const pointFromEvent = (e: PointerEvent<HTMLDivElement>) => {
    const bounds = e.currentTarget.getBoundingClientRect();
    if (bounds.width) choose(((n - 1) * (e.clientX - bounds.left)) / bounds.width);
  };

  const value = formatValue(current.value);
  const prev = data[selected - 1]?.value;
  const delta = typeof prev === "number" ? current.value - prev : null;
  const isFlat = delta !== null && Math.abs(delta) < 0.5;
  const isWorse = delta !== null && !isFlat && (invertDelta ? delta > 0 : delta < 0);
  const scale = [domain.max, Math.round((domain.min + domain.max) / 2), domain.min];
  const labels = [...new Set([0, Math.floor(n / 2), n - 1])];
  const thresholdPct = typeof threshold === "number" ? valueToY(threshold) : null;

  return (
    <div
      className={`activity-ribbon ${className}`.trim()}
      style={
        {
          "--ac-ink": color,
          "--ac-x": "0%",
          "--ac-y": `${initialGraphic.sampleY(0).toFixed(2)}%`,
        } as CSSProperties
      }
    >
      <div className="activity-ribbon__header">
        <div className="activity-ribbon__label">{headerContent}</div>
        {showDelta && delta !== null && (
          <span
            className="activity-ribbon__delta"
            data-worse={isWorse}
            data-flat={isFlat}
            title={`${delta > 0 ? "+" : ""}${Math.round(delta)} pts vs previous check`}
          >
            <svg
              width="11"
              height="11"
              viewBox="0 0 16 16"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.9"
              strokeLinecap="round"
              strokeLinejoin="round"
              aria-hidden="true"
              style={{ transform: delta < 0 ? "scaleY(-1)" : undefined }}
            >
              <path d={isFlat ? "M2 8h12" : "M1.5 11.5 6 7l3 3 5.5-6M10 4h4.5v4.5"} />
            </svg>
            {delta > 0 ? "+" : ""}
            {Math.round(delta)}%
          </span>
        )}
      </div>

      <div className="activity-ribbon__line" aria-hidden="true">
        <div className="activity-ribbon__value-group">
          <Readout index={selected} text={value} measure={measure} />
          {unit && <span className="activity-ribbon__unit">{unit}</span>}
        </div>
        {subtitle && (
          <span className="activity-ribbon__sub" key={subtitle} title={subtitle}>
            {subtitle}
          </span>
        )}
      </div>

      <div className="activity-ribbon__chart">
        <div
          role="slider"
          aria-label={ariaLabel}
          aria-valuetext={`${current.label}, ${value}${unit ? ` ${unit}` : ""}`}
          aria-valuenow={selected}
          aria-valuemin={0}
          aria-valuemax={n - 1}
          tabIndex={0}
          className="activity-ribbon__plot"
          style={{ height }}
          ref={plotRef}
          data-engaged={engaged}
          onKeyDown={(e) => {
            const page = Math.max(1, Math.floor(n / 4));
            const map: Record<string, number> = {
              ArrowLeft: selected - 1,
              ArrowDown: selected - 1,
              ArrowUp: selected + 1,
              ArrowRight: selected + 1,
              Home: 0,
              End: n - 1,
              PageUp: selected + page,
              PageDown: selected - page,
            };
            if (Object.prototype.hasOwnProperty.call(map, e.key)) {
              e.preventDefault();
              choose(map[e.key]!);
            }
          }}
          onPointerEnter={(e) => {
            if (e.pointerType === "mouse") setEngaged(true);
          }}
          onPointerMove={(e) => {
            if (e.pointerType === "mouse" || e.currentTarget.hasPointerCapture(e.pointerId)) {
              pointFromEvent(e);
            }
          }}
          onPointerDown={(e) => {
            if (!e.isPrimary || e.button !== 0) return;
            e.currentTarget.setPointerCapture(e.pointerId);
            e.currentTarget.focus({ preventScroll: true });
            setEngaged(true);
            pointFromEvent(e);
          }}
          onPointerLeave={(e) => {
            if (!e.currentTarget.hasPointerCapture(e.pointerId)) setEngaged(false);
          }}
          onLostPointerCapture={(e) => {
            if (e.pointerType !== "mouse" || !e.currentTarget.matches(":hover")) {
              setEngaged(false);
            }
          }}
          onFocus={(e) => {
            if (e.currentTarget.matches(":focus-visible")) setEngaged(true);
          }}
          onBlur={() => setEngaged(false)}
        >
          {showGrid &&
            scale.map((_v, i) => (
              <span
                aria-hidden="true"
                key={i}
                className="activity-ribbon__guide"
                style={{ top: `${i * 50}%` }}
              />
            ))}

          {thresholdPct !== null && (
            <>
              <span
                aria-hidden="true"
                className="activity-ribbon__guide"
                data-threshold="true"
                style={{ top: `${thresholdPct}%` }}
              />
              {thresholdLabel && (
                <span
                  aria-hidden="true"
                  style={{
                    position: "absolute",
                    right: 0,
                    top: `${thresholdPct}%`,
                    transform:
                      thresholdPct < 14
                        ? "translateY(2px)"
                        : "translateY(calc(-100% - 2px))",
                    fontSize: 9,
                    lineHeight: 1,
                    fontWeight: 600,
                    letterSpacing: "0.01em",
                    color: "rgba(255, 198, 186, 0.85)",
                    background: "rgba(5, 20, 34, 0.56)",
                    padding: "1px 4px",
                    borderRadius: 4,
                    whiteSpace: "nowrap",
                    pointerEvents: "none",
                    transition: "top 380ms cubic-bezier(0.22, 1, 0.36, 1)",
                  }}
                >
                  {thresholdLabel}
                </span>
              )}
            </>
          )}

          <svg
            aria-hidden="true"
            className="activity-ribbon__curve"
            viewBox="0 0 1000 100"
            preserveAspectRatio="none"
            fill="none"
          >
            <defs>
              <linearGradient id={id} x1="0" x2="0" y1="0" y2="100" gradientUnits="userSpaceOnUse">
                <stop className="activity-ribbon__stop" stopColor="var(--ac-ink)" stopOpacity="0.52" />
                <stop
                  className="activity-ribbon__stop"
                  offset="0.72"
                  stopColor="var(--ac-ink)"
                  stopOpacity="0.14"
                />
                <stop
                  className="activity-ribbon__stop"
                  offset="1"
                  stopColor="var(--ac-ink)"
                  stopOpacity="0.01"
                />
              </linearGradient>
            </defs>
            <path
              ref={bgPathRef}
              d={initialGraphic.d}
              vectorEffect="non-scaling-stroke"
              stroke="rgba(235, 248, 255, 0.28)"
              strokeWidth={strokeWidth}
              strokeLinecap="round"
              strokeLinejoin="round"
            />
            <g style={{ clipPath: "inset(-14% calc(100% - var(--ac-x)) -14% -1%)" }}>
              <path
                ref={areaPathRef}
                d={`${initialGraphic.d}L1000 100H0Z`}
                fill={`url(#${id})`}
              />
              <path
                ref={fgPathRef}
                className="activity-ribbon__fg"
                d={initialGraphic.d}
                vectorEffect="non-scaling-stroke"
                stroke="var(--ac-ink)"
                strokeWidth={strokeWidth}
                strokeLinecap="round"
                strokeLinejoin="round"
              />
            </g>
          </svg>

          <div className="activity-ribbon__hairline" aria-hidden="true" />
          <div className="activity-ribbon__point" aria-hidden="true" />

          {showRange &&
            labels.map((i) => {
              const at = n === 1 ? 0.5 : i / (n - 1);
              return (
                <span
                  aria-hidden="true"
                  data-tick={at}
                  className="activity-ribbon__tick"
                  key={i}
                  style={{
                    left: `${at * 100}%`,
                    transform: `translateX(-${at * 100}%)`,
                    opacity: 0,
                  }}
                >
                  {data[i]?.label}
                </span>
              );
            })}

          <span data-stamp="" className="activity-ribbon__stamp" aria-hidden="true">
            {current.label}
          </span>
        </div>

        {showGrid && (
          <div className="activity-ribbon__scale" aria-hidden="true">
            {scale.map((v, i) => (
              <span key={i}>{v}%</span>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}

export default ActivityRibbon;
