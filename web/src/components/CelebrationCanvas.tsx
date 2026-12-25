import { useEffect, useRef } from "react";
import type { CelebrationTier } from "../data/echoData";

type Particle = {
  x: number;
  y: number;
  vx: number;
  vy: number;
  size: number;
  aspect: number;
  rotation: number;
  vr: number;
  color: string;
  alpha: number;
  life: number;
  maxLife: number;
  shape: "ribbon" | "circle" | "spark";
  gravity: number;
  drag: number;
  wobble: number;
  wobbleSpeed: number;
};

const PALETTES: Record<CelebrationTier, string[]> = {
  locked_in: ["#7ee6dc", "#c8f7f2", "#62aef0", "#f4e3a8", "#f2f8fc", "#43c5bc"],
  steady: ["#78c1fa", "#d4f0ff", "#88dcd4", "#f2f8fc", "#3d9be8"],
  tested: ["#8bc8f8", "#dbeeff", "#f1dfb2", "#78c8c0"],
  turbulent: ["#f59a84", "#f7c2b2", "#e8785c", "#f3d6a8"],
};

const rand = (min: number, max: number) => min + Math.random() * (max - min);
const pick = <T,>(items: T[]): T => items[Math.floor(Math.random() * items.length)]!;

/** Container-scoped particle burst ported from extension/src/components/CelebrationCanvas.tsx. */
export function CelebrationCanvas({ tier, burstKey }: { tier: CelebrationTier; burstKey: number }) {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas || burstKey === 0) return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const parent = canvas.parentElement;
    if (!parent) return;
    const ctx = canvas.getContext("2d");
    if (!ctx) return;

    let rafId = 0;
    let width = 0;
    let height = 0;
    const particles: Particle[] = [];
    const palette = PALETTES[tier];

    const resize = () => {
      const rect = parent.getBoundingClientRect();
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      width = Math.max(1, rect.width);
      height = Math.max(1, rect.height);
      canvas.width = Math.round(width * dpr);
      canvas.height = Math.round(height * dpr);
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    };

    const spawnBurst = (count: number, ox: number, oy: number, spread: number, baseAngle: number, speedRange: [number, number]) => {
      for (let i = 0; i < count; i++) {
        const angle = baseAngle + rand(-spread / 2, spread / 2);
        const speed = rand(speedRange[0], speedRange[1]);
        const shape: Particle["shape"] = Math.random() < 0.65 ? "ribbon" : Math.random() < 0.7 ? "circle" : "spark";
        particles.push({
          x: ox + rand(-12, 12),
          y: oy + rand(-8, 8),
          vx: Math.cos(angle) * speed,
          vy: Math.sin(angle) * speed,
          size: shape === "ribbon" ? rand(5, 9) : rand(2.5, 5),
          aspect: shape === "ribbon" ? rand(0.45, 0.7) : 1,
          rotation: rand(0, Math.PI * 2),
          vr: rand(-0.14, 0.14),
          color: pick(palette),
          alpha: 1,
          life: 0,
          maxLife: rand(100, 175),
          shape,
          gravity: rand(0.08, 0.14),
          drag: rand(0.98, 0.992),
          wobble: rand(0, Math.PI * 2),
          wobbleSpeed: rand(0.04, 0.09),
        });
      }
    };

    const spawnMotes = (count: number, direction: "up" | "down") => {
      for (let i = 0; i < count; i++) {
        particles.push({
          x: rand(16, Math.max(32, width - 16)),
          y: direction === "up" ? rand(height * 0.4, height + 10) : rand(-10, height * 0.45),
          vx: rand(-0.35, 0.35),
          vy: direction === "up" ? rand(-0.9, -0.35) : rand(0.3, 0.85),
          size: rand(2.2, 4.2),
          aspect: 1,
          rotation: 0,
          vr: 0,
          color: pick(palette),
          alpha: 0,
          life: 0,
          maxLife: rand(110, 180),
          shape: "circle",
          gravity: 0,
          drag: 0.999,
          wobble: rand(0, Math.PI * 2),
          wobbleSpeed: rand(0.025, 0.05),
        });
      }
    };

    resize();
    const ro = new ResizeObserver(resize);
    ro.observe(parent);

    if (tier === "locked_in") {
      spawnBurst(30, width * 0.22, height * 0.56, 1.0, -Math.PI * 0.38, [3.8, 7.6]);
      spawnBurst(30, width * 0.78, height * 0.56, 1.0, -Math.PI * 0.62, [3.8, 7.6]);
    } else if (tier === "steady") {
      spawnBurst(28, width * 0.35, height * 0.45, Math.PI * 1.1, -Math.PI * 0.5, [2.8, 6.2]);
      spawnMotes(12, "up");
    } else if (tier === "tested") {
      spawnMotes(22, "up");
    } else {
      spawnMotes(18, "down");
    }

    const tick = () => {
      ctx.clearRect(0, 0, width, height);
      for (let i = particles.length - 1; i >= 0; i--) {
        const p = particles[i]!;
        p.life += 1;
        if (p.life >= p.maxLife || p.y > height + 30) {
          particles.splice(i, 1);
          continue;
        }
        const progress = p.life / p.maxLife;
        p.vx *= p.drag;
        p.vy = p.vy * p.drag + p.gravity;
        p.wobble += p.wobbleSpeed;
        p.x += p.vx + Math.sin(p.wobble) * (p.shape === "ribbon" ? 0.55 : 0.22);
        p.y += p.vy;
        p.rotation += p.vr;
        p.alpha =
          p.gravity === 0
            ? (progress < 0.2 ? progress / 0.2 : Math.max(0, 1 - (progress - 0.2) / 0.8)) * 0.7
            : progress > 0.65
              ? Math.max(0, 1 - (progress - 0.65) / 0.35)
              : 1;

        ctx.save();
        ctx.globalAlpha = p.alpha;
        ctx.translate(p.x, p.y);
        ctx.rotate(p.rotation);
        ctx.fillStyle = p.color;

        if (p.shape === "ribbon") {
          const flutter = Math.max(0.22, Math.abs(Math.cos(p.wobble * 1.4)));
          ctx.fillRect(-p.size / 2, (-p.size * p.aspect * flutter) / 2, p.size, p.size * p.aspect * flutter);
        } else if (p.shape === "spark") {
          ctx.beginPath();
          ctx.moveTo(0, -p.size);
          ctx.lineTo(p.size * 0.35, -p.size * 0.35);
          ctx.lineTo(p.size, 0);
          ctx.lineTo(p.size * 0.35, p.size * 0.35);
          ctx.lineTo(0, p.size);
          ctx.lineTo(-p.size * 0.35, p.size * 0.35);
          ctx.lineTo(-p.size, 0);
          ctx.lineTo(-p.size * 0.35, -p.size * 0.35);
          ctx.closePath();
          ctx.fill();
        } else {
          ctx.beginPath();
          ctx.arc(0, 0, p.size * 0.55, 0, Math.PI * 2);
          ctx.fill();
        }
        ctx.restore();
      }
      if (particles.length > 0) rafId = requestAnimationFrame(tick);
    };

    rafId = requestAnimationFrame(tick);
    return () => {
      ro.disconnect();
      cancelAnimationFrame(rafId);
    };
  }, [tier, burstKey]);

  return <canvas ref={canvasRef} className="cel-canvas-scoped" aria-hidden="true" />;
}
