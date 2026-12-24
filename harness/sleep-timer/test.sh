#!/bin/sh
# Builds and runs the sleep timer test on the booted iOS simulator: gain curve, at-time / end-of-track /
# end-of-album modes, gain restore and Spotify's own timer fade.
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
    "$HERE/sleep_test.m" "$SRC/Shared/Player/SleepTimer.m" "$SRC/Shared/Player/SpotifySleepTimer.m" \
    "$SRC/Core/SGPrefs.m" "$SRC/Core/SGLog.m" \
    -framework Foundation -framework UIKit -o "$OUT/sleep_test"
exec xcrun simctl spawn booted "$OUT/sleep_test"
