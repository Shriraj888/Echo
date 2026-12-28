export type VoiceAudioStats = {
  durationSec: number;
  rmsDbfs: number;
  peakDbfs: number;
  clipped: boolean;
  tooQuiet: boolean;
  tooShort: boolean;
  trimmedHeadMs: number;
  trimmedTailMs: number;
};

export type PreparedVoiceWav = {
  wavBlob: Blob;
  stats: VoiceAudioStats;
};

function toDbfs(linear: number): number {
  if (linear <= 1e-6) return -120;
  return 20 * Math.log10(linear);
}

/**
 * Finds speech start/end via 15 ms RMS frames relative to the clip's noise floor,
 * keeping gentle lead-in and breath-tail margins so first/last phonemes are never clipped.
 */
function trimSilence(
  samples: Float32Array,
  sampleRate: number
): { trimmed: Float32Array; headMs: number; tailMs: number } {
  const frameLen = Math.max(1, Math.round(sampleRate * 0.015)); // 15 ms
  const frameCount = Math.floor(samples.length / frameLen);
  if (frameCount < 4) {
    return { trimmed: samples, headMs: 0, tailMs: 0 };
  }

  const rmsList: number[] = new Array(frameCount);
  for (let f = 0; f < frameCount; f++) {
    let sum = 0;
    const base = f * frameLen;
    for (let i = 0; i < frameLen; i++) {
      const s = samples[base + i] ?? 0;
      sum += s * s;
    }
    rmsList[f] = Math.sqrt(sum / frameLen);
  }

  const sorted = [...rmsList].sort((a, b) => a - b);
  const floorIdx = Math.max(0, Math.floor(sorted.length * 0.15));
  const noiseFloor = sorted[floorIdx] ?? 0.002;
  const threshold = Math.max(noiseFloor * 2.8, 0.012);

  let startFrame = 0;
  while (startFrame < frameCount && (rmsList[startFrame] ?? 0) < threshold) {
    startFrame++;
  }
  let endFrame = frameCount - 1;
  while (endFrame > startFrame && (rmsList[endFrame] ?? 0) < threshold) {
    endFrame--;
  }

  // Fallback if entire clip stayed quiet — don't accidentally wipe it out.
  if (endFrame <= startFrame) {
    return { trimmed: samples, headMs: 0, tailMs: 0 };
  }

  const leadInSamples = Math.round(sampleRate * 0.12); // 120 ms lead-in
  const tailSamples = Math.round(sampleRate * 0.18); // 180 ms natural breath tail

  const startIdx = Math.max(0, startFrame * frameLen - leadInSamples);
  const endIdx = Math.min(samples.length, (endFrame + 1) * frameLen + tailSamples);

  const headMs = Math.round((startIdx / sampleRate) * 1000);
  const tailMs = Math.round(((samples.length - endIdx) / sampleRate) * 1000);

  return {
    trimmed: samples.subarray(startIdx, endIdx),
    headMs,
    tailMs,
  };
}

/**
 * Computes raw peak/RMS stats and applies linear, peak-safe normalization toward Sarvam's
 * documented sweet spot (-20 dBFS RMS, peak <= -3 dBFS) without dynamic compression,
 * preserving natural emotional emphasis, pauses, and energy.
 */
function normalizePreservingDynamics(input: Float32Array): {
  samples: Float32Array;
  rawPeakDbfs: number;
  rmsDbfs: number;
  peakDbfs: number;
  clipped: boolean;
  tooQuiet: boolean;
} {
  let rawPeak = 0;
  let sumSq = 0;
  for (let i = 0; i < input.length; i++) {
    const s = input[i] ?? 0;
    const abs = Math.abs(s);
    if (abs > rawPeak) rawPeak = abs;
    sumSq += s * s;
  }

  const rawRms = Math.sqrt(sumSq / Math.max(1, input.length));
  const rawPeakDbfs = toDbfs(rawPeak);
  const rawRmsDbfs = toDbfs(rawRms);
  const clipped = rawPeak >= 0.985;
  const tooQuiet = rawRmsDbfs < -40;

  // Target -20 dBFS RMS (middle of Sarvam's -23 to -18 dBFS range), capped at -3 dBFS peak.
  const targetRms = Math.pow(10, -20 / 20); // ~0.10
  const maxPeak = Math.pow(10, -3 / 20); // ~0.7079

  let gain = 1;
  if (rawRms > 1e-4 && rawPeak > 1e-4) {
    const desiredGain = targetRms / rawRms;
    const peakLimitedGain = maxPeak / rawPeak;
    // Cap boost at +18 dB so room noise isn't wildly amplified on whisper-quiet takes.
    const maxBoost = Math.pow(10, 18 / 20);
    gain = Math.min(desiredGain, peakLimitedGain, maxBoost);
  }

  const out = new Float32Array(input.length);
  let finalPeak = 0;
  let finalSumSq = 0;
  for (let i = 0; i < input.length; i++) {
    const s = Math.max(-1, Math.min(1, (input[i] ?? 0) * gain));
    out[i] = s;
    const abs = Math.abs(s);
    if (abs > finalPeak) finalPeak = abs;
    finalSumSq += s * s;
  }

  const finalRms = Math.sqrt(finalSumSq / Math.max(1, out.length));
  return {
    samples: out,
    rawPeakDbfs,
    rmsDbfs: toDbfs(finalRms),
    peakDbfs: toDbfs(finalPeak),
    clipped,
    tooQuiet,
  };
}

/**
 * Studio-conditions recorded audio for Instant Voice Cloning:
 * 1. Mixes down to mono.
 * 2. Applies a gentle 75 Hz high-pass filter (strips desk/AC rumble, preserves vocal warmth).
 * 3. Anti-aliased resample to 24 kHz (Sarvam's recommended 16–24 kHz range).
 * 4. Smart head/tail silence trim keeping natural breath margins.
 * 5. Linear peak-safe normalization to -20 dBFS RMS / <= -3 dBFS peak (keeps full emotion & dynamics).
 */
export async function prepareStudioVoiceWav(
  blob: Blob,
  targetSampleRate = 24000
): Promise<PreparedVoiceWav> {
  const arrayBuffer = await blob.arrayBuffer();
  const audioCtx = new AudioContext();
  let decoded: AudioBuffer;
  try {
    decoded = await audioCtx.decodeAudioData(arrayBuffer.slice(0));
  } finally {
    await audioCtx.close().catch(() => {});
  }

  // Mix down to mono
  const mono = new Float32Array(decoded.length);
  const channels = decoded.numberOfChannels;
  for (let ch = 0; ch < channels; ch++) {
    const data = decoded.getChannelData(ch);
    for (let i = 0; i < decoded.length; i++) {
      mono[i] = (mono[i] ?? 0) + (data[i] ?? 0) / channels;
    }
  }

  // Offline high-pass (75 Hz) + clean anti-aliased resampling to targetSampleRate
  const targetLength = Math.max(1, Math.ceil(decoded.duration * targetSampleRate));
  const offline = new OfflineAudioContext(1, targetLength, targetSampleRate);
  const sourceBuffer = offline.createBuffer(1, mono.length, decoded.sampleRate);
  sourceBuffer.getChannelData(0).set(mono);

  const source = offline.createBufferSource();
  source.buffer = sourceBuffer;

  const highPass = offline.createBiquadFilter();
  highPass.type = "highpass";
  highPass.frequency.value = 75;
  highPass.Q.value = 0.707;

  source.connect(highPass);
  highPass.connect(offline.destination);
  source.start(0);

  const rendered = await offline.startRendering();
  const renderedSamples = rendered.getChannelData(0);

  const { trimmed, headMs, tailMs } = trimSilence(renderedSamples, targetSampleRate);
  const normalized = normalizePreservingDynamics(trimmed);
  const durationSec = normalized.samples.length / targetSampleRate;

  return {
    wavBlob: encodePcm16Wav(normalized.samples, targetSampleRate),
    stats: {
      durationSec,
      rmsDbfs: normalized.rmsDbfs,
      peakDbfs: normalized.peakDbfs,
      clipped: normalized.clipped,
      tooQuiet: normalized.tooQuiet,
      tooShort: durationSec < 5,
      trimmedHeadMs: headMs,
      trimmedTailMs: tailMs,
    },
  };
}

export function encodePcm16Wav(samples: Float32Array, sampleRate: number): Blob {
  const dataBytes = samples.length * 2;
  const buffer = new ArrayBuffer(44 + dataBytes);
  const view = new DataView(buffer);

  writeAscii(view, 0, "RIFF");
  view.setUint32(4, 36 + dataBytes, true);
  writeAscii(view, 8, "WAVE");
  writeAscii(view, 12, "fmt ");
  view.setUint32(16, 16, true); // PCM chunk size
  view.setUint16(20, 1, true); // PCM format
  view.setUint16(22, 1, true); // mono
  view.setUint32(24, sampleRate, true);
  view.setUint32(28, sampleRate * 2, true); // byte rate
  view.setUint16(32, 2, true); // block align
  view.setUint16(34, 16, true); // bits per sample
  writeAscii(view, 36, "data");
  view.setUint32(40, dataBytes, true);

  let offset = 44;
  for (let i = 0; i < samples.length; i++) {
    const s = Math.max(-1, Math.min(1, samples[i] ?? 0));
    view.setInt16(offset, s < 0 ? s * 0x8000 : s * 0x7fff, true);
    offset += 2;
  }

  return new Blob([buffer], { type: "audio/wav" });
}

function writeAscii(view: DataView, offset: number, str: string): void {
  for (let i = 0; i < str.length; i++) {
    view.setUint8(offset + i, str.charCodeAt(i));
  }
}

/**
 * Decodes a base64 audio payload into a Blob object URL.
 * Throws a descriptive Error if the input is empty or malformed base64.
 */
export function base64ToBlobUrl(audioB64: string, mime = "audio/wav"): string {
  const cleaned = typeof audioB64 === "string" ? audioB64.trim() : "";
  if (!cleaned) {
    throw new Error("Audio data is empty.");
  }
  const commaIdx = cleaned.indexOf(",");
  const raw =
    cleaned.startsWith("data:") && commaIdx !== -1
      ? cleaned.slice(commaIdx + 1).trim()
      : cleaned;
  if (!raw) {
    throw new Error("Audio data is empty.");
  }
  let binary: string;
  try {
    binary = atob(raw);
  } catch {
    throw new Error("Audio data is malformed or corrupted.");
  }
  if (binary.length === 0) {
    throw new Error("Audio data is empty.");
  }
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  const blob = new Blob([bytes], { type: mime });
  return URL.createObjectURL(blob);
}
