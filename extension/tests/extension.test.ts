import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { canTransitionCallPhase } from "../src/background/calls";
import {
  getProtectedSiteCategory,
  getSensitiveSiteCategory,
  isAllowlistedHost,
  isInspectableTab,
  isSensitiveHost,
} from "../src/background/drift";
import {
  withDriftStart,
  withExcuse,
  withFlushedDrift,
  withGrace,
  withPausedTimer,
  withResumedTimer,
} from "../src/background/session";
import { CONFIG } from "../src/lib/config";
import {
  advanceReadingCursor,
  normalizeToken,
  tokenizeText,
  tokensRoughlyMatch,
} from "../src/lib/speech-follower";
import { MAX_CLASSIFY_CACHE_ENTRIES, pruneClassifyCache } from "../src/lib/storage";
import { computeSummaryMetrics, formatDurationShort } from "../src/lib/summary";
import {
  LANGUAGE_OPTIONS,
  type ActiveCall,
  type ClassifyCacheEntry,
  type LanguageCode,
  type Session,
  type SessionSummary,
} from "../src/lib/types";

function makeSession(overrides: Partial<Session> = {}): Session {
  return {
    task: "Write unit tests",
    startedAt: 1_000_000,
    durationMin: 25,
    endsAt: 1_000_000 + 25 * 60_000,
    language: "en-IN",
    callsMade: 0,
    driftCount: 0,
    driftMs: 0,
    driftedHosts: [],
    breakUsed: false,
    excuses: [],
    grace: {},
    ...overrides,
  };
}

function makeSummary(overrides: Partial<SessionSummary> = {}): SessionSummary {
  const startedAt = 1_000_000;
  return {
    task: "Ship reliability fixes",
    startedAt,
    durationMin: 25,
    endedAt: startedAt + 25 * 60_000,
    language: "en-IN",
    completed: true,
    callsMade: 0,
    driftCount: 0,
    driftMs: 0,
    driftedHosts: [],
    callPausedMs: 0,
    breakUsed: false,
    excuses: [],
    ...overrides,
  };
}

describe("calls.ts — canTransitionCallPhase", () => {
  const ALL_PHASES: readonly ActiveCall["phase"][] = [
    "RINGING",
    "SPEAKING",
    "LISTENING",
    "JUDGING",
    "ACCEPT",
    "REJECT",
  ];

  const EXPECTED_ALLOWED: Record<ActiveCall["phase"], readonly ActiveCall["phase"][]> = {
    RINGING: ["SPEAKING", "LISTENING", "ACCEPT", "REJECT"],
    SPEAKING: ["SPEAKING", "LISTENING", "JUDGING", "REJECT"],
    LISTENING: ["LISTENING", "JUDGING", "REJECT"],
    JUDGING: ["SPEAKING", "LISTENING", "ACCEPT", "REJECT"],
    ACCEPT: [],
    REJECT: [],
  };

  test("matches the full 6x6 phase transition matrix", () => {
    for (const from of ALL_PHASES) {
      const allowed = new Set(EXPECTED_ALLOWED[from]);
      for (const to of ALL_PHASES) {
        assert.equal(
          canTransitionCallPhase(from, to),
          allowed.has(to),
          `Expected ${from} -> ${to} to be ${allowed.has(to)}`
        );
      }
    }
  });

  test("rejects all transitions out of terminal ACCEPT and REJECT including self-transitions", () => {
    for (const to of ALL_PHASES) {
      assert.equal(canTransitionCallPhase("ACCEPT", to), false, `ACCEPT -> ${to}`);
      assert.equal(canTransitionCallPhase("REJECT", to), false, `REJECT -> ${to}`);
    }
  });

  test("rejects backward transitions", () => {
    assert.equal(canTransitionCallPhase("SPEAKING", "RINGING"), false);
    assert.equal(canTransitionCallPhase("LISTENING", "RINGING"), false);
    assert.equal(canTransitionCallPhase("LISTENING", "SPEAKING"), false);
    assert.equal(canTransitionCallPhase("JUDGING", "RINGING"), false);
  });
});

describe("storage.ts — pruneClassifyCache", () => {
  function makeCache(count: number, startAt = 1_000): Record<string, ClassifyCacheEntry> {
    const cache: Record<string, ClassifyCacheEntry> = {};
    for (let i = 0; i < count; i++) {
      cache[`host-${i}.example`] = {
        label: i % 2 === 0 ? "on_task" : "drifting",
        pDrift: i % 2 === 0 ? 0.1 : 0.9,
        at: startAt + i * 100,
      };
    }
    return cache;
  }

  test("MAX_CLASSIFY_CACHE_ENTRIES is 200", () => {
    assert.equal(MAX_CLASSIFY_CACHE_ENTRIES, 200);
  });

  test("leaves caches under or equal to cap unchanged", () => {
    const under = makeCache(10);
    assert.equal(pruneClassifyCache(under), under);

    const exact = makeCache(MAX_CLASSIFY_CACHE_ENTRIES);
    assert.equal(pruneClassifyCache(exact), exact);
    assert.equal(Object.keys(pruneClassifyCache(exact)).length, MAX_CLASSIFY_CACHE_ENTRIES);
  });

  test("evicts oldest entries by `at` and preserves newest when over cap", () => {
    const cache = makeCache(MAX_CLASSIFY_CACHE_ENTRIES + 5, 10_000);
    const pruned = pruneClassifyCache(cache);
    const keys = Object.keys(pruned);

    assert.equal(keys.length, MAX_CLASSIFY_CACHE_ENTRIES);
    for (let i = 0; i < 5; i++) {
      assert.equal(pruned[`host-${i}.example`], undefined, `oldest host-${i}.example evicted`);
    }
    for (let i = 5; i < MAX_CLASSIFY_CACHE_ENTRIES + 5; i++) {
      assert.deepEqual(pruned[`host-${i}.example`], cache[`host-${i}.example`]);
    }
  });

  test("handles custom maxEntries and non-positive limits", () => {
    const cache: Record<string, ClassifyCacheEntry> = {
      middle: { label: "unsure", pDrift: 0.5, at: 200 },
      oldest: { label: "on_task", pDrift: 0.1, at: 100 },
      newest: { label: "drifting", pDrift: 0.95, at: 300 },
    };

    const pruned = pruneClassifyCache(cache, 2);
    assert.deepEqual(Object.keys(pruned).sort(), ["middle", "newest"]);
    assert.deepEqual(pruneClassifyCache(cache, 0), {});
    assert.deepEqual(pruneClassifyCache(cache, -5), {});
  });
});

describe("session.ts — pure session state helpers", () => {
  test("withDriftStart increments count, normalizes/dedupes hosts, caps at 10, and flushes prior span", () => {
    const base = makeSession({ driftMs: 1_000, driftStartedAt: 2_000 });
    const first = withDriftStart(base, "  YouTube.COM  ", 5_000);

    assert.equal(first.driftCount, 1);
    assert.equal(first.driftMs, 4_000); // 1_000 + (5_000 - 2_000)
    assert.equal(first.driftStartedAt, 5_000);
    assert.deepEqual(first.driftedHosts, ["youtube.com"]);
    assert.equal(base.driftCount, 0); // immutable

    const duplicate = withDriftStart(first, "youtube.com", 7_500);
    assert.equal(duplicate.driftCount, 2);
    assert.equal(duplicate.driftMs, 6_500);
    assert.deepEqual(duplicate.driftedHosts, ["youtube.com"]);

    let capped = makeSession();
    for (let i = 0; i < 12; i++) {
      capped = withDriftStart(capped, `site-${i}.example`, 1_000 + i * 100);
    }
    assert.equal(capped.driftedHosts?.length, 10);
    assert.equal(capped.driftedHosts?.[0], "site-0.example");
    assert.equal(capped.driftedHosts?.[9], "site-9.example");
    assert.equal(capped.driftCount, 12);
  });

  test("withFlushedDrift accumulates elapsed drift, clamps negative delta, and is idempotent", () => {
    const active = makeSession({ driftMs: 500, driftStartedAt: 10_000 });
    const flushed = withFlushedDrift(active, 14_250);

    assert.equal(flushed.driftMs, 4_750);
    assert.equal("driftStartedAt" in flushed, false);
    assert.equal(active.driftStartedAt, 10_000); // immutable

    const secondFlush = withFlushedDrift(flushed, 99_999);
    assert.equal(secondFlush, flushed);

    const skewed = withFlushedDrift(makeSession({ driftMs: 300, driftStartedAt: 10_000 }), 8_000);
    assert.equal(skewed.driftMs, 300);
    assert.equal("driftStartedAt" in skewed, false);
  });

  test("withPausedTimer captures remaining ms, clamps at 0, and is idempotent", () => {
    const base = makeSession({ endsAt: 100_000 });
    const { session: paused, didPause } = withPausedTimer(base, 40_000);

    assert.equal(didPause, true);
    assert.equal(paused.callPausedAt, 40_000);
    assert.equal(paused.callRemainingMs, 60_000);

    const retry = withPausedTimer(paused, 55_000);
    assert.equal(retry.didPause, false);
    assert.equal(retry.session, paused);

    const expired = withPausedTimer(makeSession({ endsAt: 10_000 }), 25_000);
    assert.equal(expired.didPause, true);
    assert.equal(expired.session.callRemainingMs, 0);
  });

  test("withResumedTimer shifts endsAt, tracks paused total, enforces 1s floor, and is idempotent", () => {
    const base = makeSession({ endsAt: 100_000 });
    const noop = withResumedTimer(base, 120_000);
    assert.equal(noop.nextEndsAt, null);
    assert.equal(noop.session, base);

    const { session: paused } = withPausedTimer(base, 40_000);
    const { session: resumed, nextEndsAt } = withResumedTimer(paused, 75_000);

    assert.equal(nextEndsAt, 135_000); // 75_000 + 60_000 remaining
    assert.equal(resumed.endsAt, 135_000);
    assert.equal(resumed.callPausedTotalMs, 35_000);
    assert.equal("callPausedAt" in resumed, false);
    assert.equal("callRemainingMs" in resumed, false);

    // Calling again is a no-op
    assert.equal(withResumedTimer(resumed, 90_000).nextEndsAt, null);

    // Zero remaining enforces 1_000 ms floor
    const atZero = makeSession({ endsAt: 50_000, callPausedAt: 50_000, callRemainingMs: 0 });
    const floorResumed = withResumedTimer(atZero, 80_000);
    assert.equal(floorResumed.nextEndsAt, 81_000);
    assert.equal(floorResumed.session.callPausedTotalMs, 30_000);

    // Falls back to endsAt - callPausedAt if callRemainingMs is absent
    const fallback = makeSession({ endsAt: 50_000, callPausedAt: 42_000 });
    const fallbackResumed = withResumedTimer(fallback, 60_000);
    assert.equal(fallbackResumed.nextEndsAt, 68_000);
  });

  test("withGrace records case-insensitive host expiry without losing existing entries", () => {
    const base = makeSession({ grace: { "docs.example": 999_000 } });
    const now = 1_000_000;
    const { session: updated, expiry } = withGrace(base, "Reddit.COM", now);

    assert.equal(expiry, now + CONFIG.graceMs);
    assert.equal(updated.grace["reddit.com"], now + CONFIG.graceMs);
    assert.equal(updated.grace["docs.example"], 999_000);
    assert.equal("reddit.com" in base.grace, false);
  });

  test("withExcuse appends entries immutably with timestamp and verdict", () => {
    const base = makeSession();
    const s1 = withExcuse(
      base,
      { text: "Checking API docs", host: "developer.mozilla.org", verdict: "accept" },
      1_000
    );
    const s2 = withExcuse(
      s1,
      { text: "Just one meme", host: "reddit.com", verdict: "reject" },
      2_000
    );

    assert.equal(base.excuses.length, 0);
    assert.equal(s1.excuses.length, 1);
    assert.equal(s2.excuses.length, 2);
    assert.deepEqual(s2.excuses, [
      { at: 1_000, text: "Checking API docs", host: "developer.mozilla.org", verdict: "accept" },
      { at: 2_000, text: "Just one meme", host: "reddit.com", verdict: "reject" },
    ]);
  });
});

describe("speech-follower.ts — Unicode-safe tokenizing and reading cursor", () => {
  test("normalizeToken preserves English letters, Devanagari combining marks, and maps number aliases", () => {
    assert.equal(normalizeToken("Hello!"), "hello");
    assert.equal(normalizeToken("focus,"), "focus");
    assert.equal(normalizeToken("हिन्दी।"), "हिन्दी");
    assert.equal(normalizeToken("मेरा!"), "मेरा");
    assert.equal(normalizeToken("ध्यान?"), "ध्यान");
    assert.equal(normalizeToken("0"), "zero");
    assert.equal(normalizeToken("5"), "five");
    assert.equal(normalizeToken("10"), "ten");
    assert.equal(normalizeToken("12"), "twelve");
    assert.equal(normalizeToken("25"), "25");
    assert.equal(normalizeToken("..."), "");
  });

  test("tokenizeText splits on whitespace and dashes and filters empty tokens", () => {
    assert.deepEqual(tokenizeText("Step 1 — focus-now, please!"), [
      "step",
      "one",
      "focus",
      "now",
      "please",
    ]);
    assert.deepEqual(tokenizeText("मेरा ध्यान – 2 मिनट"), [
      "मेरा",
      "ध्यान",
      "two",
      "मिनट",
    ]);
    assert.deepEqual(tokenizeText("  ---  ...  "), []);
  });

  test("tokensRoughlyMatch handles exact, prefix, edit distance, and rejects unrelated/short mismatches", () => {
    assert.equal(tokensRoughlyMatch("focus", "focus"), true);
    assert.equal(tokensRoughlyMatch("हिन्दी", "हिन्दी"), true);
    assert.equal(tokensRoughlyMatch("helping", "helps"), true);
    assert.equal(tokensRoughlyMatch("session", "sesion"), true);
    assert.equal(tokensRoughlyMatch("timer", "timr"), true);
    assert.equal(tokensRoughlyMatch("", "focus"), false);
    assert.equal(tokensRoughlyMatch("focus", ""), false);
    assert.equal(tokensRoughlyMatch("to", "at"), false);
    assert.equal(tokensRoughlyMatch("is", "in"), false);
    assert.equal(tokensRoughlyMatch("alpha", "omega"), false);
  });

  test("advanceReadingCursor advances monotonically in English and Devanagari", () => {
    const en = tokenizeText("Keep your focus steady on the task");
    assert.equal(advanceReadingCursor(en, ["keep", "your", "focus"], 0), 3);
    assert.equal(advanceReadingCursor(en, ["keep", "your"], 3), 3); // monotonic
    assert.equal(advanceReadingCursor(en, [], 2), 2);
    assert.equal(advanceReadingCursor(en, ["task"], en.length), en.length);

    const hi = tokenizeText("मेरा ध्यान अपने काम पर रखना है");
    assert.equal(advanceReadingCursor(hi, ["मेरा", "ध्यान", "अपने"], 0), 3);
  });

  test("advanceReadingCursor ignores false jumps on short common words", () => {
    const expected = tokenizeText("we are going to finish to win");
    // Hearing "to" right at cursor 0 must NOT jump ahead to index 3
    assert.equal(advanceReadingCursor(expected, ["to"], 0), 0);

    const expected2 = tokenizeText("alpha beta the gamma the end");
    // A single short "the" at offset 2 should not trigger a jump
    assert.equal(advanceReadingCursor(expected2, ["the"], 0), 0);
  });

  test("advanceReadingCursor skips a missed word safely and respects maxLookahead bound", () => {
    const expected = tokenizeText("start reading this important paragraph carefully");
    // Offset 1 with distinctive word (len >= 4) skips "reading"
    assert.equal(advanceReadingCursor(expected, ["this"], 1), 3);

    // Pair confirmation allows skipping ahead even beyond offset 2 within maxLookahead
    assert.equal(advanceReadingCursor(expected, ["paragraph", "carefully"], 1, 4), 6);

    // Bounded lookahead: single word at offset 5 never jumps; pair confirms only when within maxLookahead
    const far = tokenizeText("one two three four five helicopter landing");
    assert.equal(advanceReadingCursor(far, ["helicopter"], 0, 5), 0);
    assert.equal(advanceReadingCursor(far, ["helicopter", "landing"], 0, 4), 0);
    assert.equal(advanceReadingCursor(far, ["helicopter", "landing"], 0, 5), 7);
  });
});

describe("summary.ts — computeSummaryMetrics & 12-language localization", () => {
  test("formatDurationShort formats seconds, minutes, hours, and clamps negatives", () => {
    assert.equal(formatDurationShort(-500), "0s");
    assert.equal(formatDurationShort(42_000), "42s");
    assert.equal(formatDurationShort(125_000), "2m 5s");
    assert.equal(formatDurationShort(6 * 60_000 + 20_000), "6m");
    assert.equal(formatDurationShort(2 * 3_600_000), "2h");
    assert.equal(formatDurationShort(3_600_000 + 15 * 60_000), "1h 15m");
  });

  test("computes tiers, themes, focusPct, call pause subtraction, and excuse counts accurately", () => {
    const lockedIn = computeSummaryMetrics(makeSummary());
    assert.equal(lockedIn.tier, "locked_in");
    assert.equal(lockedIn.theme, "sea");
    assert.equal(lockedIn.focusPct, 100);

    const steadySelf = computeSummaryMetrics(makeSummary({ driftCount: 1, driftMs: 60_000 }));
    assert.equal(steadySelf.tier, "steady");
    assert.equal(steadySelf.theme, "sky");
    assert.equal(steadySelf.focusPct, 96);

    const steadyCall = computeSummaryMetrics(
      makeSummary({
        callsMade: 1,
        driftCount: 0, // should clamp >= callsMade
        excuses: [
          { at: 1, text: "First", host: "yt.com", verdict: "probe" },
          { at: 2, text: "Docs", host: "yt.com", verdict: "accept" },
        ],
      })
    );
    assert.equal(steadyCall.tier, "steady");
    assert.equal(steadyCall.driftCount, 1);
    assert.equal(steadyCall.acceptedCount, 1);
    assert.equal(steadyCall.rejectedCount, 0);

    const tested = computeSummaryMetrics(
      makeSummary({
        callsMade: 2,
        excuses: [
          { at: 1, text: "No", host: "x.com", verdict: "reject" },
          { at: 2, text: "Yes", host: "docs.com", verdict: "accept" },
        ],
      })
    );
    assert.equal(tested.tier, "tested");
    assert.equal(tested.theme, "sky");

    const turbulent = computeSummaryMetrics(
      makeSummary({
        callsMade: 1,
        callPausedMs: 5 * 60_000, // 25m - 5m = 20m elapsed
        driftMs: 10 * 60_000, // 50% drift ratio
        excuses: [
          { at: 1, text: "A", host: "x.com", verdict: "reject" },
          { at: 2, text: "B", host: "y.com", verdict: "reject" },
        ],
      })
    );
    assert.equal(turbulent.tier, "turbulent");
    assert.equal(turbulent.theme, "coral");
    assert.equal(turbulent.elapsedMs, 20 * 60_000);
    assert.equal(turbulent.focusPct, 50);

    const clamped = computeSummaryMetrics(
      makeSummary({ driftMs: 999 * 60_000, completed: false, callsMade: 3 })
    );
    assert.equal(clamped.focusPct, 0);
    assert.equal(clamped.tier, "turbulent");
    assert.equal(clamped.theme, "coral");
    assert.equal(clamped.completed, false);

    // Unknown language falls back safely to en-IN
    const fallbackLang = computeSummaryMetrics(
      makeSummary({ language: "xx-XX" as LanguageCode })
    );
    assert.equal(fallbackLang.language, "en-IN");
  });

  test("covers all 12 LANGUAGE_OPTIONS across every summary state without unexpected English fallback", () => {
    assert.equal(LANGUAGE_OPTIONS.length, 12);

    const scenarios: Array<{ name: string; overrides: Partial<SessionSummary> }> = [
      { name: "early", overrides: { completed: false, endedAt: 1_000_000 + 8 * 60_000 } },
      { name: "locked_in", overrides: { completed: true, callsMade: 0, driftCount: 0 } },
      { name: "steady_self", overrides: { completed: true, callsMade: 0, driftCount: 1 } },
      { name: "steady_call", overrides: { completed: true, callsMade: 1, driftCount: 1 } },
      { name: "tested", overrides: { completed: true, callsMade: 2, driftCount: 2 } },
      { name: "turbulent", overrides: { completed: true, callsMade: 3, driftCount: 3 } },
    ];

    for (const scenario of scenarios) {
      const english = computeSummaryMetrics(
        makeSummary({ ...scenario.overrides, language: "en-IN" })
      );

      for (const option of LANGUAGE_OPTIONS) {
        const metrics = computeSummaryMetrics(
          makeSummary({ ...scenario.overrides, language: option.code })
        );

        assert.equal(metrics.language, option.code, `${option.code}/${scenario.name} language`);
        assert.ok(metrics.badge.trim().length > 0, `${option.code}/${scenario.name} badge empty`);
        assert.ok(
          metrics.headline.trim().length > 0,
          `${option.code}/${scenario.name} headline empty`
        );
        assert.ok(
          metrics.subtitle.trim().length > 0,
          `${option.code}/${scenario.name} subtitle empty`
        );

        if (option.code !== "en-IN") {
          assert.notEqual(
            metrics.headline,
            english.headline,
            `${option.code}/${scenario.name} headline unexpectedly matched English`
          );
          assert.notEqual(
            metrics.subtitle,
            english.subtitle,
            `${option.code}/${scenario.name} subtitle unexpectedly matched English`
          );
          // Hinglish intentionally reuses short English badge labels while localizing headline/subtitle.
          if (option.code !== "hinglish") {
            assert.notEqual(
              metrics.badge,
              english.badge,
              `${option.code}/${scenario.name} badge unexpectedly matched English`
            );
          }
        }
      }
    }
  });
});

describe("drift.ts — sensitive & important site protection", () => {
  test("protects government, military, banking, payment, auth, vault, and health domains", () => {
    const protectedHosts = [
      // Government & military TLDs / ccTLDs
      "irs.gov",
      "www.usa.gov.",
      "incometax.gov.in",
      "digilocker.gov.in",
      "parivahan.gov.in",
      "nta.nic.in",
      "gov.uk",
      "service.gov.uk",
      "service.gov.au",
      "canada.gc.ca",
      "impots.gouv.fr",
      "nta.go.jp",
      "defense.mil",
      "europa.eu",
      "who.int",
      "nhs.uk",
      // Banks, regulators, brokerages & payments
      "sbi.bank.in",
      "onlinesbi.sbi",
      "retail.hdfcbank.com",
      "chase.com",
      "bankofamerica.com",
      "barclays.co.uk",
      "mybank.example.bank",
      "portal.example.fin.in",
      "rbi.org.in",
      "npci.org.in",
      "zerodha.com",
      "paypal.com",
      "checkout.stripe.com",
      "irctc.co.in",
      // Sensitive subdomains on arbitrary hosts
      "netbanking.somebank.co",
      "onlinebanking.regional.org",
      "checkout.shop.example",
      "sso.company.example",
      "login.service.example",
      "2fa.service.example",
      "vault.bitwarden.com",
      "accounts.google.com",
    ];
    for (const host of protectedHosts) {
      assert.equal(isAllowlistedHost(host), true, `Expected protected host: ${host}`);
    }
    assert.equal(isSensitiveHost("incometax.gov.in"), true);
    assert.equal(isSensitiveHost("checkout.randomstore.com"), true);
    assert.equal(getSensitiveSiteCategory("incometax.gov.in"), "government");
    assert.equal(getSensitiveSiteCategory("gov.uk"), "government");
    assert.equal(getSensitiveSiteCategory("retail.hdfcbank.com"), "banking");
    assert.equal(getSensitiveSiteCategory("checkout.randomstore.com"), "banking");
    assert.equal(getSensitiveSiteCategory("bitwarden.com"), "security");
    assert.equal(getSensitiveSiteCategory("login.service.example"), "security");
    assert.equal(getSensitiveSiteCategory("mail.proton.me"), "email");
    assert.equal(getSensitiveSiteCategory("nhs.uk"), "health");
    assert.equal(getSensitiveSiteCategory("github.com"), null);
    assert.equal(getSensitiveSiteCategory("youtube.com"), null);
    assert.equal(getProtectedSiteCategory("github.com"), "important");
    assert.equal(getProtectedSiteCategory("stackoverflow.com"), "important");
    assert.equal(getProtectedSiteCategory("developer.mozilla.org"), "important");
    assert.equal(getProtectedSiteCategory("localhost"), "local");
    assert.equal(getProtectedSiteCategory("127.0.0.1"), "local");
    assert.equal(getProtectedSiteCategory("incometax.gov.in"), "government");
    assert.equal(getProtectedSiteCategory("youtube.com"), null);
  });

  test("does not falsely allowlist normal distraction or lookalike sites", () => {
    const normalHosts = [
      "youtube.com",
      "reddit.com",
      "x.com",
      "instagram.com",
      "go.com",
      "notgithub.com",
      "governor-game.com",
      "foodbank.org",
      "id.wikipedia.org",
      "author.blog.com",
      "mybankingmemes.com",
    ];
    for (const host of normalHosts) {
      assert.equal(isSensitiveHost(host), false, `False positive sensitive host: ${host}`);
      assert.equal(isAllowlistedHost(host), false, `False positive allowlisted host: ${host}`);
    }
  });

  test("isInspectableTab returns false for bank/gov/incognito tabs and true for normal sites", () => {
    assert.equal(
      isInspectableTab({ id: 1, url: "https://incometax.gov.in/iec/foportal/", incognito: false } as chrome.tabs.Tab),
      false
    );
    assert.equal(
      isInspectableTab({ id: 2, url: "https://retail.onlinesbi.sbi/retail/login.htm", incognito: false } as chrome.tabs.Tab),
      false
    );
    assert.equal(
      isInspectableTab({ id: 3, url: "https://www.youtube.com/watch?v=abc", incognito: false } as chrome.tabs.Tab),
      true
    );
    assert.equal(
      isInspectableTab({ id: 4, url: "https://www.youtube.com/watch?v=abc", incognito: true } as chrome.tabs.Tab),
      false
    );
  });
});
