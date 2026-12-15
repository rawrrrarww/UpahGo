// Midtrans helpers: Snap payment links and Core API status. Facts from the
// official docs (docs.midtrans.com: reference/backend-integration,
// snap-advanced-feature, get-transaction-status, https-notification-webhooks):
// * Basic auth = base64(serverKey + ":").
// * Snap: POST {snap}/snap/v1/transactions -> 201 {token, redirect_url};
//   expiry {start_time "YYYY-MM-DD HH:MM:SS +0700", unit, duration}.
// * Status: GET {base}/v2/{order_id}/status.
// * Notification signature = SHA512(order_id + status_code + gross_amount +
//   serverKey), gross_amount exactly as sent by Midtrans (e.g. "275000.00").
// Keys live in Edge Function secrets only.

export const MIDTRANS_BASE_URL = Deno.env.get("MIDTRANS_BASE_URL") ??
  "https://api.sandbox.midtrans.com";

function authHeader(serverKey: string): string {
  return "Basic " + btoa(serverKey + ":");
}

/** "2026-11-30 10:00:00 +0700" (custom_expiry.order_time, GMT+7). */
export function wibTimestamp(date: Date): string {
  const wib = new Date(date.getTime() + 7 * 60 * 60 * 1000);
  const pad = (n: number) => n.toString().padStart(2, "0");
  return `${wib.getUTCFullYear()}-${pad(wib.getUTCMonth() + 1)}-${pad(wib.getUTCDate())} ` +
    `${pad(wib.getUTCHours())}:${pad(wib.getUTCMinutes())}:${pad(wib.getUTCSeconds())} +0700`;
}

/** Snap (payment page with every active method), docs.midtrans.com
 * reference/backend-integration: POST {snap}/snap/v1/transactions -> 201
 * {token, redirect_url}. */
export const MIDTRANS_SNAP_BASE_URL = Deno.env.get("MIDTRANS_SNAP_BASE_URL") ??
  "https://app.sandbox.midtrans.com";

/** One payment link per job, valid for 60 minutes, never re-issued (BR-05). */
export const PAYMENT_WINDOW_MINUTES = 60;

export type SnapResult = { payUrl: string } | { error: string };

export async function createSnap(
  serverKey: string,
  orderId: string,
  amount: number,
  startTime: Date,
  fetchFn: typeof fetch = fetch,
): Promise<SnapResult> {
  const res = await fetchFn(`${MIDTRANS_SNAP_BASE_URL}/snap/v1/transactions`, {
    method: "POST",
    headers: {
      Accept: "application/json",
      "Content-Type": "application/json",
      Authorization: authHeader(serverKey),
    },
    body: JSON.stringify({
      transaction_details: { order_id: orderId, gross_amount: amount },
      // start_time pins the countdown to the database row, also for
      // bank transfer and minimarket methods.
      expiry: {
        start_time: wibTimestamp(startTime),
        unit: "minute",
        duration: PAYMENT_WINDOW_MINUTES,
      },
    }),
  });
  const body = await res.json().catch(() => ({}));
  if (res.status !== 201) return { error: String(res.status) };
  return typeof body.redirect_url === "string"
    ? { payUrl: body.redirect_url }
    : { error: "no_redirect_url" };
}

export type MidtransStatus = {
  order_id: string;
  transaction_id: string;
  transaction_status: string;
  status_code: string;
  gross_amount: string;
  signature_key?: string;
  fraud_status?: string;
};

export async function getStatus(
  serverKey: string,
  orderId: string,
): Promise<MidtransStatus | null> {
  const res = await fetch(
    `${MIDTRANS_BASE_URL}/v2/${encodeURIComponent(orderId)}/status`,
    { headers: { Accept: "application/json", Authorization: authHeader(serverKey) } },
  );
  if (!res.ok) return null;
  const body = await res.json().catch(() => null);
  return body?.order_id ? body as MidtransStatus : null;
}

export async function validSignature(
  serverKey: string,
  n: MidtransStatus,
): Promise<boolean> {
  if (!n.signature_key) return false;
  const data = new TextEncoder().encode(
    n.order_id + n.status_code + n.gross_amount + serverKey,
  );
  const digest = await crypto.subtle.digest("SHA-512", data);
  const hex = Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
  return hex === n.signature_key;
}

export function json(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}
