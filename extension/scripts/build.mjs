import { copyFile, mkdir, cp } from "node:fs/promises";
import { resolve } from "node:path";
import react from "@vitejs/plugin-react";
import { build } from "vite";

const root = process.cwd();
const distDir = resolve(root, "dist");

async function main() {
  // 1. Build HTML pages (popup, setup, call)
  await build({
    configFile: false,
    root,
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
    root,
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
    root,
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

  // 4. Copy manifest.json and ensure public/ assets are present
  await mkdir(distDir, { recursive: true });
  await copyFile(resolve(root, "manifest.json"), resolve(distDir, "manifest.json"));
  try {
    await cp(resolve(root, "public"), distDir, { recursive: true, force: true });
  } catch {
    // public/ may be empty on first run before generate-assets
  }

  console.log("[echo-extension] build complete -> extension/dist");
}

main().catch((err) => {
  console.error("[echo-extension] build failed:", err);
  process.exit(1);
});
