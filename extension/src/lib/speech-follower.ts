/**
 * Minimal Web Speech API types (not bundled in default TS DOM lib) plus a Unicode-safe
 * sequential word matcher for live teleprompter highlighting in English and Hindi.
 */

export interface SpeechRecognitionAlternativeLike {
  transcript: string;
  confidence: number;
}

export interface SpeechRecognitionResultLike {
  readonly length: number;
  readonly isFinal: boolean;
  [index: number]: SpeechRecognitionAlternativeLike;
}

export interface SpeechRecognitionResultListLike {
  readonly length: number;
  [index: number]: SpeechRecognitionResultLike;
}

export interface SpeechRecognitionEventLike extends Event {
  readonly resultIndex: number;
  readonly results: SpeechRecognitionResultListLike;
}

export interface SpeechRecognitionLike extends EventTarget {
  lang: string;
  continuous: boolean;
  interimResults: boolean;
  maxAlternatives: number;
  onresult: ((ev: SpeechRecognitionEventLike) => void) | null;
  onerror: ((ev: Event & { error?: string }) => void) | null;
  onend: (() => void) | null;
  start(): void;
  stop(): void;
  abort(): void;
}

type SpeechRecognitionCtor = new () => SpeechRecognitionLike;

export function getSpeechRecognitionCtor(): SpeechRecognitionCtor | null {
  const w = window as unknown as {
    SpeechRecognition?: SpeechRecognitionCtor;
    webkitSpeechRecognition?: SpeechRecognitionCtor;
  };
  return w.SpeechRecognition ?? w.webkitSpeechRecognition ?? null;
}

const NUMBER_ALIASES: Record<string, string> = {
  "0": "zero",
  "1": "one",
  "2": "two",
  "3": "three",
  "4": "four",
  "5": "five",
  "6": "six",
  "7": "seven",
  "8": "eight",
  "9": "nine",
  "10": "ten",
  "12": "twelve",
};

/** Preserve letters, combining marks (essential for Devanagari matras), and digits. */
export function normalizeToken(raw: string): string {
  const cleaned = raw
    .toLowerCase()
    .replace(/[^\p{L}\p{M}\p{N}]/gu, "")
    .trim();
  return NUMBER_ALIASES[cleaned] ?? cleaned;
}

export function tokenizeText(text: string): string[] {
  return text
    .split(/[\s—–-]+/)
    .map(normalizeToken)
    .filter(Boolean);
}

function editDistance(a: string, b: string): number {
  const m = a.length;
  const n = b.length;
  if (Math.abs(m - n) > 2) return 99;
  const prev = new Array<number>(n + 1);
  const curr = new Array<number>(n + 1);
  for (let j = 0; j <= n; j++) prev[j] = j;
  for (let i = 1; i <= m; i++) {
    curr[0] = i;
    for (let j = 1; j <= n; j++) {
      const cost = a[i - 1] === b[j - 1] ? 0 : 1;
      curr[j] = Math.min(
        (prev[j] ?? 99) + 1,
        (curr[j - 1] ?? 99) + 1,
        (prev[j - 1] ?? 99) + cost
      );
    }
    for (let j = 0; j <= n; j++) prev[j] = curr[j] ?? 99;
  }
  return prev[n] ?? 99;
}

export function tokensRoughlyMatch(expected: string, spoken: string): boolean {
  if (!expected || !spoken) return false;
  if (expected === spoken) return true;
  if (expected.length >= 3 && spoken.length >= 3) {
    // Prefix match catches slight suffix differences (e.g. "helping"/"helps", Hindi inflections)
    if (expected.slice(0, 3) === spoken.slice(0, 3) && Math.abs(expected.length - spoken.length) <= 3) {
      return true;
    }
  }
  const dist = editDistance(expected, spoken);
  if (expected.length >= 6) return dist <= 2;
  if (expected.length >= 3) return dist <= 1;
  return false;
}

/**
 * Advances the cursor monotonically through `expectedTokens` using the newly heard `spokenTokens`.
 * Requires stricter evidence for skipping ahead (> 1 word) so common short words never jump to the end.
 */
export function advanceReadingCursor(
  expectedTokens: string[],
  spokenTokens: string[],
  currentCursor: number,
  maxLookahead = 4
): number {
  let cursor = currentCursor;
  if (cursor >= expectedTokens.length || spokenTokens.length === 0) {
    return cursor;
  }

  for (let sIdx = 0; sIdx < spokenTokens.length && cursor < expectedTokens.length; sIdx++) {
    const spoken = spokenTokens[sIdx]!;

    // 1. Direct match on the current expected word
    if (tokensRoughlyMatch(expectedTokens[cursor]!, spoken)) {
      cursor++;
      continue;
    }

    // 2. Gentle lookahead (handles a single skipped/misheard word)
    const maxOffset = Math.min(maxLookahead, expectedTokens.length - cursor - 1);
    for (let offset = 1; offset <= maxOffset; offset++) {
      const candidate = expectedTokens[cursor + offset]!;
      if (!tokensRoughlyMatch(candidate, spoken)) continue;

      const nextSpoken = spokenTokens[sIdx + 1];
      const nextExpected = expectedTokens[cursor + offset + 1];
      const confirmedByPair =
        Boolean(nextSpoken && nextExpected && tokensRoughlyMatch(nextExpected, nextSpoken));
      const isDistinctive = offset <= 2 && candidate.length >= 4;

      if (confirmedByPair || isDistinctive) {
        cursor = cursor + offset + 1;
        break;
      }
    }
  }

  return cursor;
}
