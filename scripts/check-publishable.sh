#!/usr/bin/env bash
# Deterministic pre-publish check for scripts/pipeline.sh.
#
#   scripts/check-publishable.sh <input.ipa> <expected-input-sha256> <staged-output.ipa>
#
# Exits 0 only when the input IPA is still byte-identical to the hash recorded at the start of the
# build and the staged output IPA exists and is non-empty. Otherwise prints the reason and exits 1,
# so a failed check never replaces the final output path. Exit 2 is a usage error.
set -euo pipefail

if [ "$#" -ne 3 ]; then
  echo "usage: $0 <input.ipa> <expected-input-sha256> <staged-output.ipa>" >&2
  exit 2
fi

IN="$1"
EXPECTED="$2"
STAGED="$3"

sha256_file() {
  if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | awk '{print $1}'
  elif command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'
  else python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$1"
  fi
}

if [ ! -f "$IN" ] || [ "$(sha256_file "$IN")" != "$EXPECTED" ]; then
  echo "refusing to publish: the input IPA changed during the build ($IN)" >&2
  exit 1
fi
if [ ! -f "$STAGED" ] || [ ! -s "$STAGED" ]; then
  echo "refusing to publish: the staged IPA is missing or empty" >&2
  exit 1
fi
exit 0
