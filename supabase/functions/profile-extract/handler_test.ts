import { assertEquals } from "jsr:@std/assert@1.0.13";

import {
  buildMessages,
  buildProfileMessages,
  parseExtraction,
  parseProfile,
} from "./extract.ts";
import { type Deps, handle, TRANSCRIPT_MAX_TOKENS } from "./handler.ts";

const good =
  '{"skills":["Mengecat","mengecat"," Atap "],"experiences":[{"title":"Cat rumah","duration_months":-3,"extra":1}]}';

function deps(
  overrides: Partial<Deps> = {},
  replies: string[] = [good],
): Deps & { calls: number } {
  const state: Deps & { calls: number } = {
    calls: 0,
    authenticate: (t: string) => Promise.resolve(t === "ok" ? "user-1" : null),
    hasConsent: () => Promise.resolve(true),
    consumeQuota: () => Promise.resolve(true),
    complete: () =>
      Promise.resolve(replies[Math.min(state.calls++, replies.length - 1)]),
    ...overrides,
  };
  return state;
}

function request(body: unknown, token = "ok"): Request {
  return new Request("http://x", {
    method: "POST",
    headers: { Authorization: `Bearer ${token}` },
    body: JSON.stringify(body),
  });
}

Deno.test("cleans the model output", async () => {
  const res = await handle(request({ answer: "saya ngecat" }), deps());
  assertEquals(res.status, 200);
  assertEquals(await res.json(), {
    skills: ["Mengecat", "Atap"],
    experiences: [{
      title: "Cat rumah",
      description: "",
      duration_months: null,
    }],
  });
});

Deno.test("rejects unusable replies", () => {
  for (
    const reply of [
      "",
      "maaf",
      "{bad",
      '{"skills":"x","experiences":[]}',
      "[1]",
    ]
  ) {
    assertEquals(parseExtraction(reply), null, reply);
  }
});

Deno.test("retries once, then gives up", async () => {
  const ok = deps({}, ["bukan json", good]);
  assertEquals((await handle(request({ answer: "a" }), ok)).status, 200);
  assertEquals(ok.calls, 2);

  const bad = deps({}, ["bukan json"]);
  assertEquals((await handle(request({ answer: "a" }), bad)).status, 502);
  assertEquals(bad.calls, 2);
});

Deno.test("no login, no consent, or no quota never reaches the model", async () => {
  const cases: [Deps & { calls: number }, string, number][] = [
    [deps(), "wrong", 401],
    [deps({ hasConsent: () => Promise.resolve(false) }), "ok", 403],
    [deps({ consumeQuota: () => Promise.resolve(false) }), "ok", 429],
  ];
  for (const [d, token, status] of cases) {
    assertEquals(
      (await handle(request({ answer: "a" }, token), d)).status,
      status,
    );
    assertEquals(d.calls, 0);
  }
});

Deno.test("rejects empty and oversized answers", async () => {
  for (const answer of ["", "   ", "x".repeat(1001), 5]) {
    assertEquals((await handle(request({ answer }), deps())).status, 422);
  }
});

Deno.test("provider failure is reported, not thrown", async () => {
  const d = deps({ complete: () => Promise.reject(new Error("xkiro_500")) });
  assertEquals((await handle(request({ answer: "a" }), d)).status, 502);
});

Deno.test("sends only this turn", () => {
  const messages = buildMessages("saya masak", ["Cuci"], false);
  assertEquals(messages.length, 2);
  assertEquals(
    messages[1].content,
    "Jawaban: saya masak\nSkill yang sudah dicatat: Cuci",
  );
});

const fullReply = JSON.stringify({
  district_name: " Coblong ",
  about: "Saya biasa mengecat rumah.",
  education_level: "sma_smk",
  skills: ["Mengecat", "mengecat"],
  experiences: [{ title: "Cat rumah", duration_months: 12 }],
  certifications: ["Sertifikat K3", "", 5],
});

Deno.test("transcript request returns the full profile", async () => {
  const res = await handle(
    request({ transcript: "Pengguna: saya tukang cat" }),
    deps({}, [fullReply]),
  );
  assertEquals(res.status, 200);
  assertEquals(await res.json(), {
    district_name: "Coblong",
    about: "Saya biasa mengecat rumah.",
    education_level: "sma_smk",
    skills: ["Mengecat"],
    experiences: [{ title: "Cat rumah", description: "", duration_months: 12 }],
    certifications: ["Sertifikat K3"],
  });
});

Deno.test("transcript wins over answer", async () => {
  const res = await handle(
    request({ transcript: "Pengguna: a", answer: "b" }),
    deps({}, [fullReply]),
  );
  assertEquals(Object.keys(await res.json()).length, 6);
});

Deno.test("unknown education level becomes null", () => {
  const reply = JSON.stringify({
    education_level: "kuliah",
    skills: [],
    experiences: [],
  });
  assertEquals(parseProfile(reply)?.education_level, null);
});

Deno.test("full profile without a skills array is unreadable", async () => {
  const d = deps({}, ['{"district_name":"x","experiences":[]}']);
  const res = await handle(request({ transcript: "Pengguna: a" }), d);
  assertEquals(res.status, 502);
  assertEquals(await res.json(), { error: "unreadable_reply" });
  assertEquals(d.calls, 2);
});

Deno.test("answer request still returns only skills and experiences", async () => {
  const res = await handle(request({ answer: "saya ngecat" }), deps());
  assertEquals(Object.keys(await res.json()).sort(), ["experiences", "skills"]);
});

Deno.test("transcript prompt forbids name and sensitive inference", () => {
  const messages = buildProfileMessages("Pengguna: halo", false);
  assertEquals(messages[1].content, "Percakapan: Pengguna: halo");
  for (
    const word of [
      "nama",
      "gender",
      "agama",
      "etnis",
      "status pernikahan",
      "sma_smk",
    ]
  ) {
    assertEquals(messages[0].content.toLowerCase().includes(word), true, word);
  }
});

Deno.test("transcript mode asks for a larger reply budget", async () => {
  const budgets: (number | undefined)[] = [];
  const recording = (reply: string) =>
    deps({
      complete: (_messages, options) => {
        budgets.push(options?.maxTokens);
        return Promise.resolve(reply);
      },
    });
  await handle(request({ answer: "saya tukang cat" }), recording(good));
  await handle(
    request({ transcript: "Pengguna: saya tukang cat" }),
    recording(fullReply),
  );
  // The answer keeps the function default; the transcript gets 1200.
  assertEquals(budgets, [undefined, TRANSCRIPT_MAX_TOKENS]);
  assertEquals(TRANSCRIPT_MAX_TOKENS, 1200);
});
