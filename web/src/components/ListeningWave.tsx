import { useEffect, useRef } from "react";

type ListeningWaveProps = {
  className?: string;
  theme?: "dark" | "light";
};

const DARK_WAVES = [
  { amp: 0.72, freq: 2.2, speed: 1.9, phase: 0, color: "rgba(98, 174, 240, 0.72)", width: 2.4 },
  { amp: 0.56, freq: 3.1, speed: -1.45, phase: 1.4, color: "rgba(95, 196, 188, 0.68)", width: 2.0 },
  { amp: 0.42, freq: 4.0, speed: 2.4, phase: 2.8, color: "rgba(242, 248, 252, 0.86)", width: 1.5 },
] as const;

const LIGHT_WAVES = [
  { amp: 0.72, freq: 2.2, speed: 1.9, phase: 0, color: "rgba(0, 117, 222, 0.72)", width: 2.4 },
  { amp: 0.56, freq: 3.1, speed: -1.45, phase: 1.4, color: "rgba(13, 104, 97, 0.62)", width: 2.0 },
  { amp: 0.42, freq: 4.0, speed: 2.4, phase: 2.8, color: "rgba(11, 22, 32, 0.68)", width: 1.5 },
] as const;

/** Standing Gaussian-enveloped voice wave — fixed ends, breathing center, pauses off-screen. */
export function ListeningWave({ className = "", theme = "dark" }: ListeningWaveProps) {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext("2d");
    if (!ctx) return;

    const waves = theme === "light" ? LIGHT_WAVES : DARK_WAVES;
    const baselineColor =
      theme === "light" ? "rgba(7, 25, 38, 0.14)" : "rgba(214, 238, 255, 0.14)";
    const compositeOp = theme === "light" ? "source-over" : "lighter";

    const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    let rafId = 0;
    let visible = true;
    let width = 320;
    let height = 84;

    const resize = () => {
      const rect = canvas.getBoundingClientRect();
      if (!rect.width || !rect.height) return;
      width = rect.width;
      height = rect.height;
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      canvas.width = Math.round(width * dpr);
      canvas.height = Math.round(height * dpr);
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    };

    const draw = (tSec: number) => {
      ctx.clearRect(0, 0, width, height);
      const midY = height / 2;
      const maxAmp = height * 0.42;

      // Subtle speaking cadence envelope (breathes naturally)
      const cadence = reduceMotion
        ? 0.45
        : 0.48 + 0.34 * Math.sin(tSec * 1.35) * Math.sin(tSec * 0.62 + 0.8);

      // Soft center axis baseline
      ctx.strokeStyle = baselineColor;
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(0, midY);
      ctx.lineTo(width, midY);
      ctx.stroke();

      ctx.save();
      ctx.globalCompositeOperation = compositeOp;

      for (const w of waves) {
        ctx.beginPath();
        ctx.strokeStyle = w.color;
        ctx.lineWidth = w.width;
        ctx.lineCap = "round";

        const steps = Math.max(64, Math.round(width / 3));
        for (let i = 0; i <= steps; i++) {
          const u = i / steps; // 0..1
          const x = u * width;
          // Smooth bell taper pinned strictly to 0 at both edges
          const edge = Math.sin(u * Math.PI);
          const env = edge * edge * edge;
          const phase = u * Math.PI * 2 * w.freq + tSec * w.speed + w.phase;
          const harmonic = Math.sin(phase) + 0.32 * Math.sin(phase * 1.7 + 0.9);
          const y = midY + harmonic * maxAmp * w.amp * env * cadence;
          if (i === 0) ctx.moveTo(x, y);
          else ctx.lineTo(x, y);
        }
        ctx.stroke();
      }

      ctx.restore();
    };

    resize();
    draw(0);

    const ro = new ResizeObserver(() => {
      resize();
      if (reduceMotion || !visible) draw(0);
    });
    ro.observe(canvas);

    if (reduceMotion) {
      return () => ro.disconnect();
    }

    const io = new IntersectionObserver(
      ([entry]) => {
        visible = entry?.isIntersecting ?? true;
      },
      { threshold: 0.05 }
    );
    io.observe(canvas);

    const start = performance.now();
    const tick = (now: number) => {
      if (visible) {
        draw((now - start) / 1000);
      }
      rafId = requestAnimationFrame(tick);
    };
    rafId = requestAnimationFrame(tick);

    return () => {
      cancelAnimationFrame(rafId);
      ro.disconnect();
      io.disconnect();
    };
  }, [theme]);

  return <canvas ref={canvasRef} className={`voice-canvas ${className}`} aria-hidden="true" />;
}
