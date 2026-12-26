export type LanguageCode =
  | "en-IN"
  | "hi-IN"
  | "hinglish"
  | "bn-IN"
  | "gu-IN"
  | "kn-IN"
  | "ml-IN"
  | "mr-IN"
  | "od-IN"
  | "pa-IN"
  | "ta-IN"
  | "te-IN";
export type TabLabel = "on_task" | "unsure" | "drifting";
export type Verdict = "accept" | "probe" | "reject";
export type CelebrationTier = "locked_in" | "steady" | "tested" | "turbulent";

export const NAV_LINKS = [
  { href: "#intent-demo", label: "Demo" },
  { href: "#how-it-works", label: "How It Works" },
  { href: "#voices", label: "Voices" },
  { href: "#architecture", label: "Tech" },
  { href: "#privacy", label: "Privacy" },
] as const;

export const MANIFESTO_BLOCKER = [
  "Blocks entire domains — even the tutorial you need.",
  "A silent wall you disable in one click.",
  "Binary allow/block with zero nuance or memory.",
] as const;

export const MANIFESTO_ECHO = [
  "Judges tab intent against your active task.",
  "Calls you in your own voice to hear your reason.",
  "Grants grace, probes vague claims, or closes weak tabs.",
] as const;

export type IntentTabExample = {
  id: string;
  host: string;
  title: string;
  channel?: string;
  expected: TabLabel;
  pDrift: number;
};

export type IntentTaskScenario = {
  id: string;
  task: string;
  tabs: IntentTabExample[];
};

/** Curated real cases from eval/tabs.json (illustrative simulated drift scores). */
export const INTENT_SCENARIOS: IntentTaskScenario[] = [
  {
    id: "react",
    task: "fix React login bug",
    tabs: [
      { id: "r1", host: "react.dev", title: "Synchronizing with Effects – React", expected: "on_task", pDrift: 0.08 },
      { id: "r2", host: "youtube.com", title: "React useEffect Infinite Loop Explained", channel: "Web Dev Simplified", expected: "on_task", pDrift: 0.14 },
      { id: "r4", host: "docs.google.com", title: "Untitled", expected: "unsure", pDrift: 0.44 },
      { id: "r5", host: "youtube.com", title: "GTA 6 Insane Edit 4K 60fps", channel: "EditZone", expected: "drifting", pDrift: 0.91 },
    ],
  },
  {
    id: "sql",
    task: "write SQL analytics query",
    tabs: [
      { id: "s1", host: "postgresql.org", title: "Window Functions Documentation", expected: "on_task", pDrift: 0.06 },
      { id: "s2", host: "youtube.com", title: "SQL LAG and LEAD in 10 Minutes", channel: "Alex The Analyst", expected: "on_task", pDrift: 0.12 },
      { id: "s3", host: "example.com", title: "Home", expected: "unsure", pDrift: 0.42 },
      { id: "s4", host: "flipkart.com", title: "Running Shoes Sale — Up to 70% Off", expected: "drifting", pDrift: 0.93 },
    ],
  },
  {
    id: "short",
    task: "edit a gaming Short",
    tabs: [
      { id: "g1", host: "youtube.com", title: "GTA 5 Stunt Montage Raw Gameplay 4K", channel: "ClipVault", expected: "on_task", pDrift: 0.16 },
      { id: "g2", host: "capcut.com", title: "Vertical 9:16 Auto Captions Tutorial", expected: "on_task", pDrift: 0.09 },
      { id: "g3", host: "freesound.org", title: "Whoosh transition SFX", expected: "on_task", pDrift: 0.13 },
      { id: "g4", host: "chess.com", title: "Play Chess Online - Blitz 3+0", expected: "drifting", pDrift: 0.87 },
    ],
  },
];

export const HOW_IT_WORKS_STEPS = [
  {
    num: "01",
    title: "Setup once",
    desc: "Read a 15s teleprompter passage with consent, or pick one of 8 Bulbul v3 voices.",
  },
  {
    num: "02",
    title: "Watch intent",
    desc: "Only { host, title, channel? } is checked against your task after a 1.5s debounce.",
  },
  {
    num: "03",
    title: "Defend out loud",
    desc: "After 20s on a drifting tab, future you rings to hear your excuse in 11 Indian languages or Hinglish.",
  },
  {
    num: "04",
    title: "Verdict & recap",
    desc: "5 min grace, one sharp follow-up probe, or a 10s close countdown. Repeats get called out.",
  },
] as const;

export type CallScenario = {
  id: string;
  label: string;
  outcomeText: string;
  tone: "sea" | "sky" | "coral";
  verdict: Verdict;
  repeated?: boolean;
  task: string;
  host: string;
  tabTitle: string;
  openingLine: string;
  userExcuse: string;
  probeQuestion?: string;
  finalReply: string;
};

export const CALL_SCENARIOS: CallScenario[] = [
  {
    id: "solid",
    label: "Solid excuse",
    outcomeText: "Accept · 5 min grace",
    tone: "sea",
    verdict: "accept",
    task: "fix React login bug",
    host: "youtube.com",
    tabTitle: "React useEffect Hook Deep Dive",
    openingLine: "We're fixing the login bug. Why is this tab open?",
    userExcuse: "It shows the hook I'm debugging at 4:10.",
    finalReply: "Fair enough — specific and tied to your task. Five minutes of grace.",
  },
  {
    id: "vague",
    label: "Vague excuse",
    outcomeText: "Probe · 1 follow-up",
    tone: "sky",
    verdict: "probe",
    task: "fix React login bug",
    host: "youtube.com",
    tabTitle: "Tech Podcast Clip",
    openingLine: "How does this podcast clip move the login bug forward?",
    userExcuse: "It's related, trust me.",
    probeQuestion: "Which exact part of the login flow does this help you fix?",
    finalReply: "Borderline excuses get one follow-up before Echo decides.",
  },
  {
    id: "weak",
    label: "Weak excuse",
    outcomeText: "Reject · 10s countdown",
    tone: "coral",
    verdict: "reject",
    task: "fix React login bug",
    host: "instagram.com",
    tabTitle: "Reels • Instagram",
    openingLine: "You promised to finish the login bug first. Why are Reels open?",
    userExcuse: "Just checking for two minutes before I focus.",
    finalReply: "Two minutes never stays two minutes. Closing in 10 seconds.",
  },
  {
    id: "repeat",
    label: "Repeated excuse",
    outcomeText: "Repeat caught · reject",
    tone: "coral",
    verdict: "reject",
    repeated: true,
    task: "fix React login bug",
    host: "youtube.com",
    tabTitle: "GTA Edit",
    openingLine: "Me again from three hours ahead. Another detour?",
    userExcuse: "Just watching one short video to reset my brain.",
    finalReply: "You already tried “Just one video” earlier. Closing in 10 seconds.",
  },
];

export type CelebrationPreset = {
  tier: CelebrationTier;
  theme: "sea" | "sky" | "coral";
  label: string;
  headline: string;
  subtitle: string;
  task: string;
  focusPct: number;
  focusedTime: string;
  driftTime: string;
  callsMade: number;
  sessionTime: string;
};

export const CELEBRATION_PRESETS: CelebrationPreset[] = [
  {
    tier: "locked_in",
    theme: "sea",
    label: "Clean sweep",
    headline: "Untouched.",
    subtitle: "Future you didn't even have to dial.",
    task: "fix React login bug",
    focusPct: 100,
    focusedTime: "25m",
    driftTime: "0s",
    callsMade: 0,
    sessionTime: "25m",
  },
  {
    tier: "steady",
    theme: "sky",
    label: "Steady focus",
    headline: "Barely rattled.",
    subtitle: "One check-in, and you stayed on track.",
    task: "write SQL analytics query",
    focusPct: 92,
    focusedTime: "46m",
    driftTime: "4m",
    callsMade: 1,
    sessionTime: "50m",
  },
  {
    tier: "tested",
    theme: "sky",
    label: "Finish line",
    headline: "You made it through.",
    subtitle: "A few detours, still crossed the line.",
    task: "prepare ML slides",
    focusPct: 78,
    focusedTime: "39m",
    driftTime: "11m",
    callsMade: 2,
    sessionTime: "50m",
  },
  {
    tier: "turbulent",
    theme: "coral",
    label: "Survived",
    headline: "Future you is exhausted.",
    subtitle: "Rough ride, but the timer hit zero.",
    task: "study thermodynamics",
    focusPct: 64,
    focusedTime: "16m",
    driftTime: "9m",
    callsMade: 3,
    sessionTime: "25m",
  },
];

export type BulbulVoice = {
  id: string;
  name: string;
  gender: "Male" | "Female";
  tone: string;
  sampleLine: string;
};

export const BULBUL_VOICES: BulbulVoice[] = [
  { id: "shubh", name: "Shubh", gender: "Male", tone: "Warm, balanced", sampleLine: "Hey, quick check — is this tab helping finish our task?" },
  { id: "aditya", name: "Aditya", gender: "Male", tone: "Calm & clear", sampleLine: "Pause for a second. How does this connect to what we started?" },
  { id: "rahul", name: "Rahul", gender: "Male", tone: "Deep & steady", sampleLine: "You promised yourself focus before scrolling. Tell me why we're here." },
  { id: "rohan", name: "Rohan", gender: "Male", tone: "Confident & crisp", sampleLine: "Clock's ticking. Give me a concrete reason or let's close this tab." },
  { id: "priya", name: "Priya", gender: "Female", tone: "Calm & firm", sampleLine: "Take a breath — does this page actually move our work forward?" },
  { id: "ritu", name: "Ritu", gender: "Female", tone: "Clear & natural", sampleLine: "Be honest with yourself for ten seconds. Is this helping or stalling?" },
  { id: "neha", name: "Neha", gender: "Female", tone: "Warm, expressive", sampleLine: "Whoa, hold on! Remember what we planned to wrap up first?" },
  { id: "kavya", name: "Kavya", gender: "Female", tone: "Bright & poised", sampleLine: "Solid reason? I'll give you five minutes. Otherwise, back to work!" },
];

export const TELEPROMPTER_PASSAGES: Record<LanguageCode, string> = {
  "en-IN":
    "Hey, it's me calling from three hours ahead. Quick question... did you actually finish what we planned, or did one more video win again? Tell me honestly how this helps our work. Otherwise, take a breath, close it, and let's keep moving!",
  "hi-IN":
    "अरे, मैं तीन घंटे बाद से बोल रहा हूँ। एक सीधा सवाल... क्या वो काम सच में पूरा हुआ, या फिर बस एक वीडियो जीत गया? सच बताओ, यह टैब कैसे मदद कर रहा है? वरना एक गहरी साँस लो, इसे बंद करो, और आगे बढ़ो!",
  hinglish:
    "अरे यार, मैं तुम्हारा future self हूँ, three hours आगे से। Quick check... क्या वो task सच में finish हुआ, या फिर एक और video जीत गया? Honestly बताओ, ये tab कैसे help कर रहा है, वरना close करो और focus पे वापस आओ!",
  "bn-IN":
    "এই, আমি তিন ঘণ্টা পর থেকে বলছি। একটা সোজা প্রশ্ন... যে কাজটা করার কথা ছিল, সেটা কি সত্যিই শেষ হয়েছে, নাকি আরও একটা ভিডিও জিতে গেল? সত্যি বলো, এই ট্যাবটা কীভাবে সাহায্য করছে? নাহলে একটা লম্বা শ্বাস নাও, বন্ধ করো, আর কাজে ফিরে যাও!",
  "gu-IN":
    "અરે, હું ત્રણ કલાક પછીથી બોલું છું. એક સીધો સવાલ... જે કામ કરવાનું નક્કી કર્યું હતું, એ ખરેખર પૂરું થયું, કે પછી ફરી એક વિડિયો જીતી ગયો? સાચું કહે, આ ટેબ કેવી રીતે મદદ કરે છે? નહીં તો ઊંડો શ્વાસ લે, બંધ કર, અને આગળ વધ!",
  "kn-IN":
    "ಹೇಯ್, ನಾನು ಮೂರು ಗಂಟೆ ಮುಂದಿನಿಂದ ಮಾತಾಡ್ತಿದೀನಿ. ಒಂದು ನೇರ ಪ್ರಶ್ನೆ... ನೀನು ಅಂದುಕೊಂಡ ಕೆಲಸ ನಿಜವಾಗ್ಲೂ ಮುಗಿದಿದೆಯಾ, ಅಥವಾ ಮತ್ತೆ ಒಂದು ವಿಡಿಯೋ ಗೆಲ್ತಾ? ನಿಜ ಹೇಳು, ಈ ಟ್ಯಾಬ್ ಹೇಗೆ ಸಹಾಯ ಮಾಡ್ತಿದೆ? ಇಲ್ಲ ಅಂದ್ರೆ ದೀರ್ಘ ಉಸಿರು ತಗೋ, ಮುಚ್ಚು, ಮತ್ತು ಮುಂದೆ ಸಾಗು!",
  "ml-IN":
    "ഹേയ്, ഞാൻ മൂന്ന് മണിക്കൂർ മുന്നിൽ നിന്ന് സംസാരിക്കുകയാണ്. ഒരു നേരെയുള്ള ചോദ്യം... ചെയ്യാമെന്ന് ഉറപ്പിച്ച ജോലി ശരിക്കും കഴിഞ്ഞോ, അതോ വീണ്ടും ഒരു വീഡിയോ ജയിച്ചോ? സത്യം പറയൂ, ഈ ടാബ് എങ്ങനെയാണ് സഹായിക്കുന്നത്? അല്ലെങ്കിൽ ദീർഘമായി ശ്വാസമെടുത്ത് ഇത് അടച്ച് മുന്നോട്ട് പോകൂ!",
  "mr-IN":
    "अरे, मी तीन तासांनंतर बोलतोय. एक थेट प्रश्न... ठरवलेलं काम खरंच पूर्ण झालं का, की पुन्हा एक व्हिडिओ जिंकला? खरं सांग, हा टॅब कशी मदत करतोय? नाहीतर एक दीर्घ श्वास घे, बंद कर, आणि पुढे चल!",
  "od-IN":
    "ଆରେ, ମୁଁ ତିନି ଘଣ୍ଟା ପରେ କହୁଛି। ଗୋଟେ ସିଧା ପ୍ରଶ୍ନ... ଯେଉଁ କାମ କରିବାକୁ ଠିକ୍ କରିଥିଲ, ସେଇଟା ସତରେ ସରିଲା କି, ନା ଆଉ ଗୋଟେ ଭିଡିଓ ଜିତିଗଲା? ସତ କହ, ଏହି ଟ୍ୟାବ୍ କେମିତି ସାହାଯ୍ୟ କରୁଛି? ନହେଲେ ଗଭୀର ନିଶ୍ୱାସ ନିଅ, ବନ୍ଦ କର, ଆଉ ଆଗକୁ ବଢ଼!",
  "pa-IN":
    "ਓਏ, ਮੈਂ ਤਿੰਨ ਘੰਟੇ ਅੱਗੇ ਤੋਂ ਬੋਲ ਰਿਹਾ ਹਾਂ। ਇੱਕ ਸਿੱਧਾ ਸਵਾਲ... ਜਿਹੜਾ ਕੰਮ ਕਰਨ ਦਾ ਫੈਸਲਾ ਕੀਤਾ ਸੀ, ਉਹ ਸੱਚੀਂ ਪੂਰਾ ਹੋਇਆ, ਜਾਂ ਫੇਰ ਇੱਕ ਹੋਰ ਵੀਡੀਓ ਜਿੱਤ ਗਈ? ਸੱਚ ਦੱਸ, ਇਹ ਟੈਬ ਕਿਵੇਂ ਮਦਦ ਕਰ ਰਿਹਾ ਹੈ? ਨਹੀਂ ਤਾਂ ਡੂੰਘਾ ਸਾਹ ਲੈ, ਬੰਦ ਕਰ, ਤੇ ਅੱਗੇ ਵਧ!",
  "ta-IN":
    "ஹேய், நான் மூணு மணி நேரம் கழிச்சு பேசுறேன். ஒரு நேரடியான கேள்வி... நீ திட்டமிட்ட வேலை நிஜமாவே முடிஞ்சுதா, இல்ல மறுபடியும் ஒரு வீடியோ ஜெயிச்சுடுச்சா? உண்மையா சொல்லு, இந்த டேப் எப்படி உதவுது? இல்லனா ஆழமா மூச்சு எடுத்து, இதை மூடிட்டு, முன்னேறிப் போ!",
  "te-IN":
    "హేయ్, నేను మూడు గంటల ముందు నుంచి మాట్లాడుతున్నా. ఒక సూటి ప్రశ్న... నువ్వు అనుకున్న పని నిజంగా అయిపోయిందా, లేక మళ్ళీ ఇంకో వీడియో గెలిచిందా? నిజం చెప్పు, ఈ ట్యాబ్ ఎలా సహాయపడుతోంది? లేదంటే లోతుగా ఊపిరి తీసుకుని, మూసేసి, ముందుకు సాగు!",
};

export const LANGUAGE_DETAILS: Array<{
  code: LanguageCode;
  label: string;
  nativeLabel: string;
  note: string;
}> = [
  { code: "en-IN", label: "English", nativeLabel: "English", note: "Natural Indian-English cadence for everyday focus sessions." },
  { code: "hi-IN", label: "Hindi", nativeLabel: "हिन्दी", note: "Pure Devanagari script matching Sarvam Bulbul v3 & Voice Cloning." },
  { code: "hinglish", label: "Hinglish", nativeLabel: "Hinglish", note: "Devanagari Hindi mixed with English tech words — avoids romanized Indic errors while sounding natural." },
  { code: "bn-IN", label: "Bengali", nativeLabel: "বাংলা", note: "Native Bengali script with natural conversational phrasing via Sarvam AI." },
  { code: "gu-IN", label: "Gujarati", nativeLabel: "ગુજરાતી", note: "Native Gujarati script powered by Sarvam Bulbul v3, 105B, and Saaras v4." },
  { code: "kn-IN", label: "Kannada", nativeLabel: "ಕನ್ನಡ", note: "Native Kannada script for natural spoken check-ins and verdicts." },
  { code: "ml-IN", label: "Malayalam", nativeLabel: "മലയാളം", note: "Native Malayalam script across replies, fallbacks, and speech synthesis." },
  { code: "mr-IN", label: "Marathi", nativeLabel: "मराठी", note: "Devanagari Marathi tuned for casual future-you calls." },
  { code: "od-IN", label: "Odia", nativeLabel: "ଓଡ଼ିଆ", note: "Native Odia script mapped to Sarvam's od-IN speech code." },
  { code: "pa-IN", label: "Punjabi", nativeLabel: "ਪੰਜਾਬੀ", note: "Gurmukhi Punjabi with warm, direct accountability lines." },
  { code: "ta-IN", label: "Tamil", nativeLabel: "தமிழ்", note: "Colloquial Tamil script with expressive spoken cadence." },
  { code: "te-IN", label: "Telugu", nativeLabel: "తెలుగు", note: "Natural Telugu script for focus check-ins and verdicts." },
];

export const SARVAM_PRODUCTS = [
  { name: "Instant Voice Cloning", role: "Clones your voice from a ~15s consented WAV, with one-click deletion." },
  { name: "Bulbul v3 TTS", role: "8 optional default voices across 11 Indian languages with no mic recording." },
  { name: "Sarvam Prism", role: "Scores tab drift and excuses, and detects repeated rationalizations." },
  { name: "Saaras v4 STT", role: "Transcribes spoken excuses across Indian languages via mode=codemix." },
  { name: "105B Conversations", role: "Writes dynamic openings, sharp follow-up probes, and verdict replies." },
] as const;

export const FSM_STATES = [
  { id: "IDLE", desc: "Waiting in the side panel until a session starts.", next: ["WATCHING"] },
  { id: "WATCHING", desc: "Tracks active tab switches & YouTube SPAs with 1.5s debounce.", next: ["SUSPECT", "PAUSED"] },
  { id: "SUSPECT", desc: "20s dwell timer runs after pDrift ≥ 0.65.", next: ["RINGING", "WATCHING"] },
  { id: "RINGING", desc: "Call popup opens (30s timeout); declining counts as reject.", next: ["LISTENING", "CLOSING"] },
  { id: "LISTENING", desc: "Captures up to 29s of spoken defense or typed excuse.", next: ["JUDGING"] },
  { id: "JUDGING", desc: "Saaras v4 transcribes; Prism scores quality & repeats.", next: ["GRACE", "PROBING", "CLOSING"] },
  { id: "GRACE", desc: "5 min host grace before re-checking.", next: ["WATCHING"] },
  { id: "PROBING", desc: "One follow-up question from 105B, then round 2.", next: ["LISTENING"] },
  { id: "CLOSING", desc: "Visible 10s countdown, then closes the tab.", next: ["WATCHING"] },
  { id: "PAUSED", desc: "One optional 5 min break per session.", next: ["WATCHING"] },
] as const;

export const API_ROUTES = [
  { method: "GET", path: "/api/health", purpose: "Health & Sarvam key status" },
  { method: "GET", path: "/api/voice/defaults", purpose: "List 8 Bulbul v3 voices" },
  { method: "POST", path: "/api/voice/preview", purpose: "Preview a default voice" },
  { method: "POST", path: "/api/voice", purpose: "Create a cloned voice (consent=true)" },
  { method: "DELETE", path: "/api/voice/:id", purpose: "Delete a cloned voice" },
  { method: "POST", path: "/api/classify", purpose: "Classify active tab via Prism" },
  { method: "POST", path: "/api/opening", purpose: "Generate & synthesize opening line" },
  { method: "POST", path: "/api/judge", purpose: "Transcribe, judge, detect repeats, reply" },
] as const;

export const DECISION_THRESHOLDS = [
  { key: "driftTrigger", value: 0.65, tone: "coral" },
  { key: "solidAccept", value: 0.6, tone: "aqua" },
  { key: "weakReject", value: 0.6, tone: "coral" },
  { key: "repeatedReject", value: 0.7, tone: "sky" },
] as const;

export const GUARDRAILS = [
  { title: "Local API key isolation", desc: "SARVAM_API_KEY lives strictly in server/.env, never in the extension." },
  { title: "Minimal metadata only", desc: "Only task, hostname, title, and YouTube channel are sent — never URLs or page text." },
  { title: "Zero audio stored", desc: "Audio stays in memory (10 MB cap) and is never written to disk." },
  { title: "Fail-open & allowlisted", desc: "Skips incognito & dev hosts; API errors never close tabs. Stop anytime." },
] as const;

export const QUICKSTART_STEPS = [
  {
    step: 1,
    title: "Start the backend",
    code: "cp server/.env.example server/.env\ncd server && npm install && npm run dev",
  },
  {
    step: 2,
    title: "Build & load extension",
    code: "cd extension && npm install && npm run build\n# chrome://extensions → Load unpacked: extension/dist",
  },
  {
    step: 3,
    title: "Run eval suite (optional)",
    code: "cd eval && npm install && npm run eval",
  },
] as const;

export const ENV_VARS = [
  { name: "SARVAM_API_KEY", defaultVal: "required", desc: "Sarvam subscription key" },
  { name: "HOST", defaultVal: "127.0.0.1", desc: "Bind host" },
  { name: "PORT", defaultVal: "8787", desc: "Server port" },
  { name: "EXTENSION_ORIGIN", defaultVal: "optional", desc: "Lock CORS to extension ID" },
  { name: "SARVAM_BASE_URL", defaultVal: "https://api.sarvam.ai", desc: "API base URL" },
] as const;
