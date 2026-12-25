import { execFileSync } from "node:child_process";

export interface Database {
  uuid: string;
  name: string;
}

export function cf(...parameters: string[]): void {
  execFileSync("cf", parameters, { stdio: "inherit" });
}

/** `cf` finds a database only by its uuid. */
export function findDatabase(name: string): Database | undefined {
  const found = JSON.parse(
    execFileSync("cf", ["d1", "list", "--name", name, "--per-page", "100"], {
      encoding: "utf8",
      stdio: ["ignore", "pipe", "inherit"],
    }),
  ) as Database[];
  return found.find((database) => database.name === name);
}

export function howToMake(name: string): string {
  return `There is no database. Make it with \`pnpm exec cf d1 create --name ${name}\`.`;
}
