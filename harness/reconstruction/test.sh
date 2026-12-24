#!/bin/sh
# Runs the Chroma 1.3.0 reconstruction gate self-tests and verifies the generated manifests.
# Fixtures live in a temporary directory; no real IPA is built or modified.
set -eu
REPO=$(cd "$(dirname "$0")/../.." && pwd)
cd "$REPO"
python3 -m py_compile scripts/chroma-inventory.py scripts/verify-reconstruction.py
python3 harness/reconstruction/gate_test.py
