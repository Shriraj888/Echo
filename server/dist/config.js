import "dotenv/config";
export const CONFIG = {
    host: process.env.HOST || "127.0.0.1",
    port: Number.isFinite(Number(process.env.PORT)) && Number(process.env.PORT) > 0 ? Number(process.env.PORT) : 8787,
    sarvamBaseUrl: (process.env.SARVAM_BASE_URL || "https://api.sarvam.ai").replace(/\/+$/, ""),
    extensionOrigin: process.env.EXTENSION_ORIGIN || "",
    // Model IDs (verified against Sarvam API docs 2026-12-24; Token Factory verify added 2026-12-29)
    models: {
        prism: "sarvam-prism",
        verify: process.env.TOKEN_FACTORY_VERIFY_MODEL?.trim() || "gemma4",
        stt: "saaras:v4",
        chat: "sarvam-105b-conversations",
        tts: "bulbul:v3",
    },
    tokenFactoryVerifyEnabled: (process.env.TOKEN_FACTORY_VERIFY_ENABLED ?? "true").trim().toLowerCase() !== "false",
    // Decision thresholds (single config file — tune via eval/)
    thresholds: {
        driftTrigger: 0.65,
        solidAccept: 0.6,
        weakReject: 0.6,
        repeatedReject: 0.7,
        // Verify ambiguous or borderline Stage-1 Prism scores with Token Factory
        verifyBandMin: 0.35,
        verifyBandMax: 0.85,
    },
    // Timeouts (ms)
    timeouts: {
        classify: 2500,
        verify: 2000,
        analyzeExcuse: 3500,
        followUp: 4500,
        stt: 15000,
        voiceClone: 15000,
        tts: 15000,
        voiceCreate: 25000,
        voiceDelete: 10000,
        judgePrism: 5000,
    },
    // Upload and safety limits
    maxUploadBytes: 10 * 1024 * 1024, // 10 MB
    rateLimitWindowMs: 60 * 1000,
    rateLimitMaxRequests: 180,
};
export function getSarvamApiKey() {
    const key = process.env.SARVAM_API_KEY?.trim();
    if (!key || key === "your_sarvam_api_key_here") {
        throw new Error("SARVAM_API_KEY is not configured in server/.env");
    }
    return key;
}
export function isSarvamConfigured() {
    const key = process.env.SARVAM_API_KEY?.trim();
    return Boolean(key && key !== "your_sarvam_api_key_here");
}
