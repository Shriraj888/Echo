import { Router } from "express";
import { CONFIG } from "../config.js";
import { classifyBodySchema } from "../schemas.js";
import { SarvamApiError } from "../sarvam/client.js";
import { classifyTab } from "../sarvam/prism.js";
import { shouldVerifyWithTokenFactory, verifyTabWithTokenFactory, } from "../sarvam/tokenFactory.js";
export const classifyRouter = Router();
classifyRouter.post("/", async (req, res) => {
    const parsed = classifyBodySchema.safeParse(req.body);
    if (!parsed.success) {
        res.status(400).json({
            error: parsed.error.issues[0]?.message ?? "Invalid classify request",
        });
        return;
    }
    const startedAt = Date.now();
    let stage1;
    try {
        stage1 = await classifyTab({
            task: parsed.data.task,
            tab: parsed.data.tab,
            granularity: parsed.data.granularity,
        });
    }
    catch (err) {
        // Propagate 429 so the extension backs off for 30 s.
        if (err instanceof SarvamApiError && err.status === 429) {
            res.status(429).json({ error: "Rate limited" });
            return;
        }
        // Fail open per TRD/AGENTS hard rules: treat as on_task.
        const fallback = {
            label: "on_task",
            pDrift: 0,
            fallback: true,
        };
        res.json(fallback);
        return;
    }
    // Stage 2: verify ambiguous/borderline tabs (and placeholder titles with DOM snippets)
    // via Token Factory within the shared Stage 1 + Stage 2 latency budget.
    const elapsedMs = Date.now() - startedAt;
    const remainingMs = CONFIG.timeouts.classify + CONFIG.timeouts.verify - elapsedMs;
    if (CONFIG.tokenFactoryVerifyEnabled &&
        parsed.data.granularity !== "application" &&
        remainingMs >= 400 &&
        shouldVerifyWithTokenFactory(stage1, parsed.data.tab)) {
        try {
            const verified = await verifyTabWithTokenFactory({
                task: parsed.data.task,
                tab: parsed.data.tab,
                stage1,
                timeoutMs: Math.min(CONFIG.timeouts.verify, remainingMs),
            });
            const payload = {
                label: verified.label,
                pDrift: verified.pDrift,
                source: "token_factory",
                verified: true,
                model: verified.model,
            };
            res.json(payload);
            return;
        }
        catch (err) {
            if (err instanceof SarvamApiError && err.status === 429) {
                res.status(429).json({ error: "Rate limited" });
                return;
            }
            console.warn(`[token_factory] verify fallback_to_prism status=${err instanceof SarvamApiError ? err.status : "unknown"} code=${err instanceof SarvamApiError ? err.code ?? "none" : "none"}`);
        }
    }
    const payload = {
        label: stage1.label,
        pDrift: stage1.pDrift,
        probabilities: stage1.probabilities,
        source: "prism",
        verified: false,
        model: CONFIG.models.prism,
    };
    res.json(payload);
});
