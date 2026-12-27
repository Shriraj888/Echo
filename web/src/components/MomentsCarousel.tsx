import type { CSSProperties, ReactNode } from "react";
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
  delay: string;
  icon: ReactNode;
};

const DRIFT_APPS: DriftApp[] = [
  { id: "youtube", label: "YouTube", badge: "91% drift", tone: "coral", glow: "rgba(255, 32, 32, 0.28)", x: 96, y: 232, rotate: -8, delay: "0s", icon: <YouTubeIcon size={76} /> },
  { id: "instagram", label: "Instagram", badge: "Reels", tone: "coral", glow: "rgba(214, 36, 159, 0.30)", x: 278, y: 80, rotate: 7, delay: "-1.1s", icon: <InstagramIcon size={68} /> },
  { id: "x", label: "X", badge: "Thread", tone: "sky", glow: "rgba(210, 232, 250, 0.16)", x: 836, y: 78, rotate: -7, delay: "-2.3s", icon: <XSocialIcon size={66} /> },
  { id: "reddit", label: "Reddit", badge: "r/all", tone: "coral", glow: "rgba(255, 69, 0, 0.28)", x: 1020, y: 214, rotate: 8, delay: "-3.4s", icon: <RedditIcon size={70} /> },
  { id: "twitch", label: "Twitch", badge: "Live", tone: "sky", glow: "rgba(145, 70, 255, 0.32)", x: 980, y: 390, rotate: -8, delay: "-4.5s", icon: <TwitchIcon size={68} /> },
  { id: "discord", label: "Discord", badge: "24 msg", tone: "sky", glow: "rgba(88, 101, 242, 0.32)", x: 774, y: 486, rotate: 6, delay: "-5.2s", icon: <DiscordIcon size={68} /> },
  { id: "spotify", label: "Spotify", badge: "Radio", tone: "coral", glow: "rgba(29, 185, 84, 0.26)", x: 516, y: 500, rotate: -5, delay: "-1.8s", icon: <SpotifyIcon size={66} /> },
  { id: "netflix", label: "Netflix", badge: "1 ep", tone: "coral", glow: "rgba(229, 9, 20, 0.28)", x: 202, y: 440, rotate: 7, delay: "-3.9s", icon: <NetflixIcon size={68} /> },
];

export function MomentsCarousel() {
  return (
    <section className="container reveal-on-scroll" aria-labelledby="drift-heading">
      <div className="drift-stage">
        <div className="drift-center">
          <h2 id="drift-heading" className="display-lg drift-headline">
            The tabs that pull
            <br />
            you off task.
          </h2>

          <div className="drift-stats">
            <p className="drift-stat-item">
              20 s dwell timer before Echo dials — never mid-click.
            </p>
            <p className="drift-stat-item">
              41/42 tab accuracy across docs, tutorials &amp; noise.
            </p>
            <p className="drift-stat-item">
              10 s countdown closes weak excuses cleanly.
            </p>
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
                  "--delay": app.delay,
                  "--app-glow": app.glow,
                } as CSSProperties
              }
            >
              <div className="drift-app-aura" aria-hidden="true" />
              <div className="drift-app-tile" role="img" aria-label={app.label}>
                {app.icon}
                <span className={`drift-badge drift-badge--${app.tone}`}>{app.badge}</span>
              </div>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}
