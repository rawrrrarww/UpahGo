// portfolio-extract (F-AI-02): one project from a story about past work.
// The app shows the fields for editing before saving; the plain form works
// without AI. Uses the profile AI consent (same personal data as F-AI-01).

import { handleExtraction, saidOf } from "../_shared/extraction.ts";
import { serveExtraction } from "../_shared/serve.ts";
import { todayWib } from "../job-extract/handler.ts";
import { buildMessages, parseProject } from "./extract.ts";

serveExtraction("profile", 400, (req, deps) =>
  handleExtraction(req, deps, {
    readInput: saidOf,
    buildMessages: (said, retry) => buildMessages(said, todayWib(new Date()), retry),
    parse: parseProject,
  }));
