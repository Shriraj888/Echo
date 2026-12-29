import { z } from "zod";
import { isValidBulbulSpeaker } from "./sarvam/bulbul.js";
export const languageSchema = z.enum([
    "en-IN",
    "hi-IN",
    "hinglish",
    "bn-IN",
    "gu-IN",
    "kn-IN",
    "ml-IN",
    "mr-IN",
    "od-IN",
    "pa-IN",
    "ta-IN",
    "te-IN",
]);
export const voiceSourceSchema = z.enum(["clone", "bulbul"]);
export const bulbulSpeakerSchema = z
    .string()
    .trim()
    .toLowerCase()
    .refine(isValidBulbulSpeaker, { message: "Unsupported default Bulbul speaker" });
const optionalSnippetField = (maxLen) => z
    .string()
    .trim()
    .max(maxLen)
    .nullish()
    .transform((v) => {
    if (!v)
        return undefined;
    return v;
});
export const tabDomSnippetSchema = z.object({
    heading: optionalSnippetField(160),
    description: optionalSnippetField(220),
    excerpt: optionalSnippetField(360),
    contentType: optionalSnippetField(40),
});
export const tabContextSchema = z.object({
    host: z.string().trim().min(1).max(255),
    title: z.string().trim().max(500).default(""),
    channel: z
        .string()
        .trim()
        .max(200)
        .nullish()
        .transform((v) => v ?? undefined),
    windowTitle: z
        .string()
        .trim()
        .max(300)
        .nullish()
        .transform((v) => v ?? undefined),
    dom: tabDomSnippetSchema
        .optional()
        .transform((dom) => {
        if (!dom)
            return undefined;
        const out = {};
        if (dom.heading)
            out.heading = dom.heading;
        if (dom.description)
            out.description = dom.description;
        if (dom.excerpt)
            out.excerpt = dom.excerpt;
        if (dom.contentType)
            out.contentType = dom.contentType;
        return Object.keys(out).length > 0 ? out : undefined;
    }),
});
export const createVoiceBodySchema = z.object({
    language: languageSchema.default("en-IN"),
    consent: z.literal("true", {
        error: "Voice cloning consent is required",
    }),
    name: z.string().trim().min(1).max(100).optional(),
    removeBackgroundNoise: z
        .union([z.literal("true"), z.literal("false"), z.boolean()])
        .optional()
        .transform((v) => (v === undefined ? true : v === true || v === "true")),
});
const voiceIdSchema = z
    .string()
    .trim()
    .min(3)
    .max(128)
    .regex(/^[a-zA-Z0-9_-]+$/, "Invalid voice ID format");
export const voiceIdParamSchema = z.object({
    id: voiceIdSchema,
});
export const previewVoiceBodySchema = z.object({
    speaker: bulbulSpeakerSchema,
    language: languageSchema.default("en-IN"),
    text: z.string().trim().min(1).max(300).optional(),
});
export const activityGranularitySchema = z.enum(["application", "website", "tab"]);
export const classifyBodySchema = z.object({
    task: z.string().trim().min(1).max(300),
    tab: tabContextSchema,
    granularity: activityGranularitySchema.optional(),
});
export const excuseHistoryItemSchema = z.object({
    at: z.number().finite(),
    text: z.string().max(1000),
    host: z.string().max(255),
    verdict: z.enum(["accept", "probe", "reject"]),
    reply: z.string().max(400).optional(),
});
export const openingBodySchema = z
    .object({
    voiceSource: voiceSourceSchema.optional(),
    voiceId: voiceIdSchema.optional(),
    speaker: bulbulSpeakerSchema.optional(),
    language: languageSchema.default("en-IN"),
    tab: tabContextSchema,
    task: z.string().trim().min(1).max(300).default("your task"),
    callNumber: z.number().int().min(1).max(100).default(1),
    history: z.array(excuseHistoryItemSchema).max(20).default([]),
    recentReplies: z.array(z.string().max(400)).max(12).default([]),
})
    .superRefine((data, ctx) => {
    const source = data.voiceSource ?? (data.speaker && !data.voiceId ? "bulbul" : "clone");
    if (source === "bulbul" && !data.speaker) {
        ctx.addIssue({
            code: "custom",
            path: ["speaker"],
            message: "Bulbul speaker is required when voiceSource is 'bulbul'",
        });
    }
    if (source === "clone" && !data.voiceId) {
        ctx.addIssue({
            code: "custom",
            path: ["voiceId"],
            message: "voiceId is required when voiceSource is 'clone'",
        });
    }
});
export const judgeFieldsSchema = z
    .object({
    task: z.string().trim().min(1).max(300),
    tab: z.string().min(2),
    history: z.string().default("[]"),
    recentReplies: z.string().default("[]"),
    round: z.coerce.number().int().min(1).max(2).default(1),
    language: languageSchema.default("en-IN"),
    voiceSource: voiceSourceSchema.optional(),
    voiceId: voiceIdSchema.optional(),
    speaker: bulbulSpeakerSchema.optional(),
    typedExcuse: z.string().trim().max(1000).optional(),
    firstExcuse: z.string().trim().max(1000).optional(),
    probeQuestion: z.string().trim().max(1000).optional(),
    emptyRetry: z
        .union([z.literal("true"), z.literal("false"), z.boolean()])
        .optional()
        .transform((v) => v === true || v === "true"),
})
    .superRefine((data, ctx) => {
    const source = data.voiceSource ?? (data.speaker && !data.voiceId ? "bulbul" : "clone");
    if (source === "bulbul" && !data.speaker) {
        ctx.addIssue({
            code: "custom",
            path: ["speaker"],
            message: "Bulbul speaker is required when voiceSource is 'bulbul'",
        });
    }
    if (source === "clone" && !data.voiceId) {
        ctx.addIssue({
            code: "custom",
            path: ["voiceId"],
            message: "voiceId is required when voiceSource is 'clone'",
        });
    }
});
export function parseJsonField(raw, schema, fieldName) {
    let parsed;
    try {
        parsed = JSON.parse(raw);
    }
    catch {
        throw new Error(`Invalid JSON in field "${fieldName}"`);
    }
    return schema.parse(parsed);
}
