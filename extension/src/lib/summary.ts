import { isLanguageCode, type LanguageCode, type SessionSummary } from "./types";

export type CelebrationTier = "locked_in" | "steady" | "tested" | "turbulent";

export type SummaryMetrics = {
  tier: CelebrationTier;
  completed: boolean;
  language: LanguageCode;
  focusPct: number;
  elapsedMs: number;
  plannedMs: number;
  driftMs: number;
  driftCount: number;
  callsMade: number;
  acceptedCount: number;
  rejectedCount: number;
  breakUsed: boolean;
  driftedHosts: string[];
  badge: string;
  headline: string;
  subtitle: string;
  theme: "sea" | "sky" | "coral";
};

export function formatDurationShort(ms: number): string {
  const totalSec = Math.max(0, Math.round(ms / 1000));
  if (totalSec < 60) return `${totalSec}s`;
  const h = Math.floor(totalSec / 3600);
  const m = Math.floor((totalSec % 3600) / 60);
  const s = totalSec % 60;
  if (h > 0) return m > 0 ? `${h}h ${m}m` : `${h}h`;
  return s > 0 && m < 5 ? `${m}m ${s}s` : `${m}m`;
}

type SummaryCopy = {
  earlyBadge: string;
  earlyHeadline: string;
  earlySubtitle: (duration: string) => string;
  lockedInBadge: string;
  lockedInHeadline: string;
  lockedInSubtitle: string;
  steadySelfBadge: string;
  steadySelfHeadline: string;
  steadySelfSubtitle: string;
  steadyCallBadge: string;
  steadyCallHeadline: string;
  steadyCallSubtitle: string;
  testedBadge: string;
  testedHeadline: string;
  testedSubtitle: string;
  turbulentBadge: string;
  turbulentHeadline: string;
  turbulentSubtitle: string;
};

const SUMMARY_COPY: Record<LanguageCode, SummaryCopy> = {
  "en-IN": {
    earlyBadge: "Ended early",
    earlyHeadline: "Wrapped early.",
    earlySubtitle: (dur) => `You put in ${dur} before ending the timer.`,
    lockedInBadge: "Clean sweep",
    lockedInHeadline: "Untouched.",
    lockedInSubtitle: "Not a single drift. Future you didn't even have to dial.",
    steadySelfBadge: "Self-corrected",
    steadySelfHeadline: "Caught yourself.",
    steadySelfSubtitle: "You drifted briefly, then pulled right back before the phone rang.",
    steadyCallBadge: "Steady focus",
    steadyCallHeadline: "Barely rattled.",
    steadyCallSubtitle: "One check-in, and you stayed right on track.",
    testedBadge: "Finish line",
    testedHeadline: "You made it through.",
    testedSubtitle: "A few detours, a few excuses — still crossed the finish line.",
    turbulentBadge: "Survived",
    turbulentHeadline: "Future you is exhausted.",
    turbulentSubtitle: "Rough ride, but the timer hit zero. Next round is yours.",
  },
  "hi-IN": {
    earlyBadge: "सत्र समाप्त",
    earlyHeadline: "जल्दी विराम लिया।",
    earlySubtitle: (dur) => `आपने ${dur} तक ध्यान लगाया।`,
    lockedInBadge: "बेदाग फोकस",
    lockedInHeadline: "एक बार भी नहीं भटके।",
    lockedInSubtitle: "भविष्य वाले आपको कॉल तक नहीं करना पड़ा। शानदार फोकस!",
    steadySelfBadge: "खुद संभले",
    steadySelfHeadline: "खुद को वापस खींच लिया।",
    steadySelfSubtitle: "थोड़ा भटके, लेकिन कॉल बजने से पहले ही वापस काम पर आ गए।",
    steadyCallBadge: "सधा हुआ फोकस",
    steadyCallHeadline: "बस हल्की सी झलक।",
    steadyCallSubtitle: "सिर्फ एक कॉल और आपने पूरा फोकस बनाए रखा।",
    testedBadge: "लक्ष्य पूरा",
    testedHeadline: "आख़िरकार पार कर गए।",
    testedSubtitle: "कुछ भटकाव, कुछ बहाने—फिर भी समय पूरा कर लिया।",
    turbulentBadge: "कठिन सफर",
    turbulentHeadline: "काफ़ी मशक्कत रही।",
    turbulentSubtitle: "ध्यान बार-बार भटका, पर टाइमर पूरा हुआ। अगली बार और बेहतर होगा।",
  },
  hinglish: {
    earlyBadge: "Ended early",
    earlyHeadline: "Jaldi wrap kar diya.",
    earlySubtitle: (dur) => `Timer end hone se pehle tumne ${dur} focus kiya.`,
    lockedInBadge: "Clean sweep",
    lockedInHeadline: "Bina drift ke.",
    lockedInSubtitle: "Ek bhi detour nahi. Future you ko dial hi nahi karna pada!",
    steadySelfBadge: "Self-corrected",
    steadySelfHeadline: "Khud hi sambhal gaye.",
    steadySelfSubtitle: "Thoda drift hue, par call bajne se pehle hi track pe wapas aa gaye.",
    steadyCallBadge: "Steady focus",
    steadyCallHeadline: "Solid focus tha.",
    steadyCallSubtitle: "Bas ek check-in call, aur tumne poora session hold kar liya.",
    testedBadge: "Finish line",
    testedHeadline: "Finally cross kar liya.",
    testedSubtitle: "Thode detours, thode excuses — phir bhi timer finish kar hi liya.",
    turbulentBadge: "Survived",
    turbulentHeadline: "Future you thak gaya.",
    turbulentSubtitle: "Rough ride tha, par timer zero pe aa gaya. Next round tumhara hai!",
  },
  "bn-IN": {
    earlyBadge: "আগেই শেষ",
    earlyHeadline: "আগেই থেমে গেলেন।",
    earlySubtitle: (dur) => `টাইমার শেষ করার আগে আপনি ${dur} মনোযোগ দিয়েছেন।`,
    lockedInBadge: "নিখুঁত ফোকাস",
    lockedInHeadline: "একবারও বিচ্যুত হননি।",
    lockedInSubtitle: "একটিও বিচ্যুতি নয়। ভবিষ্যতের আপনাকে ফোনই করতে হয়নি!",
    steadySelfBadge: "নিজেই সামলালেন",
    steadySelfHeadline: "সময়ে ফিরে এলেন।",
    steadySelfSubtitle: "সামান্য সরে গিয়েছিলেন, তবে ফোন বাজার আগেই কাজে ফিরে এসেছেন।",
    steadyCallBadge: "স্থির ফোকাস",
    steadyCallHeadline: "দারুণ ধরে রেখেছেন।",
    steadyCallSubtitle: "মাত্র একটি কল, আর পুরো সেশনজুড়ে মনোযোগ অটুট ছিল।",
    testedBadge: "লক্ষ্য পূর্ণ",
    testedHeadline: "অবশেষে পার করলেন।",
    testedSubtitle: "কিছু ভ্রান্তি, কিছু অজুহাত—তবুও সময়টা শেষ করেছেন।",
    turbulentBadge: "কোনোমতে পার",
    turbulentHeadline: "ভবিষ্যতের আপনি ক্লান্ত।",
    turbulentSubtitle: "কঠিন সফর ছিল, তবে টাইমার শূন্যে পৌঁছেছে। পরের রাউন্ড আপনার!",
  },
  "gu-IN": {
    earlyBadge: "વહેલું પૂર્ણ",
    earlyHeadline: "વહેલો વિરામ લીધો.",
    earlySubtitle: (dur) => `ટાઈમર બંધ કરતા પહેલા તમે ${dur} ધ્યાન કેન્દ્રિત કર્યું.`,
    lockedInBadge: "બેદાગ ફોકસ",
    lockedInHeadline: "જરા પણ ભટક્યા નહીં.",
    lockedInSubtitle: "એક પણ ભટકાવ નહીં. ભવિષ્યના તમારે કૉલ પણ ન કરવો પડ્યો!",
    steadySelfBadge: "જાતે સંભાળ્યું",
    steadySelfHeadline: "સમયસર પાછા ફર્યા.",
    steadySelfSubtitle: "થોડા ભટક્યા, પણ કૉલ વાગે તે પહેલા જ કામ પર પાછા આવી ગયા.",
    steadyCallBadge: "સ્થિર ફોકસ",
    steadyCallHeadline: "સરસ જાળવી રાખ્યું.",
    steadyCallSubtitle: "માત્ર એક કૉલ, અને તમે પૂરો ફોકસ જાળવી રાખ્યો.",
    testedBadge: "લક્ષ્ય પૂર્ણ",
    testedHeadline: "આખરે પાર પડ્યું.",
    testedSubtitle: "થોડા ભટકાવ, થોડા બહાના — છતાં સમય પૂરો કરી લીધો.",
    turbulentBadge: "ટકી રહ્યા",
    turbulentHeadline: "ભવિષ્યના તમે થાકી ગયા.",
    turbulentSubtitle: "મુશ્કેલ સફર હતી, પણ ટાઈમર શૂન્ય થયું. આગળનો રાઉન્ડ તમારો!",
  },
  "kn-IN": {
    earlyBadge: "ಬೇಗ ಮುಕ್ತಾಯ",
    earlyHeadline: "ಬೇಗ ನಿಲ್ಲಿಸಿದಿರಿ.",
    earlySubtitle: (dur) => `ಟೈಮರ್ ನಿಲ್ಲಿಸುವ ಮೊದಲು ನೀವು ${dur} ಏಕಾಗ್ರತೆ ವಹಿಸಿದಿರಿ.`,
    lockedInBadge: "ಶುದ್ಧ ಫೋಕಸ್",
    lockedInHeadline: "ಒಮ್ಮೆಯೂ ವಿಚಲಿತರಾಗಲಿಲ್ಲ.",
    lockedInSubtitle: "ಒಂದೂ ತಿರುವು ಇಲ್ಲ. ಭವಿಷ್ಯದ ನೀವು ಕರೆ ಮಾಡುವ ಅಗತ್ಯವೇ ಬರಲಿಲ್ಲ!",
    steadySelfBadge: "ತಾವೇ ಸರಿಪಡಿಸಿದಿರಿ",
    steadySelfHeadline: "ಮತ್ತೆ ದಾರಿಗೆ ಬಂದಿರಿ.",
    steadySelfSubtitle: "ಸ್ವಲ್ಪ ವಿಚಲಿತರಾದರೂ ಕರೆ ಬರುವ ಮುನ್ನವೇ ಕೆಲಸಕ್ಕೆ ಮರಳಿದಿರಿ.",
    steadyCallBadge: "ಸ್ಥಿರ ಫೋಕಸ್",
    steadyCallHeadline: "ಚೆನ್ನಾಗಿ ಉಳಿಸಿಕೊಂಡಿರಿ.",
    steadyCallSubtitle: "ಒಂದೇ ಒಂದು ಕರೆ, ಆದರೂ ನೀವು ಏಕಾಗ್ರತೆ ಕಳೆದುಕೊಳ್ಳಲಿಲ್ಲ.",
    testedBadge: "ಗುರಿ ತಲುಪಿದಿರಿ",
    testedHeadline: "ಕೊನೆಗೂ ಪೂರ್ಣಗೊಳಿಸಿದಿರಿ.",
    testedSubtitle: "ಕೆಲವು ತಿರುವುಗಳು, ಕೆಲವು ನೆಪಗಳು — ಆದರೂ ಅವಧಿ ಮುಗಿಸಿದಿರಿ.",
    turbulentBadge: "ಕಷ್ಟದಿಂದ ಪಾರು",
    turbulentHeadline: "ಭವಿಷ್ಯದ ನೀವು ಸುಸ್ತಾಗಿದ್ದಾರೆ.",
    turbulentSubtitle: "ಕಠಿಣ ಸುತ್ತು ಆಗಿತ್ತು, ಆದರೂ ಟೈಮರ್ ಶೂನ್ಯಕ್ಕೆ ತಲುಪಿತು. ಮುಂದಿನ ಸುತ್ತು ನಿಮ್ಮದು!",
  },
  "ml-IN": {
    earlyBadge: "നേരത്തെ നിർത്തി",
    earlyHeadline: "നേരത്തെ അവസാനിപ്പിച്ചു.",
    earlySubtitle: (dur) => `ടൈമർ നിർത്തുന്നതിന് മുമ്പ് നിങ്ങൾ ${dur} ശ്രദ്ധ കേന്ദ്രീകരിച്ചു.`,
    lockedInBadge: "തികഞ്ഞ ഫോക്കസ്",
    lockedInHeadline: "ഒരിക്കൽ പോലും തെറ്റിയില്ല.",
    lockedInSubtitle: "ഒരു വഴിതെറ്റലുമില്ല. ഭാവിയിലെ നിങ്ങൾക്ക് വിളിക്കേണ്ടി പോലും വന്നില്ല!",
    steadySelfBadge: "സ്വയം തിരുത്തി",
    steadySelfHeadline: "വേഗം തിരികെയെത്തി.",
    steadySelfSubtitle: "അല്പം ശ്രദ്ധ മാറിയെങ്കിലും കോൾ വരുന്നതിന് മുമ്പേ തിരികെയെത്തി.",
    steadyCallBadge: "സ്ഥിരമായ ഫോക്കസ്",
    steadyCallHeadline: "നന്നായി പിടിച്ചുനിന്നു.",
    steadyCallSubtitle: "ഒരു കോൾ മാത്രം, എന്നിട്ടും മുഴുവൻ സമയവും ശ്രദ്ധ നിലനിർത്തി.",
    testedBadge: "ലക്ഷ്യം കണ്ടു",
    testedHeadline: "അവസാനം പൂർത്തിയാക്കി.",
    testedSubtitle: "കുറച്ച് വഴിതെറ്റലുകൾ, കുറച്ച് ഒഴികഴിവുകൾ — എങ്കിലും സമയം പൂർത്തിയാക്കി.",
    turbulentBadge: "അതിജീവിച്ചു",
    turbulentHeadline: "ഭാവിയിലെ നിങ്ങൾ തളർന്നുപോയി.",
    turbulentSubtitle: "കഠിനമായിരുന്നു, പക്ഷേ ടൈമർ പൂജ്യത്തിലെത്തി. അടുത്ത റൗണ്ട് നിങ്ങളുടേതാണ്!",
  },
  "mr-IN": {
    earlyBadge: "लवकर थांबवले",
    earlyHeadline: "लवकर विराम घेतला.",
    earlySubtitle: (dur) => `टायमर थांबवण्यापूर्वी तुम्ही ${dur} लक्ष केंद्रित केले.`,
    lockedInBadge: "अचूक फोकस",
    lockedInHeadline: "एकदाही भटकला नाहीत.",
    lockedInSubtitle: "एकही विचलन नाही. भविष्यातील तुम्हाला कॉलही करावा लागला नाही!",
    steadySelfBadge: "स्वतःच सावरले",
    steadySelfHeadline: "वेळेवर परत आलात.",
    steadySelfSubtitle: "थोडे विचलित झालात, पण कॉल येण्याआधीच कामावर परतलात.",
    steadyCallBadge: "स्थिर फोकस",
    steadyCallHeadline: "छान टिकवून ठेवले.",
    steadyCallSubtitle: "फक्त एक कॉल, आणि तुम्ही पूर्ण लक्ष टिकवून ठेवले.",
    testedBadge: "ध्येय पूर्ण",
    testedHeadline: "अखेर पार केले.",
    testedSubtitle: "काही भटकाव, काही बहाणे — तरीही वेळ पूर्ण केली.",
    turbulentBadge: "टिकून राहिलात",
    turbulentHeadline: "भविष्यातील तुम्ही थकलेत.",
    turbulentSubtitle: "कठीण प्रवास होता, पण टायमर शून्यावर आला. पुढची फेरी तुमची!",
  },
  "od-IN": {
    earlyBadge: "ଆଗରୁ ସମାପ୍ତ",
    earlyHeadline: "ଆଗରୁ ବିରାମ ନେଲେ।",
    earlySubtitle: (dur) => `ଟାଇମର୍ ବନ୍ଦ କରିବା ପୂର୍ବରୁ ଆପଣ ${dur} ଧ୍ୟାନ ଦେଇଛନ୍ତି।`,
    lockedInBadge: "ନିଖୁଣ ଫୋକସ୍",
    lockedInHeadline: "ଥରେ ବି ବିଚ୍ୟୁତ ହୋଇନାହାନ୍ତି।",
    lockedInSubtitle: "ଗୋଟିଏ ବି ଭଟକ ନାହିଁ। ଭବିଷ୍ୟତର ଆପଣଙ୍କୁ କଲ୍ କରିବାକୁ ବି ପଡ଼ିଲାନି!",
    steadySelfBadge: "ନିଜେ ସମ୍ଭାଳିଲେ",
    steadySelfHeadline: "ଠିକ୍ ସମୟରେ ଫେରିଆସିଲେ।",
    steadySelfSubtitle: "ଟିକିଏ ଭଟକିଥିଲେ, କିନ୍ତୁ କଲ୍ ବାଜିବା ଆଗରୁ କାମକୁ ଫେରିଆସିଲେ।",
    steadyCallBadge: "ସ୍ଥିର ଫୋକସ୍",
    steadyCallHeadline: "ଭଲ ଭାବେ ଧରିରଖିଲେ।",
    steadyCallSubtitle: "ମାତ୍ର ଗୋଟିଏ କଲ୍, ତଥାପି ଆପଣ ସମ୍ପୂର୍ଣ୍ଣ ଧ୍ୟାନ ରଖିଲେ।",
    testedBadge: "ଲକ୍ଷ୍ୟ ପୂର୍ଣ୍ଣ",
    testedHeadline: "ଶେଷରେ ପାର ହେଲେ।",
    testedSubtitle: "କିଛି ଭଟକ, କିଛି ବାହାନା — ତଥାପି ସମୟ ପୂରା କଲେ।",
    turbulentBadge: "କଷ୍ଟରେ ପାର",
    turbulentHeadline: "ଭବିଷ୍ୟତର ଆପଣ ଥକିଗଲେ।",
    turbulentSubtitle: "କଠିନ ଯାତ୍ରା ଥିଲା, କିନ୍ତୁ ଟାଇମର୍ ଶୂନ ହେଲା। ପରବର୍ତ୍ତୀ ରାଉଣ୍ଡ ଆପଣଙ୍କର!",
  },
  "pa-IN": {
    earlyBadge: "ਜਲਦੀ ਖਤਮ",
    earlyHeadline: "ਜਲਦੀ ਰੋਕ ਦਿੱਤਾ।",
    earlySubtitle: (dur) => `ਟਾਈਮਰ ਬੰਦ ਕਰਨ ਤੋਂ ਪਹਿਲਾਂ ਤੁਸੀਂ ${dur} ਧਿਆਨ ਲਗਾਇਆ।`,
    lockedInBadge: "ਸਾਫ਼ ਫੋਕਸ",
    lockedInHeadline: "ਇੱਕ ਵਾਰ ਵੀ ਨਹੀਂ ਭਟਕੇ।",
    lockedInSubtitle: "ਇੱਕ ਵੀ ਭਟਕਣ ਨਹੀਂ। ਭਵਿੱਖ ਵਾਲੇ ਤੁਹਾਨੂੰ ਕਾਲ ਵੀ ਨਹੀਂ ਕਰਨੀ ਪਈ!",
    steadySelfBadge: "ਖੁਦ ਸੰਭਾਲਿਆ",
    steadySelfHeadline: "ਸਮੇਂ ਸਿਰ ਵਾਪਸ ਆਏ।",
    steadySelfSubtitle: "ਥੋੜ੍ਹਾ ਭਟਕੇ, ਪਰ ਕਾਲ ਵੱਜਣ ਤੋਂ ਪਹਿਲਾਂ ਹੀ ਕੰਮ 'ਤੇ ਵਾਪਸ ਆ ਗਏ।",
    steadyCallBadge: "ਸਥਿਰ ਫੋਕਸ",
    steadyCallHeadline: "ਵਧੀਆ ਕਾਇਮ ਰੱਖਿਆ।",
    steadyCallSubtitle: "ਬਸ ਇੱਕ ਕਾਲ, ਅਤੇ ਤੁਸੀਂ ਪੂਰਾ ਧਿਆਨ ਬਣਾਈ ਰੱਖਿਆ।",
    testedBadge: "ਟੀਚਾ ਪੂਰਾ",
    testedHeadline: "ਆਖ਼ਰਕਾਰ ਪਾਰ ਕਰ ਲਿਆ।",
    testedSubtitle: "ਥੋੜ੍ਹੇ ਭਟਕਾਅ, ਥੋੜ੍ਹੇ ਬਹਾਨੇ — ਫਿਰ ਵੀ ਸਮਾਂ ਪੂਰਾ ਕਰ ਲਿਆ।",
    turbulentBadge: "ਟਿਕੇ ਰਹੇ",
    turbulentHeadline: "ਭਵਿੱਖ ਵਾਲੇ ਤੁਸੀਂ ਥੱਕ ਗਏ।",
    turbulentSubtitle: "ਮੁਸ਼ਕਲ ਦੌਰ ਸੀ, ਪਰ ਟਾਈਮਰ ਜ਼ੀਰੋ 'ਤੇ ਆ ਗਿਆ। ਅਗਲਾ ਰਾਊਂਡ ਤੁਹਾਡਾ!",
  },
  "ta-IN": {
    earlyBadge: "முன்கூட்டியே முடிவு",
    earlyHeadline: "முன்கூட்டியே நிறுத்தினீர்கள்.",
    earlySubtitle: (dur) => `டைமரை முடிக்கும் முன் ${dur} கவனம் செலுத்தினீர்கள்.`,
    lockedInBadge: "குறையற்ற கவனம்",
    lockedInHeadline: "ஒருமுறை கூட சிதறவில்லை.",
    lockedInSubtitle: "ஒரு திசைதிருப்பலும் இல்லை. எதிர்கால நீங்கள் அழைக்கவே வேண்டியதில்லை!",
    steadySelfBadge: "தானாக சரிசெய்தீர்கள்",
    steadySelfHeadline: "சரியாக மீண்டீர்கள்.",
    steadySelfSubtitle: "சற்று திசைமாறினாலும் அழைப்பு வருமுன்பே பணிக்குத் திரும்பினீர்கள்.",
    steadyCallBadge: "நிலையான கவனம்",
    steadyCallHeadline: "நன்றாக தக்கவைத்தீர்கள்.",
    steadyCallSubtitle: "ஒரே ஒரு அழைப்பு, ஆனாலும் முழு நேரமும் கவனத்தில் இருந்தீர்கள்.",
    testedBadge: "இலக்கு முடிவு",
    testedHeadline: "கடைசியில் முடித்தீர்கள்.",
    testedSubtitle: "சில திசைதிருப்பல்கள், சில சாக்குகள் — இருந்தும் நேரத்தை முடித்தீர்கள்.",
    turbulentBadge: "தாக்குப்பிடித்தீர்கள்",
    turbulentHeadline: "எதிர்கால நீங்கள் சோர்வடைந்துவிட்டார்.",
    turbulentSubtitle: "கடினமான பயணம், ஆனால் டைமர் பூஜ்ஜியத்தைத் தொட்டது. அடுத்த சுற்று உங்களுடையது!",
  },
  "te-IN": {
    earlyBadge: "ముందే ముగిసింది",
    earlyHeadline: "ముందే ఆపేశారు.",
    earlySubtitle: (dur) => `టైమర్ ఆపే ముందు మీరు ${dur} దృష్టి పెట్టారు.`,
    lockedInBadge: "స్వచ్ఛమైన ఫోకస్",
    lockedInHeadline: "ఒక్కసారి కూడా చెదరలేదు.",
    lockedInSubtitle: "ఒక్క పక్కదారి కూడా లేదు. భవిష్యత్ మీరు కాల్ చేయాల్సిన అవసరమే రాలేదు!",
    steadySelfBadge: "స్వయంగా సరిదిద్దుకున్నారు",
    steadySelfHeadline: "సమయానికి తిరిగి వచ్చారు.",
    steadySelfSubtitle: "కాస్త పక్కదారి పట్టినా కాల్ వచ్చే లోపే తిరిగి పనిలో పడ్డారు.",
    steadyCallBadge: "స్థిరమైన ఫోకస్",
    steadyCallHeadline: "బాగా నిలబెట్టుకున్నారు.",
    steadyCallSubtitle: "ఒకే ఒక కాల్, అయినా మీరు దృష్టిని నిలబెట్టుకున్నారు.",
    testedBadge: "లక్ష్యం పూర్తయింది",
    testedHeadline: "చివరకు పూర్తి చేశారు.",
    testedSubtitle: "కొన్ని పక్కదారులు, కొన్ని సాకులు — అయినా సమయాన్ని పూర్తి చేశారు.",
    turbulentBadge: "తట్టుకున్నారు",
    turbulentHeadline: "భవిష్యత్ మీరు అలసిపోయారు.",
    turbulentSubtitle: "కష్టమైన ప్రయాణం, కానీ టైమర్ సున్నాకి చేరింది. తదుపరి రౌండ్ మీదే!",
  },
};

export function computeSummaryMetrics(summary: SessionSummary): SummaryMetrics {
  const language: LanguageCode = isLanguageCode(summary.language)
    ? summary.language
    : "en-IN";
  const copy = SUMMARY_COPY[language];
  const completed = summary.completed !== false;

  const callsMade = Math.max(0, summary.callsMade || 0);
  const driftCount = Math.max(summary.driftCount ?? 0, callsMade);
  const driftedHosts = summary.driftedHosts ?? [];
  const excuses = Array.isArray(summary.excuses) ? summary.excuses : [];
  const acceptedCount = excuses.filter((e) => e.verdict === "accept").length;
  const rejectedCount = excuses.filter((e) => e.verdict === "reject").length;
  const breakUsed = Boolean(summary.breakUsed);

  const plannedMs = Math.max(60_000, (summary.durationMin ?? 25) * 60_000);
  const rawElapsedMs =
    summary.startedAt !== undefined && summary.endedAt >= summary.startedAt
      ? Math.max(1_000, summary.endedAt - summary.startedAt)
      : plannedMs;
  const elapsedMs = Math.max(1_000, rawElapsedMs - Math.max(0, summary.callPausedMs ?? 0));

  const driftMs = Math.min(elapsedMs, Math.max(0, summary.driftMs ?? 0));
  const driftRatio = elapsedMs > 0 ? driftMs / elapsedMs : 0;
  const focusPct = Math.round(Math.max(0, Math.min(100, (1 - driftRatio) * 100)));

  let tier: CelebrationTier;
  if (callsMade === 0 && driftCount === 0) {
    tier = "locked_in";
  } else if (callsMade >= 3 || rejectedCount >= 2 || driftRatio >= 0.25) {
    tier = "turbulent";
  } else if (callsMade === 0 || (callsMade === 1 && rejectedCount === 0)) {
    tier = "steady";
  } else {
    tier = "tested";
  }

  let badge = "";
  let headline = "";
  let subtitle = "";
  let theme: "sea" | "sky" | "coral" = "sky";

  if (!completed) {
    theme = tier === "turbulent" ? "coral" : tier === "locked_in" ? "sea" : "sky";
    badge = copy.earlyBadge;
    headline = copy.earlyHeadline;
    subtitle = copy.earlySubtitle(formatDurationShort(elapsedMs));
  } else if (tier === "locked_in") {
    theme = "sea";
    badge = copy.lockedInBadge;
    headline = copy.lockedInHeadline;
    subtitle = copy.lockedInSubtitle;
  } else if (tier === "steady") {
    theme = "sky";
    if (callsMade === 0) {
      badge = copy.steadySelfBadge;
      headline = copy.steadySelfHeadline;
      subtitle = copy.steadySelfSubtitle;
    } else {
      badge = copy.steadyCallBadge;
      headline = copy.steadyCallHeadline;
      subtitle = copy.steadyCallSubtitle;
    }
  } else if (tier === "tested") {
    theme = "sky";
    badge = copy.testedBadge;
    headline = copy.testedHeadline;
    subtitle = copy.testedSubtitle;
  } else {
    theme = "coral";
    badge = copy.turbulentBadge;
    headline = copy.turbulentHeadline;
    subtitle = copy.turbulentSubtitle;
  }

  return {
    tier,
    completed,
    language,
    focusPct,
    elapsedMs,
    plannedMs,
    driftMs,
    driftCount,
    callsMade,
    acceptedCount,
    rejectedCount,
    breakUsed,
    driftedHosts,
    badge,
    headline,
    subtitle,
    theme,
  };
}
