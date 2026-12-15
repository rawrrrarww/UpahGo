import { assertEquals } from "jsr:@std/assert@1.0.13";

import { createSnap, PAYMENT_WINDOW_MINUTES, wibTimestamp } from "./midtrans.ts";

type Call = { url: string; init: RequestInit };

function stub(status: number, body: unknown): { fetchFn: typeof fetch; calls: Call[] } {
  const calls: Call[] = [];
  const fetchFn = ((url: string | URL | Request, init?: RequestInit) => {
    calls.push({ url: String(url), init: init ?? {} });
    return Promise.resolve(
      new Response(JSON.stringify(body), {
        status,
        headers: { "Content-Type": "application/json" },
      }),
    );
  }) as typeof fetch;
  return { fetchFn, calls };
}

const start = new Date("2026-12-11T03:00:00Z");

Deno.test("createSnap posts the order, amount and a 60-minute expiry", async () => {
  const { fetchFn, calls } = stub(201, {
    token: "tok",
    redirect_url: "https://app.sandbox.midtrans.com/snap/v4/redirection/tok",
  });
  const result = await createSnap("SB-key", "UPG-1", 100000, start, fetchFn);

  assertEquals(result, { payUrl: "https://app.sandbox.midtrans.com/snap/v4/redirection/tok" });
  assertEquals(calls.length, 1);
  assertEquals(calls[0].url.endsWith("/snap/v1/transactions"), true);
  assertEquals(calls[0].init.method, "POST");
  const headers = new Headers(calls[0].init.headers);
  assertEquals(headers.get("Authorization"), "Basic " + btoa("SB-key:"));
  const body = JSON.parse(String(calls[0].init.body));
  assertEquals(body.transaction_details, { order_id: "UPG-1", gross_amount: 100000 });
  assertEquals(body.expiry, {
    start_time: wibTimestamp(start),
    unit: "minute",
    duration: 60,
  });
  assertEquals(PAYMENT_WINDOW_MINUTES, 60);
});

Deno.test("createSnap reports a Midtrans error", async () => {
  const { fetchFn } = stub(401, { error_messages: ["Access denied"] });
  const result = await createSnap("bad", "UPG-2", 50000, start, fetchFn);
  assertEquals("error" in result, true);
});

Deno.test("createSnap reports a missing redirect_url", async () => {
  const { fetchFn } = stub(201, { token: "tok" });
  const result = await createSnap("SB-key", "UPG-3", 50000, start, fetchFn);
  assertEquals(result, { error: "no_redirect_url" });
});
