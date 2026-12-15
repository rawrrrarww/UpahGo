// NIK (Nomor Induk Kependudukan) helpers. Pure functions, no I/O.
//
// Structure: 6 digits region, 6 digits birth date (DDMMYY; women add 40 to
// DD), 4 digits serial. The sex encoded in DD is read only to recover the
// day and is never returned or stored (no gender in ranking).

const NIK_PATTERN = /^\d{16}$/;

/** True when the value is exactly 16 digits. */
export function isNikFormat(nik: string): boolean {
  return NIK_PATTERN.test(nik);
}

/**
 * Birth date encoded in the NIK as YYYY-MM-DD, or null if the digits do
 * not form a real calendar date. Two-digit years resolve to the latest
 * year that is not in the future relative to `today`.
 */
export function birthDateFromNik(nik: string, today: Date): string | null {
  if (!isNikFormat(nik)) return null;

  let day = Number(nik.slice(6, 8));
  const month = Number(nik.slice(8, 10));
  const yy = Number(nik.slice(10, 12));
  if (day > 40) day -= 40;

  const currentYear = today.getUTCFullYear();
  let year = 2000 + yy;
  if (year > currentYear) year -= 100;

  const date = new Date(Date.UTC(year, month - 1, day));
  const isRealDate = date.getUTCFullYear() === year &&
    date.getUTCMonth() === month - 1 &&
    date.getUTCDate() === day;
  if (!isRealDate) return null;

  return date.toISOString().slice(0, 10);
}

/** HMAC-SHA256 of the NIK, hex-encoded. The plain NIK is never stored. */
export async function hashNik(nik: string, secret: string): Promise<string> {
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign("HMAC", key, encoder.encode(nik));
  return Array.from(new Uint8Array(signature))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}
