import { assert, assertEquals } from "jsr:@std/assert@1.0.13";

import { isDeadToken, pushData, pushText, rupiah } from "./push.ts";

const row = (kind: string, params: Record<string, unknown> = {}) => ({
  user_id: "u1",
  kind,
  job_id: "j1",
  params,
});

Deno.test("formats money like the app", () => {
  assertEquals(rupiah(150000), "Rp 150.000");
  assertEquals(rupiah(0), "Rp 0");
});

Deno.test("words match the in-app notification", () => {
  assertEquals(
    pushText(row("wage_released", { job_title: "Cuci piring", amount: 100000 }))
      .body,
    "Upah Rp 100.000 dari Cuci piring masuk saldo.",
  );
  assertEquals(
    pushText(row("wage_offer_answered", { accepted: true })).body,
    "Tawaran upahmu diterima.",
  );
  assertEquals(
    pushText(row("reminder_complete", { job_title: "Cat", hours: 4 })).body,
    "Tekan Pekerjaan Selesai untuk Cat. Upah otomatis cair dalam 4 jam.",
  );
  assertEquals(pushText(row("something_new")).title, "UpahGo");
});

Deno.test("data carries only routing fields, all strings", () => {
  assertEquals(
    pushData(row("chat_message", { thread_id: "t1", job_title: "x" })),
    { kind: "chat_message", job_id: "j1", thread_id: "t1" },
  );
  assertEquals(
    pushData({ user_id: "u1", kind: "review_received", job_id: null, params: null }),
    { kind: "review_received" },
  );
});

Deno.test("recognises tokens of uninstalled apps", () => {
  assert(isDeadToken(404, ""));
  assert(isDeadToken(400, '{"error":{"details":[{"errorCode":"UNREGISTERED"}]}}'));
  assert(!isDeadToken(500, "internal"));
});
