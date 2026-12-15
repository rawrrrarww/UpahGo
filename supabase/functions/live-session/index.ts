// live-session: real dependencies (Supabase + Google token endpoint).
// Settings and key live in Edge Function secrets; nothing sensitive is logged.

import { createClient } from "jsr:@supabase/supabase-js@2";

import { json } from "../_shared/extraction.ts";
import { handle } from "./handler.ts";

const TOKEN_URL = "https://generativelanguage.googleapis.com/v1beta/auth_tokens";
const TIMEOUT_MS = 15_000;

Deno.serve(async (req) => {
  const env = (name: string) => Deno.env.get(name) ?? "";
  const supabaseUrl = env("SUPABASE_URL");
  const serviceRoleKey = env("SUPABASE_SERVICE_ROLE_KEY");
  const apiKey = env("XKIRO_API_KEY");
  const model = env("GEMINI_LIVE_MODEL_ID") || "gemini-4-live";
  if (!supabaseUrl || !serviceRoleKey || !apiKey) {
    console.error("live-session: missing server configuration");
    return json(500, { error: "server_misconfigured" });
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  return await handle(req, {
    authenticate: async (token) => {
      const { data, error } = await admin.auth.getUser(token);
      return error ? null : data.user?.id ?? null;
    },
    hasConsent: async (userId, consentFeature) => {
      const { data } = await admin.from("ai_conversations")
        .select("consented_at")
        .eq("user_id", userId).eq("feature", consentFeature)
        .maybeSingle();
      return Boolean(data?.consented_at);
    },
    consumeQuota: async (userId, limit) => {
      const { data, error } = await admin.rpc("consume_ai_quota", {
        p_user_id: userId,
        p_limit: limit,
      });
      return !error && data === true;
    },
    mintToken: async (setup) => {
      const now = Date.now();
      const response = await fetch(TOKEN_URL, {
        method: "POST",
        headers: { "x-goog-api-key": apiKey, "Content-Type": "application/json" },
        body: JSON.stringify({
          uses: 1,
          expireTime: new Date(now + 20 * 60_000).toISOString(),
          newSessionExpireTime: new Date(now + 60_000).toISOString(),
          bidiGenerateContentSetup: setup,
        }),
        signal: AbortSignal.timeout(TIMEOUT_MS),
      });
      if (!response.ok) {
        await response.body?.cancel();
        throw new Error(`token_endpoint_${response.status}`);
      }
      const data = await response.json();
      if (typeof data.name !== "string" || !data.name) throw new Error("token_missing");
      return data.name;
    },
  }, model);
});
