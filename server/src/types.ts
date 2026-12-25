export type LanguageCode = "en-IN" | "hi-IN" | "hinglish";

/**
 * Maps app-level language choices to Sarvam API language codes.
 * Hinglish uses `hi-IN` with Devanagari Hindi + natural English words so
 * `/voices/clone` and Bulbul never reject romanized Indic text with HTTP 400.
 */
export function toSarvamLanguageCode(language: LanguageCode): "en-IN" | "hi-IN" {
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

export type TabContext = {
  host: string;
  title: string;
  channel?: string;
};

export type TabLabel = "on_task" | "unsure" | "drifting";

export type Verdict = "accept" | "probe" | "reject";

export type ExcuseHistoryItem = {
  at: number;
  text: string;
  host: string;
  verdict: Verdict;
};

export type SpokenLine = {
  text: string;
  audioB64: string;
  fallback?: boolean;
};

export type ClassifyResponse = {
  label: TabLabel;
  pDrift: number;
  probabilities?: Record<TabLabel, number>;
  fallback?: boolean;
};

export type JudgeResponse = {
  transcript: string;
  verdict: Verdict;
  repeated: boolean;
  needsRepeat?: boolean;
  reply: SpokenLine;
  debug?: {
    pSolid?: number;
    pVague?: number;
    pWeak?: number;
    pRepeated?: number;
  };
};
