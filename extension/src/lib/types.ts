export type LanguageCode = "en-IN" | "hi-IN" | "hinglish";

export function toSpeechLanguageCode(language: LanguageCode): "en-IN" | "hi-IN" {
  return language === "en-IN" ? "en-IN" : "hi-IN";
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

export type TabContext = {
  host: string;
  title: string;
  channel?: string;
};

export type TabLabel = "on_task" | "unsure" | "drifting";

export type Verdict = "accept" | "probe" | "reject";

export type Excuse = {
  at: number;
  text: string;
  host: string;
  verdict: Verdict;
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
};

export type Profile = {
  voiceSource?: VoiceSource;
  voiceId?: string;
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
  closeAt?: number;
};

export type ClassifyCacheEntry = {
  label: TabLabel;
  pDrift: number;
  at: number;
};

export type SessionSummary = {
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
};

// Runtime messages between popup/call/setup and service worker
export type RuntimeMessage =
  | { type: "START_SESSION"; task: string; durationMin: number; language: LanguageCode }
  | { type: "END_SESSION" }
  | { type: "TAKE_BREAK" }
  | { type: "GET_STATE" }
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
    }
  | { type: "CALL_FINISH_ACCEPT"; callId: string }
  | { type: "CALL_EXECUTE_REJECT"; callId: string }
  | { type: "DISMISS_CELEBRATION" }
  | { type: "VOICE_DELETED"; onlyClone?: boolean };
