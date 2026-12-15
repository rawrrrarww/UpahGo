// midtrans-webhook: Payment Notification URL for the Midtrans dashboard.
// Deploy with --no-verify-jwt (Midtrans sends no Supabase token); trust comes
// from the SHA-512 signature instead. Idempotent: the database records each
// (transaction_id, status) once (payment_events_once).

import { createClient } from "jsr:@supabase/supabase-js@2";

import { json, type MidtransStatus, validSignature } from "../_shared/midtrans.ts";

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const serverKey = Deno.env.get("MIDTRANS_SERVER_KEY");
  if (!supabaseUrl || !serviceRoleKey || !serverKey) {
    console.error("midtrans-webhook: missing server configuration");
    return json(500, { error: "server_misconfigured" });
  }

  let n: MidtransStatus;
  try {
    n = await req.json();
  } catch {
    return json(400, { error: "invalid_json" });
  }
  if (!n.order_id || !n.transaction_id || !n.transaction_status) {
    return json(400, { error: "invalid_payload" });
  }

  const signatureValid = await validSignature(serverKey, n);
  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data, error } = await admin.rpc("record_midtrans_status", {
    p_order_id: n.order_id,
    p_transaction_id: n.transaction_id,
    p_transaction_status: n.transaction_status,
    p_signature_valid: signatureValid,
    p_payload: n,
  });
  if (error) {
    console.error("midtrans-webhook: record failed", error.code);
    // Midtrans retries on non-2xx.
    return json(500, { error: "record_failed" });
  }
  return json(200, { outcome: data });
});
