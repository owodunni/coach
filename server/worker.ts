import { drizzle } from "drizzle-orm/d1";
import { Elm } from "../src/Library/Check.elm";
import { api } from "./api/api.ts";
import { checkWith } from "./logic/check.ts";
import { servicesWith } from "./services.ts";

const check = checkWith(Elm);

/** Cloudflare serves the files of the web app itself, and asks this for the rest. */
export default {
  fetch(request: Request, env: Env): Response | Promise<Response> {
    return api.fetch(request, servicesWith(drizzle(env.LIBRARY), check));
  },
};
