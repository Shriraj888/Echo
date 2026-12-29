import crypto from "node:crypto";
import { CONFIG } from "./config.js";
const TOKEN_CACHE_TTL_MS = 30_000;
const TOKEN_CACHE_MAX = 200;
const tokenCache = new Map();
const revokedTokens = new Map();
function hashToken(token) {
    return crypto.createHash("sha256").update(token).digest("hex");
}
function readJwtExpMs(token) {
    const parts = token.split(".");
    if (parts.length !== 3 || !parts[1])
        return null;
    try {
        const payload = JSON.parse(Buffer.from(parts[1], "base64url").toString("utf8"));
        return typeof payload.exp === "number" && Number.isFinite(payload.exp)
            ? payload.exp * 1000
            : null;
    }
    catch {
        return null;
    }
}
export function evictCachedToken(token) {
    const key = hashToken(token);
    tokenCache.delete(key);
    const now = Date.now();
    for (const [k, exp] of revokedTokens) {
        if (exp <= now)
            revokedTokens.delete(k);
    }
    revokedTokens.set(key, now + TOKEN_CACHE_TTL_MS);
}
export function extractBearerToken(req) {
    const auth = req.headers.authorization ?? "";
    const match = /^bearer\s+(.+)$/i.exec(auth.trim());
    return match ? match[1].trim() : "";
}
export function parseSupabaseUser(raw) {
    if (!raw || typeof raw !== "object")
        return null;
    const obj = raw;
    if (typeof obj.id !== "string" || !obj.id.trim())
        return null;
    if (typeof obj.email !== "string" || !obj.email.trim())
        return null;
    const disp = obj.user_metadata?.display_name;
    const fallbackName = obj.user_metadata?.name;
    const rawName = typeof disp === "string" && disp.trim()
        ? disp.trim()
        : typeof fallbackName === "string" && fallbackName.trim()
            ? fallbackName.trim()
            : undefined;
    return {
        id: obj.id.trim(),
        email: obj.email.trim(),
        ...(rawName ? { displayName: rawName.slice(0, 80) } : {}),
    };
}
export async function supabaseAuthFetch(path, init) {
    const baseUrl = (init.supabaseUrl ?? CONFIG.supabaseUrl).replace(/\/+$/, "");
    const anonKey = init.supabaseAnonKey ?? CONFIG.supabaseAnonKey;
    const headers = {
        apikey: anonKey,
        "Content-Type": "application/json",
    };
    if (init.accessToken) {
        headers.Authorization = `Bearer ${init.accessToken}`;
    }
    return fetch(`${baseUrl}${path}`, {
        method: init.method,
        headers,
        body: init.body ? JSON.stringify(init.body) : undefined,
        signal: AbortSignal.timeout(CONFIG.timeouts.supabase),
    });
}
export async function verifySupabaseAccessTokenDetailed(token) {
    if (!token || !CONFIG.supabaseUrl || !CONFIG.supabaseAnonKey) {
        return { status: "invalid" };
    }
    const key = hashToken(token);
    const now = Date.now();
    const revokedUntil = revokedTokens.get(key);
    if (revokedUntil && revokedUntil > now) {
        return { status: "invalid" };
    }
    if (revokedUntil)
        revokedTokens.delete(key);
    const jwtExpMs = readJwtExpMs(token);
    if (jwtExpMs !== null && jwtExpMs <= now) {
        tokenCache.delete(key);
        return { status: "invalid" };
    }
    const cached = tokenCache.get(key);
    if (cached && cached.expiresAt > now) {
        return { status: "ok", user: cached.user };
    }
    try {
        const res = await supabaseAuthFetch("/auth/v1/user", {
            method: "GET",
            accessToken: token,
        });
        if (!res.ok) {
            if (res.status === 401 || res.status === 403) {
                tokenCache.delete(key);
                return { status: "invalid" };
            }
            // Preserve cached entries on transient 429/5xx upstream blips.
            return { status: "unavailable" };
        }
        const json = (await res.json());
        const user = parseSupabaseUser(json);
        if (!user)
            return { status: "unavailable" };
        const postNow = Date.now();
        const stillRevoked = revokedTokens.get(key);
        if (stillRevoked && stillRevoked > postNow) {
            return { status: "invalid" };
        }
        const ttlCap = jwtExpMs !== null
            ? Math.min(postNow + TOKEN_CACHE_TTL_MS, jwtExpMs)
            : postNow + TOKEN_CACHE_TTL_MS;
        if (ttlCap > postNow) {
            if (tokenCache.size >= TOKEN_CACHE_MAX) {
                const oldestKey = tokenCache.keys().next().value;
                if (oldestKey)
                    tokenCache.delete(oldestKey);
            }
            tokenCache.set(key, { user, expiresAt: ttlCap });
        }
        return { status: "ok", user };
    }
    catch {
        return { status: "unavailable" };
    }
}
export const verifySupabaseAccessToken = async (token) => {
    const outcome = await verifySupabaseAccessTokenDetailed(token);
    return outcome.status === "ok" ? outcome.user : null;
};
export function createRequireAuth(verifyToken = verifySupabaseAccessToken) {
    return async (req, res, next) => {
        const token = extractBearerToken(req);
        if (!token) {
            res.status(401).json({ error: "Authentication required" });
            return;
        }
        let user;
        if (verifyToken === verifySupabaseAccessToken) {
            const outcome = await verifySupabaseAccessTokenDetailed(token);
            if (outcome.status === "unavailable") {
                res.status(503).json({ error: "Authentication service temporarily unavailable" });
                return;
            }
            user = outcome.status === "ok" ? outcome.user : null;
        }
        else {
            user = await verifyToken(token);
        }
        if (!user) {
            res.status(401).json({ error: "Invalid or expired session token" });
            return;
        }
        const authed = req;
        authed.authUser = user;
        authed.authToken = token;
        next();
    };
}
