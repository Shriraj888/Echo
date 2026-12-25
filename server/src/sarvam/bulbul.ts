import { CONFIG } from "../config.js";
import { toSarvamLanguageCode, type BulbulVoiceOption, type LanguageCode, type VoiceSource } from "../types.js";
import { readSarvamError, sarvamFetch, SarvamApiError } from "./client.js";
import { speakInClonedVoice } from "./voice.js";

/**
 * Curated Sarvam Bulbul v3 speakers (verified 2026-12-24 against POST /text-to-speech).
 * All IDs are lowercase and case-sensitive per Sarvam API docs.
 */
export const BULBUL_VOICES: readonly BulbulVoiceOption[] = [
  { id: "shubh", name: "Shubh", gender: "male", tone: "Warm, balanced", default: true },
  { id: "aditya", name: "Aditya", gender: "male", tone: "Calm & clear" },
  { id: "rahul", name: "Rahul", gender: "male", tone: "Deep & steady" },
  { id: "rohan", name: "Rohan", gender: "male", tone: "Confident & crisp" },
  { id: "priya", name: "Priya", gender: "female", tone: "Calm & firm" },
  { id: "ritu", name: "Ritu", gender: "female", tone: "Clear & natural" },
  { id: "neha", name: "Neha", gender: "female", tone: "Warm, expressive" },
  { id: "kavya", name: "Kavya", gender: "female", tone: "Bright & poised" },
] as const;

const BULBUL_SPEAKER_IDS = new Set<string>(BULBUL_VOICES.map((v) => v.id));

export function isValidBulbulSpeaker(speaker: string): boolean {
  return BULBUL_SPEAKER_IDS.has(speaker);
}

export function getPreviewLine(language: LanguageCode, speakerName?: string): string {
  const name = speakerName || "Echo";
  if (language === "hi-IN") {
    return `नमस्ते, मैं ${name} हूँ। एक छोटा सवाल — जो काम तय किया था, वो पूरा हुआ क्या?`;
  }
  if (language === "hinglish") {
    return `अरे, मैं ${name} बोल रहा हूँ, three hours आगे से। Quick check — तुम्हारा task पूरा हुआ या नहीं?`;
  }
  return `Hey, it's ${name}, calling from three hours ahead. Quick check — is your task done yet?`;
}

export async function speakWithBulbul(params: {
  speaker: string;
  text: string;
  language: LanguageCode;
  outputAudioCodec?: "wav" | "mp3" | "opus" | "flac";
}): Promise<{ audioB64: string; requestId?: string }> {
  const trimmedText = params.text.trim().slice(0, 2500);
  if (!trimmedText) {
    throw new SarvamApiError("Cannot synthesize empty text", 400, { code: "EMPTY_TEXT" });
  }

  const speaker = params.speaker.trim().toLowerCase();
  if (!isValidBulbulSpeaker(speaker)) {
    throw new SarvamApiError("Unsupported Bulbul speaker", 400, { code: "INVALID_SPEAKER" });
  }

  // Verified 2026-12-24 against live POST /text-to-speech with model=bulbul:v3.
  // Note: pitch/loudness/enable_preprocessing are not supported on bulbul:v3.
  const payload = {
    text: trimmedText,
    language_code: toSarvamLanguageCode(params.language),
    model: CONFIG.models.tts,
    speaker,
    speech_sample_rate: 24000,
    output_audio_codec: params.outputAudioCodec ?? "wav",
  };

  const { response, requestId } = await sarvamFetch("/text-to-speech", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(payload),
    timeoutMs: CONFIG.timeouts.tts,
    label: "tts.bulbul",
  });

  if (!response.ok) {
    throw await readSarvamError(response, "Failed to synthesize speech with Bulbul", requestId);
  }

  const json = (await response.json()) as {
    audios?: string[];
    request_id?: string;
  };

  const audioB64 = Array.isArray(json.audios) ? json.audios[0] : undefined;
  if (!audioB64 || typeof audioB64 !== "string") {
    throw new SarvamApiError("Sarvam Bulbul did not return audio", 502, {
      code: "MISSING_AUDIO",
      requestId: json.request_id ?? requestId,
    });
  }

  return {
    audioB64,
    requestId: json.request_id ?? requestId,
  };
}

export async function synthesizeSpeech(params: {
  voiceSource?: VoiceSource;
  voiceId?: string;
  speaker?: string;
  text: string;
  language: LanguageCode;
  outputAudioCodec?: "wav" | "mp3" | "opus" | "flac";
}): Promise<{ audioB64: string; requestId?: string }> {
  const source: VoiceSource =
    params.voiceSource ?? (params.speaker && !params.voiceId ? "bulbul" : "clone");

  if (source === "bulbul") {
    if (!params.speaker) {
      throw new SarvamApiError("Bulbul speaker is required", 400, { code: "MISSING_SPEAKER" });
    }
    return speakWithBulbul({
      speaker: params.speaker,
      text: params.text,
      language: params.language,
      outputAudioCodec: params.outputAudioCodec,
    });
  }

  if (!params.voiceId) {
    throw new SarvamApiError("voiceId is required for cloned voice", 400, { code: "MISSING_VOICE_ID" });
  }
  return speakInClonedVoice({
    voiceId: params.voiceId,
    text: params.text,
    language: params.language,
    outputAudioCodec: params.outputAudioCodec,
  });
}
