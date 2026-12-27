#!/bin/sh
# Phase 21 focused checks: generated licence texts, host licence/text/localization test, static
# source wiring, layer boundary, and simulator tests for the settings UI and lyrics hardening.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
SRC="$ROOT/tweak/Sources"
BUILD="$HERE/build"
mkdir -p "$BUILD"
SDK_SIM=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)

echo "== generated licence texts =="
python3 "$ROOT/scripts/generate-license-texts.py" --check

echo "== layer boundaries =="
"$ROOT/scripts/check-layers.sh" "$SRC"

echo "== static/source checks =="
python3 "$HERE/test_static.py"

echo "== licence catalogue host test =="
xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Wno-unused-parameter -Werror -framework Foundation \
    -I "$SRC" "$HERE/licenses_main.m" "$SRC/Shared/Legal/SGLicenseCatalog.m" \
    "$SRC/Shared/Legal/SGLicenseTexts.m" "$SRC/Shared/Localization/SGLocalization.m" \
    -o "$BUILD/licenses_main"
"$BUILD/licenses_main" "$ROOT" > "$BUILD/licenses_test.log"
tail -1 "$BUILD/licenses_test.log"

if xcrun simctl list devices booted 2>/dev/null | grep -q "Booted"; then
    echo "== lyrics hardening simulator test =="
    xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.4-simulator" -fobjc-arc \
        -I"$SRC" -I"$SRC/Redesigned/Lyrics" -isysroot "$SDK_SIM" -DHARNESS_SOURCES_CHAIN \
        -Wall -Wno-deprecated-declarations -Wno-incompatible-pointer-types \
        "$HERE/lyrics_test.m" "$ROOT/harness/lyrics/stubs.m" \
        "$SRC/Shared/LyricsSources/LocalLyrics.m" "$SRC/Shared/LyricsSources/LyricsSources.m" \
        "$SRC/Shared/LyricsSources/SGTTML.m" "$SRC/Shared/LyricsSources/AMLL.m" "$SRC/Shared/LyricsSources/SpicyLyrics.m" \
        "$SRC/Shared/LocalFiles/LocalFiles.m" "$SRC/Shared/Player/PlayerControl.m" \
        "$SRC/Shared/Lyrics/KaraokeTiming.m" "$SRC/Shared/Lyrics/Protobuf.m" \
        "$SRC/Core/SGLog.m" "$SRC/Core/SGPrefs.m" "$SRC/Core/SGGlass.m" \
        -framework UIKit -framework Foundation -framework QuartzCore -framework AVFoundation \
        -framework CoreGraphics -framework CoreMedia -framework ImageIO -framework Security \
        -o "$BUILD/lyrics_test"
    xcrun simctl spawn booted "$BUILD/lyrics_test" > "$BUILD/lyrics_test.log" 2>&1
    grep 'lyrics tests:' "$BUILD/lyrics_test.log" | tail -1

    echo "== settings/licenses UI simulator test =="
    sh "$HERE/build_ui.sh" >/dev/null
    python3 "$HERE/run_ui.py" > "$BUILD/ui_test.log"
    grep 'phase21 UI tests:' "$BUILD/ui_test.log" | tail -1
else
    echo "SKIP: no booted simulator; lyrics and UI simulator tests not run" >&2
fi
