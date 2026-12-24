#!/bin/sh
# Source-level and host tests for Vitrine-derived Spotium modules. No device or install.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
exec python3 "$ROOT/harness/vitrine/test_vitrine_ports.py" "$@"
