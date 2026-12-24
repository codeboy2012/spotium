#!/bin/sh
# Phase 13 checks: 22 look/feature targets, look primitives, runtime wiring and Foundation helpers.
# Host/static only; no build, signing, install or device operation.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/spotium-phase13.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror \
  -framework Foundation \
  -o "$TMP/phase13_prefs" \
  harness/phase13/phase13_prefs_main.m \
  tweak/Sources/Shared/LookExtras/SGLookPrefs.m
"$TMP/phase13_prefs"
python3 -m py_compile harness/phase13/test_phase13.py
python3 harness/phase13/test_phase13.py "$@"
