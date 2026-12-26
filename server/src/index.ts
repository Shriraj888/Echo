import express from "express";
import rateLimit from "express-rate-limit";
import multer from "multer";
import { CONFIG, isSarvamConfigured } from "./config.js";
import { classifyRouter } from "./routes/classify.js";
import { healthRouter } from "./routes/health.js";
import { judgeRouter } from "./routes/judge.js";
import { openingRouter } from "./routes/opening.js";
import { voiceRouter } from "./routes/voice.js";

const app = express();

// Security: disable Express signature header
app.disable("x-powered-by");

// CORS & Origin guard: reject disallowed browser origins before any route or upload parsing.
// Requests with no Origin header (e.g. eval runner, curl) are allowed.
app.use((req, res, next) => {
  const origin = req.headers.origin;
  if (origin) {
    const allowOrigin = CONFIG.extensionOrigin
      ? origin === CONFIG.extensionOrigin
      : origin.startsWith("chrome-extension://") ||
        origin.startsWith("http://localhost:") ||
        origin.startsWith("http://127.0.0.1:");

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

app.use(express.json({ limit: "256kb" }));

app.use("/api/health", healthRouter);
app.use("/api/voice", voiceRouter);
app.use("/api/classify", classifyRouter);
app.use("/api/opening", openingRouter);
app.use("/api/judge", judgeRouter);

// Error handler (including multer file size errors)
app.use(
  (
    err: unknown,
    _req: express.Request,
    res: express.Response,
    _next: express.NextFunction
  ) => {
    if (err instanceof multer.MulterError) {
      if (err.code === "LIMIT_FILE_SIZE") {
        res.status(413).json({ error: "Audio file exceeds 10 MB limit" });
        return;
      }
      res.status(400).json({ error: "Upload error" });
      return;
    }
    res.status(500).json({ error: "Internal server error" });
  }
);

app.listen(CONFIG.port, CONFIG.host, () => {
  console.info(
    `[alibi-server] listening on http://${CONFIG.host}:${CONFIG.port} (sarvamConfigured=${isSarvamConfigured()})`
  );
});
