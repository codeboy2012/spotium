#!/bin/sh
# Phase 19 focused checks: compile-gated dynamic-warning/static rules, localization table,
# update parser host cases, channel boundary (also run by Phase 14) and optional live GitHub check.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/phase19.XXXXXX")
trap 'rm -rf "$TMP"' EXIT

python3 "$HERE/test_static.py"

xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
  -I "$ROOT/tweak/Sources" -o "$TMP/update_parser" \
  "$HERE/update_parser_main.m" "$ROOT/tweak/Sources/App/About/UpdateParser.m"
"$TMP/update_parser"
xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
  -DSG_DEVELOPMENT_PREVIEW=1 -I "$ROOT/tweak/Sources" -o "$TMP/update_parser_preview" \
  "$HERE/update_parser_main.m" "$ROOT/tweak/Sources/App/About/UpdateParser.m"
"$TMP/update_parser_preview"

xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
  -I "$ROOT/tweak/Sources" -o "$TMP/per_song" \
  "$HERE/per_song_main.m" "$ROOT/tweak/Sources/Shared/AudioEffects/PerSongAudio.m"
"$TMP/per_song"

# Public builds must show only Spotium v4; the build number comes only from preview compile metadata.
cat > "$TMP/identity.m" <<'OBJC'
#import <Foundation/Foundation.h>
#import "Core/SGVersion.h"
int main(void) {
    @autoreleasepool {
        if (![SGSpotiumIdentity() isEqualToString:@"Spotium v4"]) return 1;
#if SG_DEVELOPMENT_PREVIEW
        if (![SGSpotiumVersionDisplay() isEqualToString:@"Spotium v4 · Development Build 159"]) return 2;
        if (SGSpotiumDevelopmentBuild() != 159) return 3;
        if (SG_DEVELOPMENT_PREVIEW_BUILD != 159) return 4;
#else
        if (![SGSpotiumVersionDisplay() isEqualToString:@"Spotium v4"]) return 5;
        if (SGSpotiumDevelopmentBuild() != 0) return 6;
        if ([SGSpotiumVersionDisplay() rangeOfString:@"Development Build"].location != NSNotFound) return 7;
#endif
        return 0;
    }
}
OBJC
for identity_mode in public preview-default preview-159; do
  case "$identity_mode" in
    public) ID_FLAGS=(-DSG_DEVELOPMENT_PREVIEW=0) ;;
    preview-default) ID_FLAGS=(-DSG_DEVELOPMENT_PREVIEW=1) ;;
    preview-159) ID_FLAGS=(-DSG_DEVELOPMENT_PREVIEW=1 -DSG_DEVELOPMENT_PREVIEW_BUILD=159) ;;
  esac
  xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
    -I "$ROOT/tweak/Sources" "${ID_FLAGS[@]}" -o "$TMP/identity" "$TMP/identity.m"
  "$TMP/identity" || { echo "FAIL: $identity_mode identity check" >&2; exit 1; }
done
echo "identity: public build shows Spotium v4 (build 0, no dev number); default and explicit preview builds show Spotium v4 · Development Build 159"

# The pipeline must refuse disagreeing build-number variables instead of silently choosing one.
if SG_DEV_BUILD=4 SG_DEVELOPMENT_PREVIEW_BUILD=159 sh "$ROOT/scripts/pipeline.sh" >"$TMP/conflict.out" 2>&1; then
  echo "FAIL: pipeline accepted conflicting development build numbers" >&2
  exit 1
fi
grep -q 'disagree; refusing to choose one' "$TMP/conflict.out" || {
  echo "FAIL: pipeline conflict diagnostic missing" >&2
  exit 1
}
echo "identity: conflicting SG_DEV_BUILD/SG_DEVELOPMENT_PREVIEW_BUILD is refused"

xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
  -I "$ROOT/tweak/Sources" -o "$TMP/localization" \
  "$HERE/localization_main.m" "$ROOT/tweak/Sources/Shared/Localization/SGLocalization.m"
"$TMP/localization"

# Localization needs the real runtime table; this host test reads the compiled English string and
# all ten languages without touching UIKit or a simulator.

if xcrun simctl list devices booted 2>/dev/null | grep -q "Booted"; then
  SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
  ARCH=$(uname -m)
  xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios17.0-simulator" -fobjc-arc \
    -Wall -Wextra -Werror -Wno-unused-parameter -I "$ROOT/tweak/Sources" -isysroot "$SDK" \
    -o "$TMP/reverb_restore" "$HERE/reverb_restore_main.m" \
    "$ROOT/tweak/Sources/Shared/AudioEffects/AudioEffectsSettings.m" "$ROOT/tweak/Sources/Core/SGPrefs.m" \
    -framework UIKit -framework Foundation -framework CoreGraphics
  xcrun simctl spawn booted "$TMP/reverb_restore" 2>/dev/null | tee "$TMP/reverb.out"
  grep -q 'reverb restore: 20/20 checks passed' "$TMP/reverb.out"
  xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios17.0-simulator" -fobjc-arc \
    -Wall -Wextra -Werror -Wno-unused-parameter -I "$ROOT/tweak/Sources" -isysroot "$SDK" \
    -DSG_DEVELOPMENT_PREVIEW=1 -DSG_VERSION='"4.0.0"' -o "$TMP/banner_layout" \
    "$HERE/banner_layout_main.m" "$ROOT/tweak/Sources/App/Banner/DevelopmentBanner.m" \
    "$ROOT/tweak/Sources/Shared/Localization/SGLocalization.m" \
    -framework UIKit -framework Foundation -framework QuartzCore -framework CoreGraphics
  xcrun simctl spawn booted "$TMP/banner_layout" 2>/dev/null | tee "$TMP/banner.out"
  grep -q 'banner layout: 60/60 checks passed' "$TMP/banner.out"
  echo "-- accessibility text size launch --"
  xcrun simctl spawn booted "$TMP/banner_layout" -UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL 2>/dev/null | tee "$TMP/banner-ax.out"
  grep -q 'banner layout: 60/60 checks passed' "$TMP/banner-ax.out"
else
  echo "note: no booted simulator; banner layout and reverb restore simulator tests skipped" >&2
fi

if [ "${PHASE19_OFFLINE:-0}" != "1" ]; then
  xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
    -I "$ROOT/tweak/Sources" -o "$TMP/parser_cli" \
    "$HERE/parser_cli.m" "$ROOT/tweak/Sources/App/About/UpdateParser.m"
  PHASE19_PARSER="$TMP/parser_cli" python3 "$HERE/live_update_check.py" || {
    if [ "${PHASE19_ALLOW_LIVE_FAILURE:-0}" = "1" ]; then
      echo "live update check failed but PHASE19_ALLOW_LIVE_FAILURE=1" >&2
    else
      exit 1
    fi
  }
fi
