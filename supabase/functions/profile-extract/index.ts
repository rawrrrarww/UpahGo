// profile-extract (F-AI-01): turns one free-text answer into skills and work
// experiences. The app asks the questions itself.

import { serveExtraction } from "../_shared/serve.ts";
import { handle } from "./handler.ts";

serveExtraction("profile", 600, handle);
