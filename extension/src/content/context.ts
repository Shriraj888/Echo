import type { TabContext } from "../lib/types";
import { extractDomSnippet } from "./dom-snippet";

function getYouTubeMeta(): { title?: string; channel?: string; isYouTube: boolean } {
  const host = window.location.hostname.replace(/^www\./, "").toLowerCase();
  if (host !== "youtube.com" && host !== "m.youtube.com") {
    return { isYouTube: false };
  }

  const channelSelectors = [
    "ytd-video-owner-renderer #channel-name a",
    "ytd-channel-name #text a",
    "ytd-channel-name #text",
    "ytd-reel-player-header-renderer #channel-name a",
    "meta[itemprop='author']",
    "link[itemprop='name']",
  ];

  let channel: string | undefined;
  for (const sel of channelSelectors) {
    const el = document.querySelector(sel);
    if (!el) continue;
    const text =
      el instanceof HTMLMetaElement || el instanceof HTMLLinkElement
        ? el.getAttribute("content")
        : el.textContent;
    const cleaned = text?.trim().slice(0, 120);
    if (cleaned) {
      channel = cleaned;
      break;
    }
  }

  // On YouTube SPAs (watch pages, Shorts, Home), document.title can lag or be just "YouTube".
  const path = window.location.pathname;
  let title: string | undefined;
  if (path.startsWith("/shorts")) {
    const shortTitleEl =
      document.querySelector("ytd-reel-video-renderer[is-active] h2") ||
      document.querySelector("yt-shorts-video-title-view-model h2") ||
      document.querySelector("ytd-reel-player-header-renderer h2");
    const shortTitle = shortTitleEl?.textContent?.trim();
    title = shortTitle ? `Shorts: ${shortTitle}` : "YouTube Shorts";
  } else if (path === "/watch") {
    const watchTitleEl =
      document.querySelector("ytd-watch-metadata h1 yt-formatted-string") ||
      document.querySelector("h1.ytd-video-primary-info-renderer");
    const watchTitle = watchTitleEl?.textContent?.trim();
    if (watchTitle) title = watchTitle;
  } else if (path === "/" || path.startsWith("/feed/")) {
    title = "YouTube Home Feed";
  }

  return { title, channel, isYouTube: true };
}

function readContext(): TabContext {
  const host = window.location.hostname.replace(/^www\./, "").toLowerCase();
  const yt = getYouTubeMeta();
  const rawTitle = (yt.title || document.title || "").trim();
  const title = rawTitle.replace(/\s*-\s*YouTube$/i, "").trim().slice(0, 300) || rawTitle.slice(0, 300);
  const context: TabContext = yt.channel ? { host, title, channel: yt.channel } : { host, title };
  const normalizedPath = window.location.pathname.replace(/\/+$/, "") || "/";
  if (!yt.isYouTube || normalizedPath === "/watch") {
    const dom = extractDomSnippet(document, title, {
      isYouTube: yt.isYouTube,
      pathname: normalizedPath,
    });
    if (dom) {
      context.dom = dom;
    }
  }
  return context;
}

chrome.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  if (message && message.type === "ECHO_GET_CONTEXT") {
    sendResponse(readContext());
    return false;
  }
  return false;
});
