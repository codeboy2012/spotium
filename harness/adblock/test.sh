#!/bin/sh
# Builds and runs the ad/upsell block logic test on the booted iOS simulator: flag forcing, URL
# classification, page-component filters, popup text, protobuf feed filtering and counters.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
SRC=$REPO/tweak/Sources
OUT=$HERE/build
mkdir -p "$OUT"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)
xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.4-simulator" -fobjc-arc \
    -I"$SRC" -isysroot "$SDK" -Wall -Wno-deprecated-declarations -Wno-incompatible-pointer-types \
    "$HERE/adblock_test.m" "$SRC/Shared/AdBlock/AdBlock.m" "$SRC/Shared/Lyrics/Protobuf.m" \
    "$SRC/Core/SGPrefs.m" "$SRC/Core/SGLog.m" "$SRC/Core/SGFlagForce.m" \
    -framework Foundation -framework UIKit -o "$OUT/adblock_test"
exec xcrun simctl spawn booted "$OUT/adblock_test"
