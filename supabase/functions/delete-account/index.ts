// delete-account: erases the signed-in user's personal data (PRD Bab 10,
// UU PDP). Transaction rows stay, so the profile is anonymised, the KTP files
// are deleted through the Storage API, and the auth user is soft-deleted
// (identities removed, sign-in no longer possible).
//
// Never log user ids, names, or paths.

import { createClient } from "jsr:@supabase/supabase-js@2";

function json(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    console.error("delete-account: missing server configuration");
    return json(500, { error: "server_misconfigured" });
  }

  const token = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  if (!token) return json(401, { error: "unauthorized" });

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: userData, error: userError } = await admin.auth.getUser(token);
  if (userError || !userData.user) return json(401, { error: "unauthorized" });
  const userId = userData.user.id;

  const { data: paths, error } = await admin.rpc("anonymize_account", {
    p_user_id: userId,
  });
  if (error) {
    // Rule refusals come back as their code for the app to explain.
    if (error.message === "balance_not_empty" || error.message === "work_in_progress") {
      return json(409, { error: error.message });
    }
    console.error("delete-account: anonymize failed", error.code);
    return json(500, { error: "delete_failed" });
  }

  const files = (paths ?? []) as string[];
  if (files.length > 0) {
    const { error: removeError } = await admin.storage.from("ktp").remove(files);
    if (removeError) console.error("delete-account: ktp remove failed");
  }

  const { error: authError } = await admin.auth.admin.deleteUser(userId, true);
  if (authError) {
    console.error("delete-account: auth delete failed", authError.status);
    return json(500, { error: "delete_failed" });
  }

  return json(200, { deleted: true });
});
