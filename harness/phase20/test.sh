#!/bin/sh
# Phase 20 focused checks: isolated preview/production update policy, cache/state isolation with the
# real compiled implementation, per-song reverb-room persistence, live GitHub preview validation
# (optional offline) and static/source checks.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/phase20.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
CC="xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation -I $ROOT/tweak/Sources"
PREVIEW=(-DSG_DEVELOPMENT_PREVIEW=1 -DSG_VERSION='"3.6.2"' -DSG_DEVELOPMENT_PREVIEW_BUILD=1)

python3 "$HERE/test_static.py"

echo "== update policy (production build) =="
$CC -o "$TMP/policy_prod" "$HERE/update_policy_main.m" "$ROOT/tweak/Sources/App/About/UpdateParser.m" "$ROOT/tweak/Sources/App/About/UpdateChannel.m"
"$TMP/policy_prod"

echo "== update policy (development-preview build) =="
$CC "${PREVIEW[@]}" -o "$TMP/policy_preview" "$HERE/update_policy_main.m" "$ROOT/tweak/Sources/App/About/UpdateParser.m" "$ROOT/tweak/Sources/App/About/UpdateChannel.m"
"$TMP/policy_preview"

echo "== cache/state isolation (real compiled cache keys) =="
$CC -o "$TMP/cache_prod" "$HERE/cache_probe.m" "$ROOT/tweak/Sources/App/About/UpdateParser.m"
$CC "${PREVIEW[@]}" -o "$TMP/cache_preview" "$HERE/cache_probe.m" "$ROOT/tweak/Sources/App/About/UpdateParser.m"
"$TMP/cache_prod" clean >/dev/null
"$TMP/cache_prod" write releases production-entry | tee "$TMP/cache1.out"
grep -q 'wrote spotifyglass.update.releases=production-entry' "$TMP/cache1.out"
"$TMP/cache_preview" read releases | tee "$TMP/cache2.out"
grep -q 'read spotifyglass.update.preview.releases present=0 value=(none)' "$TMP/cache2.out"
"$TMP/cache_preview" write releases preview-entry | tee "$TMP/cache3.out"
grep -q 'wrote spotifyglass.update.preview.releases=preview-entry' "$TMP/cache3.out"
"$TMP/cache_prod" read releases | tee "$TMP/cache4.out"
grep -q 'read spotifyglass.update.releases present=1 value=production-entry' "$TMP/cache4.out"
"$TMP/cache_preview" read releases | tee "$TMP/cache5.out"
grep -q 'read spotifyglass.update.preview.releases present=1 value=preview-entry' "$TMP/cache5.out"
for suffix in checked told; do
  "$TMP/cache_prod" write "$suffix" "production-$suffix" >/dev/null
  "$TMP/cache_preview" read "$suffix" | tee "$TMP/cache-$suffix.out"
  grep -q "spotifyglass.update.preview.$suffix present=0" "$TMP/cache-$suffix.out"
  "$TMP/cache_preview" write "$suffix" "preview-$suffix" >/dev/null
  "$TMP/cache_prod" read "$suffix" | tee "$TMP/cache-$suffix-prod.out"
  grep -q "read spotifyglass.update.$suffix present=1 value=production-$suffix" "$TMP/cache-$suffix-prod.out"
done
"$TMP/cache_preview" clean >/dev/null
echo "cache isolation: PASS (preview and production releases/checked/told never collide)"

echo "== per-song memory (real store implementation) =="
$CC -o "$TMP/per_song" "$ROOT/harness/phase19/per_song_main.m" "$ROOT/tweak/Sources/Shared/AudioEffects/PerSongAudio.m"
"$TMP/per_song"

if xcrun simctl list devices booted 2>/dev/null | grep -q "Booted"; then
  echo "== per-song reverb room restore (simulator) =="
  SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
  ARCH=$(uname -m)
  xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios17.0-simulator" -fobjc-arc \
    -Wall -Wextra -Werror -Wno-unused-parameter -I "$ROOT/tweak/Sources" -isysroot "$SDK" \
    -o "$TMP/reverb_restore" "$ROOT/harness/phase19/reverb_restore_main.m" \
    "$ROOT/tweak/Sources/Shared/AudioEffects/AudioEffectsSettings.m" "$ROOT/tweak/Sources/Core/SGPrefs.m" \
    -framework UIKit -framework Foundation -framework CoreGraphics
  xcrun simctl spawn booted "$TMP/reverb_restore" 2>/dev/null | tee "$TMP/reverb.out"
  grep -q 'reverb restore: 20/20 checks passed' "$TMP/reverb.out"
else
  echo "note: no booted simulator; reverb-room simulator checks skipped" >&2
fi

if [ "${PHASE20_OFFLINE:-0}" != "1" ]; then
  echo "== live GitHub preview update validation =="
  $CC -o "$TMP/parser_preview" "$HERE/parser_cli.m" "$ROOT/tweak/Sources/App/About/UpdateParser.m"
  $CC "${PREVIEW[@]}" -o "$TMP/parser_preview_build" "$HERE/parser_cli.m" "$ROOT/tweak/Sources/App/About/UpdateParser.m"
  # parser_preview above is compiled in production mode; parser_preview_build in preview mode.
  PHASE20_PRODUCTION_PARSER="$TMP/parser_preview" PHASE20_PREVIEW_PARSER="$TMP/parser_preview_build" \
    python3 "$HERE/live_update_check.py" || {
    if [ "${PHASE20_ALLOW_LIVE_FAILURE:-0}" = "1" ]; then
      echo "live update check failed but PHASE20_ALLOW_LIVE_FAILURE=1" >&2
    else
      exit 1
    fi
  }
fi
