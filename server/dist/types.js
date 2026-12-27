export const LANGUAGE_CODES = [
    "en-IN",
    "hi-IN",
    "hinglish",
    "bn-IN",
    "gu-IN",
    "kn-IN",
    "ml-IN",
    "mr-IN",
    "od-IN",
    "pa-IN",
    "ta-IN",
    "te-IN",
];
export const LANGUAGE_META = {
    "en-IN": { name: "English", nativeName: "English" },
    "hi-IN": {
        name: "Hindi",
        nativeName: "हिन्दी",
        scriptName: "Devanagari",
        scriptPattern: /[\u0900-\u097F]/,
    },
    hinglish: {
        name: "Hinglish",
        nativeName: "Hinglish",
        scriptName: "Devanagari",
        scriptPattern: /[\u0900-\u097F]/,
    },
    "bn-IN": {
        name: "Bengali",
        nativeName: "বাংলা",
        scriptName: "Bengali",
        scriptPattern: /[\u0980-\u09FF]/,
    },
    "gu-IN": {
        name: "Gujarati",
        nativeName: "ગુજરાતી",
        scriptName: "Gujarati",
        scriptPattern: /[\u0A80-\u0AFF]/,
    },
    "kn-IN": {
        name: "Kannada",
        nativeName: "ಕನ್ನಡ",
        scriptName: "Kannada",
        scriptPattern: /[\u0C80-\u0CFF]/,
    },
    "ml-IN": {
        name: "Malayalam",
        nativeName: "മലയാളം",
        scriptName: "Malayalam",
        scriptPattern: /[\u0D00-\u0D7F]/,
    },
    "mr-IN": {
        name: "Marathi",
        nativeName: "मराठी",
        scriptName: "Devanagari",
        scriptPattern: /[\u0900-\u097F]/,
    },
    "od-IN": {
        name: "Odia",
        nativeName: "ଓଡ଼ିଆ",
        scriptName: "Odia",
        scriptPattern: /[\u0B00-\u0B7F]/,
    },
    "pa-IN": {
        name: "Punjabi",
        nativeName: "ਪੰਜਾਬੀ",
        scriptName: "Gurmukhi",
        scriptPattern: /[\u0A00-\u0A7F]/,
    },
    "ta-IN": {
        name: "Tamil",
        nativeName: "தமிழ்",
        scriptName: "Tamil",
        scriptPattern: /[\u0B80-\u0BFF]/,
    },
    "te-IN": {
        name: "Telugu",
        nativeName: "తెలుగు",
        scriptName: "Telugu",
        scriptPattern: /[\u0C00-\u0C7F]/,
    },
};
export function isLanguageCode(value) {
    return LANGUAGE_CODES.includes(value);
}
/**
 * Maps app-level language choices to Sarvam API language codes.
 * Hinglish uses `hi-IN` with Devanagari Hindi + natural English words so
 * `/voices/clone` and Bulbul never reject romanized Indic text with HTTP 400.
 */
export function toSarvamLanguageCode(language) {
    return language === "hinglish" ? "hi-IN" : language;
}
