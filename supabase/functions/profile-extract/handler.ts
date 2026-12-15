// F-AI-01 request handling, with injected dependencies so tests never call
// XKiro (and never spend tokens).

import {
  answerOf,
  type Deps,
  handleExtraction,
  transcriptOf,
} from "../_shared/extraction.ts";
import {
  buildMessages,
  buildProfileMessages,
  type Extraction,
  parseExtraction,
  parseProfile,
  type ProfileExtraction,
} from "./extract.ts";

export { DAILY_LIMIT, type Deps } from "../_shared/extraction.ts";

/** A whole profile from a voice transcript needs more room than one answer. */
export const TRANSCRIPT_MAX_TOKENS = 1200;

type Input =
  | { kind: "answer"; answer: string; known: string[] }
  | { kind: "transcript"; transcript: string };

export function handle(req: Request, deps: Deps): Promise<Response> {
  return handleExtraction<Input, Extraction | ProfileExtraction>(req, deps, {
    readInput: (body) => {
      // A transcript switches to full-profile mode and wins over an answer.
      const transcript = transcriptOf(body);
      if (transcript !== null) return { kind: "transcript", transcript };
      const answer = answerOf(body);
      if (answer === null) return null;
      const known = Array.isArray(body.known_skills)
        ? body.known_skills.filter((s): s is string => typeof s === "string")
          .map((s) => s.slice(0, 80))
        : [];
      return { kind: "answer", answer, known };
    },
    buildMessages: (input, retry) =>
      input.kind === "transcript"
        ? buildProfileMessages(input.transcript, retry)
        : buildMessages(input.answer, input.known, retry),
    parse: (reply, input) =>
      input.kind === "transcript"
        ? parseProfile(reply)
        : parseExtraction(reply),
    maxTokens: (input) =>
      input.kind === "transcript" ? TRANSCRIPT_MAX_TOKENS : undefined,
  });
}
