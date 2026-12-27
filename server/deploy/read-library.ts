// Prints the library of coach.jardoole.xyz, for who wants to change it.
import { readLibrary } from "./library-copy.ts";

process.stdout.write(`${JSON.stringify(await readLibrary())}\n`);
