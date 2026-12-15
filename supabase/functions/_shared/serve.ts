// Real dependencies (Supabase + XKiro) for the AI extraction functions.
// Settings and key live in Edge Function secrets (docs/xkiro.md).

import { createClient } from "jsr:@supabase/supabase-js@2";

import { type Deps, json } from "./extraction.ts";

const TIMEOUT_MS = 30_000;

export function serveExtraction(
  feature: "profile" | "job_post",
  maxTokens: number,
  handle: (req: Request, deps: Deps) => Promise<Response>,
): void {
  Deno.serve(async (req) => {
    const env = (name: string) => Deno.env.get(name) ?? "";
    const supabaseUrl = env("SUPABASE_URL");
    const serviceRoleKey = env("SUPABASE_SERVICE_ROLE_KEY");
    const baseUrl = env("XKIRO_BASE_URL");
    const model = env("XKIRO_MODEL_ID");
    const apiKey = env("XKIRO_API_KEY");
    if (!supabaseUrl || !serviceRoleKey || !baseUrl || !model || !apiKey) {
      console.error("ai: missing server configuration");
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
      hasConsent: async (userId) => {
        const { data } = await admin.from("ai_conversations")
          .select("consented_at")
          .eq("user_id", userId).eq("feature", feature)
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
      complete: async (messages, options) => {
        const send = () =>
          fetch(`${baseUrl}/chat/completions`, {
            method: "POST",
            headers: {
              Authorization: `Bearer ${apiKey}`,
              "Content-Type": "application/json",
            },
            body: JSON.stringify({
              model,
              messages,
              reasoning_effort: "none",
              response_format: { type: "json_object" },
              max_tokens: options?.maxTokens ?? maxTokens,
            }),
            signal: AbortSignal.timeout(TIMEOUT_MS),
          });
        let response = await send();
        // Free tiers answer 503 under load or 429 when rate limited (Gemini);
        // one short retry often clears it.
        if (response.status === 503 || response.status === 429) {
          await response.body?.cancel();
          await new Promise((resolve) => setTimeout(resolve, 2000));
          response = await send();
        }
        if (!response.ok) throw new Error(`xkiro_${response.status}`);
        const data = await response.json();
        return data.choices?.[0]?.message?.content ?? "";
      },
    });
  });
}
