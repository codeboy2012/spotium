#!/bin/sh
# Runs the tab bar + now playing bar harness in its `verify` mode on one booted iOS simulator.
#   harness/compat/tabbar_sim.sh <udid>
# Covers navigation (system UITabBar mirror, Liquid Glass platter on 26 / material fallback on 18)
# and the mini-player (card frame, list inset, no overlap). Simulator evidence only.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
UDID=${1:?usage: tabbar_sim.sh <udid>}
APP=$HERE/../tabbar/build/TabBarHarness.app
# Always rebuild so the simulator never runs a stale harness binary.
THEOS=${THEOS:-$HOME/theos} sh "$HERE/../tabbar/build.sh" >/dev/null
xcrun simctl install "$UDID" "$APP"
xcrun simctl terminate "$UDID" com.vojta.tabbarharness 2>/dev/null || true
xcrun simctl launch "$UDID" com.vojta.tabbarharness verify >/dev/null
sleep 2.5
LINE=$(xcrun simctl spawn "$UDID" log show --last 15s --style compact \
    --predicate 'process == "TabBarHarness" AND eventMessage CONTAINS "[compat]"' 2>/dev/null \
    | grep -E "TabBarHarness\[" | grep "\[compat\]" | tail -1)
xcrun simctl terminate "$UDID" com.vojta.tabbarharness 2>/dev/null || true
if [ -z "$LINE" ]; then
    echo "FAIL tabbar verification produced no [compat] result" >&2
    exit 1
fi
echo "$LINE"
case "$LINE" in
    *"PASS tabbar"*) exit 0 ;;
    *) exit 1 ;;
esac
