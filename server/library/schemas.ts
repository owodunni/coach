import { z } from "zod";
import { collections } from "./logic.ts";

export const collection = z.enum(
  collections,
  "“collection” is “exercises”, “blocks” or “workouts”.",
);

export const itemsAddress = z.object({ collection });
export const itemAddress = z.object({ collection, id: z.string() });
