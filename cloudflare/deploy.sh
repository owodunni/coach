#!/usr/bin/env bash
# Puts deploy/ on Cloudflare Pages, at the address of each branch named.
set -euo pipefail
project=$(jq -r .name wrangler.json)
pnpm exec wrangler pages project list --json | grep -Fq "\"$project\"" ||
  pnpm exec wrangler pages project create "$project" --production-branch main
for branch in "$@"; do
  pnpm exec wrangler pages deploy --branch "$branch" --commit-hash "$GITHUB_SHA"
done
