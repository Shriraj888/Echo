import { CONFIG } from "../lib/config";
import type { Session, TabContext } from "../lib/types";

const RESTRICTED_PREFIXES = [
  "chrome://",
  "chrome-extension://",
  "edge://",
  "about:",
  "devtools://",
  "view-source:",
  "chrome-search://",
];

export function extractHost(urlString: string | undefined): string | null {
  if (!urlString) return null;
  const lower = urlString.toLowerCase();
  if (RESTRICTED_PREFIXES.some((prefix) => lower.startsWith(prefix))) {
    return null;
  }
  try {
    const parsed = new URL(urlString);
    if (parsed.protocol !== "http:" && parsed.protocol !== "https:") {
      return null;
    }
    return parsed.hostname.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  } catch {
    return null;
  }
}

export function isAllowlistedHost(host: string): boolean {
  const normalized = host.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  if (normalized === "[::1]" || normalized === "::1") return true;
  if (/^127\.\d{1,3}\.\d{1,3}\.\d{1,3}$/.test(normalized)) return true;
  return CONFIG.defaultAllowlist.some(
    (allowed) => normalized === allowed || normalized.endsWith(`.${allowed}`)
  );
}

export function isInspectableTab(tab: chrome.tabs.Tab | undefined): tab is chrome.tabs.Tab & { id: number; url: string } {
  if (!tab || tab.id === undefined || !tab.url) return false;
  if (tab.incognito) return false;
  const host = extractHost(tab.url);
  if (!host) return false;
  if (isAllowlistedHost(host)) return false;
  return true;
}

export function makeCacheKey(task: string, tab: TabContext): string {
  return `${tab.host}::${tab.title}::${task}`.toLowerCase();
}

export function isHostGraced(session: Session, host: string, now = Date.now()): boolean {
  const expiry = session.grace[host.toLowerCase()];
  return typeof expiry === "number" && expiry > now;
}

export function canPlaceCall(session: Session, now = Date.now()): boolean {
  if (session.callsMade >= CONFIG.maxCallsPerSession) return false;
  if (session.lastCallAt && now - session.lastCallAt < CONFIG.cooldownMs) return false;
  return true;
}

export function isSessionActive(session: Session | null, now = Date.now()): session is Session {
  if (!session) return false;
  if (typeof session.callPausedAt === "number") return true;
  return session.endsAt > now;
}

export function isSessionPaused(session: Session, now = Date.now()): boolean {
  return typeof session.pauseEndsAt === "number" && session.pauseEndsAt > now;
}
