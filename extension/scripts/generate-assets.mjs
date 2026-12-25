/**
 * Generates clean PNG icons (16, 48, 128) and a subtle incoming-call ring.wav
 * with zero external dependencies using pure Node zlib + Buffer.
 */
import { mkdir, writeFile } from "node:fs/promises";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { deflateSync } from "node:zlib";

const extRoot = resolve(dirname(fileURLToPath(import.meta.url)), "..");

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c ^= buf[i];
    for (let k = 0; k < 8; k++) {
      c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    }
  }
  return (c ^ 0xffffffff) >>> 0;
}

function pngChunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const typeBuf = Buffer.from(type, "ascii");
  const crcBuf = Buffer.alloc(4);
  const combined = Buffer.concat([typeBuf, data]);
  crcBuf.writeUInt32BE(crc32(combined), 0);
  return Buffer.concat([len, typeBuf, data, crcBuf]);
}

function renderIconPng(size) {
  const raw = Buffer.alloc(size * (size * 4 + 1));
  const cx = size / 2;
  const cy = size / 2;
  const rOuter = size * 0.44;
  const rRing = size * 0.27;
  const rDot = size * 0.12;
  const stroke = Math.max(1.2, size * 0.065);

  for (let y = 0; y < size; y++) {
    const rowStart = y * (size * 4 + 1);
    raw[rowStart] = 0; // filter none
    for (let x = 0; x < size; x++) {
      const px = rowStart + 1 + x * 4;
      const dx = x + 0.5 - cx;
      const dy = y + 0.5 - cy;
      const d = Math.hypot(dx, dy);

      // Rounded dark background (#11141a)
      const cornerR = size * 0.22;
      const qx = Math.max(Math.abs(dx) - (size / 2 - cornerR), 0);
      const qy = Math.max(Math.abs(dy) - (size / 2 - cornerR), 0);
      const insideBg = Math.hypot(qx, qy) <= cornerR;

      if (!insideBg) {
        raw[px] = 0;
        raw[px + 1] = 0;
        raw[px + 2] = 0;
        raw[px + 3] = 0;
        continue;
      }

      // Base slate-dark background
      let r = 16;
      let g = 20;
      let b = 27;

      // Soft ambient amber glow inside outer circle
      if (d < rOuter) {
        const glow = Math.max(0, 1 - d / rOuter) * 0.18;
        r = Math.round(r + 245 * glow);
        g = Math.round(g + 166 * glow);
        b = Math.round(b + 35 * glow);
      }

      // Concentric amber ring (representing incoming voice / clock)
      const ringDist = Math.abs(d - rRing);
      if (ringDist < stroke * 0.75) {
        const alpha = Math.max(0, Math.min(1, 1 - (ringDist - stroke * 0.35) / (stroke * 0.4)));
        r = Math.round(r * (1 - alpha) + 245 * alpha);
        g = Math.round(g * (1 - alpha) + 166 * alpha);
        b = Math.round(b * (1 - alpha) + 35 * alpha);
      }

      // Solid center dot
      if (d < rDot + 0.6) {
        const alpha = Math.max(0, Math.min(1, rDot + 0.6 - d));
        r = Math.round(r * (1 - alpha) + 245 * alpha);
        g = Math.round(g * (1 - alpha) + 166 * alpha);
        b = Math.round(b * (1 - alpha) + 35 * alpha);
      }

      raw[px] = r;
      raw[px + 1] = g;
      raw[px + 2] = b;
      raw[px + 3] = 255;
    }
  }

  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(size, 0);
  ihdr.writeUInt32BE(size, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  ihdr[10] = 0;
  ihdr[11] = 0;
  ihdr[12] = 0;

  const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  return Buffer.concat([
    signature,
    pngChunk("IHDR", ihdr),
    pngChunk("IDAT", deflateSync(raw)),
    pngChunk("IEND", Buffer.alloc(0)),
  ]);
}

function generateRingWav() {
  // Calm, modern two-tone phone ring (2.4 s loop: 0.7 s soft chime + 1.7 s silence)
  const sampleRate = 24000;
  const durationSec = 2.4;
  const numSamples = Math.floor(sampleRate * durationSec);
  const dataBytes = numSamples * 2;
  const buf = Buffer.alloc(44 + dataBytes);

  buf.write("RIFF", 0);
  buf.writeUInt32LE(36 + dataBytes, 4);
  buf.write("WAVE", 8);
  buf.write("fmt ", 12);
  buf.writeUInt32LE(16, 16);
  buf.writeUInt16LE(1, 20); // PCM
  buf.writeUInt16LE(1, 22); // mono
  buf.writeUInt32LE(sampleRate, 24);
  buf.writeUInt32LE(sampleRate * 2, 28);
  buf.writeUInt16LE(2, 32);
  buf.writeUInt16LE(16, 34);
  buf.write("data", 36);
  buf.writeUInt32LE(dataBytes, 40);

  for (let i = 0; i < numSamples; i++) {
    const t = i / sampleRate;
    let sample = 0;
    // Two gentle overlapping pulses
    if (t < 0.28) {
      const env = Math.sin((t / 0.28) * Math.PI);
      sample = (Math.sin(2 * Math.PI * 523.25 * t) * 0.55 + Math.sin(2 * Math.PI * 659.25 * t) * 0.45) * env * 0.16;
    } else if (t >= 0.34 && t < 0.72) {
      const lt = t - 0.34;
      const env = Math.sin((lt / 0.38) * Math.PI);
      sample = (Math.sin(2 * Math.PI * 587.33 * t) * 0.5 + Math.sin(2 * Math.PI * 783.99 * t) * 0.5) * env * 0.14;
    }
    const clamped = Math.max(-1, Math.min(1, sample));
    buf.writeInt16LE(Math.round(clamped * 32767), 44 + i * 2);
  }
  return buf;
}

async function main() {
  const iconsDir = join(extRoot, "public", "icons");
  const fallbackDir = join(extRoot, "public", "fallback");
  await mkdir(iconsDir, { recursive: true });
  await mkdir(fallbackDir, { recursive: true });

  for (const size of [16, 48, 128]) {
    await writeFile(join(iconsDir, `icon${size}.png`), renderIconPng(size));
  }
  await writeFile(join(extRoot, "public", "ring.wav"), generateRingWav());
  await writeFile(
    join(fallbackDir, "README.txt"),
    "Optional pre-recorded fallback WAV clips for offline/API-failure playback.\n" +
      "Supported filenames: opening1.wav, opening2.wav, accept.wav, reject.wav, repeat.wav, fallbackProbe.wav\n"
  );
  console.log("[alibi-extension] generated icons and ring.wav in extension/public/");
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
