// summary-rewrite: rewrites a spoken self-description into a polite CV summary.
// The app shows it as an editable preview before it is saved.
// Uses the profile AI consent (same personal data as F-AI-01).

import { handleExtraction } from "../_shared/extraction.ts";
import { serveExtraction } from "../_shared/serve.ts";
import { buildMessages, parseSummary, readInput } from "./extract.ts";

serveExtraction("profile", 300, (req, deps) =>
  handleExtraction(req, deps, {
    readInput,
    buildMessages,
    parse: parseSummary,
  }));
