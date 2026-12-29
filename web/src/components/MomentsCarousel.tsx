import { useLayoutEffect, useRef, type CSSProperties, type ReactNode } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import {
  DiscordIcon,
  InstagramIcon,
  NetflixIcon,
  RedditIcon,
  SpotifyIcon,
  TwitchIcon,
  XSocialIcon,
  YouTubeIcon,
} from "./AppIcons";

gsap.registerPlugin(ScrollTrigger);

const STAGE_W = 1120;
const STAGE_H = 560;

type DriftApp = {
  id: string;
  label: string;
  badge: string;
  tone: "coral" | "sky";
  glow: string;
  x: number;
  y: number;
  rotate: number;
  px: number;
  py: number;
  pr: number;
  floatAmp: number;
  floatDur: number;
  icon: ReactNode;
};

const DRIFT_APPS: DriftApp[] = [
  { id: "youtube", label: "YouTube", badge: "91% drift", tone: "coral", glow: "rgba(255, 32, 32, 0.28)", x: 68, y: 224, rotate: -8, px: -44, py: -66, pr: -6, floatAmp: 9, floatDur: 3.1, icon: <YouTubeIcon size={76} /> },
  { id: "instagram", label: "Instagram", badge: "Reels", tone: "coral", glow: "rgba(214, 36, 159, 0.30)", x: 236, y: 48, rotate: 7, px: -30, py: -92, pr: 8, floatAmp: 7, floatDur: 3.5, icon: <InstagramIcon size={68} /> },
  { id: "x", label: "X", badge: "Thread", tone: "sky", glow: "rgba(210, 232, 250, 0.16)", x: 880, y: 46, rotate: -7, px: 34, py: -84, pr: -7, floatAmp: 8, floatDur: 3.3, icon: <XSocialIcon size={66} /> },
  { id: "reddit", label: "Reddit", badge: "r/all", tone: "coral", glow: "rgba(255, 69, 0, 0.28)", x: 1048, y: 204, rotate: 8, px: 46, py: -58, pr: 9, floatAmp: 10, floatDur: 2.9, icon: <RedditIcon size={70} /> },
  { id: "twitch", label: "Twitch", badge: "Live", tone: "sky", glow: "rgba(145, 70, 255, 0.32)", x: 1018, y: 418, rotate: -8, px: 38, py: 66, pr: -8, floatAmp: 8, floatDur: 3.6, icon: <TwitchIcon size={68} /> },
  { id: "discord", label: "Discord", badge: "24 msg", tone: "sky", glow: "rgba(88, 101, 242, 0.32)", x: 816, y: 528, rotate: 6, px: 20, py: 88, pr: 6, floatAmp: 7, floatDur: 3.2, icon: <DiscordIcon size={68} /> },
  { id: "spotify", label: "Spotify", badge: "Radio", tone: "coral", glow: "rgba(29, 185, 84, 0.26)", x: 520, y: 544, rotate: -5, px: -14, py: 76, pr: -5, floatAmp: 9, floatDur: 3.7, icon: <SpotifyIcon size={66} /> },
  { id: "netflix", label: "Netflix", badge: "1 ep", tone: "coral", glow: "rgba(229, 9, 20, 0.28)", x: 164, y: 472, rotate: 7, px: -36, py: 84, pr: 7, floatAmp: 8, floatDur: 3.4, icon: <NetflixIcon size={68} /> },
];

export function MomentsCarousel() {
  const sectionRef = useRef<HTMLElement>(null);

  useLayoutEffect(() => {
    const section = sectionRef.current;
    if (!section) return;

    const mm = gsap.matchMedia();

    mm.add(
      {
        motion: "(prefers-reduced-motion: no-preference)",
        desktop: "(min-width: 1121px)",
        wide: "(min-width: 1280px)",
      },
      (context) => {
        const { motion, desktop, wide } = context.conditions ?? {};
        if (!motion) return;

        const ctx = gsap.context(() => {
          // Fast, crisp entrance for center headline, stats & orbiting icons
          const intro = gsap.timeline({
            defaults: { ease: "power3.out" },
            scrollTrigger: {
              trigger: section,
              start: "top 95%",
              once: true,
            },
          });

          intro
            .from(
              ".drift-line",
              {
                yPercent: 112,
                opacity: 0,
                duration: 0.35,
                stagger: 0.04,
              },
              0
            )
            .from(
              ".drift-stat-item",
              {
                y: 16,
                opacity: 0,
                duration: 0.28,
                stagger: 0.03,
              },
              0.08
            )
            .from(
              ".drift-app-entrance",
              {
                scale: 0.78,
                opacity: 0,
                duration: 0.35,
                stagger: { each: 0.02, from: "random" },
                ease: "back.out(1.4)",
              },
              0.04
            );

          // Continuous staggered idle float (on its own wrapper so hover & parallax stay conflict-free)
          const floatEls = gsap.utils.toArray<HTMLElement>(".drift-app-float");
          floatEls.forEach((el, index) => {
            const app = DRIFT_APPS[index];
            if (!app) return;
            gsap.to(el, {
              y: -app.floatAmp,
              duration: app.floatDur,
              ease: "sine.inOut",
              repeat: -1,
              yoyo: true,
              delay: (index * 0.27) % 1.4,
            });
          });

          // Multi-depth scroll parallax across the entire orbital stage
          const parallax = gsap.timeline({
            defaults: { ease: "none", duration: 1 },
            scrollTrigger: {
              trigger: section,
              start: "top bottom",
              end: "bottom top",
              scrub: 0.5,
              invalidateOnRefresh: true,
            },
          });

          parallax
            .fromTo(
              ".drift-center-parallax",
              { y: desktop ? 58 : 24, scale: desktop ? 0.96 : 0.985 },
              { y: desktop ? -58 : -24, scale: desktop ? 1.03 : 1.01 },
              0
            )
            .fromTo(
              ".drift-stats-parallax",
              { y: desktop ? 42 : 18 },
              { y: desktop ? -32 : -14 },
              0
            );

          const orbitScale = wide ? 1 : 0.42;
          const parallaxEls = gsap.utils.toArray<HTMLElement>(".drift-app-parallax");
          parallaxEls.forEach((el, index) => {
            const app = DRIFT_APPS[index];
            if (!app) return;

            if (desktop) {
              parallax.fromTo(
                el,
                {
                  x: -app.px * orbitScale,
                  y: -app.py * orbitScale,
                  rotate: -app.pr * orbitScale,
                  scale: wide ? 0.9 : 0.94,
                },
                {
                  x: app.px * orbitScale,
                  y: app.py * orbitScale,
                  rotate: app.pr * orbitScale,
                  scale: wide ? 1.08 : 1.04,
                },
                0
              );
            } else {
              const mobileDrift = index % 2 === 0 ? 14 : 20;
              parallax.fromTo(
                el,
                { y: mobileDrift },
                { y: -mobileDrift },
                0
              );
            }
          });
        }, section);

        return () => ctx.revert();
      }
    );

    return () => mm.revert();
  }, []);

  return (
    <section ref={sectionRef} className="container" aria-labelledby="drift-heading">
      <div className="drift-stage">
        <div className="drift-center">
          <div className="drift-center-parallax">
            <h2 id="drift-heading" className="display-lg drift-headline">
              <span className="drift-line-mask">
                <span className="drift-line">The apps and tabs</span>
              </span>
              <span className="drift-line-mask">
                <span className="drift-line">that pull you off task.</span>
              </span>
            </h2>
          </div>

          <div className="drift-stats-parallax">
            <div className="drift-stats">
              <div className="drift-stat-item">
                <strong className="drift-stat-value tabular">20s</strong>
                <span className="drift-stat-label">Dwell before dialing</span>
              </div>
              <div className="drift-stat-item">
                <strong className="drift-stat-value tabular">41/42</strong>
                <span className="drift-stat-label">Tab eval accuracy</span>
              </div>
              <div className="drift-stat-item">
                <strong className="drift-stat-value tabular">10s</strong>
                <span className="drift-stat-label">Tab close · app alerts</span>
              </div>
            </div>
          </div>
        </div>

        <div className="drift-apps" aria-label="Apps where users commonly drift">
          {DRIFT_APPS.map((app) => (
            <div
              key={app.id}
              className="drift-app-slot"
              style={
                {
                  left: `${(app.x / STAGE_W) * 100}%`,
                  top: `${(app.y / STAGE_H) * 100}%`,
                  "--rot": `${app.rotate}deg`,
                  "--app-glow": app.glow,
                } as CSSProperties
              }
            >
              <div className="drift-app-parallax">
                <div className="drift-app-entrance">
                  <div className="drift-app-float">
                    <div className="drift-app-aura" aria-hidden="true" />
                    <div className="drift-app-tile" role="img" aria-label={app.label}>
                      {app.icon}
                      <span className={`drift-badge drift-badge--${app.tone}`}>{app.badge}</span>
                    </div>
                  </div>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}
