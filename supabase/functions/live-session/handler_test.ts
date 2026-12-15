import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1.0.13";

import { DAILY_LIMIT } from "../_shared/extraction.ts";
import { handle, type LiveDeps } from "./handler.ts";
import { FEATURES, PROHIBITION, systemInstruction } from "./prompts.ts";

const NOW = new Date("2026-11-29T18:00:00Z"); // 2026-11-30 Senin, WIB

function request(body: unknown, method = "POST", auth = "Bearer t"): Request {
  const headers = new Headers({ "Content-Type": "application/json" });
  if (auth) headers.set("Authorization", auth);
  return new Request("http://x/live-session", {
    method,
    headers,
    body: method === "POST" ? JSON.stringify(body) : undefined,
  });
}

function makeDeps(over: Partial<LiveDeps> = {}) {
  const calls = {
    consent: [] as string[],
    quota: [] as number[],
    setups: [] as Record<string, unknown>[],
  };
  const deps: LiveDeps = {
    authenticate: async () => "user-1",
    hasConsent: async (_u, f) => {
      calls.consent.push(f);
      return true;
    },
    consumeQuota: async (_u, limit) => {
      calls.quota.push(limit);
      return true;
    },
    mintToken: async (setup) => {
      calls.setups.push(setup);
      return "auth_tokens/abc";
    },
    ...over,
  };
  return { deps, calls };
}

const model = "gemini-4-live";

Deno.test("rejects non-POST with 405", async () => {
  const { deps } = makeDeps();
  const res = await handle(request(null, "GET"), deps, model, NOW);
  assertEquals(res.status, 405);
});

Deno.test("401 without login", async () => {
  const { deps } = makeDeps({ authenticate: async () => null });
  assertEquals((await handle(request({ feature: "profile" }, "POST", ""), deps, model, NOW)).status, 401);
  assertEquals((await handle(request({ feature: "profile" }), deps, model, NOW)).status, 401);
});

Deno.test("422 for unknown or missing feature", async () => {
  const { deps } = makeDeps();
  for (const body of [{ feature: "x" }, {}, { feature: 3 }]) {
    const res = await handle(request(body), deps, model, NOW);
    assertEquals(res.status, 422);
    assertEquals((await res.json()).error, "invalid_feature");
  }
});

Deno.test("403 without consent", async () => {
  const { deps } = makeDeps({ hasConsent: async () => false });
  const res = await handle(request({ feature: "profile" }), deps, model, NOW);
  assertEquals(res.status, 403);
  assertEquals((await res.json()).error, "consent_required");
});

Deno.test("429 when daily limit is used up", async () => {
  const { deps } = makeDeps({ consumeQuota: async () => false });
  const res = await handle(request({ feature: "profile" }), deps, model, NOW);
  assertEquals(res.status, 429);
  assertEquals((await res.json()).error, "daily_limit");
});

Deno.test("502 when minting the token fails", async () => {
  const { deps } = makeDeps({
    mintToken: async () => {
      throw new Error("boom");
    },
  });
  const res = await handle(request({ feature: "profile" }), deps, model, NOW);
  assertEquals(res.status, 502);
  assertEquals((await res.json()).error, "live_unavailable");
});

Deno.test("consent feature: job_post uses job_post, others use profile", async () => {
  for (const feature of FEATURES) {
    const { deps, calls } = makeDeps();
    await handle(request({ feature }), deps, model, NOW);
    assertEquals(calls.consent, [feature === "job_post" ? "job_post" : "profile"]);
  }
});

Deno.test("200 returns token and model, with the locked setup", async () => {
  const { deps, calls } = makeDeps();
  const res = await handle(request({ feature: "job_post" }), deps, model, NOW);
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { token: "auth_tokens/abc", model });
  assertEquals(calls.quota, [DAILY_LIMIT]);
  const setup = calls.setups[0] as Record<string, any>;
  assertEquals(setup.model, "models/gemini-4-live");
  assertEquals(setup.generationConfig.responseModalities, ["AUDIO"]);
  assertEquals(setup.inputAudioTranscription, {});
  assertEquals(setup.outputAudioTranscription, {});
  assertStringIncludes(setup.systemInstruction.parts[0].text, "2026-11-30 (Senin)");
});

Deno.test("every instruction has the prohibition sentence; today's date is job_post only", () => {
  for (const feature of FEATURES) {
    const text = systemInstruction(feature, "2026-11-30 (Senin)");
    assertStringIncludes(text, PROHIBITION);
    // Outside the prohibition sentence, no question topic mentions these.
    const rest = text.replace(PROHIBITION, "");
    for (const word of ["jenis kelamin", "agama", "suku", "status perkawinan"]) {
      assertEquals(rest.includes(word), false, `${feature} mentions ${word}`);
    }
  }
  assertStringIncludes(systemInstruction("job_post", "2026-11-30 (Senin)"), "2026-11-30 (Senin)");
});
