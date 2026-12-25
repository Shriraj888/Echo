import { useEffect, useRef } from "react";
import type { CelebrationTier } from "../lib/summary";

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

function rand(min: number, max: number): number {
  return min + Math.random() * (max - min);
}

function pick<T>(items: T[]): T {
  return items[Math.floor(Math.random() * items.length)]!;
}

export function CelebrationCanvas({
  tier,
  active = true,
}: {
  tier: CelebrationTier;
  active?: boolean;
}) {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);

  useEffect(() => {
    if (!active) return;
    const canvas = canvasRef.current;
    if (!canvas) return;

    const media = window.matchMedia("(prefers-reduced-motion: reduce)");
    if (media.matches) return;

    const ctx = canvas.getContext("2d");
    if (!ctx) return;

    let rafId = 0;
    let width = 0;
    let height = 0;
    const particles: Particle[] = [];
    const palette = PALETTES[tier];

    const resize = () => {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      width = window.innerWidth;
      height = window.innerHeight;
      canvas.width = Math.max(1, Math.round(width * dpr));
      canvas.height = Math.max(1, Math.round(height * dpr));
      canvas.style.width = `${width}px`;
      canvas.style.height = `${height}px`;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    };

    const spawnBurst = (count: number, originX: number, originY: number, spreadRad: number, baseAngle: number, speedRange: [number, number]) => {
      for (let i = 0; i < count; i++) {
        const angle = baseAngle + rand(-spreadRad / 2, spreadRad / 2);
        const speed = rand(speedRange[0], speedRange[1]);
        const shape: Particle["shape"] =
          Math.random() < 0.65 ? "ribbon" : Math.random() < 0.7 ? "circle" : "spark";
        particles.push({
          x: originX + rand(-14, 14),
          y: originY + rand(-8, 8),
          vx: Math.cos(angle) * speed,
          vy: Math.sin(angle) * speed,
          size: shape === "ribbon" ? rand(5, 9) : rand(2.5, 5),
          aspect: shape === "ribbon" ? rand(0.45, 0.7) : 1,
          rotation: rand(0, Math.PI * 2),
          vr: rand(-0.14, 0.14),
          color: pick(palette),
          alpha: 1,
          life: 0,
          maxLife: rand(140, 260),
          shape,
          gravity: rand(0.08, 0.14),
          drag: rand(0.982, 0.992),
          wobble: rand(0, Math.PI * 2),
          wobbleSpeed: rand(0.04, 0.09),
        });
      }
    };

    const spawnMotes = (count: number, direction: "up" | "down") => {
      for (let i = 0; i < count; i++) {
        particles.push({
          x: rand(16, Math.max(32, width - 16)),
          y: direction === "up" ? rand(height * 0.35, height + 20) : rand(-30, height * 0.55),
          vx: rand(-0.35, 0.35),
          vy: direction === "up" ? rand(-0.9, -0.35) : rand(0.3, 0.85),
          size: rand(2, 4.2),
          aspect: 1,
          rotation: 0,
          vr: 0,
          color: pick(palette),
          alpha: 0,
          life: 0,
          maxLife: rand(150, 260),
          shape: "circle",
          gravity: 0,
          drag: 0.999,
          wobble: rand(0, Math.PI * 2),
          wobbleSpeed: rand(0.025, 0.05),
        });
      }
    };

    resize();
    window.addEventListener("resize", resize);

    let waveTimer: number | undefined;
    if (tier === "locked_in") {
      // Twin confetti fountain + luminous center pop
      spawnBurst(38, width * 0.18, height * 0.38, 1.05, -Math.PI * 0.36, [4.2, 8.8]);
      spawnBurst(38, width * 0.82, height * 0.38, 1.05, -Math.PI * 0.64, [4.2, 8.8]);
      waveTimer = window.setTimeout(() => {
        spawnBurst(32, width * 0.5, height * 0.24, Math.PI * 1.4, -Math.PI * 0.5, [2.6, 6.2]);
      }, 420);
    } else if (tier === "steady") {
      spawnBurst(34, width * 0.5, height * 0.28, Math.PI * 1.25, -Math.PI * 0.5, [3.2, 7.2]);
      spawnMotes(14, "up");
    } else if (tier === "tested") {
      spawnMotes(26, "up");
    } else {
      spawnMotes(22, "down");
    }

    const tick = () => {
      ctx.clearRect(0, 0, width, height);

      for (let i = particles.length - 1; i >= 0; i--) {
        const p = particles[i]!;
        p.life += 1;
        if (p.life >= p.maxLife || p.y > height + 40) {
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

        if (p.gravity === 0) {
          // Gentle fade-in and fade-out for ambient motes/embers
          p.alpha = progress < 0.2 ? progress / 0.2 : Math.max(0, 1 - (progress - 0.2) / 0.8);
          p.alpha *= 0.68;
        } else {
          p.alpha = progress > 0.65 ? Math.max(0, 1 - (progress - 0.65) / 0.35) : 1;
        }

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

      if (particles.length > 0) {
        rafId = window.requestAnimationFrame(tick);
      }
    };

    rafId = window.requestAnimationFrame(tick);

    return () => {
      window.removeEventListener("resize", resize);
      if (waveTimer !== undefined) window.clearTimeout(waveTimer);
      window.cancelAnimationFrame(rafId);
    };
  }, [tier, active]);

  return <canvas ref={canvasRef} className="sum-confetti-canvas" aria-hidden="true" />;
}
