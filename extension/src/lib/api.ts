import { CONFIG } from "./config";
import type {
  ActiveVoice,
  BulbulVoiceOption,
  Excuse,
  LanguageCode,
  SpokenLine,
  TabContext,
  TabLabel,
  Verdict,
} from "./types";

export class ApiError extends Error {
  status: number;
  code?: string;
  failureReasons?: unknown;

  constructor(message: string, status: number, code?: string, failureReasons?: unknown) {
    super(message);
    this.name = "ApiError";
    this.status = status;
    this.code = code;
    this.failureReasons = failureReasons;
  }
}

async function fetchWithTimeout(
  url: string,
  init: RequestInit,
  timeoutMs: number
): Promise<Response> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, { ...init, signal: controller.signal });
  } finally {
    clearTimeout(timer);
  }
}

async function parseError(res: Response, fallback: string): Promise<ApiError> {
  try {
    const json = (await res.json()) as {
      error?: string;
      code?: string;
      failureReasons?: unknown;
    };
    return new ApiError(json.error || fallback, res.status, json.code, json.failureReasons);
  } catch {
    return new ApiError(fallback, res.status);
  }
}

export async function checkHealth(): Promise<{ ok: boolean; sarvamConfigured: boolean }> {
  try {
    const res = await fetchWithTimeout(
      `${CONFIG.apiBaseUrl}/api/health`,
      { method: "GET" },
      CONFIG.timeouts.health
    );
    if (!res.ok) return { ok: false, sarvamConfigured: false };
    return (await res.json()) as { ok: boolean; sarvamConfigured: boolean };
  } catch {
    return { ok: false, sarvamConfigured: false };
  }
}

export async function createVoiceApi(params: {
  wavBlob: Blob;
  language: LanguageCode;
  consent: true;
  removeBackgroundNoise?: boolean;
}): Promise<{ voiceId: string; referenceText?: string; backgroundNoiseRemoved?: boolean }> {
  const form = new FormData();
  form.append("file", params.wavBlob, "voice.wav");
  form.append("language", params.language);
  form.append("consent", String(params.consent));
  if (params.removeBackgroundNoise !== undefined) {
    form.append("removeBackgroundNoise", String(params.removeBackgroundNoise));
  }

  const res = await fetchWithTimeout(
    `${CONFIG.apiBaseUrl}/api/voice`,
    { method: "POST", body: form },
    CONFIG.timeouts.voice
  );

  if (!res.ok) {
    throw await parseError(res, "Could not create voice clone");
  }
  return (await res.json()) as {
    voiceId: string;
    referenceText?: string;
    backgroundNoiseRemoved?: boolean;
  };
}

export async function deleteVoiceApi(voiceId: string): Promise<void> {
  const res = await fetchWithTimeout(
    `${CONFIG.apiBaseUrl}/api/voice/${encodeURIComponent(voiceId)}`,
    { method: "DELETE" },
    CONFIG.timeouts.voice
  );
  if (!res.ok && res.status !== 204 && res.status !== 404) {
    throw await parseError(res, "Could not delete voice from server");
  }
}

export async function fetchDefaultVoicesApi(): Promise<{
  model: string;
  voices: BulbulVoiceOption[];
}> {
  const res = await fetchWithTimeout(
    `${CONFIG.apiBaseUrl}/api/voice/defaults`,
    { method: "GET" },
    CONFIG.timeouts.health
  );
  if (!res.ok) {
    throw await parseError(res, "Could not load default Bulbul voices");
  }
  return (await res.json()) as { model: string; voices: BulbulVoiceOption[] };
}

export async function previewDefaultVoiceApi(params: {
  speaker: string;
  language: LanguageCode;
}): Promise<{ text: string; audioB64: string }> {
  const res = await fetchWithTimeout(
    `${CONFIG.apiBaseUrl}/api/voice/preview`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(params),
    },
    CONFIG.timeouts.opening
  );
  if (!res.ok) {
    throw await parseError(res, "Could not preview voice");
  }
  return (await res.json()) as { text: string; audioB64: string };
}

export async function classifyTabApi(params: {
  task: string;
  tab: TabContext;
}): Promise<{ label: TabLabel; pDrift: number; rateLimited?: boolean; fallback?: boolean }> {
  try {
    const res = await fetchWithTimeout(
      `${CONFIG.apiBaseUrl}/api/classify`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(params),
      },
      CONFIG.timeouts.classify
    );
    if (res.status === 429) {
      return { label: "on_task", pDrift: 0, rateLimited: true, fallback: true };
    }
    if (!res.ok) {
      return { label: "on_task", pDrift: 0, fallback: true };
    }
    return (await res.json()) as { label: TabLabel; pDrift: number; fallback?: boolean };
  } catch {
    return { label: "on_task", pDrift: 0, fallback: true };
  }
}

export async function fetchOpeningApi(params: {
  voice: ActiveVoice;
  language: LanguageCode;
  tab: TabContext;
  task: string;
  callNumber: number;
  history?: Excuse[];
}): Promise<SpokenLine & { rateLimited?: boolean }> {
  const fallbackText =
    params.language === "hi-IN"
      ? params.callNumber <= 1
        ? `अरे... मैं तुम ही हूँ, तीन घंटे बाद से। रुको, ${params.task} पूरा हुआ क्या?`
        : `फिर से मैं... सच बताना, इसका ${params.task} से क्या लेना-देना है?`
      : params.language === "hinglish"
        ? params.callNumber <= 1
          ? `अरे... मैं तुम्हारा future self हूँ, three hours आगे से। Quick check... क्या ${params.task} finish हुआ?`
          : `अरे फिर से मैं... honestly बताओ, इस tab का ${params.task} से क्या connection है?`
        : params.callNumber <= 1
          ? `Hey... it's you, three hours from now. Wait, is ${params.task} actually done yet?`
          : `Okay, me again... honestly, what does this have to do with ${params.task}?`;

  const body = {
    voiceSource: params.voice.source,
    ...(params.voice.source === "bulbul"
      ? { speaker: params.voice.speaker }
      : { voiceId: params.voice.voiceId }),
    language: params.language,
    tab: params.tab,
    task: params.task,
    callNumber: params.callNumber,
    history: params.history,
  };

  try {
    const res = await fetchWithTimeout(
      `${CONFIG.apiBaseUrl}/api/opening`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(body),
      },
      CONFIG.timeouts.opening
    );
    if (res.status === 429) {
      return { text: fallbackText, audioB64: "", fallback: true, rateLimited: true };
    }
    if (!res.ok) {
      return { text: fallbackText, audioB64: "", fallback: true };
    }
    return (await res.json()) as SpokenLine;
  } catch {
    return { text: fallbackText, audioB64: "", fallback: true };
  }
}

export async function judgeExcuseApi(params: {
  audioBlob?: Blob;
  typedExcuse?: string;
  task: string;
  tab: TabContext;
  history: Excuse[];
  round: 1 | 2;
  firstExcuse?: string;
  probeQuestion?: string;
  language: LanguageCode;
  voice: ActiveVoice;
  emptyRetry?: boolean;
}): Promise<{
  transcript: string;
  verdict: Verdict;
  repeated: boolean;
  needsRepeat?: boolean;
  rateLimited?: boolean;
  reply: SpokenLine;
}> {
  const form = new FormData();
  if (params.audioBlob) {
    form.append("file", params.audioBlob, "excuse.webm");
  }
  if (params.typedExcuse) {
    form.append("typedExcuse", params.typedExcuse);
  }
  form.append("task", params.task);
  form.append("tab", JSON.stringify(params.tab));
  form.append("history", JSON.stringify(params.history));
  form.append("round", String(params.round));
  if (params.round === 2 && params.firstExcuse) {
    form.append("firstExcuse", params.firstExcuse);
  }
  if (params.round === 2 && params.probeQuestion) {
    form.append("probeQuestion", params.probeQuestion);
  }
  form.append("language", params.language);
  form.append("voiceSource", params.voice.source);
  if (params.voice.source === "bulbul") {
    form.append("speaker", params.voice.speaker);
  } else {
    form.append("voiceId", params.voice.voiceId);
  }
  if (params.emptyRetry) {
    form.append("emptyRetry", "true");
  }

  try {
    const res = await fetchWithTimeout(
      `${CONFIG.apiBaseUrl}/api/judge`,
      { method: "POST", body: form },
      CONFIG.timeouts.judge
    );
    if (!res.ok) {
      throw await parseError(res, "Judge failed");
    }
    return (await res.json()) as {
      transcript: string;
      verdict: Verdict;
      repeated: boolean;
      needsRepeat?: boolean;
      reply: SpokenLine;
    };
  } catch (err) {
    // Fail open per TRD: accept and show "I couldn't judge that"
    const rateLimited = err instanceof ApiError && err.status === 429;
    const text =
      params.language === "hi-IN"
        ? "मैं इसे जाँच नहीं पाया। इस बार पाँच मिनट ले लो।"
        : params.language === "hinglish"
          ? "इसे judge नहीं कर पाया... चलो इस बार five minutes ले लो।"
          : "I couldn't judge that. Five minutes, just this once.";
    return {
      transcript: params.typedExcuse ?? "",
      verdict: "accept",
      repeated: false,
      rateLimited,
      reply: { text, audioB64: "", fallback: true },
    };
  }
}
