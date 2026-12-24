#!/bin/sh
# Runs the runtime compatibility checks on one booted iOS simulator.
#   harness/compat/run_sim.sh <udid>
# It runs once with the stored switch on (redesign) and once with it off (native), because
# SGRedesignedUI() caches its answer for the whole process.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
UDID=${1:?usage: run_sim.sh <udid>}
BIN=$HERE/build/compat-sim
sh "$HERE/build_sim.sh"
xcrun simctl spawn "$UDID" "$BIN"
xcrun simctl spawn "$UDID" "$BIN" native
