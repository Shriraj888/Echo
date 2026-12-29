import { Router } from "express";
import { CONFIG, isSarvamConfigured, isSupabaseAuthConfigured, isSupabaseConfigured, } from "../config.js";
export const healthRouter = Router();
healthRouter.get("/", (_req, res) => {
    const authConfigured = isSupabaseAuthConfigured();
    const syncConfigured = isSupabaseConfigured();
    res.json({
        ok: true,
        sarvamConfigured: isSarvamConfigured(),
        authConfigured,
        syncConfigured,
        capabilities: [
            "granularity",
            "windowTitle",
            "judgeFallbackFlag",
            "cloneFallback",
            "sttLanguageAdapt",
            "audioValidation",
            ...(CONFIG.tokenFactoryVerifyEnabled ? ["tokenFactoryVerify"] : []),
            ...(authConfigured ? ["accounts"] : []),
            ...(syncConfigured ? ["sync"] : []),
        ],
    });
});
