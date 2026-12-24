#!/bin/sh
# Source-level tests for Pixie Download Manager integration and patching. No device or install.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
exec python3 "$ROOT/harness/pixie/test_pixie.py" "$@"
