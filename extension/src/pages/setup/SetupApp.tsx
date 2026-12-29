import { useEffect, useMemo, useRef, useState } from "react";
import {
  AlertIcon,
  EchoMark,
  CheckIcon,
  MicIcon,
  PlayIcon,
  ShieldIcon,
  StopIcon,
} from "../../components/Icons";
import { LanguageSelect } from "../../components/LanguageSelect";
import { ECHO_ORB_COLORS, SignalOrb, type SignalOrbPhase } from "../../components/SignalOrb";
import {
  ApiError,
  checkHealth,
  createVoiceApi,
  deleteVoiceApi,
  fetchDefaultVoicesApi,
  previewDefaultVoiceApi,
} from "../../lib/api";
import { CONFIG } from "../../lib/config";
import {
  advanceReadingCursor,
  getSpeechRecognitionCtor,
  normalizeToken,
  tokenizeText,
  type SpeechRecognitionLike,
} from "../../lib/speech-follower";
import { getAuth, getProfile, saveProfile } from "../../lib/storage";
import { AuthApp } from "../auth/AuthApp";
import {
  isLanguageCode,
  resolveVoice,
  toSpeechLanguageCode,
  type BulbulVoiceOption,
  type LanguageCode,
  type Profile,
  type RuntimeMessage,
  type VoiceSource,
} from "../../lib/types";
import { base64ToBlobUrl, prepareStudioVoiceWav, type VoiceAudioStats } from "../../lib/wav";

const FALLBACK_BULBUL_VOICES: BulbulVoiceOption[] = [
  { id: "shubh", name: "Shubh", gender: "male", tone: "Warm, balanced", default: true },
  { id: "aditya", name: "Aditya", gender: "male", tone: "Calm & clear" },
  { id: "rahul", name: "Rahul", gender: "male", tone: "Deep & steady" },
  { id: "rohan", name: "Rohan", gender: "male", tone: "Confident & crisp" },
  { id: "priya", name: "Priya", gender: "female", tone: "Calm & firm" },
  { id: "ritu", name: "Ritu", gender: "female", tone: "Clear & natural" },
  { id: "neha", name: "Neha", gender: "female", tone: "Warm, expressive" },
  { id: "kavya", name: "Kavya", gender: "female", tone: "Bright & poised" },
];

/**
 * Expressive, stumble-free conversational passages (~12–15 s spoken).
 * Sarvam's Instant Voice Cloning copies your exact performance — pace, pauses,
 * pitch range, and energy — so each script mixes statements, beat pauses, and
 * natural question lifts without tricky quotes or awkward punctuation.
 */
const PASSAGES: Record<LanguageCode, string[]> = {
  "en-IN": [
    "Hey, it's me calling from three hours ahead. Quick question... did you actually finish what we planned, or did one more video win again? Tell me honestly how this helps our work. Otherwise, take a breath, close it, and let's keep moving!",
    "Whoa, hold on a second. You promised yourself you'd wrap this up before checking anything else, remember? So tell me right now, what are we actually doing here? If it matters, prove it. If not, shut the tab and get back on track.",
    "Alright, be honest with me for ten seconds. Is this page helping you ship today, or are you just stalling because the hard part feels annoying? I already know the answer... close the detour, take one deep breath, and finish strong.",
  ],
  "hi-IN": [
    "अरे, मैं तीन घंटे बाद से बोल रहा हूँ। एक सीधा सवाल... क्या वो काम सच में पूरा हुआ, या फिर बस एक वीडियो जीत गया? सच बताओ, यह टैब कैसे मदद कर रहा है? वरना एक गहरी साँस लो, इसे बंद करो, और आगे बढ़ो!",
    "रुको ज़रा, एक सेकंड के लिए सोचो। तुमने खुद से वादा किया था कि पहले काम खत्म करोगे, याद है? तो अब साफ बताओ, यहाँ क्या चल रहा है? अगर ज़रूरी है, तो समझाओ। वरना टैब बंद करो और काम पर वापस आओ।",
    "ठीक है, दस सेकंड के लिए बिल्कुल सच बोलो। क्या यह पेज तुम्हारे काम में मदद कर रहा है, या फिर मुश्किल हिस्से से बचने का बस एक बहाना है? जवाब मुझे पता है... इसे बंद करो और ध्यान से पूरा करो।",
  ],
  hinglish: [
    "अरे यार, मैं तुम्हारा future self हूँ, three hours आगे से। Quick check... क्या वो task सच में finish हुआ, या फिर एक और video जीत गया? Honestly बताओ, ये tab कैसे help कर रहा है, वरना close करो और focus पे वापस आओ!",
    "रुको एक second, खुद से किया promise याद है? पहले main work खत्म करना था, फिर scrolling करनी थी। तो बताओ, अभी यहाँ actually क्या चल रहा है? Solid reason है तो explain करो, वरना tab बंद करो!",
    "ठीक है, दस second के लिए बिल्कुल honest हो जाओ। क्या ये page तुम्हारा goal पूरा करने में help कर रहा है, या बस hard part से बचने का एक smooth excuse है? Answer मुझे पता है... deep breath लो और finish strong!",
  ],
  "bn-IN": [
    "এই, আমি তিন ঘণ্টা পর থেকে বলছি। একটা সোজা প্রশ্ন... যে কাজটা করার কথা ছিল, সেটা কি সত্যিই শেষ হয়েছে, নাকি আরও একটা ভিডিও জিতে গেল? সত্যি বলো, এই ট্যাবটা কীভাবে সাহায্য করছে? নাহলে একটা লম্বা শ্বাস নাও, বন্ধ করো, আর কাজে ফিরে যাও!",
    "দাঁড়াও, এক সেকেন্ড ভাবো। তুমি নিজেই প্রতিজ্ঞা করেছিলে যে আগে কাজটা শেষ করবে, মনে আছে? তাহলে এখন পরিষ্কার করে বলো, এখানে কী চলছে? জরুরি হলে বোঝাও, নাহলে ট্যাবটা বন্ধ করে মন দাও।",
  ],
  "gu-IN": [
    "અરે, હું ત્રણ કલાક પછીથી બોલું છું. એક સીધો સવાલ... જે કામ કરવાનું નક્કી કર્યું હતું, એ ખરેખર પૂરું થયું, કે પછી ફરી એક વિડિયો જીતી ગયો? સાચું કહે, આ ટેબ કેવી રીતે મદદ કરે છે? નહીં તો ઊંડો શ્વાસ લે, બંધ કર, અને આગળ વધ!",
    "ઊભો રહે, એક સેકન્ડ વિચાર. તેં પોતાને વચન આપ્યું હતું કે પહેલા કામ પૂરું કરીશ, યાદ છે? તો હવે સ્પષ્ટ કહે, અહીં શું ચાલી રહ્યું છે? જરૂરી હોય તો સમજાવ, નહીં તો ટેબ બંધ કરીને કામ પર પાછો ફર.",
  ],
  "kn-IN": [
    "ಹೇಯ್, ನಾನು ಮೂರು ಗಂಟೆ ಮುಂದಿನಿಂದ ಮಾತಾಡ್ತಿದೀನಿ. ಒಂದು ನೇರ ಪ್ರಶ್ನೆ... ನೀನು ಅಂದುಕೊಂಡ ಕೆಲಸ ನಿಜವಾಗ್ಲೂ ಮುಗಿದಿದೆಯಾ, ಅಥವಾ ಮತ್ತೆ ಒಂದು ವಿಡಿಯೋ ಗೆಲ್ತಾ? ನಿಜ ಹೇಳು, ಈ ಟ್ಯಾಬ್ ಹೇಗೆ ಸಹಾಯ ಮಾಡ್ತಿದೆ? ಇಲ್ಲ ಅಂದ್ರೆ ದೀರ್ಘ ಉಸಿರು ತಗೋ, ಮುಚ್ಚು, ಮತ್ತು ಮುಂದೆ ಸಾಗು!",
    "ಇರು, ಒಂದು ಸೆಕೆಂಡ್ ಯೋಚಿಸು. ಮೊದಲು ಕೆಲಸ ಮುಗಿಸ್ತೀನಿ ಅಂತ ನೀನೇ ಮಾತು ಕೊಟ್ಟಿದ್ದೆ, ನೆನಪಿದೆಯಾ? ಈಗ ಸ್ಪಷ್ಟವಾಗಿ ಹೇಳು, ಇಲ್ಲಿ ಏನು ನಡೀತಿದೆ? ಅಗತ್ಯವಿದ್ದರೆ ವಿವರಿಸು, ಇಲ್ಲದಿದ್ದರೆ ಟ್ಯಾಬ್ ಮುಚ್ಚಿ ಕೆಲಸಕ್ಕೆ ವಾಪಸ್ ಬಾ.",
  ],
  "ml-IN": [
    "ഹേയ്, ഞാൻ മൂന്ന് മണിക്കൂർ മുന്നിൽ നിന്ന് സംസാരിക്കുകയാണ്. ഒരു നേരെയുള്ള ചോദ്യം... ചെയ്യാമെന്ന് ഉറപ്പിച്ച ജോലി ശരിക്കും കഴിഞ്ഞോ, അതോ വീണ്ടും ഒരു വീഡിയോ ജയിച്ചോ? സത്യം പറയൂ, ഈ ടാബ് എങ്ങനെയാണ് സഹായിക്കുന്നത്? അല്ലെങ്കിൽ ദീർഘമായി ശ്വാസമെടുത്ത് ഇത് അടച്ച് മുന്നോട്ട് പോകൂ!",
    "നിൽക്കൂ, ഒരു സെക്കൻഡ് ചിന്തിക്കൂ. ആദ്യം ജോലി തീർക്കാമെന്ന് നീ തന്നെയല്ലേ വാക്ക് തന്നത്, ഓർമ്മയുണ്ടോ? ഇപ്പോൾ വ്യക്തമായി പറയൂ, ഇവിടെ എന്താണ് നടക്കുന്നത്? ആവശ്യമുണ്ടെങ്കിൽ വിശദീകരിക്കൂ, ഇല്ലെങ്കിൽ ടാബ് അടച്ച് ജോലിയിലേക്ക് തിരിച്ചു വരൂ.",
  ],
  "mr-IN": [
    "अरे, मी तीन तासांनंतर बोलतोय. एक थेट प्रश्न... ठरवलेलं काम खरंच पूर्ण झालं का, की पुन्हा एक व्हिडिओ जिंकला? खरं सांग, हा टॅब कशी मदत करतोय? नाहीतर एक दीर्घ श्वास घे, बंद कर, आणि पुढे चल!",
    "थांब, एक सेकंद विचार कर. तू स्वतःलाच वचन दिलं होतंस की आधी काम पूर्ण करशील, आठवतंय का? मग आता स्पष्ट सांग, इथे नेमकं काय सुरू आहे? गरजेचं असेल तर समजावून सांग, नाहीतर टॅब बंद करून कामावर परत ये.",
  ],
  "od-IN": [
    "ଆରେ, ମୁଁ ତିନି ଘଣ୍ଟା ପରେ କହୁଛି। ଗୋଟେ ସିଧା ପ୍ରଶ୍ନ... ଯେଉଁ କାମ କରିବାକୁ ଠିକ୍ କରିଥିଲ, ସେଇଟା ସତରେ ସରିଲା କି, ନା ଆଉ ଗୋଟେ ଭିଡିଓ ଜିତିଗଲା? ସତ କହ, ଏହି ଟ୍ୟାବ୍ କେମିତି ସାହାଯ୍ୟ କରୁଛି? ନହେଲେ ଗଭୀର ନିଶ୍ୱାସ ନିଅ, ବନ୍ଦ କର, ଆଉ ଆଗକୁ ବଢ଼!",
    "ଟିକେ ରୁହ, ଗୋଟେ ସେକେଣ୍ଡ ଭାବ। ଆଗେ କାମ ସାରିବ ବୋଲି ତୁମେ ନିଜକୁ କଥା ଦେଇଥିଲ, ମନେ ଅଛି? ଏବେ ସଫା ସଫା କହ, ଏଠି କ'ଣ ଚାଲିଛି? ଜରୁରୀ ହେଲେ ବୁଝାଅ, ନହେଲେ ଟ୍ୟାବ୍ ବନ୍ଦ କରି କାମକୁ ଫେରିଆସ।",
  ],
  "pa-IN": [
    "ਓਏ, ਮੈਂ ਤਿੰਨ ਘੰਟੇ ਅੱਗੇ ਤੋਂ ਬੋਲ ਰਿਹਾ ਹਾਂ। ਇੱਕ ਸਿੱਧਾ ਸਵਾਲ... ਜਿਹੜਾ ਕੰਮ ਕਰਨ ਦਾ ਫੈਸਲਾ ਕੀਤਾ ਸੀ, ਉਹ ਸੱਚੀਂ ਪੂਰਾ ਹੋਇਆ, ਜਾਂ ਫੇਰ ਇੱਕ ਹੋਰ ਵੀਡੀਓ ਜਿੱਤ ਗਈ? ਸੱਚ ਦੱਸ, ਇਹ ਟੈਬ ਕਿਵੇਂ ਮਦਦ ਕਰ ਰਿਹਾ ਹੈ? ਨਹੀਂ ਤਾਂ ਡੂੰਘਾ ਸਾਹ ਲੈ, ਬੰਦ ਕਰ, ਤੇ ਅੱਗੇ ਵਧ!",
    "ਰੁਕ, ਇੱਕ ਸੈਕੰਡ ਸੋਚ। ਤੂੰ ਆਪਣੇ ਆਪ ਨਾਲ ਵਾਅਦਾ ਕੀਤਾ ਸੀ ਕਿ ਪਹਿਲਾਂ ਕੰਮ ਮੁਕਾਏਂਗਾ, ਯਾਦ ਹੈ? ਹੁਣ ਸਾਫ਼ ਦੱਸ, ਇੱਥੇ ਕੀ ਚੱਲ ਰਿਹਾ ਹੈ? ਜ਼ਰੂਰੀ ਹੈ ਤਾਂ ਸਮਝਾ, ਨਹੀਂ ਤਾਂ ਟੈਬ ਬੰਦ ਕਰਕੇ ਕੰਮ 'ਤੇ ਵਾਪਸ ਆ।",
  ],
  "ta-IN": [
    "ஹேய், நான் மூணு மணி நேரம் கழிச்சு பேசுறேன். ஒரு நேரடியான கேள்வி... நீ திட்டமிட்ட வேலை நிஜமாவே முடிஞ்சுதா, இல்ல மறுபடியும் ஒரு வீடியோ ஜெயிச்சுடுச்சா? உண்மையா சொல்லு, இந்த டேப் எப்படி உதவுது? இல்லனா ஆழமா மூச்சு எடுத்து, இதை மூடிட்டு, முன்னேறிப் போ!",
    "இரு, ஒரு செகண்ட் யோசி. முதல்ல வேலையை முடிக்கிறேன்னு நீயே வாக்கு கொடுத்தியே, ஞாபகம் இருக்கா? இப்ப தெளிவா சொல்லு, இங்க என்ன நடக்குது? அவசியம்னா விளக்கு, இல்லனா டேபை மூடிட்டு வேலைக்கு திரும்பி வா.",
  ],
  "te-IN": [
    "హేయ్, నేను మూడు గంటల ముందు నుంచి మాట్లాడుతున్నా. ఒక సూటి ప్రశ్న... నువ్వు అనుకున్న పని నిజంగా అయిపోయిందా, లేక మళ్ళీ ఇంకో వీడియో గెలిచిందా? నిజం చెప్పు, ఈ ట్యాబ్ ఎలా సహాయపడుతోంది? లేదంటే లోతుగా ఊపిరి తీసుకుని, మూసేసి, ముందుకు సాగు!",
    "ఆగు, ఒక సెకండ్ ఆలోచించు. ముందు పని పూర్తి చేస్తానని నీకు నువ్వే మాట ఇచ్చుకున్నావు, గుర్తుందా? ఇప్పుడు స్పష్టంగా చెప్పు, ఇక్కడ ఏం జరుగుతోంది? అవసరమైతే వివరించు, లేదంటే ట్యాబ్ మూసేసి పనిలోకి తిరిగి రా.",
  ],
};

async function acquireStudioMicStream(): Promise<MediaStream> {
  try {
    return await navigator.mediaDevices.getUserMedia({
      audio: {
        channelCount: 1,
        sampleRate: CONFIG.setupWavSampleRate,
        echoCancellation: false,
        noiseSuppression: false,
        autoGainControl: false,
      },
    });
  } catch {
    // Fallback for browsers/devices that reject raw audio constraints.
    return await navigator.mediaDevices.getUserMedia({ audio: true });
  }
}

function splitDisplayWords(text: string): string[] {
  return text.split(/\s+/).filter(Boolean);
}

type TrackingMode = "speech" | "vad";

export function SetupApp() {
  const [authStatus, setAuthStatus] = useState<"checking" | "signedOut" | "signedIn">("checking");

  useEffect(() => {
    let cancelled = false;
    const syncAuth = async () => {
      const auth = await getAuth().catch(() => null);
      if (!cancelled) {
        setAuthStatus(auth ? "signedIn" : "signedOut");
      }
    };
    void syncAuth();

    const onChanged = (
      changes: Record<string, chrome.storage.StorageChange>,
      areaName: string
    ) => {
      if (areaName !== "local" || !("auth" in changes)) return;
      setAuthStatus(changes.auth?.newValue ? "signedIn" : "signedOut");
    };
    chrome.storage.onChanged.addListener(onChanged);
    return () => {
      cancelled = true;
      chrome.storage.onChanged.removeListener(onChanged);
    };
  }, []);

  if (authStatus === "checking") {
    return (
      <main className="auth-shell auth-shell-loading">
        <span className="brand-mark" style={{ width: 52, height: 52 }}>
          <EchoMark size={52} />
        </span>
      </main>
    );
  }

  if (authStatus === "signedOut") {
    return (
      <AuthApp
        defaultMode="signup"
        onAuthenticated={() => setAuthStatus("signedIn")}
      />
    );
  }

  return <SetupAppInner />;
}

function SetupAppInner() {
  const [voiceMode, setVoiceMode] = useState<VoiceSource>("clone");
  const [existingProfile, setExistingProfile] = useState<Profile>({});
  const [defaultVoices, setDefaultVoices] = useState<BulbulVoiceOption[]>(FALLBACK_BULBUL_VOICES);
  const [selectedSpeaker, setSelectedSpeaker] = useState<string>("shubh");
  const [previewingSpeaker, setPreviewingSpeaker] = useState<string | null>(null);
  const [loadingPreviewSpeaker, setLoadingPreviewSpeaker] = useState<string | null>(null);
  const [language, setLanguage] = useState<LanguageCode>("en-IN");
  const [passageIdx, setPassageIdx] = useState(0);
  const [keepRawTone, setKeepRawTone] = useState(false);
  const [consent, setConsent] = useState(false);
  const [micReady, setMicReady] = useState(false);
  const [recording, setRecording] = useState(false);
  const [completed, setCompleted] = useState(false);
  const [recordSec, setRecordSec] = useState(0);
  const [level, setLevel] = useState(0);
  const [wordIndex, setWordIndex] = useState(0);
  const [trackingMode, setTrackingMode] = useState<TrackingMode>("speech");
  const [recordedBlob, setRecordedBlob] = useState<Blob | null>(null);
  const [conditionedWav, setConditionedWav] = useState<Blob | null>(null);
  const [conditioningFailed, setConditioningFailed] = useState(false);
  const [audioStats, setAudioStats] = useState<VoiceAudioStats | null>(null);
  const [previewUrl, setPreviewUrl] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);
  const [saved, setSaved] = useState(false);
  const [finishing, setFinishing] = useState(false);
  const [previewPlaying, setPreviewPlaying] = useState(false);
  const [privacyOpen, setPrivacyOpen] = useState(false);
  const [closeHint, setCloseHint] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [serverStatus, setServerStatus] = useState<"checking" | "ok" | "offline" | "unconfigured">("checking");

  const activePassages = PASSAGES[language] ?? PASSAGES["en-IN"];
  const activePassage = activePassages[passageIdx % activePassages.length] ?? activePassages[0]!;
  const displayWords = useMemo(() => splitDisplayWords(activePassage), [activePassage]);
  // Map each display word to its normalized token index so punctuation/em-dashes stay clean visually.
  const wordMeta = useMemo(() => {
    const tokens: string[] = [];
    const wordEndTokenIndex: number[] = [];
    for (const w of displayWords) {
      const parts = w.split(/[—–-]+/).map(normalizeToken).filter(Boolean);
      for (const p of parts) tokens.push(p);
      wordEndTokenIndex.push(tokens.length);
    }
    return { tokens, wordEndTokenIndex };
  }, [displayWords]);

  const streamRef = useRef<MediaStream | null>(null);
  const recorderRef = useRef<MediaRecorder | null>(null);
  const chunksRef = useRef<Blob[]>([]);
  const timerRef = useRef<number | null>(null);
  const tailTimerRef = useRef<number | null>(null);
  const rafRef = useRef<number | null>(null);
  const audioCtxRef = useRef<AudioContext | null>(null);
  const recognitionRef = useRef<SpeechRecognitionLike | null>(null);
  const discardNextStopRef = useRef(false);
  const finishingRef = useRef(false);
  const isRecordingRef = useRef(false);
  const tokenCursorRef = useRef(0);
  const finalizedCursorRef = useRef(0);
  const finalizedResultCountRef = useRef(0);
  const vadModeRef = useRef(false);
  const vadProgressRef = useRef(0);
  const lastVadTickRef = useRef(0);
  const wordMetaRef = useRef(wordMeta);
  const languageRef = useRef(language);
  const previewUrlRef = useRef<string | null>(null);
  const takeIdRef = useRef(0);
  const mountedRef = useRef(true);
  const micRequestingRef = useRef(false);
  const previewReqIdRef = useRef(0);
  const closeTimerRef = useRef<number | null>(null);
  const autoCloseTimerRef = useRef<number | null>(null);
  const autoCloseReqIdRef = useRef(0);
  const voiceRadioRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const bulbulAudioRef = useRef<HTMLAudioElement | null>(null);
  const bulbulPreviewCacheRef = useRef<Map<string, { text: string; audioB64: string }>>(new Map());
  const bulbulUrlRef = useRef<string | null>(null);
  const serverStatusRef = useRef(serverStatus);

  wordMetaRef.current = wordMeta;
  languageRef.current = language;
  serverStatusRef.current = serverStatus;

  async function refreshServerStatus() {
    const health = await checkHealth();
    if (!health.ok) {
      setServerStatus("offline");
      return;
    }
    if (!health.sarvamConfigured) {
      setServerStatus("unconfigured");
      return;
    }
    setServerStatus("ok");
    void fetchDefaultVoicesApi()
      .then((res) => {
        if (!mountedRef.current) return;
        if (Array.isArray(res.voices) && res.voices.length > 0) {
          const nextVoices = res.voices;
          setDefaultVoices(nextVoices);
          setSelectedSpeaker((cur) => {
            if (nextVoices.some((v) => v.id === cur)) return cur;
            return nextVoices.find((v) => v.default)?.id ?? nextVoices[0]!.id;
          });
        }
      })
      .catch(() => {
        // Keep static fallback list if defaults endpoint fails.
      });
  }

  useEffect(() => {
    mountedRef.current = true;
    void (async () => {
      const profile = await getProfile();
      if (!mountedRef.current) return;
      setExistingProfile(profile);
      if (isLanguageCode(profile.language)) setLanguage(profile.language);
      const active = resolveVoice(profile);
      if (active?.source === "bulbul") {
        setVoiceMode("bulbul");
        setSelectedSpeaker(active.speaker);
        setSaved(true);
      } else if (active?.source === "clone") {
        setVoiceMode("clone");
        setSaved(true);
      }
      if (profile.speaker) {
        setSelectedSpeaker(profile.speaker);
      }

      await refreshServerStatus();
    })();

    const onFocus = () => {
      if (serverStatusRef.current !== "ok") {
        void refreshServerStatus();
      }
    };
    window.addEventListener("focus", onFocus);

    return () => {
      mountedRef.current = false;
      takeIdRef.current += 1;
      previewReqIdRef.current += 1;
      cancelAutoClose();
      if (closeTimerRef.current !== null) {
        window.clearTimeout(closeTimerRef.current);
        closeTimerRef.current = null;
      }
      window.removeEventListener("focus", onFocus);
      stopAllTracking();
      detachAndStopRecorder();
      stopStream();
      stopBulbulPreview();
      if (previewUrlRef.current) {
        URL.revokeObjectURL(previewUrlRef.current);
        previewUrlRef.current = null;
      }
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  function tokenCursorToWordIndex(cursor: number): number {
    const ends = wordMetaRef.current.wordEndTokenIndex;
    for (let i = 0; i < ends.length; i++) {
      if ((ends[i] ?? 0) > cursor) return i;
    }
    return ends.length;
  }

  function stopRecognition() {
    const rec = recognitionRef.current;
    recognitionRef.current = null;
    if (rec) {
      rec.onresult = null;
      rec.onerror = null;
      rec.onend = null;
      try {
        rec.abort();
      } catch {
        // Ignore if already stopped
      }
    }
  }

  function stopMeter() {
    if (rafRef.current !== null) {
      cancelAnimationFrame(rafRef.current);
      rafRef.current = null;
    }
    if (audioCtxRef.current) {
      void audioCtxRef.current.close().catch(() => { });
      audioCtxRef.current = null;
    }
    setLevel(0);
  }

  function stopTimers() {
    if (timerRef.current !== null) {
      window.clearInterval(timerRef.current);
      timerRef.current = null;
    }
    if (tailTimerRef.current !== null) {
      window.clearTimeout(tailTimerRef.current);
      tailTimerRef.current = null;
    }
  }

  function stopAllTracking() {
    stopTimers();
    stopRecognition();
    stopMeter();
    isRecordingRef.current = false;
  }

  function detachAndStopRecorder() {
    const rec = recorderRef.current;
    recorderRef.current = null;
    if (rec) {
      rec.ondataavailable = null;
      rec.onstop = null;
      rec.onerror = null;
      if (rec.state !== "inactive") {
        try {
          rec.stop();
        } catch {
          // Ignore if already stopped
        }
      }
    }
    chunksRef.current = [];
  }

  function replacePreviewUrl(nextUrl: string | null) {
    if (previewUrlRef.current && previewUrlRef.current !== nextUrl) {
      URL.revokeObjectURL(previewUrlRef.current);
    }
    previewUrlRef.current = nextUrl;
    setPreviewUrl(nextUrl);
  }

  function stopStream() {
    if (streamRef.current) {
      for (const track of streamRef.current.getTracks()) {
        track.onended = null;
        track.stop();
      }
      streamRef.current = null;
    }
    setMicReady(false);
  }

  function attachStream(stream: MediaStream) {
    const prev = streamRef.current;
    if (prev && prev !== stream) {
      for (const track of prev.getTracks()) {
        track.onended = null;
        track.stop();
      }
    }
    streamRef.current = stream;
    for (const track of stream.getAudioTracks()) {
      track.onended = () => {
        if (streamRef.current !== stream) return;
        streamRef.current = null;
        stopMeter();
        setMicReady(false);
        if (isRecordingRef.current) {
          discardRecording(
            "Microphone was disconnected or revoked during recording. Reconnect it and try again."
          );
        }
      };
    }
  }

  function cancelAutoClose() {
    autoCloseReqIdRef.current += 1;
    if (autoCloseTimerRef.current !== null) {
      window.clearTimeout(autoCloseTimerRef.current);
      autoCloseTimerRef.current = null;
    }
  }

  function tryCloseTab() {
    cancelAutoClose();
    setCloseHint(null);
    if (closeTimerRef.current !== null) {
      window.clearTimeout(closeTimerRef.current);
      closeTimerRef.current = null;
    }
    const fallbackClose = () => {
      try {
        window.close();
      } catch {
        // Ignore if browser blocks programmatic close.
      }
    };
    if (typeof chrome !== "undefined" && chrome.tabs?.getCurrent && chrome.tabs?.remove) {
      chrome.tabs.getCurrent((tab) => {
        if (chrome.runtime?.lastError || tab?.id === undefined) {
          fallbackClose();
          return;
        }
        void chrome.tabs.remove(tab.id).catch(fallbackClose);
      });
    } else {
      fallbackClose();
    }
    closeTimerRef.current = window.setTimeout(() => {
      closeTimerRef.current = null;
      if (mountedRef.current && !window.closed) {
        setCloseHint("You can close this tab now and open the Echo popup from the toolbar.");
      }
    }, 350);
  }

  function scheduleAutoClose(waitFor?: Promise<unknown>) {
    cancelAutoClose();
    const reqId = autoCloseReqIdRef.current;
    const minPause = new Promise<void>((resolve) => {
      autoCloseTimerRef.current = window.setTimeout(() => {
        autoCloseTimerRef.current = null;
        resolve();
      }, CONFIG.setupAutoCloseMs);
    });
    if (!waitFor) {
      void minPause.then(() => {
        if (mountedRef.current && reqId === autoCloseReqIdRef.current) {
          tryCloseTab();
        }
      });
      return;
    }
    const maxWait = new Promise<void>((resolve) => {
      window.setTimeout(resolve, Math.max(CONFIG.setupAutoCloseMs, 2000));
    });
    void Promise.all([minPause, Promise.race([waitFor, maxWait])]).then(() => {
      if (mountedRef.current && reqId === autoCloseReqIdRef.current) {
        tryCloseTab();
      }
    });
  }

  function stopBulbulPreview() {
    previewReqIdRef.current += 1;
    if (bulbulAudioRef.current) {
      bulbulAudioRef.current.onended = null;
      bulbulAudioRef.current.onerror = null;
      bulbulAudioRef.current.pause();
      bulbulAudioRef.current = null;
    }
    if (bulbulUrlRef.current) {
      URL.revokeObjectURL(bulbulUrlRef.current);
      bulbulUrlRef.current = null;
    }
    setPreviewingSpeaker(null);
    setLoadingPreviewSpeaker(null);
  }

  function switchVoiceMode(next: VoiceSource) {
    if (next === voiceMode || recording || saving) return;
    takeIdRef.current += 1;
    previewReqIdRef.current += 1;
    cancelAutoClose();
    setError(null);
    setCloseHint(null);
    stopBulbulPreview();
    if (next === "bulbul") {
      stopAllTracking();
      stopStream();
      setPreviewPlaying(false);
    }
    setVoiceMode(next);
  }

  async function previewBulbulVoice(speaker: string) {
    setError(null);
    if (previewingSpeaker === speaker) {
      stopBulbulPreview();
      return;
    }

    stopBulbulPreview();
    const reqId = previewReqIdRef.current;
    setSelectedSpeaker(speaker);

    const cacheKey = `${speaker}:${language}`;
    let data = bulbulPreviewCacheRef.current.get(cacheKey);

    if (!data) {
      setLoadingPreviewSpeaker(speaker);
      try {
        data = await previewDefaultVoiceApi({ speaker, language });
        bulbulPreviewCacheRef.current.set(cacheKey, data);
      } catch (err) {
        if (!mountedRef.current || reqId !== previewReqIdRef.current) return;
        setError(
          err instanceof Error
            ? err.message
            : "Could not preview this Bulbul voice. Make sure the server is running."
        );
        return;
      } finally {
        if (mountedRef.current && reqId === previewReqIdRef.current) {
          setLoadingPreviewSpeaker((cur) => (cur === speaker ? null : cur));
        }
      }
    }

    if (!mountedRef.current || reqId !== previewReqIdRef.current) {
      return;
    }

    if (!data.audioB64) {
      setError("Preview returned no audio.");
      return;
    }

    let url: string;
    try {
      url = base64ToBlobUrl(data.audioB64, "audio/wav");
    } catch {
      setError("Voice preview returned malformed audio. Please try another voice.");
      return;
    }

    if (!mountedRef.current || reqId !== previewReqIdRef.current) {
      URL.revokeObjectURL(url);
      return;
    }

    bulbulUrlRef.current = url;
    const audio = new Audio(url);
    bulbulAudioRef.current = audio;
    setPreviewingSpeaker(speaker);
    audio.onended = () => {
      if (reqId !== previewReqIdRef.current) return;
      stopBulbulPreview();
    };
    audio.onerror = () => {
      if (reqId !== previewReqIdRef.current) return;
      stopBulbulPreview();
      if (mountedRef.current) {
        setError("Could not play voice preview.");
      }
    };
    void audio.play().catch((err) => {
      if (reqId !== previewReqIdRef.current) return;
      stopBulbulPreview();
      if (!mountedRef.current) return;
      const msg = err instanceof Error && err.message ? err.message : "";
      setError(
        msg
          ? `Could not play voice preview: ${msg}`
          : "Could not play voice preview. Check browser audio permissions and try again."
      );
    });
  }

  async function handleSaveDefaultVoice() {
    const voice =
      defaultVoices.find((v) => v.id === selectedSpeaker) ?? defaultVoices[0];
    if (!voice) return;

    setError(null);
    setSaving(true);
    try {
      const nextProfile: Profile = {
        ...existingProfile,
        voiceSource: "bulbul",
        speaker: voice.id,
        speakerName: voice.name,
        language,
      };
      await saveProfile(nextProfile);
      setExistingProfile(nextProfile);
      setSaved(true);
      void chrome.runtime
        .sendMessage({ type: "VOICE_UPDATED" } satisfies RuntimeMessage)
        .catch(() => {});
      stopBulbulPreview();
      scheduleAutoClose();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Could not save default voice.");
    } finally {
      setSaving(false);
    }
  }

  function finishReadingComplete() {
    if (finishingRef.current || !isRecordingRef.current) return;
    finishingRef.current = true;
    setFinishing(true);
    const totalWords = wordMetaRef.current.wordEndTokenIndex.length;
    setWordIndex(totalWords);
    stopRecognition();

    // Wait briefly so the final word isn't clipped before stopping the recorder.
    tailTimerRef.current = window.setTimeout(() => {
      stopTimers();
      isRecordingRef.current = false;
      discardNextStopRef.current = false;
      if (recorderRef.current && recorderRef.current.state !== "inactive") {
        recorderRef.current.stop();
      }
      setFinishing(false);
      setRecording(false);
      setCompleted(true);
    }, CONFIG.setupFinishTailMs);
  }

  function discardRecording(reason: string) {
    takeIdRef.current += 1;
    discardNextStopRef.current = true;
    finishingRef.current = false;
    setFinishing(false);
    setPreviewPlaying(false);
    stopTimers();
    stopRecognition();
    isRecordingRef.current = false;

    detachAndStopRecorder();
    replacePreviewUrl(null);
    setRecordedBlob(null);
    setConditionedWav(null);
    setConditioningFailed(false);
    setAudioStats(null);
    setRecording(false);
    setCompleted(false);
    setWordIndex(0);
    setRecordSec(0);
    tokenCursorRef.current = 0;
    finalizedCursorRef.current = 0;
    finalizedResultCountRef.current = 0;
    vadProgressRef.current = 0;
    setError(reason);
  }

  function startMeter(stream: MediaStream) {
    stopMeter();
    const ctx = new AudioContext();
    audioCtxRef.current = ctx;
    if (ctx.state === "suspended") {
      void ctx.resume().catch(() => { });
    }
    const source = ctx.createMediaStreamSource(stream);
    const analyser = ctx.createAnalyser();
    analyser.fftSize = 256;
    source.connect(analyser);
    const data = new Uint8Array(analyser.frequencyBinCount);
    lastVadTickRef.current = performance.now();

    const tick = (nowPerf: number) => {
      analyser.getByteTimeDomainData(data);
      let sum = 0;
      for (let i = 0; i < data.length; i++) {
        const v = ((data[i] ?? 128) - 128) / 128;
        sum += v * v;
      }
      const rms = Math.sqrt(sum / data.length);
      const pct = Math.min(100, Math.round(rms * 320));
      setLevel(pct);

      // Voice-activity fallback follower (only advances while the user is actually speaking)
      const dtSec = Math.min(0.1, (nowPerf - lastVadTickRef.current) / 1000);
      lastVadTickRef.current = nowPerf;
      if (isRecordingRef.current && !finishingRef.current && vadModeRef.current && rms > 0.025) {
        const totalTokens = wordMetaRef.current.tokens.length;
        // ~2.6 words/sec calm reading pace
        vadProgressRef.current += dtSec * 2.6;
        const nextCursor = Math.min(totalTokens, Math.floor(vadProgressRef.current));
        if (nextCursor > tokenCursorRef.current) {
          tokenCursorRef.current = nextCursor;
          setWordIndex(tokenCursorToWordIndex(nextCursor));
          if (nextCursor >= totalTokens) {
            finishReadingComplete();
          }
        }
      }

      rafRef.current = requestAnimationFrame(tick);
    };
    rafRef.current = requestAnimationFrame(tick);
  }

  function startSpeechFollower() {
    stopRecognition();
    const Ctor = getSpeechRecognitionCtor();
    if (!Ctor) {
      vadModeRef.current = true;
      setTrackingMode("vad");
      return;
    }

    try {
      const rec = new Ctor();
      rec.lang = toSpeechLanguageCode(languageRef.current);
      rec.continuous = true;
      rec.interimResults = true;
      rec.maxAlternatives = 1;
      finalizedCursorRef.current = tokenCursorRef.current;
      finalizedResultCountRef.current = 0;
      vadModeRef.current = false;
      setTrackingMode("speech");

      rec.onresult = (ev) => {
        if (!isRecordingRef.current || finishingRef.current) return;
        const expected = wordMetaRef.current.tokens;

        // 1. Commit newly finalized results once (avoids double-matching repeated words)
        for (let i = finalizedResultCountRef.current; i < ev.results.length; i++) {
          const res = ev.results[i];
          if (!res || !res.isFinal) break;
          const tokens = tokenizeText(res[0]?.transcript ?? "");
          finalizedCursorRef.current = advanceReadingCursor(
            expected,
            tokens,
            finalizedCursorRef.current
          );
          finalizedResultCountRef.current = i + 1;
        }

        // 2. Match current interim tail starting from finalizedCursor (no double-scanning)
        let interimText = "";
        for (let i = finalizedResultCountRef.current; i < ev.results.length; i++) {
          interimText += ` ${ev.results[i]?.[0]?.transcript ?? ""}`;
        }
        const interimTokens = tokenizeText(interimText);
        const liveCursor = advanceReadingCursor(
          expected,
          interimTokens,
          finalizedCursorRef.current
        );

        const nextCursor = Math.max(tokenCursorRef.current, finalizedCursorRef.current, liveCursor);
        if (nextCursor > tokenCursorRef.current) {
          tokenCursorRef.current = nextCursor;
          setWordIndex(tokenCursorToWordIndex(nextCursor));
          if (nextCursor >= expected.length) {
            finishReadingComplete();
          }
        }
      };

      rec.onerror = (ev) => {
        // If SpeechRecognition fails (e.g. network/service unavailable), seamlessly switch to mic-activity follower.
        if (ev.error === "network" || ev.error === "service-not-allowed" || ev.error === "language-not-supported") {
          vadModeRef.current = true;
          vadProgressRef.current = tokenCursorRef.current;
          setTrackingMode("vad");
          stopRecognition();
        }
      };

      rec.onend = () => {
        // Chrome can end continuous recognition mid-utterance — restart smoothly while still recording.
        if (isRecordingRef.current && !finishingRef.current && !vadModeRef.current && recognitionRef.current === rec) {
          try {
            finalizedCursorRef.current = tokenCursorRef.current;
            finalizedResultCountRef.current = 0;
            rec.start();
          } catch {
            vadModeRef.current = true;
            vadProgressRef.current = tokenCursorRef.current;
            setTrackingMode("vad");
          }
        }
      };

      recognitionRef.current = rec;
      rec.start();
    } catch {
      vadModeRef.current = true;
      setTrackingMode("vad");
    }
  }

  async function requestMic() {
    if (micRequestingRef.current) return;
    micRequestingRef.current = true;
    setError(null);
    try {
      const stream = await acquireStudioMicStream();
      if (!mountedRef.current) {
        for (const track of stream.getTracks()) track.stop();
        return;
      }
      attachStream(stream);
      setMicReady(true);
      startMeter(stream);
    } catch {
      if (mountedRef.current) {
        setError("Microphone permission was denied. Allow mic access in Chrome to record your voice.");
      }
    } finally {
      micRequestingRef.current = false;
    }
  }

  async function startRecording() {
    if (isRecordingRef.current) return;
    setError(null);
    if (!consent) {
      setError("Tick the consent box before recording your voice.");
      return;
    }

    let stream = streamRef.current;
    const hasLiveTrack = Boolean(
      stream && stream.active && stream.getAudioTracks().some((t) => t.readyState === "live")
    );
    if (!stream || !hasLiveTrack) {
      if (micRequestingRef.current) return;
      micRequestingRef.current = true;
      try {
        stream = await acquireStudioMicStream();
        if (!mountedRef.current) {
          for (const track of stream.getTracks()) track.stop();
          return;
        }
        attachStream(stream);
        setMicReady(true);
        startMeter(stream);
      } catch {
        if (mountedRef.current) {
          setError("Microphone access is required to record your voice sample.");
        }
        return;
      } finally {
        micRequestingRef.current = false;
      }
    } else if (!audioCtxRef.current) {
      startMeter(stream);
    }

    if (isRecordingRef.current) return;

    takeIdRef.current += 1;
    const takeId = takeIdRef.current;
    detachAndStopRecorder();
    replacePreviewUrl(null);
    setRecordedBlob(null);
    setConditionedWav(null);
    setConditioningFailed(false);
    setAudioStats(null);
    setPreviewPlaying(false);
    setFinishing(false);
    setSaved(false);
    cancelAutoClose();
    setCloseHint(null);
    setCompleted(false);
    setWordIndex(0);
    setRecordSec(0);
    tokenCursorRef.current = 0;
    finalizedCursorRef.current = 0;
    finalizedResultCountRef.current = 0;
    vadProgressRef.current = 0;
    discardNextStopRef.current = false;
    finishingRef.current = false;
    chunksRef.current = [];

    const mimeType = MediaRecorder.isTypeSupported("audio/webm;codecs=opus")
      ? "audio/webm;codecs=opus"
      : undefined;
    let recorder: MediaRecorder;
    try {
      recorder = new MediaRecorder(stream, {
        ...(mimeType ? { mimeType } : {}),
        audioBitsPerSecond: 192_000,
      });
    } catch {
      isRecordingRef.current = false;
      setError("Could not initialize the audio recorder. Please try again or check your microphone.");
      return;
    }
    recorderRef.current = recorder;

    recorder.ondataavailable = (ev) => {
      if (ev.data.size > 0 && takeId === takeIdRef.current) {
        chunksRef.current.push(ev.data);
      }
    };
    recorder.onerror = () => {
      if (!mountedRef.current || takeId !== takeIdRef.current) return;
      discardRecording("Recording encountered an audio error. Please check your microphone and try again.");
    };
    recorder.onstop = () => {
      if (!mountedRef.current || discardNextStopRef.current || takeId !== takeIdRef.current) {
        if (takeId === takeIdRef.current) {
          chunksRef.current = [];
        }
        return;
      }
      const blob = new Blob(chunksRef.current, { type: recorder.mimeType || "audio/webm" });
      setRecordedBlob(blob);
      void prepareStudioVoiceWav(blob, CONFIG.setupWavSampleRate)
        .then(({ wavBlob, stats }) => {
          if (!mountedRef.current || takeId !== takeIdRef.current) {
            return;
          }
          const nextUrl = URL.createObjectURL(wavBlob);
          if (!mountedRef.current || takeId !== takeIdRef.current) {
            URL.revokeObjectURL(nextUrl);
            return;
          }
          setConditioningFailed(false);
          setConditionedWav(wavBlob);
          setAudioStats(stats);
          replacePreviewUrl(nextUrl);
        })
        .catch(() => {
          if (!mountedRef.current || takeId !== takeIdRef.current) {
            return;
          }
          // Fallback preview if offline conditioning fails
          const nextUrl = URL.createObjectURL(blob);
          if (!mountedRef.current || takeId !== takeIdRef.current) {
            URL.revokeObjectURL(nextUrl);
            return;
          }
          setConditionedWav(null);
          setAudioStats(null);
          setConditioningFailed(true);
          setError(
            "WAV conversion failed — playing the raw recording instead. Saving may fail if the audio cannot be converted; try re-recording."
          );
          replacePreviewUrl(nextUrl);
        });
    };

    try {
      isRecordingRef.current = true;
      recorder.start(200);
    } catch {
      discardRecording("Could not start recording. Please check your microphone and try again.");
      return;
    }
    setRecording(true);
    startSpeechFollower();

    const startedAt = Date.now();
    timerRef.current = window.setInterval(() => {
      const sec = (Date.now() - startedAt) / 1000;
      setRecordSec(sec);
      if (sec >= CONFIG.setupMaxSec && !finishingRef.current) {
        discardRecording(
          `Took too long (over ${CONFIG.setupMaxSec}s) — recording discarded. Read the whole passage steadily and try again.`
        );
      }
    }, 100);
  }

  function resetTakeState() {
    takeIdRef.current += 1;
    setWordIndex(0);
    setCompleted(false);
    setPreviewPlaying(false);
    setFinishing(false);
    setRecordSec(0);
    replacePreviewUrl(null);
    setRecordedBlob(null);
    setConditionedWav(null);
    setConditioningFailed(false);
    setAudioStats(null);
  }

  function shufflePassage() {
    if (recording || saving) return;
    const list = PASSAGES[language] ?? PASSAGES["en-IN"];
    setPassageIdx((i) => (i + 1) % list.length);
    resetTakeState();
  }

  function switchLanguage(next: LanguageCode) {
    if (recording || saving) return;
    previewReqIdRef.current += 1;
    cancelAutoClose();
    setCloseHint(null);
    stopBulbulPreview();
    setLanguage(next);
    setPassageIdx(0);
    resetTakeState();
  }

  async function handleSave() {
    if (!consent) {
      setError("Please confirm consent before saving your voice.");
      return;
    }
    if (!completed || !recordedBlob) {
      setError("Please finish reading the entire passage first.");
      return;
    }

    setError(null);
    setSaving(true);
    try {
      const saveTakeId = takeIdRef.current;
      let wavBlob = conditionedWav;
      let stats = audioStats;
      if (!wavBlob) {
        const prepared = await prepareStudioVoiceWav(recordedBlob, CONFIG.setupWavSampleRate);
        wavBlob = prepared.wavBlob;
        stats = prepared.stats;
        if (mountedRef.current && saveTakeId === takeIdRef.current) {
          setConditioningFailed(false);
          setConditionedWav(wavBlob);
          setAudioStats(stats);
        }
      }

      if (stats && stats.durationSec < 5.2) {
        setError(
          `Trimmed speech was too short (${stats.durationSec.toFixed(1)}s). Read the full passage naturally with pauses.`
        );
        return;
      }

      const oldVoiceId = existingProfile.voiceId;
      const result = await createVoiceApi({
        wavBlob,
        language,
        consent: true,
        removeBackgroundNoise: !keepRawTone,
      });

      const nextProfile: Profile = {
        ...existingProfile,
        voiceSource: "clone",
        voiceId: result.voiceId,
        consentAt: Date.now(),
        language,
      };
      await saveProfile(nextProfile);
      setExistingProfile(nextProfile);
      setSaved(true);
      void chrome.runtime
        .sendMessage({ type: "VOICE_UPDATED" } satisfies RuntimeMessage)
        .catch(() => {});
      setRecordedBlob(null);
      setPreviewPlaying(false);
      stopAllTracking();
      stopStream();

      // Best-effort cleanup of the previous clone so repeated re-records don't hit tier limits.
      const cleanup =
        oldVoiceId && oldVoiceId !== result.voiceId
          ? deleteVoiceApi(oldVoiceId).catch(() => { })
          : undefined;
      scheduleAutoClose(cleanup);
    } catch (err) {
      if (err instanceof ApiError && Array.isArray(err.failureReasons) && err.failureReasons.length > 0) {
        setError(`Voice check failed: ${err.failureReasons.join(", ")}`);
      } else {
        setError(err instanceof Error ? err.message : "Could not save your voice.");
      }
    } finally {
      setSaving(false);
    }
  }

  const totalWords = displayWords.length;
  const readPct = totalWords > 0 ? Math.min(100, Math.round((wordIndex / totalWords) * 100)) : 0;
  const timeWarning = recording && recordSec >= CONFIG.setupWarnSec;

  let orbState: SignalOrbPhase = "idle";
  let orbLevel: number | undefined;
  let orbColors: { color: string; highlight: string } = ECHO_ORB_COLORS.default;
  let orbIntensity = 1;
  let orbSensitivity = 1;
  let orbLabel = consent ? "Ready when you are" : "Confirm consent above";
  let orbTone: "idle" | "active" | "saved" | "warn" = "idle";
  const wordsLeft = Math.max(0, totalWords - wordIndex);

  const selectedBulbulVoice =
    defaultVoices.find((v) => v.id === selectedSpeaker) ?? defaultVoices[0];
  const activeSavedVoice = resolveVoice(existingProfile);
  const defaultVoiceAlreadySaved =
    activeSavedVoice?.source === "bulbul" &&
    activeSavedVoice.speaker === selectedSpeaker &&
    existingProfile.language === language;

  if (voiceMode === "bulbul") {
    if (saving) {
      orbState = "thinking";
      orbColors = ECHO_ORB_COLORS.thinking;
      orbLabel = "Saving voice…";
      orbTone = "active";
    } else if (loadingPreviewSpeaker) {
      orbState = "thinking";
      orbColors = ECHO_ORB_COLORS.thinking;
      const loadingName =
        defaultVoices.find((v) => v.id === loadingPreviewSpeaker)?.name ?? "voice";
      orbLabel = `Loading ${loadingName}…`;
      orbTone = "active";
    } else if (previewingSpeaker) {
      orbState = "speaking";
      orbColors = ECHO_ORB_COLORS.speaking;
      orbIntensity = 1.06;
      const playingName =
        defaultVoices.find((v) => v.id === previewingSpeaker)?.name ?? "voice";
      orbLabel = `Previewing ${playingName}`;
      orbTone = "active";
    } else {
      orbState = "idle";
      orbColors = defaultVoiceAlreadySaved ? ECHO_ORB_COLORS.accept : ECHO_ORB_COLORS.default;
      orbIntensity = defaultVoiceAlreadySaved ? 1.08 : 1;
      orbLabel = defaultVoiceAlreadySaved
        ? `${selectedBulbulVoice?.name ?? "Bulbul"} saved — ready to use`
        : `${selectedBulbulVoice?.name ?? "Bulbul"} selected · preview or save`;
      orbTone = defaultVoiceAlreadySaved ? "saved" : "idle";
    }
  } else if (saving) {
    orbState = "thinking";
    orbColors = ECHO_ORB_COLORS.thinking;
    orbLabel = "Cloning voice…";
    orbTone = "active";
  } else if (finishing) {
    orbState = "thinking";
    orbColors = ECHO_ORB_COLORS.thinking;
    orbLabel = "Wrapping up…";
    orbTone = "active";
  } else if (previewPlaying) {
    orbState = "speaking";
    orbColors = ECHO_ORB_COLORS.speaking;
    orbIntensity = 1.06;
    orbLabel = "Playing preview";
    orbTone = "active";
  } else if (recording) {
    orbState = "listening";
    orbLevel = Math.min(1, level / 100);
    orbColors = ECHO_ORB_COLORS.listening;
    orbIntensity = 1.05;
    orbSensitivity = 1.25;
    if (timeWarning) {
      orbLabel = `Finish line · ${Math.max(0, Math.ceil(CONFIG.setupMaxSec - recordSec))}s left`;
      orbTone = "warn";
    } else if (wordIndex === 0) {
      orbLabel = "Start reading";
      orbTone = "active";
    } else {
      orbLabel = `${wordsLeft} ${wordsLeft === 1 ? "word" : "words"} left`;
      orbTone = "active";
    }
  } else if (micReady && !completed) {
    orbState = "listening";
    orbLevel = Math.min(1, level / 100);
    orbColors = ECHO_ORB_COLORS.listening;
    orbIntensity = 1.02;
    orbSensitivity = 1.25;
    orbLabel = consent ? "Mic live — press Start" : "Check consent to start";
    orbTone = consent ? "active" : "idle";
  } else if (completed) {
    orbState = "idle";
    orbColors = saved ? ECHO_ORB_COLORS.accept : ECHO_ORB_COLORS.default;
    orbIntensity = 1.08;
    orbLabel = saved ? "Saved — ready to use" : "Preview, then save";
    orbTone = saved ? "saved" : "idle";
  }

  let topStatusText = saved ? "Voice ready" : "Voice setup";
  let topStatusTone: "idle" | "ready" | "active" | "warn" = saved ? "ready" : "idle";
  if (voiceMode === "bulbul") {
    if (saving) {
      topStatusText = "Saving…";
      topStatusTone = "active";
    } else if (previewingSpeaker || loadingPreviewSpeaker) {
      topStatusText = "Previewing";
      topStatusTone = "active";
    } else if (defaultVoiceAlreadySaved) {
      topStatusText = `Ready · ${selectedBulbulVoice?.name ?? "Bulbul"}`;
      topStatusTone = "ready";
    } else {
      topStatusText = "Bulbul voices";
      topStatusTone = "idle";
    }
  } else if (saving || finishing) {
    topStatusText = saving ? "Cloning…" : "Wrapping up…";
    topStatusTone = "active";
  } else if (recording) {
    topStatusText = timeWarning ? "Finish line" : "Recording";
    topStatusTone = timeWarning ? "warn" : "active";
  } else if (micReady && !completed) {
    topStatusText = "Mic live";
    topStatusTone = "active";
  }

  return (
    <main className="set2-shell">
      <header className="set2-top stagger-item" style={{ ["--i" as string]: 0 }}>
        <div className="brand-row">
          <span className="brand-mark">
            <EchoMark size={40} />
          </span>
          <span className="brand-word">Echo</span>
        </div>

        <span className="pop2-status" data-tone={topStatusTone}>
          {(recording || saving || finishing) && (
            <span className="live-dot live-dot-pulse" aria-hidden="true" />
          )}
          {topStatusText}
        </span>
      </header>

      <div className="stack-md" style={{ gap: 22 }}>
        <section className="set2-hero stagger-item" style={{ ["--i" as string]: 1 }}>
          <h1 className="set2-title">
            Meet <span className="hero-pill">future you</span>
          </h1>
          <p className="set2-sub">
            {voiceMode === "bulbul"
              ? "Skip recording and pick a built-in Sarvam Bulbul voice to call you back."
              : "Your own voice, calling you back. Read the passage once so Echo learns your natural tone and pauses."}
          </p>

          <div
            className="set2-mode-switch"
            role="group"
            aria-label="Voice source"
            style={{ ["--seg-index" as string]: voiceMode === "clone" ? 0 : 1 }}
          >
            <span className="set2-mode-thumb" aria-hidden="true" />
            <button
              type="button"
              className="set2-mode-btn"
              aria-pressed={voiceMode === "clone"}
              disabled={recording || saving}
              onClick={() => switchVoiceMode("clone")}
            >
              Clone my voice
            </button>
            <button
              type="button"
              className="set2-mode-btn"
              aria-pressed={voiceMode === "bulbul"}
              disabled={recording || saving}
              onClick={() => switchVoiceMode("bulbul")}
            >
              Default voice
            </button>
          </div>

          {voiceMode === "clone" ? (
            <nav className="set2-steps" aria-label="Setup progress">
              <span
                key={consent ? "s1-done" : "s1-todo"}
                className={`set2-step${consent ? " chip-pop" : ""}`}
                data-done={consent}
                data-active={!consent}
              >
                {consent && (
                  <span className="check-pop">
                    <CheckIcon size={12} />
                  </span>
                )}
                Consent
              </span>
              <span className="set2-step-sep" aria-hidden="true" />
              <span
                key={micReady || completed ? "s2-done" : "s2-todo"}
                className={`set2-step${micReady || completed ? " chip-pop" : ""}`}
                data-done={micReady || completed}
                data-active={consent && !micReady && !completed}
              >
                {(micReady || completed) && (
                  <span className="check-pop">
                    <CheckIcon size={12} />
                  </span>
                )}
                Mic
              </span>
              <span className="set2-step-sep" aria-hidden="true" />
              <span
                key={completed ? "s3-done" : "s3-todo"}
                className={`set2-step${completed ? " chip-pop" : ""}`}
                data-done={completed}
                data-active={consent && micReady && !completed}
              >
                {completed && (
                  <span className="check-pop">
                    <CheckIcon size={12} />
                  </span>
                )}
                Read
              </span>
              <span className="set2-step-sep" aria-hidden="true" />
              <span
                key={saved ? "s4-done" : "s4-todo"}
                className={`set2-step${saved ? " chip-pop" : ""}`}
                data-done={saved}
                data-active={completed && !saved}
              >
                {saved && (
                  <span className="check-pop">
                    <CheckIcon size={12} />
                  </span>
                )}
                Save
              </span>
            </nav>
          ) : (
            <nav className="set2-steps" aria-label="Default voice progress">
              <span
                className="set2-step"
                data-done={Boolean(selectedSpeaker)}
                data-active={!selectedSpeaker}
              >
                <span className="check-pop">
                  <CheckIcon size={12} />
                </span>
                Pick voice
              </span>
              <span className="set2-step-sep" aria-hidden="true" />
              <span
                className="set2-step"
                data-done={defaultVoiceAlreadySaved}
                data-active={!defaultVoiceAlreadySaved}
              >
                {defaultVoiceAlreadySaved && (
                  <span className="check-pop">
                    <CheckIcon size={12} />
                  </span>
                )}
                Save
              </span>
            </nav>
          )}
        </section>

        {serverStatus === "offline" && (
          <div className="status-note status-note-coral">
            <AlertIcon size={15} />
            <span>
              Server unreachable at <code>{CONFIG.apiBaseUrl}</code>. Start it with{" "}
              <code>cd server &amp;&amp; npm run dev</code> before saving.
            </span>
          </div>
        )}
        {serverStatus === "unconfigured" && (
          <div className="status-note">
            <AlertIcon size={15} />
            <span>
              Server running, but <code>SARVAM_API_KEY</code> is missing in{" "}
              <code>server/.env</code>.
            </span>
          </div>
        )}

        <section className="set2-orb-stage stagger-item" style={{ ["--i" as string]: 2 }}>
          <SignalOrb
            state={orbState}
            level={orbLevel}
            size={144}
            color={orbColors.color}
            highlight={orbColors.highlight}
            intensity={orbIntensity}
            sensitivity={orbSensitivity}
            ariaLabel={orbLabel}
          />
          <div className="set2-orb-meta">
            <span
              key={orbLabel}
              className="orb-state-label"
              data-tone={orbTone}
              aria-live="polite"
            >
              {orbLabel}
            </span>
            {(voiceMode === "clone" && (recording || completed)) && (
              <span className="set2-timer" data-warn={timeWarning ? "true" : "false"}>
                {recordSec.toFixed(1)}s / {CONFIG.setupMaxSec}s
              </span>
            )}
          </div>
        </section>

        {voiceMode === "bulbul" ? (
          <section className="set2-voice-wrap stagger-item" style={{ ["--i" as string]: 3 }}>
            <div className="set2-voice-grid" role="radiogroup" aria-label="Sarvam Bulbul default voices">
              {defaultVoices.map((voice, idx) => {
                const isSelected = selectedSpeaker === voice.id;
                const hasSelectedMatch = defaultVoices.some((v) => v.id === selectedSpeaker);
                const isTabStop = isSelected || (!hasSelectedMatch && idx === 0);
                const isPlaying = previewingSpeaker === voice.id;
                const isLoading = loadingPreviewSpeaker === voice.id;
                return (
                  <div
                    key={voice.id}
                    className="set2-voice-card"
                    data-selected={isSelected ? "true" : "false"}
                    onClick={(e) => {
                      if ((e.target as HTMLElement).closest("button")) return;
                      setError(null);
                      setSelectedSpeaker(voice.id);
                    }}
                  >
                    <button
                      ref={(el) => {
                        voiceRadioRefs.current[idx] = el;
                      }}
                      type="button"
                      className="set2-voice-select"
                      role="radio"
                      aria-checked={isSelected}
                      tabIndex={isTabStop ? 0 : -1}
                      onClick={() => {
                        setError(null);
                        setSelectedSpeaker(voice.id);
                      }}
                      onKeyDown={(e) => {
                        let nextIdx: number | null = null;
                        if (e.key === "ArrowDown" || e.key === "ArrowRight") {
                          nextIdx = (idx + 1) % defaultVoices.length;
                        } else if (e.key === "ArrowUp" || e.key === "ArrowLeft") {
                          nextIdx = (idx - 1 + defaultVoices.length) % defaultVoices.length;
                        } else if (e.key === "Home") {
                          nextIdx = 0;
                        } else if (e.key === "End") {
                          nextIdx = defaultVoices.length - 1;
                        }
                        if (nextIdx === null) return;
                        e.preventDefault();
                        const nextVoice = defaultVoices[nextIdx];
                        if (!nextVoice) return;
                        setError(null);
                        setSelectedSpeaker(nextVoice.id);
                        voiceRadioRefs.current[nextIdx]?.focus();
                      }}
                    >
                      <span className="set2-voice-name-row">
                        <span className="set2-voice-name">{voice.name}</span>
                        {voice.default && <span className="set2-voice-tag">Default</span>}
                      </span>
                      <span className="set2-voice-meta">
                        {voice.gender === "male" ? "Male" : "Female"} · {voice.tone}
                      </span>
                    </button>

                    <button
                      type="button"
                      className="set2-voice-play"
                      data-playing={isPlaying ? "true" : "false"}
                      aria-label={isPlaying ? `Stop ${voice.name} preview` : `Preview ${voice.name}`}
                      disabled={isLoading || serverStatus === "offline" || serverStatus === "unconfigured"}
                      onClick={() => void previewBulbulVoice(voice.id)}
                    >
                      {isLoading ? (
                        <span className="spinner-inline" aria-hidden="true" />
                      ) : isPlaying ? (
                        <StopIcon size={12} />
                      ) : (
                        <PlayIcon size={13} />
                      )}
                    </button>
                  </div>
                );
              })}
            </div>

            <div className="set2-passage-tools">
              <span className="set2-coach-hint">
                Powered by Sarvam Bulbul v3 · works in 11 Indian languages &amp; Hinglish without mic recording.
              </span>
            </div>
          </section>
        ) : (
          <section className="set2-passage-wrap stagger-item" style={{ ["--i" as string]: 3 }}>
            <div className="set2-passage" aria-live="off">
              {displayWords.map((word, idx) => {
                let cls = "word-token word-unread";
                if (recording || completed) {
                  if (idx < wordIndex) cls = "word-token word-read";
                  else if (idx === wordIndex && recording) cls = "word-token word-current";
                } else {
                  cls = "word-token";
                }
                return (
                  <span key={`${language}-${idx}`} className={cls}>
                    {word}
                  </span>
                );
              })}
            </div>

            {(recording || completed) && (
              <div className="set2-progress-row">
                <div className="set2-progress-track" aria-label="Reading progress">
                  <div
                    className="progress-fill"
                    data-active={recording ? "true" : "false"}
                    style={{ width: `${readPct}%` }}
                  />
                </div>
                <span className="xs dim tabular" style={{ minWidth: 34, textAlign: "right" }}>
                  {readPct}%
                </span>
              </div>
            )}

            {!recording && (
              <div className="set2-passage-tools">
                <span className="set2-coach-hint">
                  Speak with real energy and pauses — your clone copies your delivery.
                </span>
                <button
                  type="button"
                  className="set2-shuffle-btn"
                  disabled={saving}
                  onClick={shufflePassage}
                >
                  Shuffle script
                </button>
              </div>
            )}
          </section>
        )}

        {voiceMode === "clone" && previewUrl && completed && (
          <div className="set2-preview enter-rise">
            <div className="row-between">
              <span className="xs muted" style={{ fontWeight: 500 }}>
                {conditioningFailed
                  ? "Raw preview (WAV conversion failed)"
                  : `Studio preview (${(audioStats?.durationSec ?? recordSec).toFixed(1)}s · 24 kHz WAV)`}
              </span>
              <span
                className="set2-quality-pill"
                data-warn={
                  conditioningFailed ||
                  Boolean(audioStats?.clipped || audioStats?.tooQuiet || audioStats?.tooShort)
                }
              >
                {conditioningFailed
                  ? "WAV conversion failed"
                  : audioStats
                    ? audioStats.tooShort
                      ? "Too short — re-record"
                      : audioStats.clipped
                        ? "Clipping — step back slightly"
                        : audioStats.tooQuiet
                          ? "Too quiet — move closer"
                          : "Great level & clean"
                    : trackingMode === "speech"
                      ? "Auto-tracked"
                      : "Voice-tracked"}
              </span>
            </div>
            <audio
              controls
              src={previewUrl}
              onPlay={() => setPreviewPlaying(true)}
              onPause={() => setPreviewPlaying(false)}
              onEnded={() => setPreviewPlaying(false)}
              style={{ width: "100%", height: 36 }}
            />
          </div>
        )}

        {error && (
          <div className="status-note status-note-coral" role="alert">
            <AlertIcon size={15} />
            <span>{error}</span>
          </div>
        )}
      </div>

      <section className="set2-bottom stagger-item" style={{ ["--i" as string]: 4 }}>
        {voiceMode === "bulbul" ? (
          <>
            <div className="set2-consent-block">
              <div className="set2-privacy-line" style={{ borderTop: "none", paddingTop: 0 }}>
                <span className="row-gap" style={{ gap: 6 }}>
                  <ShieldIcon size={13} />
                  No voice sample leaves Chrome when using a default Bulbul voice.
                </span>
              </div>
              {existingProfile.voiceId && (
                <div className="set2-privacy-detail" style={{ paddingTop: 2 }}>
                  Your previously cloned voice stays saved so you can switch back anytime, or
                  delete it from the popup.
                </div>
              )}
            </div>

            <div className="set2-controls">
              <div className="set2-controls-left">
                <LanguageSelect
                  variant="wide"
                  ariaLabel="Preview and default language"
                  disabled={saving}
                  value={language}
                  onChange={switchLanguage}
                />

                <button
                  type="button"
                  className="popup-secondary-cream set2-mic-btn"
                  disabled={
                    Boolean(loadingPreviewSpeaker) ||
                    serverStatus === "offline" ||
                    serverStatus === "unconfigured"
                  }
                  onClick={() => void previewBulbulVoice(selectedSpeaker)}
                >
                  {previewingSpeaker === selectedSpeaker ? (
                    <StopIcon size={12} />
                  ) : (
                    <PlayIcon size={13} />
                  )}
                  <span>
                    {previewingSpeaker === selectedSpeaker
                      ? "Stop"
                      : `Preview ${selectedBulbulVoice?.name ?? "voice"}`}
                  </span>
                </button>
              </div>

              <div className="set2-controls-right">
                <button
                  type="button"
                  className="popup-cta-dark set2-primary-pill"
                  disabled={saving}
                  onClick={() =>
                    defaultVoiceAlreadySaved ? tryCloseTab() : void handleSaveDefaultVoice()
                  }
                >
                  {saving && <span className="spinner-inline" aria-hidden="true" />}
                  {saving
                    ? "Saving…"
                    : defaultVoiceAlreadySaved
                      ? "Done"
                      : `Use ${selectedBulbulVoice?.name ?? "this voice"}`}
                </button>
              </div>
            </div>

            {defaultVoiceAlreadySaved && (
              <div className="set2-saved-note">
                <span className="check-pop">
                  <CheckIcon size={14} />
                </span>
                {closeHint ??
                  `${selectedBulbulVoice?.name} selected — open the Echo popup from the toolbar to start a session.`}
              </div>
            )}
          </>
        ) : (
          <>
            <div className="set2-consent-block" data-checked={consent ? "true" : "false"}>
              <label className="set2-consent-row">
                <input
                  type="checkbox"
                  checked={consent}
                  onChange={(e) => setConsent(e.target.checked)}
                />
                <span>This is my own voice and I consent to cloning it.</span>
              </label>

              <div className="set2-privacy-line">
                <span className="row-gap" style={{ gap: 6 }}>
                  <ShieldIcon size={13} />
                  Only host, page title &amp; voice sample leave Chrome.
                </span>
                <button
                  type="button"
                  className="set2-privacy-toggle"
                  aria-expanded={privacyOpen}
                  onClick={() => setPrivacyOpen((v) => !v)}
                >
                  Details{" "}
                  <span className="pop2-chevron" data-open={privacyOpen ? "true" : "false"} aria-hidden="true">
                    ▾
                  </span>
                </button>
              </div>

              {privacyOpen && (
                <div className="set2-privacy-detail enter-rise">
                  <strong>Sent to Sarvam:</strong> your one-time voice sample, task text, hostname,
                  page title, YouTube channel name, and spoken excuses. Full URLs, page text, and
                  keystrokes are never sent.
                  <br />
                  <strong>Stays local:</strong> your voice ID and session log live in Chrome storage.
                  Delete your voice from Sarvam and locally any time from the popup.
                  <div style={{ marginTop: 8 }}>
                    <label className="set2-raw-toggle">
                      <input
                        type="checkbox"
                        checked={keepRawTone}
                        onChange={(e) => setKeepRawTone(e.target.checked)}
                      />
                      <span>Quiet room: skip cloud denoising to keep raw voice tone &amp; breath</span>
                    </label>
                  </div>
                </div>
              )}
            </div>

            <div className="set2-controls">
              <div className="set2-controls-left">
                <LanguageSelect
                  variant="wide"
                  ariaLabel="Language"
                  disabled={recording || saving}
                  value={language}
                  onChange={switchLanguage}
                />

                <button
                  type="button"
                  className="popup-secondary-cream set2-mic-btn"
                  onClick={() => void requestMic()}
                  disabled={micReady}
                >
                  {micReady ? (
                    <span className="check-pop">
                      <CheckIcon size={13} />
                    </span>
                  ) : (
                    <MicIcon size={13} />
                  )}
                  <span>{micReady ? "Mic live" : "Allow mic"}</span>
                  {micReady && (
                    <span className="set2-mic-mini-meter" aria-label="Microphone level">
                      <span className="set2-mic-mini-fill" style={{ width: `${level}%` }} />
                    </span>
                  )}
                </button>
              </div>

              <div className="set2-controls-right">
                {!recording ? (
                  <button
                    type="button"
                    className={completed ? "popup-secondary-cream set2-primary-pill" : "popup-cta-dark set2-primary-pill"}
                    onClick={() => void startRecording()}
                    disabled={!consent || saving}
                  >
                    {completed ? "Re-record" : "Start recording"}
                  </button>
                ) : (
                  <button
                    type="button"
                    className="popup-secondary-cream set2-primary-pill"
                    onClick={() => discardRecording("Recording discarded. Try again whenever you're ready.")}
                  >
                    Discard
                  </button>
                )}

                {(completed || saved) && !recording && (
                  <button
                    type="button"
                    className="popup-cta-dark set2-primary-pill"
                    onClick={() => (saved && !recordedBlob ? tryCloseTab() : void handleSave())}
                    disabled={saved && !recordedBlob ? false : saving || !consent || !completed || !recordedBlob}
                  >
                    {saving && <span className="spinner-inline" aria-hidden="true" />}
                    {saving ? "Saving…" : saved && !recordedBlob ? "Done" : saved ? "Replace voice" : "Save voice"}
                  </button>
                )}
              </div>
            </div>

            {saved && !recordedBlob && activeSavedVoice?.source === "clone" && (
              <div className="set2-saved-note">
                <span className="check-pop">
                  <CheckIcon size={14} />
                </span>
                {closeHint ??
                  "Voice saved — open the Echo popup from the toolbar to start a session."}
              </div>
            )}
          </>
        )}
      </section>
    </main>
  );
}
