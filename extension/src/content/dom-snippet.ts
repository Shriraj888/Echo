import type { TabDomSnippet } from "../lib/types";

export const DOM_SNIPPET_LIMITS = {
  heading: 160,
  description: 220,
  excerpt: 360,
  contentType: 40,
} as const;

const EXCLUDED_CONTAINER_SELECTOR = [
  "form",
  "input",
  "textarea",
  "select",
  "option",
  "button",
  "script",
  "style",
  "noscript",
  "svg",
  "canvas",
  "template",
  "iframe",
  "nav",
  "footer",
  "aside",
  "time",
  "[role='timer']",
  "[role='status']",
  "[aria-live]",
  "[contenteditable='true']",
  "[contenteditable='']",
  "[role='navigation']",
  "[role='banner']",
  "[role='contentinfo']",
  "[aria-hidden='true']",
  "[hidden]",
].join(",");

const EXCERPT_BLOCK_SELECTOR = "p, h2, h3, li, blockquote";
const BLOCK_TAG_RE = /^(?:P|DIV|BR|LI|H[1-6]|BLOCKQUOTE|SECTION|ARTICLE|TR|TD|TH)$/;
const NODE_ELEMENT = 1;
const NODE_TEXT = 3;

const SENSITIVE_FORM_SELECTOR =
  "input[type='password'], input[autocomplete^='cc-'], input[autocomplete='one-time-code']";
const BEARER_TOKEN_RE = /\b(Bearer)\s+[A-Za-z0-9._~+/=-]{8,}/gi;
const JWT_RE = /\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}/g;
const API_KEY_RE = /\b(?:sk-[A-Za-z0-9_-]{16,}|ghp_[A-Za-z0-9]{20,}|AIza[A-Za-z0-9_-]{30,})/g;
const EMAIL_RE = /[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}/g;
const LONG_DIGITS_RE = /(?:\+?\d[\d\s\-()]{8,}\d)/g;
const ISO_DATE_PREFIX_RE = /^(\d{4}-\d{2}-\d{2})(\s+)(.+)$/;
const ISO_DATETIME_PARTIAL_RE = /^\d{4}-\d{2}-\d{2}\s+\d{2}$/;

function redactLongDigits(match: string, offset: number, full: string): string {
  // Preserve ISO date-times like "2026-12-29 14:04" (regex stops before the ":").
  if (ISO_DATETIME_PARTIAL_RE.test(match) && full[offset + match.length] === ":") {
    return match;
  }
  const prefixMatch = ISO_DATE_PREFIX_RE.exec(match);
  if (prefixMatch) {
    const [, datePart, space, rest] = prefixMatch;
    if (datePart && space && rest && rest.replace(/\D/g, "").length >= 10) {
      return `${datePart}${space}[number]`;
    }
    return match;
  }
  return match.replace(/\D/g, "").length >= 10 ? "[number]" : match;
}

/**
 * Normalizes whitespace and redacts obvious personal/sensitive patterns
 * (tokens/secrets, email addresses, and 10+ digit phone/card runs while preserving
 * ISO dates/timestamps) before leaving the page.
 */
export function sanitizeSnippetText(raw: string, maxLen: number): string {
  const collapsed = raw
    .replace(/\s+/g, " ")
    .replace(BEARER_TOKEN_RE, "$1 [token]")
    .replace(JWT_RE, "[token]")
    .replace(API_KEY_RE, "[token]")
    .replace(EMAIL_RE, "[email]")
    .replace(LONG_DIGITS_RE, redactLongDigits)
    .trim();
  if (!collapsed) return "";
  if (collapsed.length <= maxLen) return collapsed;
  return `${collapsed.slice(0, Math.max(0, maxLen - 1)).trimEnd()}…`;
}

function normalizeForCompare(text: string): string {
  return text.toLowerCase().replace(/\s+/g, " ").trim();
}

export function isDuplicateOfTitle(candidate: string, title: string): boolean {
  const c = normalizeForCompare(candidate);
  const t = normalizeForCompare(title);
  if (!c || !t) return false;
  return c === t || (t.includes(c) && c.length <= 80);
}

export function hasSensitiveFormFields(doc: Document): boolean {
  return Boolean(doc.querySelector(SENSITIVE_FORM_SELECTOR));
}

function isExcludedElement(el: Element): boolean {
  if (typeof el.matches === "function") {
    return el.matches(EXCLUDED_CONTAINER_SELECTOR);
  }
  return false;
}

function isSelfVisible(el: Element): boolean {
  if (el.hasAttribute("hidden")) return false;
  if (el.getAttribute("aria-hidden") === "true") return false;
  if (typeof window === "undefined" || typeof window.getComputedStyle !== "function") {
    return true;
  }
  const style = window.getComputedStyle(el);
  if (style.display === "none" || style.visibility === "hidden") return false;
  if (style.opacity !== "" && style.opacity !== undefined && Number(style.opacity) === 0) {
    return false;
  }
  return true;
}

function isElementVisible(el: Element): boolean {
  let curr: Element | null = el;
  while (curr) {
    if (!isSelfVisible(curr)) return false;
    curr = curr.parentElement;
  }
  return true;
}

function isInsideExcluded(el: Element): boolean {
  return Boolean(el.closest(EXCLUDED_CONTAINER_SELECTOR));
}

/**
 * Collects visible descendant text using a bounded TreeWalker that skips excluded
 * and hidden subtrees (including display:none, visibility:hidden, opacity:0,
 * [hidden], [aria-hidden="true"], and excluded container selectors).
 */
export function readVisibleText(root: Element, maxLen: number): string {
  if (isExcludedElement(root) || !isElementVisible(root)) return "";
  const collectLimit = Math.max(0, maxLen) + 128;
  let out = "";
  let pendingSpace = false;

  const appendText = (raw: string | null | undefined): boolean => {
    if (!raw) return out.length >= collectLimit;
    const normalized = raw.replace(/\s+/g, " ");
    if (!normalized) return out.length >= collectLimit;

    if (normalized === " ") {
      if (out.length > 0) pendingSpace = true;
      return out.length >= collectLimit;
    }

    const startsWithSpace = normalized.startsWith(" ");
    const endsWithSpace = normalized.endsWith(" ");
    const trimmed = normalized.trim();
    if (!trimmed) return out.length >= collectLimit;

    if (out.length > 0 && (pendingSpace || startsWithSpace)) {
      out += " ";
    }
    const remaining = collectLimit - out.length;
    if (remaining <= 0) return true;
    out += trimmed.slice(0, remaining);
    pendingSpace = endsWithSpace;
    return out.length >= collectLimit;
  };

  const doc = root.ownerDocument;
  const hasTreeWalker =
    typeof NodeFilter !== "undefined" &&
    doc !== null &&
    doc !== undefined &&
    typeof doc.createTreeWalker === "function";

  const findNearestBlock = (el: Element | null): Element | null => {
    let curr = el;
    while (curr && curr !== root) {
      if (curr.tagName && BLOCK_TAG_RE.test(curr.tagName)) return curr;
      curr = curr.parentElement;
    }
    return null;
  };

  if (hasTreeWalker) {
    const walker = doc.createTreeWalker(
      root,
      NodeFilter.SHOW_ELEMENT | NodeFilter.SHOW_TEXT,
      {
        acceptNode(node: Node): number {
          if (node.nodeType === NODE_ELEMENT) {
            const el = node as Element;
            if (isExcludedElement(el) || !isSelfVisible(el)) {
              return NodeFilter.FILTER_REJECT;
            }
            if (out.length > 0 && el.tagName && BLOCK_TAG_RE.test(el.tagName)) {
              pendingSpace = true;
            }
            return NodeFilter.FILTER_SKIP;
          }
          if (node.nodeType === NODE_TEXT) {
            return NodeFilter.FILTER_ACCEPT;
          }
          return NodeFilter.FILTER_SKIP;
        },
      }
    );

    let lastBlock: Element | null = null;
    let current = walker.nextNode();
    while (current) {
      if (current.nodeType === NODE_TEXT) {
        const block = findNearestBlock(current.parentElement);
        if (out.length > 0 && block !== lastBlock) {
          pendingSpace = true;
        }
        const prevLen = out.length;
        const done = appendText(current.nodeValue);
        if (out.length > prevLen) {
          lastBlock = block;
        }
        if (done) break;
      }
      current = walker.nextNode();
    }
    return out.trim();
  }

  // Fallback for lightweight DOM environments without NodeFilter/createTreeWalker.
  const walk = (node: Node): boolean => {
    const children = node.childNodes;
    if (!children || children.length === 0) {
      if (node === root && node.nodeType === NODE_ELEMENT) {
        return appendText(node.textContent);
      }
      return false;
    }
    for (let i = 0; i < children.length; i++) {
      const child = children[i];
      if (!child) continue;
      if (child.nodeType === NODE_TEXT) {
        if (appendText(child.nodeValue)) return true;
      } else if (child.nodeType === NODE_ELEMENT) {
        const el = child as Element;
        if (isExcludedElement(el) || !isSelfVisible(el)) continue;
        const isBlock = Boolean(el.tagName && BLOCK_TAG_RE.test(el.tagName));
        if (isBlock && out.length > 0) {
          pendingSpace = true;
        }
        if (walk(el)) return true;
        if (isBlock && out.length > 0) {
          pendingSpace = true;
        }
      }
    }
    return false;
  };
  walk(root);
  return out.trim();
}

function readMetaContent(doc: Document, selectors: readonly string[], maxLen: number): string {
  for (const selector of selectors) {
    const el = doc.querySelector(selector);
    const content = el?.getAttribute("content");
    if (!content) continue;
    const cleaned = sanitizeSnippetText(content, maxLen);
    if (cleaned) return cleaned;
  }
  return "";
}

function readPrimaryHeading(doc: Document, title: string): string {
  const headingSelectors = [
    "ytd-watch-metadata h1 yt-formatted-string",
    "main h1",
    "article h1",
    "[role='main'] h1",
    "h1",
  ];
  for (const selector of headingSelectors) {
    const nodes = doc.querySelectorAll(selector);
    for (const node of nodes) {
      if (isInsideExcluded(node) || !isElementVisible(node)) continue;
      const visible = readVisibleText(node, DOM_SNIPPET_LIMITS.heading);
      const cleaned = sanitizeSnippetText(visible, DOM_SNIPPET_LIMITS.heading);
      if (cleaned && !isDuplicateOfTitle(cleaned, title)) {
        return cleaned;
      }
    }
  }
  return "";
}

function readVisibleExcerpt(doc: Document, title: string, isYouTube: boolean): string {
  const roots: Element[] = [];
  const primarySelectors = isYouTube
    ? [
        "ytd-watch-metadata #description-inline-expander",
        "ytd-text-inline-expander #expanded",
        "ytd-text-inline-expander #snippet-text",
      ]
    : ["main", "article", "[role='main']"];

  for (const selector of primarySelectors) {
    const found = doc.querySelector(selector);
    if (found && !isInsideExcluded(found) && isElementVisible(found)) {
      roots.push(found);
      break;
    }
  }
  if (roots.length === 0 && !isYouTube && doc.body) {
    roots.push(doc.body);
  }

  const parts: string[] = [];
  let totalLen = 0;
  const maxLen = DOM_SNIPPET_LIMITS.excerpt;
  const normTitle = normalizeForCompare(title);

  for (const root of roots) {
    const candidates = isYouTube
      ? [root]
      : Array.from(root.querySelectorAll(EXCERPT_BLOCK_SELECTOR)).slice(0, 60);

    for (const el of candidates) {
      if (el !== root && isInsideExcluded(el)) continue;
      if (!isElementVisible(el)) continue;
      if (!isYouTube && el.querySelector(EXCERPT_BLOCK_SELECTOR)) continue;
      if (el.querySelector(SENSITIVE_FORM_SELECTOR)) continue;
      if (el.closest("header") && !isYouTube) continue;

      const visible = readVisibleText(el, maxLen);
      const text = sanitizeSnippetText(visible, maxLen);
      if (!text || text.length < 18) continue;

      const norm = normalizeForCompare(text);
      if (norm === normTitle) continue;
      if (parts.some((p) => normalizeForCompare(p) === norm)) continue;

      parts.push(text);
      totalLen += text.length + 1;
      if (totalLen >= maxLen) break;
    }
    if (totalLen >= maxLen) break;
  }

  if (parts.length === 0) return "";
  return sanitizeSnippetText(parts.join(" · "), maxLen);
}

/**
 * Extracts a compact, privacy-safe DOM snippet for Token Factory drift verification.
 * Returns undefined on pages with password, payment card, or OTP inputs, on non-watch
 * YouTube pages, or when no useful visible text exists beyond the title.
 */
export function extractDomSnippet(
  doc: Document,
  title: string,
  options?: { isYouTube?: boolean; pathname?: string }
): TabDomSnippet | undefined {
  if (hasSensitiveFormFields(doc)) {
    return undefined;
  }

  if (options?.isYouTube) {
    const ytPath = options.pathname ?? doc.location?.pathname;
    if (ytPath !== undefined) {
      const normalizedPath = ytPath.replace(/\/+$/, "") || "/";
      if (normalizedPath !== "/watch") {
        return undefined;
      }
    }
  }

  const heading = readPrimaryHeading(doc, title);
  const rawDescription = readMetaContent(
    doc,
    [
      "meta[name='description']",
      "meta[property='og:description']",
      "meta[name='twitter:description']",
    ],
    DOM_SNIPPET_LIMITS.description
  );
  const description =
    rawDescription && !isDuplicateOfTitle(rawDescription, title) ? rawDescription : "";
  const contentType = readMetaContent(
    doc,
    ["meta[property='og:type']"],
    DOM_SNIPPET_LIMITS.contentType
  ).toLowerCase();
  const excerpt = readVisibleExcerpt(doc, title, Boolean(options?.isYouTube));

  const snippet: TabDomSnippet = {};
  if (heading) snippet.heading = heading;
  if (description) snippet.description = description;
  if (excerpt) snippet.excerpt = excerpt;
  if (contentType) snippet.contentType = contentType;

  return Object.keys(snippet).length > 0 ? snippet : undefined;
}
