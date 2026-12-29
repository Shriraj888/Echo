import express from "express";
import rateLimit from "express-rate-limit";
import multer from "multer";
import { UnsupportedAudioError } from "./audio.js";
import { CONFIG, isSarvamConfigured } from "./config.js";
import { classifyRouter } from "./routes/classify.js";
import { healthRouter } from "./routes/health.js";
import { judgeRouter } from "./routes/judge.js";
import { openingRouter } from "./routes/opening.js";
import { voiceRouter } from "./routes/voice.js";

const app = express();

// Security: disable Express signature header and trust Render's reverse proxy for per-IP rate limiting
app.disable("x-powered-by");
app.set("trust proxy", 1);

// Basic HTTP security headers
app.use((_req, res, next) => {
  res.setHeader("X-Content-Type-Options", "nosniff");
  res.setHeader("Referrer-Policy", "no-referrer");
  res.setHeader("X-Frame-Options", "DENY");
  next();
});

// CORS & Origin guard: reject disallowed browser origins before any route or upload parsing.
// Requests with no Origin header (e.g. eval runner, curl) are allowed.
app.use((req, res, next) => {
  const origin = req.headers.origin;
  if (origin) {
    const isExtensionOrigin = origin.startsWith("chrome-extension://");
    const isLocalhostOrigin =
      origin.startsWith("http://localhost:") || origin.startsWith("http://127.0.0.1:");
    const isMutatingVoiceRoute =
      (req.path === "/api/voice" || req.path.startsWith("/api/voice/")) &&
      (req.method === "POST" || req.method === "DELETE") &&
      req.path !== "/api/voice/preview";

    const allowOrigin = CONFIG.extensionOrigin
      ? origin === CONFIG.extensionOrigin
      : isExtensionOrigin || (isLocalhostOrigin && !isMutatingVoiceRoute);

    if (!allowOrigin) {
      res.status(403).json({ error: "Origin not allowed" });
      return;
    }

    res.setHeader("Access-Control-Allow-Origin", origin);
    res.setHeader("Vary", "Origin");
    res.setHeader("Access-Control-Allow-Methods", "GET,POST,DELETE,OPTIONS");
    res.setHeader("Access-Control-Allow-Headers", "Content-Type");
  }

  if (req.method === "OPTIONS") {
    res.status(204).send();
    return;
  }
  next();
});

// Rate limit per IP
app.use(
  "/api",
  rateLimit({
    windowMs: CONFIG.rateLimitWindowMs,
    max: CONFIG.rateLimitMaxRequests,
    standardHeaders: true,
    legacyHeaders: false,
    message: { error: "Too many requests" },
  })
);

// Tighter per-IP limit for mutating voice endpoints (clone/delete)
const voiceMutationLimiter = rateLimit({
  windowMs: CONFIG.rateLimitWindowMs,
  max: 15,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: "Too many voice requests" },
});
app.use("/api/voice", (req, res, next) => {
  if ((req.method === "POST" || req.method === "DELETE") && req.path !== "/preview") {
    voiceMutationLimiter(req, res, next);
    return;
  }
  next();
});

app.use(express.json({ limit: "256kb" }));

app.use("/api/health", healthRouter);
app.use("/api/voice", voiceRouter);
app.use("/api/classify", classifyRouter);
app.use("/api/opening", openingRouter);
app.use("/api/judge", judgeRouter);

// Error handler (body-parser, upload validation, and multer errors)
app.use(
  (
    err: unknown,
    _req: express.Request,
    res: express.Response,
    _next: express.NextFunction
  ) => {
    if (err instanceof UnsupportedAudioError) {
      res.status(err.status).json({ error: err.message, code: err.code });
      return;
    }
    if (err instanceof multer.MulterError) {
      if (err.code === "LIMIT_FILE_SIZE") {
        res.status(413).json({ error: "Audio file exceeds 10 MB limit" });
        return;
      }
      res.status(400).json({ error: "Upload error" });
      return;
    }
    const bodyErr = err as { status?: number; type?: string } | null;
    if (bodyErr?.type === "entity.parse.failed" || bodyErr?.status === 400) {
      res.status(400).json({ error: "Invalid JSON body" });
      return;
    }
    if (bodyErr?.type === "entity.too.large" || bodyErr?.status === 413) {
      res.status(413).json({ error: "Request body exceeds 256 KB limit" });
      return;
    }
    res.status(500).json({ error: "Internal server error" });
  }
);

app.listen(CONFIG.port, CONFIG.host, () => {
  console.info(
    `[echo-server] listening on http://${CONFIG.host}:${CONFIG.port} (sarvamConfigured=${isSarvamConfigured()})`
  );
  if (!CONFIG.extensionOrigin) {
    console.warn(
      "[echo-server] EXTENSION_ORIGIN is not set; allowing any chrome-extension:// origin. Set EXTENSION_ORIGIN in server/.env to lock down access."
    );
  }
});
