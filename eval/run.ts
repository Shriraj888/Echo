/**
 * Eval runner for Echo tab classification and excuse judging.
 * Calls the running local server (default http://localhost:8787) for /api/classify
 * and imports judgeExcuseWithPrism + decideVerdict directly from ../server/src
 * so the benchmark always tests the real judging code and thresholds.
 *
 * Usage:
 *   npm run eval
 */
import { readFile } from "node:fs/promises";
import { resolve } from "node:path";
import dotenv from "dotenv";
import type { ExcuseHistoryItem } from "../server/src/types.js";

dotenv.config({ path: resolve(process.cwd(), "../server/.env") });

type TabCase = {
  task: string;
  host: string;
  title: string;
  channel?: string;
  dom?: {
    heading?: string;
    description?: string;
    excerpt?: string;
    contentType?: string;
  };
  expected: "on_task" | "unsure" | "drifting";
  holdout?: boolean;
};

type ExcuseCase = {
  task: string;
  host?: string;
  title: string;
  excuse: string;
  previous: string[];
  round?: 1 | 2;
  firstExcuse?: string;
  probeQuestion?: string;
  expected: "accept" | "probe" | "reject";
  expectedRepeated?: boolean;
  holdout?: boolean;
};

const API_BASE = process.env.ECHO_SERVER_URL || "http://localhost:8787";

async function evalTab(tc: TabCase): Promise<{
  label: string;
  pDrift: number;
  ms: number;
  source?: string;
  verified?: boolean;
}> {
  const start = Date.now();
  const res = await fetch(`${API_BASE}/api/classify`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      task: tc.task,
      tab: { host: tc.host, title: tc.title, channel: tc.channel, ...(tc.dom ? { dom: tc.dom } : {}) },
    }),
  });
  const ms = Date.now() - start;
  if (!res.ok) throw new Error(`/api/classify returned ${res.status}`);
  const data = (await res.json()) as {
    label: string;
    pDrift: number;
    source?: string;
    verified?: boolean;
    fallback?: boolean;
  };
  if (data.fallback) throw new Error("Server returned fallback on classify (check SARVAM_API_KEY)");
  return {
    label: data.label,
    pDrift: data.pDrift,
    ms,
    source: data.source,
    verified: data.verified,
  };
}

function avg(nums: number[]): number {
  return nums.length ? Math.round(nums.reduce((a, b) => a + b, 0) / nums.length) : 0;
}

async function main() {
  // Dynamically import after dotenv.config loads ../server/.env so server/src/config.ts
  // sees the right SARVAM_BASE_URL and SARVAM_API_KEY.
  const { CONFIG } = await import("../server/src/config.js");
  const { judgeExcuseWithPrism } = await import("../server/src/sarvam/prism.js");
  const { analyzeExcuseWithTokenFactory } = await import("../server/src/sarvam/tokenFactory.js");
  const { decideVerdict } = await import("../server/src/routes/judge.js");

  const tabs = JSON.parse(await readFile(resolve(process.cwd(), "tabs.json"), "utf8")) as TabCase[];
  const excuses = JSON.parse(await readFile(resolve(process.cwd(), "excuses.json"), "utf8")) as ExcuseCase[];

  console.log("=== Tab classification eval ===");
  let tabCorrect = 0;
  let falseDrifting = 0;
  let verifiedCount = 0;
  const tabLatencies: number[] = [];

  for (const tc of tabs) {
    const out = await evalTab(tc);
    tabLatencies.push(out.ms);
    const ok = out.label === tc.expected;
    if (ok) tabCorrect++;
    if (tc.expected === "on_task" && out.label === "drifting") falseDrifting++;
    if (out.verified) verifiedCount++;
    const via = out.verified ? " [TF]" : "";
    console.log(
      `${ok ? "PASS" : "FAIL"} | expected=${tc.expected.padEnd(8)} got=${out.label.padEnd(8)} pDrift=${out.pDrift.toFixed(2)} ${String(out.ms).padStart(4)}ms | ${tc.host} — ${tc.title}${via}${tc.holdout ? " [holdout]" : ""}`
    );
  }

  console.log(`\nTab accuracy: ${tabCorrect}/${tabs.length} | False drifting (on_task→drifting): ${falseDrifting} | Token Factory verified: ${verifiedCount}/${tabs.length} | Avg latency: ${avg(tabLatencies)}ms\n`);

  console.log("=== Excuse judging eval ===");
  let excCorrect = 0;
  let repeatMatches = 0;
  let repeatTotal = 0;
  let excAnalyzedCount = 0;
  const excLatencies: number[] = [];

  for (const ec of excuses) {
    const host = ec.host ?? "example.com";
    const round: 1 | 2 = ec.round === 2 ? 2 : 1;
    const previousExcuses: ExcuseHistoryItem[] = ec.previous.map((text, idx) => ({
      at: idx,
      text,
      host,
      verdict: "reject",
    }));

    const start = Date.now();
    const scores = await judgeExcuseWithPrism({
      task: ec.task,
      tab: { host, title: ec.title },
      excuse: ec.excuse,
      previousExcuses,
      round,
      firstExcuse: ec.firstExcuse,
      probeQuestion: ec.probeQuestion,
    });
    let out = decideVerdict({
      pSolid: scores.pSolid,
      pWeak: scores.pWeak,
      pRepeated: scores.pRepeated,
      round,
    });
    let via = "";
    if (CONFIG.tokenFactoryVerifyEnabled) {
      try {
        const analysis = await analyzeExcuseWithTokenFactory({
          task: ec.task,
          tab: { host, title: ec.title },
          excuse: ec.excuse,
          previousExcuses,
          round,
          firstExcuse: ec.firstExcuse,
          probeQuestion: ec.probeQuestion,
          prismScores: scores,
        });
        out = { verdict: analysis.verdict, repeated: analysis.repeated };
        excAnalyzedCount++;
        via = " [TF]";
      } catch (err) {
        via = ` [TF-FALLBACK:${err instanceof Error ? err.message : "error"}]`;
      }
    }
    const ms = Date.now() - start;

    excLatencies.push(ms);
    const ok = out.verdict === ec.expected;
    if (ok) excCorrect++;
    if (ec.expectedRepeated !== undefined) {
      repeatTotal++;
      if (out.repeated === ec.expectedRepeated) repeatMatches++;
    }
    const tag = `${via}${round === 2 ? " [r2]" : ""}${ec.holdout ? " [holdout]" : ""}`;
    console.log(
      `${ok ? "PASS" : "FAIL"} | expected=${ec.expected.padEnd(6)} got=${out.verdict.padEnd(6)} rep=${String(out.repeated).padEnd(5)} ${String(ms).padStart(4)}ms | "${ec.excuse}"${tag}`
    );
  }

  console.log(
    `\nExcuse accuracy: ${excCorrect}/${excuses.length} | Repeat detection: ${repeatMatches}/${repeatTotal} | Token Factory analyzed: ${excAnalyzedCount}/${excuses.length} | Avg latency: ${avg(excLatencies)}ms`
  );
}

main().catch((err) => {
  console.error("Eval failed:", err instanceof Error ? err.message : err);
  process.exit(1);
});
