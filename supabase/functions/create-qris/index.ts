// create-qris: the employer's single payment link (Midtrans Snap: QRIS,
// e-wallet, bank transfer, card, minimarket) for a job whose slots are full
// (PRD 7.4, BR-04, BR-05). Valid for 60 minutes. Returns the live link if one
// already exists, never a second one. The amount comes from the database,
// not the app. The name is kept from the QRIS-only version.

import { createClient } from "jsr:@supabase/supabase-js@2";

import { createSnap, json, PAYMENT_WINDOW_MINUTES } from "../_shared/midtrans.ts";

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const serverKey = Deno.env.get("MIDTRANS_SERVER_KEY");
  if (!supabaseUrl || !serviceRoleKey || !serverKey) {
    console.error("create-qris: missing server configuration");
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

  const { data: prepared, error } = await admin.rpc("prepare_payment", {
    p_user_id: userData.user.id,
    p_job_id: jobId,
  });
  if (error) {
    const known = ["not_found", "not_awaiting_payment"];
    if (known.includes(error.message)) return json(409, { error: error.message });
    console.error("create-qris: prepare failed", error.code);
    return json(500, { error: "prepare_failed" });
  }

  const p = prepared as {
    payment_id: string;
    order_id: string;
    amount: number;
    status: string;
    qr_url: string | null;
    expires_at: string;
    existing: boolean;
  };
  const { qr_url: storedUrl, ...rest } = p;
  if (p.existing && (storedUrl || p.status === "paid")) {
    return json(200, { ...rest, pay_url: storedUrl });
  }

  // The Midtrans expiry starts from the same moment as the database row.
  const startTime = new Date(
    new Date(p.expires_at).getTime() - PAYMENT_WINDOW_MINUTES * 60 * 1000,
  );
  const charge = await createSnap(serverKey, p.order_id, p.amount, startTime);
  if ("error" in charge) {
    await admin.rpc("finish_payment", { p_payment_id: p.payment_id, p_qr_url: null });
    console.error("create-qris: charge failed", charge.error);
    return json(502, { error: "midtrans_failed" });
  }
  await admin.rpc("finish_payment", {
    p_payment_id: p.payment_id,
    p_qr_url: charge.payUrl,
  });
  return json(200, { ...rest, pay_url: charge.payUrl });
});
