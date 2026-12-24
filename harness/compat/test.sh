#!/bin/sh
# Host and static compatibility checks. Simulator runtime checks are separate:
#   harness/compat/build_sim.sh
#   harness/compat/run_sim.sh <udid>     (run once per booted iOS 17/18/26 simulator)
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
OUT=$HERE/build
mkdir -p "$OUT"

echo "== static wiring checks =="
python3 "$HERE/test_compat.py"

echo "== host capability and settings-migration test =="
clang -fobjc-arc -fmodules -framework Foundation -I "$REPO/tweak/Sources" \
    "$REPO/tweak/Sources/Core/SGLog.m" "$REPO/tweak/Sources/Core/SGPrefs.m" "$REPO/tweak/Sources/Core/SGUIMode.m" \
    "$HERE/capabilities_host.m" -o "$OUT/capabilities_host"
"$OUT/capabilities_host"

echo "== simulator test build =="
sh "$HERE/build_sim.sh"

echo "compat host + static checks: OK"
