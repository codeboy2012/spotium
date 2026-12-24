#!/bin/sh
# Builds and runs the head detector test on the booted iOS simulator.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
SRC=$REPO/tweak/Sources
OUT=$HERE/build
mkdir -p "$OUT"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)
xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.4-simulator" -fobjc-arc \
    -I"$SRC" -isysroot "$SDK" -Wall -Wno-deprecated-declarations \
    "$HERE/detector_test.m" "$SRC/Shared/HeadGestures/SGHeadDetector.m" \
    -framework Foundation -o "$OUT/detector_test"
exec xcrun simctl spawn booted "$OUT/detector_test"
