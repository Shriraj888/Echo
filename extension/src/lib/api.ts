import { CONFIG } from "./config";
import type {
  ActiveVoice,
  BulbulVoiceOption,
  Excuse,
  ExcuseAnalysis,
  LanguageCode,
  SpokenLine,
  TabContext,
  TabLabel,
  Verdict,
} from "./types";

export function collectRecentReplies(
  history: readonly Excuse[],
  extraReplies?: readonly (string | undefined)[]
): string[] {
  const seen = new Set<string>();
  const out: string[] = [];
  const push = (raw?: string) => {
    const text = raw?.trim();
    if (!text) return;
    const key = text.toLowerCase();
    if (seen.has(key)) return;
    seen.add(key);
    out.push(text.slice(0, 300));
  };
  for (const item of history) {
    push(item.reply);
  }
  if (extraReplies) {
    for (const r of extraReplies) {
      push(r);
    }
  }
  return out.slice(-12);
}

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
}): Promise<{
  label: TabLabel;
  pDrift: number;
  source?: "prism" | "token_factory";
  verified?: boolean;
  model?: string;
  rateLimited?: boolean;
  fallback?: boolean;
}> {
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
    return (await res.json()) as {
      label: TabLabel;
      pDrift: number;
      source?: "prism" | "token_factory";
      verified?: boolean;
      model?: string;
      fallback?: boolean;
    };
  } catch {
    return { label: "on_task", pDrift: 0, fallback: true };
  }
}

const OPENING_FALLBACK_LINES: Record<LanguageCode, [string, string]> = {
  "en-IN": [
    "Hey... it's you, three hours from now. Wait, is {task} actually done yet?",
    "Okay, me again... honestly, what does this have to do with {task}?",
  ],
  "hi-IN": [
    "अरे... मैं तुम ही हूँ, तीन घंटे बाद से। रुको, {task} पूरा हुआ क्या?",
    "फिर से मैं... सच बताना, इसका {task} से क्या लेना-देना है?",
  ],
  hinglish: [
    "अरे... मैं तुम्हारा future self हूँ, three hours आगे से। Quick check... क्या {task} finish हुआ?",
    "अरे फिर से मैं... honestly बताओ, इस tab का {task} से क्या connection है?",
  ],
  "bn-IN": [
    "এই... আমিই তো, তিন ঘণ্টা পর থেকে বলছি। দাঁড়াও, {task} কি সত্যিই শেষ হয়েছে?",
    "আবার আমি... সত্যি বলো তো, এটার {task}-এর সাথে কী সম্পর্ক?",
  ],
  "gu-IN": [
    "અરે... હું તું જ છું, ત્રણ કલાક પછીથી. ઊભો રહે, {task} પૂરું થયું કે નહીં?",
    "ફરીથી હું... સાચું કહે, આનું {task} સાથે શું લેવાદેવા છે?",
  ],
  "kn-IN": [
    "ಹೇಯ್... ಇದು ನಾನೇ, ಮೂರು ಗಂಟೆ ಮುಂದಿನಿಂದ. ಇರು, {task} ನಿಜವಾಗ್ಲೂ ಮುಗಿದಿದೆಯಾ?",
    "ಮತ್ತೆ ನಾನೇ... ನಿಜ ಹೇಳು, ಇದಕ್ಕೂ {task} ಗೂ ಏನು ಸಂಬಂಧ?",
  ],
  "ml-IN": [
    "ഹേയ്... ഇത് ഞാൻ തന്നെയാണ്, മൂന്ന് മണിക്കൂർ മുന്നിൽ നിന്ന്. നിൽക്കൂ, {task} ശരിക്കും കഴിഞ്ഞോ?",
    "വീണ്ടും ഞാൻ... സത്യം പറയൂ, ഇതിന് {task} ഉമായി എന്താണ് ബന്ധം?",
  ],
  "mr-IN": [
    "अरे... मीच आहे, तीन तासांनंतरचा. थांब, {task} खरंच पूर्ण झालं का?",
    "पुन्हा मीच... खरं सांग, याचा {task} शी काय संबंध आहे?",
  ],
  "od-IN": [
    "ଆରେ... ମୁଁ ତୁମେ ହିଁ, ତିନି ଘଣ୍ଟା ପରେ। ଟିକେ ରୁହ, {task} ସତରେ ସରିଲା କି?",
    "ପୁଣି ମୁଁ... ସତ କହ, ଏହାର {task} ସହିତ କ'ଣ ସମ୍ପର୍କ ଅଛି?",
  ],
  "pa-IN": [
    "ਓਏ... ਮੈਂ ਤੂੰ ਹੀ ਹਾਂ, ਤਿੰਨ ਘੰਟੇ ਅੱਗੇ ਤੋਂ। ਰੁਕ, {task} ਸੱਚੀਂ ਪੂਰਾ ਹੋ ਗਿਆ?",
    "ਫੇਰ ਮੈਂ... ਸੱਚ ਦੱਸ, ਇਹਦਾ {task} ਨਾਲ ਕੀ ਲੈਣਾ-ਦੇਣਾ ਹੈ?",
  ],
  "ta-IN": [
    "ஹேய்... இது நான்தான், மூணு மணி நேரம் கழிச்சு. இரு, {task} நிஜமாவே முடிஞ்சுதா?",
    "மறுபடியும் நான்தான்... உண்மையா சொல்லு, இதுக்கும் {task} க்கும் என்ன சம்பந்தம்?",
  ],
  "te-IN": [
    "హేయ్... ఇది నేనే, మూడు గంటల ముందు నుంచి. ఆగు, {task} నిజంగా అయిపోయిందా?",
    "మళ్ళీ నేనే... నిజం చెప్పు, దీనికి {task} కి ఏంటి సంబంధం?",
  ],
};

const JUDGE_FAILED_LINES: Record<LanguageCode, string> = {
  "en-IN": "I couldn't judge that. Five minutes, just this once.",
  "hi-IN": "मैं इसे जाँच नहीं पाया। इस बार पाँच मिनट ले लो।",
  hinglish: "इसे judge नहीं कर पाया... चलो इस बार five minutes ले लो।",
  "bn-IN": "এটা যাচাই করতে পারলাম না... যাক, এই একবার পাঁচ মিনিট নাও।",
  "gu-IN": "આને ચકાસી ન શક્યો... ચાલ, આ વખતે પાંચ મિનિટ લઈ લે.",
  "kn-IN": "ಇದನ್ನು ನಿರ್ಧರಿಸಲು ಆಗಲಿಲ್ಲ... ಸರಿ, ಈ ಸಲ ಐದು ನಿಮಿಷ ತಗೋ.",
  "ml-IN": "ഇത് വിലയിരുത്താൻ കഴിഞ്ഞില്ല... ഈ ഒരു തവണ അഞ്ച് മിനിറ്റ് എടുത്തോളൂ.",
  "mr-IN": "हे तपासता आलं नाही... चल, या वेळी पाच मिनिटं घे.",
  "od-IN": "ଏହାକୁ ପରଖି ପାରିଲି ନାହିଁ... ଚାଲ, ଏଥର ପାଞ୍ଚ ମିନିଟ୍ ନିଅ।",
  "pa-IN": "ਇਹਨੂੰ ਪਰਖ ਨਹੀਂ ਸਕਿਆ... ਚੱਲ, ਇਸ ਵਾਰ ਪੰਜ ਮਿੰਟ ਲੈ ਲੈ।",
  "ta-IN": "இதை மதிப்பிட முடியல... சரி, இந்த ஒரு தடவை அஞ்சு நிமிஷம் எடுத்துக்கோ.",
  "te-IN": "దీన్ని అంచనా వేయలేకపోయా... సరే, ఈ ఒక్కసారికి ఐదు నిమిషాలు తీసుకో.",
};

export async function fetchOpeningApi(params: {
  voice: ActiveVoice;
  language: LanguageCode;
  tab: TabContext;
  task: string;
  callNumber: number;
  history?: Excuse[];
  recentReplies?: string[];
}): Promise<SpokenLine & { rateLimited?: boolean }> {
  const pair = OPENING_FALLBACK_LINES[params.language] ?? OPENING_FALLBACK_LINES["en-IN"];
  const fallbackText = (params.callNumber <= 1 ? pair[0] : pair[1]).replace("{task}", () => params.task);

  const recentReplies = collectRecentReplies(params.history ?? [], params.recentReplies);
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
    recentReplies,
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
  recentReplies?: string[];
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
  analysis?: ExcuseAnalysis;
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
  form.append(
    "recentReplies",
    JSON.stringify(collectRecentReplies(params.history, params.recentReplies))
  );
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
      analysis?: ExcuseAnalysis;
    };
  } catch (err) {
    // Fail open per TRD: accept and show "I couldn't judge that"
    const rateLimited = err instanceof ApiError && err.status === 429;
    if (err instanceof ApiError && err.status >= 400 && err.status < 500 && !rateLimited) {
      console.error("[echo] /api/judge client error", {
        status: err.status,
        message: err.message,
        ...(err.code ? { code: err.code } : {}),
        ...(err.failureReasons !== undefined ? { failureReasons: err.failureReasons } : {}),
      });
    }
    const text = JUDGE_FAILED_LINES[params.language] ?? JUDGE_FAILED_LINES["en-IN"];
    return {
      transcript: params.typedExcuse ?? "",
      verdict: "accept",
      repeated: false,
      rateLimited,
      reply: { text, audioB64: "", fallback: true },
    };
  }
}
