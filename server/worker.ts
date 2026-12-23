import { Elm } from "../src/Library/Check.elm";
import { handle } from "./api.ts";
import { checkWith } from "./check.ts";

const check = checkWith(Elm);

/** Cloudflare serves the files of the web app itself, and asks this for the rest. */
export default {
  fetch(request: Request, env: Env): Promise<Response> {
    return handle(request, { db: env.LIBRARY, check });
  },
};
