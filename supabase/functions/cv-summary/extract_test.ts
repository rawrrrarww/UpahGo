import { assertEquals } from "jsr:@std/assert@1.0.13";

import { parseCv, readInput } from "./extract.ts";

const input = readInput({
  job: { title: "Cat pagar", description: "", tasks: ["Mengecat pagar"], requirements: [] },
  profile: {
    about: "",
    education: "SMP",
    skills: ["Mengecat", "Memasak"],
    experiences: ["Tukang cat 2 tahun"],
    certifications: [],
  },
})!;

Deno.test("keeps only skills and experiences the user really has", () => {
  const out = parseCv(
    JSON.stringify({
      summary: "Saya terbiasa mengecat rumah.",
      skills: ["mengecat", "Mengelas"],
      experiences: ["Tukang cat 2 tahun", "Mandor 10 tahun"],
    }),
    input,
  );
  assertEquals(out, {
    summary: "Saya terbiasa mengecat rumah.",
    skills: ["Mengecat"],
    experiences: ["Tukang cat 2 tahun"],
  });
});

Deno.test("a reply without a summary is unusable", () => {
  assertEquals(parseCv('{"skills":["Mengecat"]}', input), null);
});

Deno.test("rejects input without a job title", () => {
  assertEquals(readInput({ job: { title: "" }, profile: {} }), null);
});
