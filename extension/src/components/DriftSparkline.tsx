import { useEffect, useMemo, useState } from "react";
import type { DriftPoint, LastCheck, TabLabel } from "../lib/types";
import { ActivityRibbon, type ActivityPoint } from "./ActivityRibbon";

const DRIFT_THRESHOLD_PCT = 65;

const SAFE_RASTER_DATA_IMAGE_RE =
  /^data:image\/(?:png|jpe?g|gif|webp|avif|bmp|x-icon|vnd\.microsoft\.icon)(?:;[a-z0-9=+-]+)*,/i;

function isSafeFaviconUrl(url?: string): boolean {
  if (!url) return false;
  const trimmed = url.trim();
  if (!trimmed) return false;
  if (trimmed.toLowerCase().startsWith("data:")) {
    return SAFE_RASTER_DATA_IMAGE_RE.test(trimmed);
  }
  try {
    const parsed = new URL(trimmed);
    return parsed.protocol === "https:";
  } catch {
    return false;
  }
}

function labelText(label: TabLabel): string {
  if (label === "on_task") return "on task";
  if (label === "drifting") return "drifting";
  return "unsure";
}

function colorForLabel(label: TabLabel): string {
  if (label === "drifting") return "#ff7e67";
  if (label === "on_task") return "#5fc4bc";
  return "#7ec4f8";
}

function formatClock(ts: number, includeSeconds = false): string {
  return new Date(ts).toLocaleTimeString([], {
    hour: "2-digit",
    minute: "2-digit",
    ...(includeSeconds ? { second: "2-digit" } : {}),
    hour12: false,
  });
}

/** Splits hostname so the primary domain stands out and subdomain/TLD recede cleanly. */
function splitHost(rawHost: string): { sub: string; name: string; tld: string } {
  const host = rawHost.replace(/^www\./i, "").trim();
  const parts = host.split(".").filter(Boolean);
  if (parts.length <= 1) {
    return { sub: "", name: host, tld: "" };
  }
  const tld = parts[parts.length - 1]!;
  const secondLast = parts[parts.length - 2]!;
  if (
    parts.length >= 3 &&
    secondLast.length <= 3 &&
    ["co", "com", "org", "net", "edu", "gov", "ac"].includes(secondLast.toLowerCase())
  ) {
    const name = parts[parts.length - 3]!;
    const subParts = parts.slice(0, parts.length - 3);
    return {
      sub: subParts.length ? `${subParts.join(".")}.` : "",
      name,
      tld: `.${secondLast}.${tld}`,
    };
  }
  const subParts = parts.slice(0, parts.length - 2);
  return {
    sub: subParts.length ? `${subParts.join(".")}.` : "",
    name: secondLast,
    tld: `.${tld}`,
  };
}

export function DriftReadout({ lastCheck }: { lastCheck: LastCheck }) {
  const points = useMemo<DriftPoint[]>(() => {
    const raw: DriftPoint[] =
      lastCheck.history && lastCheck.history.length > 0
        ? lastCheck.history
        : [
            {
              p: lastCheck.pDrift,
              label: lastCheck.label,
              host: lastCheck.host,
              title: lastCheck.title,
              favIconUrl: lastCheck.favIconUrl,
              at: lastCheck.at,
            },
          ];

    // If only 1 real check exists, prepend a baseline point so the ribbon curve shows a clear rise.
    if (raw.length === 1) {
      return [
        {
          p: 0,
          label: "on_task",
          host: raw[0]!.host,
          at: raw[0]!.at,
        },
        raw[0]!,
      ];
    }
    return raw;
  }, [lastCheck]);

  const ribbonData = useMemo<ActivityPoint[]>(() => {
    const hasSyntheticStart = !lastCheck.history || lastCheck.history.length <= 1;
    const seenMinutes = new Set<string>();
    let needsSeconds = false;
    for (let idx = 0; idx < points.length; idx++) {
      if (hasSyntheticStart && idx === 0) continue;
      const key = formatClock(points[idx]!.at, false);
      if (seenMinutes.has(key)) {
        needsSeconds = true;
        break;
      }
      seenMinutes.add(key);
    }
    return points.map((pt, idx) => ({
      label: hasSyntheticStart && idx === 0 ? "Start" : formatClock(pt.at, needsSeconds),
      value: Math.round(Math.max(0, Math.min(1, pt.p)) * 100),
    }));
  }, [points, lastCheck.history]);

  const lastIndex = Math.max(0, points.length - 1);
  const [selectedIndex, setSelectedIndex] = useState(lastIndex);
  const [iconFailed, setIconFailed] = useState(false);

  // Follow the latest live check automatically whenever a new reading arrives.
  useEffect(() => {
    setSelectedIndex(lastIndex);
  }, [lastIndex, lastCheck.at]);

  const activePoint = points[Math.min(selectedIndex, lastIndex)] ?? points[lastIndex]!;
  const hasRealHistory = Boolean(lastCheck.history && lastCheck.history.length > 1);
  const isSyntheticBaseline = !hasRealHistory && selectedIndex === 0;
  const hasRealPrev = hasRealHistory && selectedIndex > 0;
  const displayHost = activePoint.host || lastCheck.host;
  const displayTitle = isSyntheticBaseline
    ? "Session start"
    : (activePoint.title ?? (activePoint.host === lastCheck.host ? lastCheck.title : undefined));
  const displayFavIcon = isSyntheticBaseline
    ? undefined
    : (activePoint.favIconUrl ??
      (activePoint.host === lastCheck.host ? lastCheck.favIconUrl : undefined));
  const safeFavIconUrl = isSafeFaviconUrl(displayFavIcon) ? displayFavIcon!.trim() : undefined;

  useEffect(() => {
    setIconFailed(false);
  }, [safeFavIconUrl]);

  const { sub, name, tld } = splitHost(displayHost);
  const initial = (name || displayHost || "?").charAt(0).toUpperCase();
  const showFavicon = Boolean(safeFavIconUrl && !iconFailed);
  const color = colorForLabel(activePoint.label);
  const cleanTitle =
    displayTitle && displayTitle.trim().toLowerCase() !== displayHost.toLowerCase()
      ? displayTitle.trim()
      : undefined;

  return (
    <div
      className="pop2-drift-readout"
      data-tone={activePoint.label}
      title={cleanTitle ? `${displayHost} — ${cleanTitle}` : displayHost}
    >
      <ActivityRibbon
        data={ribbonData}
        index={Math.min(selectedIndex, lastIndex)}
        onIndexChange={(idx) => setSelectedIndex(idx)}
        color={color}
        ariaLabel="Live drift percentage timeline"
        height={74}
        strokeWidth={2.25}
        maxValue={100}
        autoDomain
        minSpan={40}
        waveTension={0.44}
        threshold={DRIFT_THRESHOLD_PCT}
        thresholdLabel={`${DRIFT_THRESHOLD_PCT}%`}
        invertDelta
        unit={
          lastCheck.fallback
            ? "offline"
            : isSyntheticBaseline
              ? "baseline"
              : labelText(activePoint.label)
        }
        subtitle={lastCheck.fallback ? lastCheck.note || "AI offline — failing open" : cleanTitle}
        showGrid
        showDelta={hasRealPrev}
        showRange
        headerContent={
          <div className="pop2-drift-site">
            {showFavicon ? (
              <img
                src={safeFavIconUrl}
                alt=""
                width={14}
                height={14}
                className="pop2-site-icon"
                onError={() => setIconFailed(true)}
              />
            ) : (
              <span className="pop2-site-monogram" aria-hidden="true">
                {initial}
              </span>
            )}
            <span className="pop2-site-host">
              {sub && <span className="pop2-site-dim">{sub}</span>}
              <span className="pop2-site-name">{name}</span>
              {tld && <span className="pop2-site-dim">{tld}</span>}
            </span>
          </div>
        }
      />
    </div>
  );
}
