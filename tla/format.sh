#!/usr/bin/env bash
# Formats the TLA+ specs, or with --check, fails if one needs it.
#   tla/format.sh [--check] [file...]
set -euo pipefail
cd "$(dirname "$0")/.."

check=false
if [ "${1:-}" = --check ]; then
  check=true
  shift
fi
if [ $# -eq 0 ]; then
  while read -r spec; do set -- "$@" "$spec"; done < <(find src src-tauri/src server -name '*.tla' | sort)
fi

jar=$(tla/java-tool.sh tlaplus-formatter-0.3.0.jar \
  https://github.com/FedericoPonzi/tlaplus-formatter/releases/download/v0.3.0/tlaplus-formatter.jar \
  0e774d007b89b252239af7c8f0016eda36089f3c125849ece76242d54538f73c)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

failed=0
for spec in "$@"; do
  # It names a module after its file, so the copy keeps the name.
  formatted="$scratch/$(basename "$spec")"
  if ! out=$(java -jar "$jar" --verbosity ERROR "$spec" "$formatted" 2>&1) || [ ! -s "$formatted" ]; then
    printf 'Could not format %s:\n%s\n' "$spec" "$out" >&2
    failed=1
  elif ! cmp -s "$spec" "$formatted"; then
    if $check; then
      echo "$spec is not formatted: run pnpm run format:tla" >&2
      diff "$spec" "$formatted" >&2 || true
      failed=1
    else
      cat "$formatted" >"$spec"
    fi
  fi
done
exit "$failed"
