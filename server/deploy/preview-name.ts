// Names the preview of a branch: its subdomain, its APK and its link all use it.
// Prints the name of the branch being built when run by itself.
const longest = 40; // a part of a hostname holds 63, and Cloudflare adds to it

export function previewName(branch: string): string {
  return branch
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-/, "")
    .slice(0, longest)
    .replace(/-$/, "");
}

/** Null for main and for local builds. */
export function branchBeingBuilt(): string | null {
  const branch =
    process.env["PREVIEW_BRANCH"] ?? process.env["WORKERS_CI_BRANCH"] ?? "";
  return branch === "" || branch === "main" ? null : branch;
}

export function previewBeingBuilt(): string | null {
  const branch = branchBeingBuilt();
  return branch === null ? null : previewName(branch);
}

if (import.meta.main) {
  const name = previewBeingBuilt();
  if (name === null) {
    throw new Error("This is not a build of a branch.");
  }
  process.stdout.write(name);
}
