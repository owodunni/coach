#!/usr/bin/env bash
# Prints where a jar is, after downloading it the first time.
#   specs/java-tool.sh <file name> <address> <SHA-256>
set -euo pipefail
name=$1 address=$2 checksum=$3

if ! java -version >/dev/null 2>&1; then
  echo "The TLA+ tools need Java 11 or newer" >&2
  exit 1
fi

cache="${XDG_CACHE_HOME:-$HOME/.cache}/coach"
jar="$cache/$name"
if [ ! -f "$jar" ]; then
  mkdir -p "$cache"
  download=$(mktemp "$cache/download.XXXXXX")
  trap 'rm -f "$download"' EXIT
  curl --fail --silent --show-error --location --retry 3 --output "$download" "$address"
  echo "$checksum  $download" | shasum -a 256 --check --status || {
    echo "$name does not have the expected checksum" >&2
    exit 1
  }
  mv "$download" "$jar"
fi
printf '%s' "$jar"
