import { assert, assertEquals } from "jsr:@std/assert@1.0.13";

import { buildMessages, parseSummary, readInput } from "./extract.ts";

Deno.test("collapses whitespace and trims the summary", () => {
  assertEquals(parseSummary('{"summary":"  Saya  rajin "}'), { summary: "Saya rajin" });
});

Deno.test("cuts a long summary to 600 characters", () => {
  const out = parseSummary(JSON.stringify({ summary: "a".repeat(700) }));
  assertEquals(out?.summary.length, 600);
});

Deno.test("an empty or missing summary is unusable", () => {
  assertEquals(parseSummary('{"summary":""}'), null);
  assertEquals(parseSummary('{"x":1}'), null);
  assertEquals(parseSummary('{"summary":5}'), null);
});

Deno.test("system prompt forbids adding facts", () => {
  const messages = buildMessages("Pengguna: saya rajin", false);
  assert(messages[0].content.includes("Jangan menambah"));
  assert(messages[0].content.includes("Pengguna:"));
});

Deno.test("input is the transcript only", () => {
  assertEquals(readInput({ transcript: " Pengguna: halo " }), "Pengguna: halo");
  assertEquals(readInput({ answer: "halo" }), null);
});
