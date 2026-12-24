#!/bin/sh
# Phase 11: root GPL-3.0 and authorized-successor licensing consistency, foundation classification
# and the 9.2.4 verifier entitlement regression. Host/static only; no build, signing, install or
# device operation.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
python3 harness/phase11/test_phase11.py
