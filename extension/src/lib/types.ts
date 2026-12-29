export type SarvamLanguageCode =
  | "en-IN"
  | "hi-IN"
  | "bn-IN"
  | "gu-IN"
  | "kn-IN"
  | "ml-IN"
  | "mr-IN"
  | "od-IN"
  | "pa-IN"
  | "ta-IN"
  | "te-IN";

export type LanguageCode = SarvamLanguageCode | "hinglish";

export type LanguageOption = {
  code: LanguageCode;
  label: string;
  nativeLabel: string;
  shortLabel: string;
};

export const LANGUAGE_OPTIONS: readonly LanguageOption[] = [
  { code: "en-IN", label: "English", nativeLabel: "English", shortLabel: "EN" },
  { code: "hi-IN", label: "Hindi", nativeLabel: "हिन्दी", shortLabel: "HI" },
  { code: "hinglish", label: "Hinglish", nativeLabel: "Hinglish", shortLabel: "HG" },
  { code: "bn-IN", label: "Bengali", nativeLabel: "বাংলা", shortLabel: "BN" },
  { code: "gu-IN", label: "Gujarati", nativeLabel: "ગુજરાતી", shortLabel: "GU" },
  { code: "kn-IN", label: "Kannada", nativeLabel: "ಕನ್ನಡ", shortLabel: "KN" },
  { code: "ml-IN", label: "Malayalam", nativeLabel: "മലയാളം", shortLabel: "ML" },
  { code: "mr-IN", label: "Marathi", nativeLabel: "मराठी", shortLabel: "MR" },
  { code: "od-IN", label: "Odia", nativeLabel: "ଓଡ଼ିଆ", shortLabel: "OD" },
  { code: "pa-IN", label: "Punjabi", nativeLabel: "ਪੰਜਾਬੀ", shortLabel: "PA" },
  { code: "ta-IN", label: "Tamil", nativeLabel: "தமிழ்", shortLabel: "TA" },
  { code: "te-IN", label: "Telugu", nativeLabel: "తెలుగు", shortLabel: "TE" },
] as const;

export function isLanguageCode(value?: string): value is LanguageCode {
  return Boolean(value && LANGUAGE_OPTIONS.some((o) => o.code === value));
}

export function toSpeechLanguageCode(language: LanguageCode): string {
  if (language === "hinglish") return "hi-IN";
  // Browser Web Speech API uses BCP-47 "or-IN" for Odia, whereas Sarvam TTS/IVC uses "od-IN".
  if (language === "od-IN") return "or-IN";
  return language;
}

export type VoiceSource = "clone" | "bulbul";

export type BulbulVoiceOption = {
  id: string;
  name: string;
  gender: "male" | "female";
  tone: string;
  default?: boolean;
};

export type ActiveVoice =
  | { source: "clone"; voiceId: string }
  | { source: "bulbul"; speaker: string; speakerName?: string };

export type TabDomSnippet = {
  heading?: string;
  description?: string;
  excerpt?: string;
  contentType?: string;
};

export type TabContext = {
  host: string;
  title: string;
  channel?: string;
  dom?: TabDomSnippet;
};

export type TabLabel = "on_task" | "unsure" | "drifting";

export type Verdict = "accept" | "probe" | "reject";

export type ExcuseTaskLink = "direct" | "indirect" | "none";

export type ExcuseCategory =
  | "task_work"
  | "urgent_need"
  | "vague_claim"
  | "break_or_delay"
  | "entertainment"
  | "repeated";

export type ExcuseAnalysis = {
  claim: string;
  taskLink: ExcuseTaskLink;
  excuseType: ExcuseCategory;
  verdict: Verdict;
  repeated: boolean;
  matchedPrevious?: string;
  angle: string;
  source: "token_factory" | "prism";
};

export type Excuse = {
  at: number;
  text: string;
  host: string;
  verdict: Verdict;
  reply?: string;
};

export type AuthUser = {
  id: string;
  email: string;
  displayName?: string;
};

export type SyncStatus = "local" | "syncing" | "synced" | "offline" | "authPaused";

export type SyncAuthState = {
  token: string;
  refreshToken?: string;
  user: AuthUser;
  authPaused?: boolean;
};

export type SyncMeta = {
  deviceId: string; // e.g. "ext-<16 hex chars>", generated once via crypto.getRandomValues
  revision: number; // session revision (monotonic)
  settingsRevision: number; // settings revision (monotonic)
  serverHasActiveSession: boolean;
  lastSyncMessage?: string;
};

export type HealthStatus = {
  ok: boolean;
  sarvamConfigured: boolean;
  authConfigured: boolean;
  syncConfigured: boolean;
  capabilities: string[];
};

export type SyncVoiceProfile =
  | { source: "clone"; voiceId: string }
  | { source: "bulbul"; speakerId: string; displayName?: string };

export type SyncSettings = {
  defaultDurationMinutes?: number;
  languageMode?: LanguageCode;
  voiceProfile?: Record<string, unknown> | null;
  retainHistory?: boolean;
  protectedAppRequests?: unknown;
};

export type SyncStateSnapshot = {
  unchanged?: boolean;
  revision: number;
  settingsRevision: number;
  settings?: SyncSettings | null;
  activeSession?: Session | null;
  activeDeviceId?: string | null;
  activeCallDeviceId?: string | null;
  updatedAt?: string;
  serverNow?: string;
};

export type Session = {
  task: string;
  startedAt?: number;
  durationMin?: number;
  endsAt: number;
  language: LanguageCode;
  callsMade: number;
  lastCallAt?: number;
  driftCount?: number;
  driftMs?: number;
  driftStartedAt?: number;
  driftedHosts?: string[];
  callPausedAt?: number;
  callRemainingMs?: number;
  callPausedTotalMs?: number;
  breakUsed: boolean;
  pauseEndsAt?: number;
  excuses: Excuse[];
  grace: Record<string, number>; // host -> expiry timestamp
  syncEnabled?: boolean;
  activeCallDeviceId?: string | null;
};

export type Profile = {
  voiceSource?: VoiceSource;
  voiceId?: string;
  pendingDeleteVoiceId?: string;
  speaker?: string;
  speakerName?: string;
  consentAt?: number;
  language?: LanguageCode;
};

export function resolveVoice(profile?: Profile | null): ActiveVoice | null {
  if (!profile) return null;
  if (profile.voiceSource === "bulbul" && profile.speaker) {
    return {
      source: "bulbul",
      speaker: profile.speaker,
      speakerName: profile.speakerName,
    };
  }
  if (profile.voiceId) {
    return { source: "clone", voiceId: profile.voiceId };
  }
  if (profile.speaker) {
    return {
      source: "bulbul",
      speaker: profile.speaker,
      speakerName: profile.speakerName,
    };
  }
  return null;
}

export function hasConfiguredVoice(profile?: Profile | null): boolean {
  return resolveVoice(profile) !== null;
}

export function toSyncVoiceProfile(profile?: Profile | null): SyncVoiceProfile | null {
  const active = resolveVoice(profile);
  if (!active) return null;
  if (active.source === "clone") {
    return { source: "clone", voiceId: active.voiceId };
  }
  const speakerName = active.speakerName?.trim();
  return {
    source: "bulbul",
    speakerId: active.speaker,
    ...(speakerName ? { displayName: speakerName } : {}),
  };
}

/**
 * Applies synced server settings (languageMode and voiceProfile) onto the local
 * profile, returning null when nothing changed so callers avoid redundant writes.
 */
export function mergeSyncedSettingsIntoProfile(
  current: Profile,
  settings: SyncSettings
): Profile | null {
  let next: Profile = { ...current };
  let changed = false;

  const lang = settings.languageMode;
  if (isLanguageCode(lang) && next.language !== lang) {
    next.language = lang;
    changed = true;
  }

  const vp = settings.voiceProfile;
  if (vp && typeof vp === "object" && !Array.isArray(vp)) {
    const source = vp.source === "clone" || vp.source === "bulbul" ? vp.source : undefined;
    const voiceId =
      typeof vp.voiceId === "string" && vp.voiceId.trim() ? vp.voiceId.trim() : undefined;
    const speaker =
      typeof vp.speakerId === "string" && vp.speakerId.trim() ? vp.speakerId.trim() : undefined;
    const speakerName =
      typeof vp.displayName === "string" && vp.displayName.trim()
        ? vp.displayName.trim()
        : undefined;

    if (source === "clone" && voiceId) {
      if (next.voiceSource !== "clone" || next.voiceId !== voiceId) {
        next = { ...next, voiceSource: "clone", voiceId };
        changed = true;
      }
    } else if (source === "bulbul" && speaker) {
      const nextSpeakerName =
        speakerName !== undefined
          ? speakerName
          : next.speaker === speaker
            ? next.speakerName
            : undefined;
      if (
        next.voiceSource !== "bulbul" ||
        next.speaker !== speaker ||
        next.speakerName !== nextSpeakerName
      ) {
        next = { ...next, voiceSource: "bulbul", speaker };
        if (nextSpeakerName !== undefined) {
          next.speakerName = nextSpeakerName;
        } else {
          delete next.speakerName;
        }
        changed = true;
      }
    }
  }

  return changed ? next : null;
}

export type AppState =
  | "IDLE"
  | "WATCHING"
  | "SUSPECT"
  | "RINGING"
  | "LISTENING"
  | "JUDGING"
  | "PROBING"
  | "GRACE"
  | "CLOSING"
  | "PAUSED";

export type SpokenLine = {
  text: string;
  audioB64: string;
  fallback?: boolean;
  fallbackVoice?: boolean;
};

export type SuspectState = {
  tabId: number;
  windowId: number;
  tab: TabContext;
  since: number;
  pDrift: number;
};

export type ActiveCall = {
  id: string;
  tabId: number;
  windowId: number;
  tab: TabContext;
  task: string;
  language: LanguageCode;
  callNumber: number;
  round: 1 | 2;
  emptyRetried?: boolean;
  ringDeadlineAt: number;
  answerDeadlineAt?: number;
  callWindowId?: number;
  phase: "RINGING" | "SPEAKING" | "LISTENING" | "JUDGING" | "ACCEPT" | "REJECT";
  opening?: SpokenLine;
  reply?: SpokenLine;
  transcript?: string;
  firstExcuse?: string;
  probeQuestion?: string;
  verdict?: Verdict;
  repeated?: boolean;
  needsRepeat?: boolean;
  analysis?: ExcuseAnalysis;
  closeAt?: number;
  replyFinishedAt?: number;
};

export type ClassifyCacheEntry = {
  label: TabLabel;
  pDrift: number;
  at: number;
};

export type SessionSummary = {
  sessionId?: string;
  task: string;
  startedAt?: number;
  durationMin?: number;
  endedAt: number;
  language?: LanguageCode;
  completed?: boolean;
  callsMade: number;
  driftCount?: number;
  driftMs?: number;
  driftedHosts?: string[];
  callPausedMs?: number;
  breakUsed?: boolean;
  excuses: Excuse[];
};

export type DriftPoint = {
  p: number;
  label: TabLabel;
  host: string;
  title?: string;
  favIconUrl?: string;
  at: number;
};

export type LastCheck = {
  host: string;
  title?: string;
  favIconUrl?: string;
  label: TabLabel;
  pDrift: number;
  at: number;
  note?: string;
  fallback?: boolean;
  history?: DriftPoint[];
};

export type StorageShape = {
  profile: Profile;
  session: Session | null;
  appState: AppState;
  suspect: SuspectState | null;
  activeCall: ActiveCall | null;
  classifyCache: Record<string, ClassifyCacheEntry>;
  backoffUntil: number;
  lastSummary: SessionSummary | null;
  pendingCelebration: boolean;
  lastCheck: LastCheck | null;
  auth: SyncAuthState | null;
  syncMeta: SyncMeta;
  syncStatus: SyncStatus;
  recaps: SessionSummary[];
};

// Runtime messages between popup/call/setup/auth and service worker
export type RuntimeMessage =
  | { type: "START_SESSION"; task: string; durationMin: number; language: LanguageCode }
  | { type: "END_SESSION" }
  | { type: "TAKE_BREAK" }
  | { type: "GET_STATE" }
  | { type: "AUTH_SIGNUP"; email: string; password: string; displayName?: string }
  | { type: "AUTH_LOGIN"; email: string; password: string }
  | { type: "AUTH_LOGOUT" }
  | { type: "SYNC_NOW" }
  | { type: "AUTH_CLEAR_MESSAGES" }
  | { type: "CALL_ANSWERED"; callId: string }
  | { type: "CALL_DECLINED"; callId: string }
  | { type: "CALL_BREAK"; callId: string }
  | { type: "CALL_PHASE"; callId: string; phase: ActiveCall["phase"] }
  | {
      type: "CALL_JUDGE_RESULT";
      callId: string;
      transcript: string;
      verdict: Verdict;
      repeated: boolean;
      needsRepeat?: boolean;
      rateLimited?: boolean;
      reply: SpokenLine;
      analysis?: ExcuseAnalysis;
    }
  | { type: "CALL_REPLY_FINISHED"; callId: string }
  | { type: "CALL_FINISH_ACCEPT"; callId: string }
  | { type: "CALL_EXECUTE_REJECT"; callId: string }
  | { type: "DISMISS_CELEBRATION" }
  | { type: "VOICE_UPDATED" }
  | { type: "VOICE_DELETED"; onlyClone?: boolean }
  | { type: "VOICE_DELETE_FAILED"; voiceId: string; onlyClone?: boolean };
