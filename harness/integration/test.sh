#!/bin/sh
# Builds the real arm64 tweak and runs production-integration regression checks. These prove
# target membership, production wiring and binary contents; they do not run Spotify or a device.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
THEOS="${THEOS:-$HOME/theos}"

if [ "${SPOTIUM_INTEGRATION_SKIP_BUILD:-0}" != "1" ]; then
    if command -v gmake >/dev/null 2>&1 && [ -d "$THEOS" ]; then
        # Clean, then build only the arm64 dylib with pinned production flags. Do not run `package`:
        # the checks read .theos/obj/arm64/spotifyglass.dylib, and packaging would overwrite
        # tweak/packages/*.deb outside this harness.
        LOG=$(mktemp "${TMPDIR:-/tmp}/spotium-integration-build.XXXXXX")
        if ! (cd "$ROOT/tweak" && env -u MAKELEVEL THEOS="$THEOS" gmake clean >"$LOG" 2>&1 && \
            env -u MAKELEVEL THEOS="$THEOS" gmake -j4 all \
              SG_UPDATE_CHANNEL=production SG_ENABLE_TESTING_RESOURCES=0 \
              SG_DEVELOPMENT_PREVIEW=0 SG_DEVELOPMENT_PREVIEW_BUILD=159 >>"$LOG" 2>&1); then
            tail -60 "$LOG" >&2
            rm -f "$LOG"
            exit 1
        fi
        rm -f "$LOG"
    else
        echo "SKIP BUILD: gmake or Theos ($THEOS) is unavailable; running static checks only" >&2
        exec python3 "$HERE/test_production_integration.py" --static-only
    fi
fi

exec python3 "$HERE/test_production_integration.py" "$@"
