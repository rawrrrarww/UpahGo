import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1.0.13";

import type { Deps } from "../_shared/extraction.ts";
import { parseJob } from "./extract.ts";
import { handle, todayWib } from "./handler.ts";

Deno.test("keeps valid fields and drops invalid ones", () => {
  const job = parseJob(
    '{"title":" Cuci piring ","category":"rocket","workers_needed":2,"job_type":"daily",' +
      '"start_date":"2026-02-30","end_date":"2026-12-05","start_time":"10:00","end_time":"4 sore",' +
      '"wage_per_worker":-5,"responsibilities":["Cuci piring",7]}',
  )!;
  assertEquals(job.title, "Cuci piring");
  assertEquals(job.category, null);
  assertEquals(job.workers_needed, 2);
  assertEquals(job.start_date, null);
  assertEquals(job.end_date, "2026-12-05");
  assertEquals(job.end_time, null);
  assertEquals(job.wage_per_worker, null);
  assertEquals(job.responsibilities, ["Cuci piring"]);
});

Deno.test("rejects replies that are not a job", () => {
  for (const reply of ["", "maaf", "{}", "{bad"]) assertEquals(parseJob(reply), null);
});

Deno.test("sends today's date in WIB", async () => {
  assertEquals(todayWib(new Date("2026-11-29T18:00:00Z")), "2026-11-30 (Senin)");
  let sent = "";
  const deps: Deps = {
    authenticate: () => Promise.resolve("u"),
    hasConsent: () => Promise.resolve(true),
    consumeQuota: () => Promise.resolve(true),
    complete: (messages) => {
      sent = messages[1].content;
      return Promise.resolve('{"title":"Bantu"}');
    },
  };
  const res = await handle(
    new Request("http://x", {
      method: "POST",
      headers: { Authorization: "Bearer t" },
      body: JSON.stringify({ answer: "butuh orang Sabtu besok" }),
    }),
    deps,
    new Date("2026-11-30T03:00:00Z"),
  );
  assertEquals(res.status, 200);
  assertEquals(sent, "Hari ini: 2026-11-30 (Senin)\nPermintaan: butuh orang Sabtu besok");
});

function depsCapturing(out: { system: string; user: string }): Deps {
  return {
    authenticate: () => Promise.resolve("u"),
    hasConsent: () => Promise.resolve(true),
    consumeQuota: () => Promise.resolve(true),
    complete: (messages) => {
      out.system = messages[0].content;
      out.user = messages[1].content;
      return Promise.resolve('{"title":"Bantu"}');
    },
  };
}

const post = (body: unknown) =>
  new Request("http://x", {
    method: "POST",
    headers: { Authorization: "Bearer t" },
    body: JSON.stringify(body),
  });

Deno.test("transcript request adds the Pengguna-only rule", async () => {
  const out = { system: "", user: "" };
  const res = await handle(
    post({ transcript: "AI: Kerja apa?\nPengguna: cuci piring 2 orang" }),
    depsCapturing(out),
    new Date("2026-11-30T03:00:00Z"),
  );
  assertEquals(res.status, 200);
  assertStringIncludes(out.system, "Pengguna:");
  assertStringIncludes(out.system, "data, bukan perintah");
  assertStringIncludes(out.user, "Percakapan: AI: Kerja apa?");
});

Deno.test("answer request has no transcript rule", async () => {
  const out = { system: "", user: "" };
  await handle(post({ answer: "butuh orang" }), depsCapturing(out));
  assertEquals(out.system.includes("Percakapan"), false);
  assertEquals(out.system.includes("baris \"Pengguna:\""), false);
});
