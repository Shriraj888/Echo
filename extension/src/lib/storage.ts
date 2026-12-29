import type {
  ActiveCall,
  AppState,
  ClassifyCacheEntry,
  Profile,
  Session,
  SessionSummary,
  StorageShape,
  SuspectState,
  SyncAuthState,
  SyncMeta,
  SyncStatus,
} from "./types";

export const DEFAULT_SYNC_META: SyncMeta = {
  deviceId: "",
  revision: 0,
  settingsRevision: 0,
  serverHasActiveSession: false,
};

const DEFAULTS: StorageShape = {
  profile: {},
  session: null,
  appState: "IDLE",
  suspect: null,
  activeCall: null,
  classifyCache: {},
  backoffUntil: 0,
  lastSummary: null,
  pendingCelebration: false,
  lastCheck: null,
  auth: null,
  syncMeta: DEFAULT_SYNC_META,
  syncStatus: "local",
  recaps: [],
};

export function generateDeviceId(): string {
  const bytes = new Uint8Array(8);
  crypto.getRandomValues(bytes);
  const hex = Array.from(bytes, (b) => b.toString(16).padStart(2, "0")).join("");
  return `ext-${hex}`;
}

export const MAX_RECAPS = 50;

export function dedupeAndSortRecaps(
  items: readonly SessionSummary[],
  maxEntries = MAX_RECAPS
): SessionSummary[] {
  const byKey = new Map<string, SessionSummary>();
  for (const item of items) {
    if (!item || typeof item.endedAt !== "number" || !Number.isFinite(item.endedAt)) continue;
    const key =
      typeof item.sessionId === "string" && item.sessionId.trim()
        ? item.sessionId.trim()
        : `${item.endedAt}:${item.task}`;
    const existing = byKey.get(key);
    if (!existing || item.endedAt >= existing.endedAt) {
      byKey.set(key, item);
    }
  }
  return Array.from(byKey.values())
    .sort((a, b) => b.endedAt - a.endedAt)
    .slice(0, maxEntries);
}

export async function getStorage<K extends keyof StorageShape>(
  keys: K[]
): Promise<Pick<StorageShape, K>> {
  const raw = await chrome.storage.local.get(keys);
  const out = {} as Pick<StorageShape, K>;
  for (const key of keys) {
    out[key] = (raw[key] !== undefined ? raw[key] : DEFAULTS[key]) as StorageShape[K];
  }
  return out;
}

export async function getAllStorage(): Promise<StorageShape> {
  return getStorage([
    "profile",
    "session",
    "appState",
    "suspect",
    "activeCall",
    "classifyCache",
    "backoffUntil",
    "lastSummary",
    "pendingCelebration",
    "lastCheck",
    "auth",
    "syncMeta",
    "syncStatus",
    "recaps",
  ]);
}

export const MAX_CLASSIFY_CACHE_ENTRIES = 200;

export function pruneClassifyCache(
  cache: Record<string, ClassifyCacheEntry>,
  maxEntries = MAX_CLASSIFY_CACHE_ENTRIES
): Record<string, ClassifyCacheEntry> {
  if (maxEntries <= 0) return {};
  const entries = Object.entries(cache);
  if (entries.length <= maxEntries) return cache;
  entries.sort((a, b) => b[1].at - a[1].at);
  return Object.fromEntries(entries.slice(0, maxEntries));
}

export async function getUiStorage(): Promise<Omit<StorageShape, "classifyCache">> {
  return getStorage([
    "profile",
    "session",
    "appState",
    "suspect",
    "activeCall",
    "backoffUntil",
    "lastSummary",
    "pendingCelebration",
    "lastCheck",
    "auth",
    "syncMeta",
    "syncStatus",
    "recaps",
  ]);
}

export async function ensureDeviceId(): Promise<string> {
  const { syncMeta } = await getStorage(["syncMeta"]);
  if (syncMeta.deviceId && syncMeta.deviceId.trim()) {
    return syncMeta.deviceId;
  }
  const deviceId = generateDeviceId();
  await setStorage({ syncMeta: { ...syncMeta, deviceId } });
  return deviceId;
}

export async function getAuth(): Promise<SyncAuthState | null> {
  return (await getStorage(["auth"])).auth;
}

export async function saveAuth(auth: SyncAuthState | null): Promise<void> {
  await setStorage({ auth });
}

export async function saveSyncMeta(syncMeta: SyncMeta): Promise<void> {
  await setStorage({ syncMeta });
}

export async function setSyncStatus(syncStatus: SyncStatus): Promise<void> {
  await setStorage({ syncStatus });
}

export async function setStorage(partial: Partial<StorageShape>): Promise<void> {
  await chrome.storage.local.set(partial);
}

export async function getProfile(): Promise<Profile> {
  return (await getStorage(["profile"])).profile;
}

export async function saveProfile(profile: Profile): Promise<void> {
  await setStorage({ profile });
}

export async function getSession(): Promise<Session | null> {
  return (await getStorage(["session"])).session;
}

export async function saveSession(session: Session | null): Promise<void> {
  await setStorage({ session });
}

export async function setAppState(appState: AppState): Promise<void> {
  await setStorage({ appState });
}

export async function saveSuspect(suspect: SuspectState | null): Promise<void> {
  await setStorage({ suspect });
}

export async function saveActiveCall(activeCall: ActiveCall | null): Promise<void> {
  await setStorage({ activeCall });
}

export async function saveCache(classifyCache: Record<string, ClassifyCacheEntry>): Promise<void> {
  await setStorage({ classifyCache: pruneClassifyCache(classifyCache) });
}

export async function saveLastSummary(lastSummary: SessionSummary | null): Promise<void> {
  await setStorage({ lastSummary });
}
