#!/bin/sh
# Phase 10 checks: unified IPA verifier, architecture preflight, pipeline wiring, 9.2.4
# compatibility evidence and targeted regression fixes. Host/static only; no device or install.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
exec python3 "$ROOT/harness/phase10/test_phase10.py" "$@"
