// Starts a Gemini Live voice session: checks login, feature, consent and
// quota, then asks the token minter for a one-use ephemeral token whose setup
// (model, audio, instructions, transcription) is locked server side.

import { DAILY_LIMIT, json } from "../_shared/extraction.ts";
import { todayWib } from "../job-extract/handler.ts";
import { FEATURES, type Feature, systemInstruction } from "./prompts.ts";

export type LiveDeps = {
  /** User id for the bearer token, or null. */
  authenticate: (token: string) => Promise<string | null>;
  hasConsent: (
    userId: string,
    consentFeature: "profile" | "job_post",
  ) => Promise<boolean>;
  /** Counts a call; false when today's limit is used up. */
  consumeQuota: (userId: string, limit: number) => Promise<boolean>;
  /** Returns the ephemeral token name; throws on provider errors. */
  mintToken: (setup: Record<string, unknown>) => Promise<string>;
};

export async function handle(
  req: Request,
  deps: LiveDeps,
  model: string,
  now: Date = new Date(),
): Promise<Response> {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });

  const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  const userId = token ? await deps.authenticate(token) : null;
  if (!userId) return json(401, { error: "unauthorized" });

  let feature: Feature | null = null;
  try {
    const body = await req.json();
    const value = body?.feature;
    if (typeof value === "string" && (FEATURES as readonly string[]).includes(value)) {
      feature = value as Feature;
    }
  } catch (_) {
    // falls through to invalid_feature
  }
  if (!feature) return json(422, { error: "invalid_feature" });

  const consentFeature = feature === "job_post" ? "job_post" : "profile";
  if (!await deps.hasConsent(userId, consentFeature)) {
    return json(403, { error: "consent_required" });
  }
  if (!await deps.consumeQuota(userId, DAILY_LIMIT)) {
    return json(429, { error: "daily_limit" });
  }

  const setup = {
    model: `models/${model}`,
    generationConfig: { responseModalities: ["AUDIO"] },
    systemInstruction: {
      parts: [{ text: systemInstruction(feature, todayWib(now)) }],
    },
    inputAudioTranscription: {},
    outputAudioTranscription: {},
  };
  try {
    return json(200, { token: await deps.mintToken(setup), model });
  } catch (e) {
    console.error(`live-session: ${feature} mint failed: ${(e as Error).message}`);
    return json(502, { error: "live_unavailable" });
  }
}
