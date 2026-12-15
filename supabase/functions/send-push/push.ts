// Pure parts of send-push: the words of each push and the Google OAuth JWT.
// Texts mirror the notif* strings in lib/l10n/app_id.arb; keep them in step.

export type NotificationRow = {
  user_id: string;
  kind: string;
  job_id: string | null;
  params: Record<string, unknown> | null;
};

export type PushText = { title: string; body: string };

/// "Rp 150.000", same as formatRupiah in the app.
export function rupiah(amount: number): string {
  return `Rp ${Math.trunc(amount).toLocaleString("id-ID")}`;
}

export function pushText(n: NotificationRow): PushText {
  const p = n.params ?? {};
  const title = typeof p.job_title === "string" ? p.job_title : "";
  const money = typeof p.amount === "number" ? rupiah(p.amount) : "";
  const hours = typeof p.hours === "number" ? p.hours : 0;
  const body = (() => {
    switch (n.kind) {
      case "application_new":
        return `Pelamar baru di ${title}.`;
      case "application_accepted":
        return `Kamu diterima di ${title}.`;
      case "application_rejected":
        return `Lamaranmu di ${title} belum diterima.`;
      case "chat_message":
        return "Ada pesan baru.";
      case "wage_offer":
        return `Ada tawaran upah ${money}.`;
      case "wage_offer_answered":
        return p.accepted === true
          ? "Tawaran upahmu diterima."
          : "Tawaran upahmu ditolak.";
      case "qris_ready":
        return `Slot ${title} sudah penuh. Bayar upah lewat QRIS.`;
      case "payment_paid":
        return `Upah ${title} sudah dibayar dan aman.`;
      case "job_cancelled":
        return `Lowongan ${title} dibatalkan.`;
      case "work_done":
        return `Pekerjaan ${title} selesai. Jangan lupa beri ulasan.`;
      case "wage_released":
        return `Upah ${money} dari ${title} masuk saldo.`;
      case "wage_refunded":
        return `Uang ${money} dari ${title} kembali ke saldo.`;
      case "review_received":
        return "Kamu mendapat ulasan baru.";
      case "report_resolved":
        return "Laporanmu sudah ditinjau admin.";
      case "no_show_claimed":
        return `Pemberi kerja ${title} bilang kamu tidak hadir. Bantah dalam 24 jam kalau kamu hadir.`;
      case "reminder_complete":
        return `Tekan Pekerjaan Selesai untuk ${title}. Upah otomatis cair dalam ${hours} jam.`;
      case "invitation":
        return `Kamu diundang ke ${title} (${money}).`;
      case "job_match":
        return `Lowongan baru yang sangat cocok: ${title}.`;
      case "verification_approved":
        return "KTP kamu sudah diverifikasi. Sekarang kamu bisa melamar dan memasang lowongan.";
      case "verification_rejected":
        return "Verifikasi KTP kamu ditolak admin.";
      default:
        return "Ada kabar baru untukmu.";
    }
  })();
  return { title: "UpahGo", body };
}

/// FCM data values must be strings. The app routes a tap with these, the
/// same way a tap in the in-app list does.
export function pushData(n: NotificationRow): Record<string, string> {
  const data: Record<string, string> = { kind: n.kind };
  if (n.job_id) data.job_id = n.job_id;
  const thread = n.params?.thread_id;
  if (typeof thread === "string") data.thread_id = thread;
  return data;
}

export type ServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
};

function base64url(bytes: Uint8Array | string): string {
  const raw = typeof bytes === "string" ? new TextEncoder().encode(bytes) : bytes;
  let s = "";
  for (const b of raw) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToDer(pem: string): Uint8Array<ArrayBuffer> {
  const b64 = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  const binary = atob(b64);
  // Backed by a plain ArrayBuffer so WebCrypto accepts it as a BufferSource.
  const der = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) der[i] = binary.charCodeAt(i);
  return der;
}

/// Signed JWT for the OAuth 2.0 token exchange (service account flow).
export async function serviceAccountJwt(
  sa: ServiceAccount,
  nowSeconds: number,
): Promise<string> {
  const header = base64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = base64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: nowSeconds,
    exp: nowSeconds + 3600,
  }));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToDer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(`${header}.${claims}`),
  );
  return `${header}.${claims}.${base64url(new Uint8Array(signature))}`;
}

/// FCM answers these when a token no longer belongs to an installed app.
export function isDeadToken(status: number, body: string): boolean {
  return status === 404 || body.includes("UNREGISTERED") ||
    (status === 400 && body.includes("registration token"));
}
