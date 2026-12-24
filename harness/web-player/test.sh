#!/bin/sh
# Builds and runs the Web Player second-screen tests on the booted iOS simulator: lyric payloads,
# snapshot shape, bounded artwork cache, real loopback HTTP routes (/, /state, /artwork, /control),
# access-key gating, tunnel state machine against a fake engine, security headers, page embedding/JS
# syntax, remote player controls against a fake player, and the real Rust tunnel engine start/stop.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
SRC=$REPO/tweak/Sources
OUT=$HERE/build
mkdir -p "$OUT"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)
TUNNEL="$REPO/vendor/cloudflare-tunnel"

# The page HTML is the source; WebPlayerPage.m embeds it. Check the generated file is in sync.
python3 "$HERE/check_page.py" "$REPO" "$OUT/page.js"
if command -v node >/dev/null 2>&1; then
    node --check "$OUT/page.js"
    echo "Page JS syntax: OK"
else
    echo "node not found, skipped JS syntax check"
fi

# The real Rust engine runs on the simulator for the start/stop lifecycle test. The state-machine
# tests link a fake C engine from webplayer_test.m instead.
RUST_LIB="$TUNNEL/build/sim/libspotium_cloudflare_tunnel.a"
if [ ! -f "$RUST_LIB" ]; then
    if command -v cargo >/dev/null 2>&1; then
        make -C "$TUNNEL" PLATFORM=sim
    else
        echo "Rust tunnel simulator library missing and cargo not found; run: rustup target add x86_64-apple-ios && make -C vendor/cloudflare-tunnel PLATFORM=sim" >&2
        exit 1
    fi
fi

xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.4-simulator" -fobjc-arc \
    -I"$SRC" -I"$TUNNEL/include" -isysroot "$SDK" -Wall -Wno-deprecated-declarations -Wno-incompatible-pointer-types \
    "$HERE/webplayer_test.m" \
    "$SRC/Shared/WebPlayer/WebPlayerModel.m" \
    "$SRC/Shared/WebPlayer/WebPlayerRuntime.m" \
    "$SRC/Shared/WebPlayer/WebPlayerTunnel.m" \
    "$SRC/Shared/WebPlayer/WebPlayerHTTP.m" \
    "$SRC/Shared/WebPlayer/WebPlayerPage.m" \
    "$SRC/Shared/Lyrics/KaraokeTiming.m" \
    "$SRC/Shared/Lyrics/Protobuf.m" \
    "$SRC/Shared/Player/PlayerControl.m" \
    "$SRC/Core/SGLog.m" \
    -framework Foundation -framework UIKit -framework Network -framework Security \
    -o "$OUT/webplayer_test"
xcrun simctl spawn booted "$OUT/webplayer_test"

xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.4-simulator" -isysroot "$SDK" \
    -I"$TUNNEL/include" "$HERE/tunnel_sim_test.c" "$RUST_LIB" \
    -framework Foundation -framework Security -framework SystemConfiguration -framework CoreFoundation \
    -liconv -lresolv -o "$OUT/tunnel_sim_test" 2>"$OUT/tunnel_sim_link.log" || { cat "$OUT/tunnel_sim_link.log"; exit 1; }
xcrun simctl spawn booted "$OUT/tunnel_sim_test"
