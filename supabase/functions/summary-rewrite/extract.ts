// Prompt and output validation for the spoken CV summary. Pure functions, no I/O.
//
// The user casually describes themselves; the model rewrites it into a short,
// polite first-person summary using only what the user said (F-AI-03).

import {
  type ChatMessage,
  jsonObject,
  text,
  TRANSCRIPT_RULES,
  transcriptOf,
} from "../_shared/extraction.ts";

export type SummaryOutput = { summary: string };

const SYSTEM_PROMPT = [
  "Kamu asisten UpahGo. Pengguna bercerita santai tentang dirinya untuk ringkasan CV lamaran kerja informal.",
  "Tulis ulang menjadi ringkasan profesional untuk CV (gaya ATS): bahasa Indonesia baku dan formal, kalimat lengkap, tanpa kata ganti orang pertama (jangan pakai saya/aku), tanpa bahasa gaul, singkatan, atau emoji.",
  TRANSCRIPT_RULES,
  "Aturan:",
  "- Panjang 2-4 kalimat, paling banyak 600 karakter.",
  "- Pakai HANYA fakta yang diucapkan pengguna. Jangan menambah atau membesar-besarkan pengalaman, keahlian, sertifikat, atau lama kerja.",
  "- Jangan menyebut jenis kelamin, agama, suku, atau status pernikahan.",
  'Balas JSON saja: {"summary": string}',
].join("\n");

export function readInput(body: Record<string, unknown>): string | null {
  return transcriptOf(body);
}

export function buildMessages(transcript: string, retry: boolean): ChatMessage[] {
  return [
    { role: "system", content: SYSTEM_PROMPT },
    {
      role: "user",
      content: retry
        ? `${transcript}\n\nJawaban sebelumnya tidak terbaca. Balas JSON saja.`
        : transcript,
    },
  ];
}

export function parseSummary(reply: string): SummaryOutput | null {
  const data = jsonObject(reply);
  if (!data) return null;
  const summary = text(data.summary, 600);
  return summary ? { summary } : null;
}
