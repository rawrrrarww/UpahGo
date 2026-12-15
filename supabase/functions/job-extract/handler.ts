// F-AI-07 request handling.

import { type Deps, handleExtraction, saidOf } from "../_shared/extraction.ts";
import { buildMessages, parseJob } from "./extract.ts";

/** Today in Indonesia (WIB) with the weekday, e.g. "2026-11-30 (Senin)". */
export function todayWib(now: Date): string {
  const wib = new Date(now.getTime() + 7 * 3600_000);
  const days = ["Minggu", "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu"];
  return `${wib.toISOString().slice(0, 10)} (${days[wib.getUTCDay()]})`;
}

export function handle(req: Request, deps: Deps, now = new Date()): Promise<Response> {
  return handleExtraction(req, deps, {
    readInput: saidOf,
    buildMessages: (said, retry) => buildMessages(said, todayWib(now), retry),
    parse: parseJob,
  });
}
