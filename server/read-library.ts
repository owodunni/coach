// Prints the library of coach.jardoole.xyz, for who wants to change it.
import { readLibrary } from "./deploy/library-copy.ts";

process.stdout.write(`${JSON.stringify(await readLibrary())}\n`);
