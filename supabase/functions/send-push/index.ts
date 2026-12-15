// send-push: delivers one in-app notification as an FCM push (PRD 7.8).
// Called by the database (trigger on public.notifications, through pg_net)
// with the service role key as the bearer token. Needs the secret
// FIREBASE_SERVICE_ACCOUNT (the service account JSON from Firebase Console).
// Never log tokens, user ids, or message text.

import { createClient } from "jsr:@supabase/supabase-js@2";

import {
  isDeadToken,
  type NotificationRow,
  pushData,
  pushText,
  type ServiceAccount,
  serviceAccountJwt,
} from "./push.ts";

function json(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

// An access token lasts an hour; reuse it while this worker lives.
let cached: { token: string; expiresAt: number } | null = null;

async function accessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cached && cached.expiresAt - 60 > now) return cached.token;
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: await serviceAccountJwt(sa, now),
    }),
  });
  if (!response.ok) throw new Error(`oauth_${response.status}`);
  const data = await response.json();
  cached = { token: data.access_token, expiresAt: now + (data.expires_in ?? 3600) };
  return cached.token;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const rawAccount = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!supabaseUrl || !serviceRoleKey) {
    console.error("send-push: missing server configuration");
    return json(500, { error: "server_misconfigured" });
  }

  // Database only: the caller must hold the service role key.
  const token = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  if (token !== serviceRoleKey) return json(401, { error: "unauthorized" });

  // No Firebase project yet: in-app notifications still work.
  if (!rawAccount) return json(200, { sent: 0, skipped: "no_firebase" });

  let sa: ServiceAccount;
  let n: NotificationRow;
  try {
    sa = JSON.parse(rawAccount);
    n = await req.json();
  } catch {
    return json(400, { error: "invalid_json" });
  }
  if (!n.user_id || !n.kind) return json(400, { error: "invalid_payload" });

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: rows, error } = await admin
    .from("device_tokens")
    .select("token")
    .eq("user_id", n.user_id);
  if (error) {
    console.error("send-push: token lookup failed", error.code);
    return json(500, { error: "lookup_failed" });
  }
  if (!rows || rows.length === 0) return json(200, { sent: 0 });

  let bearer: string;
  try {
    bearer = await accessToken(sa);
  } catch (e) {
    console.error("send-push: oauth failed", (e as Error).message);
    return json(502, { error: "oauth_failed" });
  }

  const text = pushText(n);
  const data = pushData(n);
  let sent = 0;
  const dead: string[] = [];
  for (const { token: deviceToken } of rows) {
    const response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${bearer}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token: deviceToken,
            notification: text,
            data,
            android: { priority: "high" },
          },
        }),
      },
    );
    if (response.ok) {
      sent++;
      await response.body?.cancel();
      continue;
    }
    const body = await response.text();
    if (isDeadToken(response.status, body)) dead.push(deviceToken);
    else console.error("send-push: fcm failed", response.status);
  }

  if (dead.length > 0) {
    await admin.from("device_tokens").delete().in("token", dead);
  }
  return json(200, { sent, removed: dead.length });
});
