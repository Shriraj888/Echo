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

export type SensitiveSiteCategory =
  | "government"
  | "banking"
  | "security"
  | "email"
  | "health";

export type ProtectedSiteCategory = SensitiveSiteCategory | "local" | "important";

const GOVERNMENT_TLD_PATTERN =
  /\.(gov|mil)$|(^|\.)(gov|gouv|gob|govt|go|gv|mil|nic|gc)\.[a-z]{2}$/;
const BANKING_TLD_PATTERN = /\.(bank|insurance)$|(^|\.)(bank|fin)\.[a-z]{2}$/;
const HEALTH_TLD_PATTERN = /(^|\.)nhs\.[a-z]{2}$/;

const GOVERNMENT_SUBDOMAIN_HOSTS = new Set(["europa.eu", "who.int", "un.org"]);
const HEALTH_HOSTS = new Set(["nhs.uk", "mychart.com"]);
const EMAIL_HOSTS = new Set([
  "mail.google.com",
  "outlook.live.com",
  "outlook.office.com",
  "outlook.office365.com",
  "mail.yahoo.com",
  "mail.proton.me",
  "mail.zoho.com",
  "mail.icloud.com",
  "fastmail.com",
  "tuta.com",
  "tutanota.com",
]);
const SECURITY_HOSTS = new Set([
  "accounts.google.com",
  "myaccount.google.com",
  "login.microsoftonline.com",
  "account.microsoft.com",
  "appleid.apple.com",
  "account.apple.com",
  "account.proton.me",
  "pass.proton.me",
  "bitwarden.com",
  "1password.com",
  "dashlane.com",
  "lastpass.com",
  "keepersecurity.com",
  "nordpass.com",
  "okta.com",
  "auth0.com",
  "duosecurity.com",
]);
const DEV_ALLOWLIST_HOSTS = new Set([
  "github.com",
  "stackoverflow.com",
  "developer.mozilla.org",
  "localhost",
  "127.0.0.1",
]);

const BANKING_SUBDOMAIN_PATTERN =
  /^(netbanking|onlinebanking|ebanking|ibank|ibanking|mybank|banking|checkout|payments|billing)\./;
const SECURITY_SUBDOMAIN_PATTERN = /^(sso|oauth|signin|login|auth|2fa|mfa|vault)\./;
const EMAIL_SUBDOMAIN_PATTERN = /^webmail\./;

function matchesHostSet(host: string, set: ReadonlySet<string>): boolean {
  for (const allowed of set) {
    if (host === allowed || host.endsWith(`.${allowed}`)) return true;
  }
  return false;
}

/**
 * Classifies a host into a user-facing sensitive-site category so the popup can show a
 * reassuring privacy notice without persisting or transmitting the host.
 */
export function getSensitiveSiteCategory(host: string): SensitiveSiteCategory | null {
  const normalized = host.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  if (!normalized) return null;

  if (GOVERNMENT_TLD_PATTERN.test(normalized) || matchesHostSet(normalized, GOVERNMENT_SUBDOMAIN_HOSTS)) {
    return "government";
  }
  if (HEALTH_TLD_PATTERN.test(normalized) || matchesHostSet(normalized, HEALTH_HOSTS)) {
    return "health";
  }
  if (BANKING_TLD_PATTERN.test(normalized) || BANKING_SUBDOMAIN_PATTERN.test(normalized)) {
    return "banking";
  }
  if (SECURITY_SUBDOMAIN_PATTERN.test(normalized) || matchesHostSet(normalized, SECURITY_HOSTS)) {
    return "security";
  }
  if (EMAIL_SUBDOMAIN_PATTERN.test(normalized) || matchesHostSet(normalized, EMAIL_HOSTS)) {
    return "email";
  }
  if (
    !matchesHostSet(normalized, DEV_ALLOWLIST_HOSTS) &&
    CONFIG.defaultAllowlist.some((allowed) => normalized === allowed || normalized.endsWith(`.${allowed}`))
  ) {
    return "banking";
  }
  return null;
}

export function isSensitiveHost(host: string): boolean {
  return getSensitiveSiteCategory(host) !== null;
}

/**
 * Classifies any allowlisted/protected host (sensitive sites plus localhost and other
 * important allowlisted sites) for the popup privacy banner.
 */
export function getProtectedSiteCategory(host: string): ProtectedSiteCategory | null {
  const normalized = host.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  if (!normalized) return null;
  if (
    normalized === "localhost" ||
    normalized === "[::1]" ||
    normalized === "::1" ||
    /^127\.\d{1,3}\.\d{1,3}\.\d{1,3}$/.test(normalized)
  ) {
    return "local";
  }
  const sensitive = getSensitiveSiteCategory(normalized);
  if (sensitive) return sensitive;
  if (
    CONFIG.defaultAllowlist.some(
      (allowed) => normalized === allowed || normalized.endsWith(`.${allowed}`)
    )
  ) {
    return "important";
  }
  return null;
}

export function isAllowlistedHost(host: string): boolean {
  const normalized = host.replace(/^www\./, "").replace(/\.+$/, "").toLowerCase();
  if (normalized === "[::1]" || normalized === "::1") return true;
  if (/^127\.\d{1,3}\.\d{1,3}\.\d{1,3}$/.test(normalized)) return true;
  if (isSensitiveHost(normalized)) return true;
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

function hashSnippet(text: string): string {
  // Deterministic 32-bit FNV-1a hash keeps cache keys compact without storing page text in keys.
  let h = 0x811c9dc5;
  for (let i = 0; i < text.length; i++) {
    h ^= text.charCodeAt(i);
    h = Math.imul(h, 0x01000193);
  }
  return (h >>> 0).toString(36);
}

export function makeCacheKey(task: string, tab: TabContext): string {
  const base = `${tab.host}::${tab.title}::${task}`.toLowerCase();
  if (!tab.dom) return base;
  const parts = [
    tab.dom.heading ?? "",
    tab.dom.description ?? "",
    tab.dom.contentType ?? "",
    tab.dom.excerpt ?? "",
  ];
  const joined = parts.join("\u001f").trim().toLowerCase();
  if (!joined) return base;
  return `${base}::d:${hashSnippet(joined)}`;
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
