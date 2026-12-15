import { assertEquals, assertNotEquals } from "jsr:@std/assert@1.0.13";

import { birthDateFromNik, hashNik, isNikFormat } from "./nik.ts";

const today = new Date(Date.UTC(2026, 10, 30));

Deno.test("accepts exactly 16 digits only", () => {
  assertEquals(isNikFormat("3273010101900001"), true);
  assertEquals(isNikFormat("327301010190000"), false);
  assertEquals(isNikFormat("32730101019000011"), false);
  assertEquals(isNikFormat("3273O10101900001"), false);
  assertEquals(isNikFormat(" 3273010101900001"), false);
});

Deno.test("reads a man's birth date (DDMMYY)", () => {
  assertEquals(birthDateFromNik("3273011505900001", today), "1990-05-15");
});

Deno.test("reads a woman's birth date (DD + 40)", () => {
  assertEquals(birthDateFromNik("3273015505900001", today), "1990-05-15");
});

Deno.test("two-digit year never lands in the future", () => {
  assertEquals(birthDateFromNik("3273010101080001", today), "2008-01-01");
  assertEquals(birthDateFromNik("3273010101300001", today), "1930-01-01");
});

Deno.test("rejects impossible dates", () => {
  assertEquals(birthDateFromNik("3273013102900001", today), null); // 31 Feb
  assertEquals(birthDateFromNik("3273010113900001", today), null); // month 13
  assertEquals(birthDateFromNik("3273010000900001", today), null); // day 0
});

Deno.test("hash is stable per secret and hides the NIK", async () => {
  const a = await hashNik("3273010101900001", "secret-1");
  const b = await hashNik("3273010101900001", "secret-1");
  const c = await hashNik("3273010101900001", "secret-2");
  assertEquals(a, b);
  assertNotEquals(a, c);
  assertEquals(a.length, 64);
  assertEquals(a.includes("3273010101900001"), false);
});
