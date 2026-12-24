#!/bin/sh
# Phase 12 checks: explicit source-foundation readiness contract, verifier hardening and retained
# v4 gate. Host/static fixtures only; no build, signing, install or device operation.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
python3 -m py_compile scripts/verify-source-foundation.py scripts/verify-ipa.py \
  scripts/verify-preflight.py scripts/verify-foundation.py harness/phase12/test_phase12.py
exec python3 harness/phase12/test_phase12.py "$@"
