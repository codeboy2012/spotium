#!/bin/sh
# Builds and runs the Local Files test on the booted iOS simulator. It generates real WAV and
# AAC/M4A files, scans and plays them with the real LocalFiles.m and PlayerControl.m, and checks
# URIs, search, edits, covers, import, notifications and the player command.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
SRC=$REPO/tweak/Sources
OUT=$HERE/build
mkdir -p "$OUT"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)
xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.4-simulator" -fobjc-arc \
    -I"$SRC" -isysroot "$SDK" -DSG_VERSION=\"0.0.0\" -Wall -Wno-deprecated-declarations -Wno-incompatible-pointer-types \
    "$HERE/local_test.m" \
    "$SRC/Shared/LocalFiles/LocalFiles.m" \
    "$SRC/Shared/Player/PlayerControl.m" \
    "$SRC/Core/SGLog.m" \
    -framework Foundation -framework UIKit -framework AVFoundation -framework CoreGraphics -framework CoreMedia \
    -o "$OUT/local_test"
exec xcrun simctl spawn booted "$OUT/local_test"
