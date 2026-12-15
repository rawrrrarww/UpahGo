// cv-summary (F-AI-03): a summary and an order of the user's own skills and
// experiences for one job. The app shows it as an editable preview before
// the application is sent; without AI the plain CV stays.
// Uses the profile AI consent (same personal data as F-AI-01).

import { handleExtraction } from "../_shared/extraction.ts";
import { serveExtraction } from "../_shared/serve.ts";
import { buildMessages, type CvInput, parseCv, readInput } from "./extract.ts";

serveExtraction("profile", 500, (req, deps) => {
  let input: CvInput | null = null;
  return handleExtraction(req, deps, {
    readInput: (body) => (input = readInput(body)),
    buildMessages,
    parse: (reply) => parseCv(reply, input!),
  });
});
