// verify-identity: records a KTP verification for the signed-in user.
//
// The app reads the KTP on the phone (ML Kit OCR), lets the user confirm the
// fields, uploads the KTP photo and selfie to the private "ktp" bucket under
// "<user_id>/", then calls this function. Face match / liveness is simulated
// in the prototype and recorded as such (Langkah 0, no. 13).
//
// Never log the NIK, the name, or the birth date.

import { createClient } from "jsr:@supabase/supabase-js@2";

import { birthDateFromNik, hashNik, isNikFormat } from "./nik.ts";

type Body = {
  nik?: unknown;
  full_name?: unknown;
  birth_date?: unknown;
  ktp_image_path?: unknown;
  selfie_image_path?: unknown;
  edited_by_user?: unknown;
};

const ISO_DATE = /^\d{4}-\d{2}-\d{2}$/;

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
  const nikSecret = Deno.env.get("NIK_HMAC_SECRET");
  if (!supabaseUrl || !serviceRoleKey || !nikSecret) {
    console.error("verify-identity: missing server configuration");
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

  let body: Body;
  try {
    body = await req.json();
  } catch {
    return json(400, { error: "invalid_json" });
  }

  const nik = typeof body.nik === "string" ? body.nik.trim() : "";
  const fullName = typeof body.full_name === "string"
    ? body.full_name.trim().replace(/\s+/g, " ")
    : "";
  const birthDate = typeof body.birth_date === "string" ? body.birth_date : "";
  const ktpPath = typeof body.ktp_image_path === "string" ? body.ktp_image_path : "";
  const selfiePath = typeof body.selfie_image_path === "string" ? body.selfie_image_path : "";
  const editedByUser = body.edited_by_user === true;

  if (!isNikFormat(nik)) return json(422, { error: "invalid_nik" });
  if (fullName.length < 2 || fullName.length > 120) {
    return json(422, { error: "invalid_name" });
  }
  if (!ISO_DATE.test(birthDate) || Number.isNaN(Date.parse(birthDate))) {
    return json(422, { error: "invalid_birth_date" });
  }
  // Files must sit in the caller's own folder of the private bucket.
  const ownFolder = `${userId}/`;
  if (!ktpPath.startsWith(ownFolder) || !selfiePath.startsWith(ownFolder)) {
    return json(422, { error: "invalid_image_path" });
  }

  // OCR fields the user corrected, or a birth date that disagrees with the
  // NIK, go to manual review instead of being trusted automatically.
  const nikBirthDate = birthDateFromNik(nik, new Date());
  const needsManualReview = editedByUser || nikBirthDate !== birthDate;

  const nikHash = await hashNik(nik, nikSecret);

  const { data: status, error } = await admin.rpc("record_identity_verification", {
    p_user_id: userId,
    p_nik_hash: nikHash,
    p_full_name: fullName.toUpperCase(),
    p_birth_date: birthDate,
    p_ktp_image_path: ktpPath,
    p_selfie_image_path: selfiePath,
    p_needs_manual_review: needsManualReview,
  });

  if (error) {
    if (error.message?.includes("nik_already_registered")) {
      return json(409, { error: "nik_already_registered" });
    }
    console.error("verify-identity: rpc failed", error.code);
    return json(500, { error: "verification_failed" });
  }

  // "verified" | "pending_review" | "rejected" (rejected = under 18, BR-01)
  return json(200, { status });
});
