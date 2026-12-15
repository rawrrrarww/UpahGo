// job-extract (F-AI-07): turns a spoken or typed request into job fields. The
// app asks for whatever is still missing and shows an editable preview.

import { serveExtraction } from "../_shared/serve.ts";
import { handle } from "./handler.ts";

serveExtraction("job_post", 700, (req, deps) => handle(req, deps));
