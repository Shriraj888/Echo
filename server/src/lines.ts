import type { LanguageCode } from "./types.js";

export type LineMoment =
  | "opening1"
  | "opening2"
  | "accept"
  | "reject"
  | "repeat"
  | "fallbackProbe"
  | "emptyRetry"
  | "judgeFailed";

const LINES: Record<LineMoment, Record<LanguageCode, string>> = {
  opening1: {
    "en-IN": "Hey... it's you, three hours from now. Wait, is {task} actually done yet?",
    "hi-IN": "अरे... मैं तुम ही हूँ, तीन घंटे बाद से। रुको, {task} पूरा हुआ क्या?",
    hinglish: "अरे... मैं तुम्हारा future self हूँ, three hours आगे से। Quick check... क्या {task} finish हुआ?",
  },
  opening2: {
    "en-IN": "Okay, me again... honestly, what does this have to do with {task}?",
    "hi-IN": "फिर से मैं... सच बताना, इसका {task} से क्या लेना-देना है?",
    hinglish: "अरे फिर से मैं... honestly बताओ, इस tab का {task} से क्या connection है?",
  },
  accept: {
    "en-IN": "Fair enough... five minutes, and I'm counting!",
    "hi-IN": "ठीक है... पाँच मिनट। और हाँ, मैं गिन रहा हूँ!",
    hinglish: "Fair enough... five minutes दे रहा हूँ, और मैं count कर रहा हूँ!",
  },
  reject: {
    "en-IN": "Nope... I already lived through that excuse. Closing it.",
    "hi-IN": "नहीं... यह बहाना मैं झेल चुका हूँ। बंद कर रहा हूँ।",
    hinglish: "Nope... ये excuse मैं पहले झेल चुका हूँ। ये tab close कर रहा हूँ।",
  },
  repeat: {
    "en-IN": "Come on... you literally already used that one!",
    "hi-IN": "हद है... यह बहाना तो तुम पहले ही दे चुके हो!",
    hinglish: "Come on यार... ये वाला excuse तुम literally पहले भी use कर चुके हो!",
  },
  fallbackProbe: {
    "en-IN": "Wait... which part of the task does this actually help with?",
    "hi-IN": "रुको... यह काम के किस हिस्से में सच में मदद कर रहा है?",
    hinglish: "रुको... ये actually तुम्हारे task के किस part में help कर रहा है?",
  },
  emptyRetry: {
    "en-IN": "Didn't catch that... mind saying it again?",
    "hi-IN": "सुनाई नहीं दिया... एक बार फिर बोलो?",
    hinglish: "आवाज़ ठीक से नहीं आई... एक बार फिर से बोलोगे?",
  },
  judgeFailed: {
    "en-IN": "Huh, couldn't judge that one... five minutes, just this once.",
    "hi-IN": "इसे जाँच नहीं पाया... चलो, इस बार पाँच मिनट ले लो।",
    hinglish: "इसे judge नहीं कर पाया... चलो इस बार five minutes ले लो।",
  },
};

function sanitizeTaskForSpeech(task: string): string {
  // Collapse whitespace and cap length so spoken opening lines stay crisp and under 1000 chars.
  const cleaned = task.replace(/[\r\n\t]+/g, " ").replace(/\s+/g, " ").trim();
  if (!cleaned) return "your task";
  return cleaned.length > 80 ? `${cleaned.slice(0, 77).trimEnd()}...` : cleaned;
}

export function getLine(moment: LineMoment, language: LanguageCode, task?: string): string {
  const template = LINES[moment][language];
  if (!template.includes("{task}")) {
    return template;
  }
  return template.replace("{task}", sanitizeTaskForSpeech(task ?? "your task"));
}

export function getOpeningLine(language: LanguageCode, task: string, callNumber: number): string {
  return callNumber <= 1
    ? getLine("opening1", language, task)
    : getLine("opening2", language, task);
}

export const SMOKE_TEST_LINES: Record<LanguageCode, string[]> = {
  "en-IN": [
    getLine("opening1", "en-IN", "the login bug"),
    getLine("accept", "en-IN"),
    getLine("reject", "en-IN"),
  ],
  "hi-IN": [
    getLine("opening1", "hi-IN", "login bug"),
    getLine("accept", "hi-IN"),
    getLine("reject", "hi-IN"),
  ],
  hinglish: [
    getLine("opening1", "hinglish", "login bug"),
    getLine("accept", "hinglish"),
    getLine("reject", "hinglish"),
  ],
};
