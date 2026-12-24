#!/bin/sh
# Phase 14 checks: host pure-helper compile, static/audit/evidence validation and (when a booted
# iOS simulator is available) the standalone rendered look-page interaction suite.
# No build of the tweak, signing, install or physical-device operation.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/spotium-phase14.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror \
  -framework Foundation \
  -o "$TMP/phase14_prefs" \
  harness/phase14/phase14_prefs_main.m \
  tweak/Sources/Shared/LookExtras/SGLookPrefs.m
"$TMP/phase14_prefs"

# Build-time update/testing channel boundary, checked in both modes on the host.
for mode in production testing; do
  xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
    -I tweak/Sources -DSG_UPDATE_CHANNEL=\"$mode\" -DSG_ENABLE_TESTING_RESOURCES=0 \
    -o "$TMP/channel-$mode" \
    harness/phase14/update_channel_main.m tweak/Sources/App/About/UpdateChannel.m
  "$TMP/channel-$mode" "$mode"
done
xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
  -I tweak/Sources -DSG_UPDATE_CHANNEL=\"testing\" -DSG_ENABLE_TESTING_RESOURCES=1 \
  -o "$TMP/channel-testing-resources" \
  harness/phase14/update_channel_main.m tweak/Sources/App/About/UpdateChannel.m
"$TMP/channel-testing-resources" testing resources
# Unknown/mistyped channel values must fail closed: no update checks, endpoint or testing base.
xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
  -I tweak/Sources -DSG_UPDATE_CHANNEL=\"unknown\" -o "$TMP/channel-unknown" \
  harness/phase14/update_channel_main.m tweak/Sources/App/About/UpdateChannel.m
"$TMP/channel-unknown" unknown
# Development preview: update checks go to the temporary repository and never PwEevee.
xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
  -I tweak/Sources -DSG_UPDATE_CHANNEL=\"production\" -DSG_DEVELOPMENT_PREVIEW=1 -o "$TMP/channel-preview" \
  harness/phase14/update_channel_main.m tweak/Sources/App/About/UpdateChannel.m
"$TMP/channel-preview" preview

python3 -m py_compile harness/phase14/test_phase14.py harness/phase14/test_sim.py
python3 harness/phase14/test_phase14.py "$@"

if [ "${PHASE14_SKIP_SIM:-0}" != "1" ]; then
  if xcrun simctl list devices booted 2>/dev/null | grep -q "Booted"; then
    sh harness/phase14/build.sh
    python3 harness/phase14/test_sim.py
  else
    printf 'ERROR: simulator cases require a booted simulator (boot one with xcrun simctl boot <udid>) or set PHASE14_SKIP_SIM=1 explicitly\n' >&2
    exit 1
  fi
fi
