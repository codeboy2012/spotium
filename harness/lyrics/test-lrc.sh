#!/bin/sh
# Builds and runs the imported-LRC test on the booted iOS simulator. It checks the real
# LocalLyrics.m and LyricsSources.m: parsing, matching, link/delete and provider order.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
SRC=$REPO/tweak/Sources
OUT=$HERE/build/lrc-test
mkdir -p "$OUT"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)
xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.4-simulator" -fobjc-arc \
    -I"$SRC" -I"$SRC/Redesigned/Lyrics" -isysroot "$SDK" -DHARNESS_SOURCES_CHAIN -Wall -Wno-deprecated-declarations -Wno-incompatible-pointer-types \
    "$HERE/lrc_test.m" "$HERE/stubs.m" \
    "$SRC/Shared/LyricsSources/LocalLyrics.m" "$SRC/Shared/LyricsSources/LyricsSources.m" \
    "$SRC/Shared/LyricsSources/SGTTML.m" "$SRC/Shared/LyricsSources/AMLL.m" "$SRC/Shared/LyricsSources/SpicyLyrics.m" \
    "$SRC/Shared/LocalFiles/LocalFiles.m" "$SRC/Shared/Player/PlayerControl.m" \
    "$SRC/Shared/Lyrics/KaraokeTiming.m" "$SRC/Shared/Lyrics/Protobuf.m" \
    "$SRC/Core/SGLog.m" "$SRC/Core/SGPrefs.m" "$SRC/Core/SGGlass.m" \
    -framework UIKit -framework Foundation -framework QuartzCore -framework AVFoundation -framework CoreGraphics -framework CoreMedia -framework ImageIO -framework Security \
    -o "$OUT/lrc_test"
exec xcrun simctl spawn booted "$OUT/lrc_test"
