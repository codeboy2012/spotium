#!/bin/sh
# Builds the runtime compatibility test for the iOS simulator (host architecture, iOS 16.0 target so
# it runs on iOS 17, 18 and 26 runtimes). Output: harness/compat/build/compat-sim
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
SRC=$REPO/tweak/Sources
OUT=$HERE/build
mkdir -p "$OUT"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)
xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.0-simulator" -fobjc-arc -g -O0 \
    -I"$SRC" -isysroot "$SDK" -Wall -Wno-deprecated-declarations -Wno-unused-function \
    "$HERE/compat_sim.m" \
    "$SRC/Core/SGLog.m" "$SRC/Core/SGPrefs.m" "$SRC/Core/SGGlass.m" "$SRC/Core/SGUIMode.m" \
    "$SRC/Redesigned/Kit/SGRTokens.m" "$SRC/Redesigned/Kit/SGRGlass.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreText -framework Foundation \
    -o "$OUT/compat-sim"
codesign -f -s - "$OUT/compat-sim" >/dev/null 2>&1 || true
echo "built $OUT/compat-sim ($ARCH, iOS 16.0 simulator)"
