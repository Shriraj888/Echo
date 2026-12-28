import type {
  ActiveCall,
  AppState,
  ClassifyCacheEntry,
  Profile,
  Session,
  SessionSummary,
  StorageShape,
  SuspectState,
} from "./types";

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
};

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
  ]);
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
