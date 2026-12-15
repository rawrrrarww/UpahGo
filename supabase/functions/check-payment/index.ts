// check-payment: polling backup for the webhook (PRD Bab 10: webhook +
// polling). Asks Midtrans for the status of the caller's own pending QRIS
// and records it through the same verified path as the webhook.

import { createClient } from "jsr:@supabase/supabase-js@2";

import { getStatus, json } from "../_shared/midtrans.ts";

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const serverKey = Deno.env.get("MIDTRANS_SERVER_KEY");
  if (!supabaseUrl || !serviceRoleKey || !serverKey) {
    console.error("check-payment: missing server configuration");
    return json(500, { error: "server_misconfigured" });
  }

  const token = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  if (!token) return json(401, { error: "unauthorized" });
  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: userData, error: userError } = await admin.auth.getUser(token);
  if (userError || !userData.user) return json(401, { error: "unauthorized" });

  let jobId: unknown;
  try {
    jobId = (await req.json()).job_id;
  } catch {
    return json(400, { error: "invalid_json" });
  }
  if (typeof jobId !== "string") return json(400, { error: "invalid_job" });

  const { data: job } = await admin.from("jobs").select("poster_id")
    .eq("id", jobId).maybeSingle();
  if (!job || job.poster_id !== userData.user.id) {
    return json(404, { error: "not_found" });
  }
  const { data: payment } = await admin.from("payments")
    .select("midtrans_order_id, status")
    .eq("job_id", jobId)
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (!payment) return json(404, { error: "no_payment" });
  if (payment.status !== "pending") return json(200, { status: payment.status });

  const status = await getStatus(serverKey, payment.midtrans_order_id);
  if (status) {
    // This answer came straight from Midtrans over TLS with our server key,
    // so it is trusted like a verified notification.
    await admin.rpc("record_midtrans_status", {
      p_order_id: status.order_id,
      p_transaction_id: status.transaction_id,
      p_transaction_status: status.transaction_status,
      p_signature_valid: true,
      p_payload: status,
    });
  }

  const { data: after } = await admin.from("payments").select("status")
    .eq("midtrans_order_id", payment.midtrans_order_id).single();
  return json(200, { status: after?.status ?? payment.status });
});
