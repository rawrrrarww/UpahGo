import { assertEquals } from "jsr:@std/assert@1.0.13";

import { MAX_TRANSCRIPT_CHARS, saidOf, transcriptOf } from "./extraction.ts";

Deno.test("transcriptOf trims and enforces the limit", () => {
  assertEquals(
    transcriptOf({ transcript: " AI: Halo\nPengguna: masak " }),
    "AI: Halo\nPengguna: masak",
  );
  assertEquals(transcriptOf({ transcript: "a".repeat(MAX_TRANSCRIPT_CHARS + 1) }), null);
  assertEquals(transcriptOf({ transcript: "a".repeat(MAX_TRANSCRIPT_CHARS) }) !== null, true);
  assertEquals(transcriptOf({ transcript: "   " }), null);
  assertEquals(transcriptOf({ transcript: 5 }), null);
  assertEquals(transcriptOf({}), null);
});

Deno.test("saidOf prefers the transcript over the answer", () => {
  assertEquals(saidOf({ answer: "a", transcript: "b" }), { kind: "transcript", text: "b" });
  assertEquals(saidOf({ answer: "a" }), { kind: "answer", text: "a" });
  assertEquals(saidOf({}), null);
});
