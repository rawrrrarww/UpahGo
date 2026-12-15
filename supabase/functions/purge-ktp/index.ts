// purge-ktp: deletes KTP photos and selfies once a verification is final
// (PRD Bab 10, Retensi data). Called daily by pg_cron (job purge-ktp-files,
// migration 20261130101600) with the service role key as the bearer token.
//
// Files go through the Storage API: direct deletes from storage tables are
// not allowed. Never log paths or user ids.

import { createClient } from "jsr:@supabase/supabase-js@2";

function json(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

type Row = {
  user_id: string;
  ktp_image_path: string | null;
  selfie_image_path: string | null;
};

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    console.error("purge-ktp: missing server configuration");
    return json(500, { error: "server_misconfigured" });
  }

  // Scheduler only: the caller must hold the service role key.
  const token = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  if (token !== serviceRoleKey) return json(401, { error: "unauthorized" });

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data, error } = await admin.rpc("ktp_files_to_purge");
  if (error) {
    console.error("purge-ktp: list failed", error.code);
    return json(500, { error: "list_failed" });
  }

  let purged = 0;
  let failed = 0;
  for (const row of (data ?? []) as Row[]) {
    const paths = [row.ktp_image_path, row.selfie_image_path]
      .filter((p): p is string => !!p);
    const { error: removeError } = await admin.storage.from("ktp").remove(paths);
    if (removeError) {
      failed++;
      continue;
    }
    const { error: markError } = await admin.rpc("mark_ktp_purged", {
      p_user_id: row.user_id,
    });
    if (markError) failed++;
    else purged++;
  }

  return json(200, { purged, failed });
});
