#!/usr/bin/env bash
# Checks the TLA+ specs with TLC. `.claude/skills/tla/SKILL.md` explains them.
#   specs/check.sh                               every configuration, in short
#   specs/check.sh Updates.cfg [TLC options]     one, with everything TLC says
set -euo pipefail
cd "$(dirname "$0")"

# 1.8.0 is a moving prerelease, so its checksum does not last.
version=1.7.4
checksum=936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88
cache="${XDG_CACHE_HOME:-$HOME/.cache}/coach"
jar="$cache/tla2tools-$version.jar"

if ! java -version >/dev/null 2>&1; then
  echo "TLC needs Java 11 or newer" >&2
  exit 1
fi

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

if [ ! -f "$jar" ]; then
  mkdir -p "$cache"
  download=$(mktemp "$cache/download.XXXXXX")
  trap 'rm -rf "$scratch" "$download"' EXIT
  curl --fail --silent --show-error --location --retry 3 --output "$download" \
    "https://github.com/tlaplus/tlaplus/releases/download/v$version/tla2tools.jar"
  echo "$checksum  $download" | shasum -a 256 --check --status || {
    echo "tla2tools.jar $version does not have the expected checksum" >&2
    exit 1
  }
  mv "$download" "$jar"
fi

# Updates.cfg and Updates.hurried.cfg both check Updates.tla.
tlc() {
  local config=$1
  shift
  java -XX:+UseParallelGC -cp "$jar" tlc2.TLC -workers auto \
    -metadir "$scratch/$config" -config "$config" "$@" "${config%%.*}.tla" 2>&1
}

if [ $# -gt 0 ]; then
  tlc "$@"
  exit
fi

failed=0
for config in *.cfg; do
  if out=$(tlc "$config"); then
    echo "$config: $(grep 'distinct states found' <<<"$out" | tail -1)"
  else
    printf '%s failed:\n%s\n' "$config" "$out" >&2
    failed=1
  fi
done
exit "$failed"
