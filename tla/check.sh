#!/usr/bin/env bash
# Checks the TLA+ specs with TLC. `.claude/skills/tla/SKILL.md` explains them.
#   tla/check.sh                                        every configuration, in short
#   tla/check.sh src/Builds/Updates.cfg [TLC options]   one, with everything TLC says
set -euo pipefail
cd "$(dirname "$0")/.."

# 1.8.0 is a moving prerelease, so its checksum does not last.
jar=$(tla/java-tool.sh tla2tools-1.7.4.jar \
  https://github.com/tlaplus/tlaplus/releases/download/v1.7.4/tla2tools.jar \
  936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

# Updates.cfg and Updates.hurried.cfg both check Updates.tla. TLC finds the modules
# that a spec uses only in the folder it runs in.
tlc() {
  local folder config
  folder=$(dirname "$1") config=$(basename "$1")
  shift
  (cd "$folder" && java -XX:+UseParallelGC -cp "$jar" tlc2.TLC -workers auto \
    -metadir "$scratch/$config" -config "$config" "$@" "${config%%.*}.tla" 2>&1)
}

if [ $# -gt 0 ]; then
  tlc "$@"
  exit
fi

failed=0
while read -r config; do
  if out=$(tlc "$config" </dev/null); then
    echo "$config: $(grep 'distinct states found' <<<"$out" | tail -1)"
  else
    printf '%s failed:\n%s\n' "$config" "$out" >&2
    failed=1
  fi
done < <(find src src-tauri/src server -name '*.cfg' | sort)
exit "$failed"
