import { mkdir, cp, readFile, writeFile } from "node:fs/promises";
import { resolve } from "node:path";
import react from "@vitejs/plugin-react";
import { build, loadEnv } from "vite";

const root = process.cwd();
const distDir = resolve(root, "dist");
const DEFAULT_API_BASE_URL = "https://backend-echo-2z00.onrender.com";

function resolveApiConfig(rawUrl) {
  const trimmed = rawUrl.trim().replace(/\/+$/, "");
  let parsed;
  try {
    parsed = new URL(trimmed);
  } catch {
    throw new Error(`Invalid VITE_API_BASE_URL: "${rawUrl}"`);
  }
  if (parsed.protocol !== "https:" && parsed.protocol !== "http:") {
    throw new Error(`VITE_API_BASE_URL must use http:// or https:// (got "${parsed.protocol}")`);
  }
  const isLocalHost = parsed.hostname === "127.0.0.1" || parsed.hostname === "localhost";
  if (!isLocalHost && parsed.protocol !== "https:") {
    throw new Error(
      `Remote VITE_API_BASE_URL must use https:// to protect audio and transcripts (got "${trimmed}")`
    );
  }
  if (parsed.username || parsed.password || parsed.search || parsed.hash) {
    throw new Error("VITE_API_BASE_URL must not contain credentials, query params, or hash");
  }
  const apiBaseUrl = `${parsed.origin}${parsed.pathname}`.replace(/\/+$/, "");
  const hostPermissions =
    isLocalHost &&
    (parsed.origin === "http://127.0.0.1:8787" || parsed.origin === "http://localhost:8787")
      ? ["http://127.0.0.1:8787/*", "http://localhost:8787/*"]
      : [`${parsed.origin}/*`];

  return { apiBaseUrl, origin: parsed.origin, hostPermissions };
}

async function main() {
  const mode = process.env.MODE || "production";
  const env = loadEnv(mode, root, "VITE_");
  const apiConfig = resolveApiConfig(env.VITE_API_BASE_URL?.trim() || DEFAULT_API_BASE_URL);
  const viteDefine = {
    "import.meta.env.VITE_API_BASE_URL": JSON.stringify(apiConfig.apiBaseUrl),
  };

  // 1. Build HTML pages (popup, setup, call)
  await build({
    configFile: false,
    mode,
    root,
    define: viteDefine,
    plugins: [react()],
    base: "./",
    build: {
      outDir: distDir,
      emptyOutDir: true,
      rollupOptions: {
        input: {
          popup: resolve(root, "popup.html"),
          setup: resolve(root, "setup.html"),
          call: resolve(root, "call.html"),
          auth: resolve(root, "auth.html"),
        },
        output: {
          manualChunks(id) {
            const normalized = id.replaceAll("\\", "/");
            if (
              normalized.includes("/node_modules/react/") ||
              normalized.includes("/node_modules/react-dom/") ||
              normalized.includes("/node_modules/scheduler/")
            ) {
              return "react-vendor";
            }
            return undefined;
          },
        },
      },
    },
  });

  // 2. Build self-contained ES module service worker
  await build({
    configFile: false,
    mode,
    root,
    define: viteDefine,
    publicDir: false,
    build: {
      outDir: distDir,
      emptyOutDir: false,
      target: "es2022",
      lib: {
        entry: resolve(root, "src/background/service-worker.ts"),
        formats: ["es"],
        fileName: () => "service-worker.js",
      },
      rollupOptions: {
        output: {
          inlineDynamicImports: true,
        },
      },
    },
  });

  // 3. Build self-contained IIFE content script
  await build({
    configFile: false,
    mode,
    root,
    define: viteDefine,
    publicDir: false,
    build: {
      outDir: distDir,
      emptyOutDir: false,
      target: "es2022",
      lib: {
        entry: resolve(root, "src/content/context.ts"),
        name: "EchoContent",
        formats: ["iife"],
        fileName: () => "content.js",
      },
      rollupOptions: {
        output: {
          inlineDynamicImports: true,
        },
      },
    },
  });

  // 4. Write manifest.json with host_permissions matching VITE_API_BASE_URL and copy public/ assets
  await mkdir(distDir, { recursive: true });
  const manifest = JSON.parse(await readFile(resolve(root, "manifest.json"), "utf8"));
  manifest.host_permissions = apiConfig.hostPermissions;
  await writeFile(resolve(distDir, "manifest.json"), `${JSON.stringify(manifest, null, 2)}\n`, "utf8");
  try {
    await cp(resolve(root, "public"), distDir, { recursive: true, force: true });
  } catch {
    // public/ may be empty on first run before generate-assets
  }

  console.log(`[echo-extension] build complete -> extension/dist (api: ${apiConfig.origin})`);
}

main().catch((err) => {
  console.error("[echo-extension] build failed:", err);
  process.exit(1);
});
