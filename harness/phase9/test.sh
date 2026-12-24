#!/bin/sh
# Phase 9 checks: the previously failing harnesses build again, the audio engine CLI runs on this
# host, the foundation/pipeline validation and regression rules pass. Host/static only; no device.
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
THEOS="${THEOS:-$HOME/theos}"
export THEOS
TMP=$(mktemp -d "${TMPDIR:-/tmp}/spotium-phase9.XXXXXX")
trap 'rm -rf "$TMP"' EXIT INT TERM
FAIL=0

run() {
    label="$1"; shift
    log="$TMP/$(printf '%s' "$label" | tr -c 'A-Za-z0-9._-' '_').log"
    if "$@" > "$log" 2>&1; then
        echo "ok    $label"
    else
        echo "FAIL  $label"
        tail -25 "$log"
        FAIL=1
    fi
}

run "pipeline syntax" sh -c 'bash -n scripts/pipeline.sh && bash -n scripts/check-publishable.sh'
run "python compile" python3 -m py_compile scripts/verify-foundation.py scripts/pixie-report.py scripts/verify-pixie.py
run "foundation gate" sh harness/foundation/test.sh
run "regression checks" sh harness/regression/test.sh

run "morph harness build" sh -c 'cd harness/morph && sh build.sh'
run "player harness build" sh -c 'cd harness/player && sh build.sh'
run "update harness build" sh -c 'cd harness/update && sh build.sh'

run "audio effects host build" sh -c 'cd harness/audio-effects && sh build.sh'
run "audio effects simulator build" sh -c 'cd harness/audio-effects && sh build-sim.sh'
run "audio effects page build" sh -c 'cd harness/audio-effects-page && sh build.sh'

# A deterministic test signal for the Mac engine CLI (no audio fixture needed in the repository).
python3 - "$TMP/signal.wav" <<'PY'
import math, struct, sys, wave
rate, seconds = 48000, 12
with wave.open(sys.argv[1], "wb") as handle:
    handle.setnchannels(2)
    handle.setsampwidth(2)
    handle.setframerate(rate)
    frames = []
    for i in range(rate * seconds):
        t = i / rate
        value = int(12000 * math.sin(2 * math.pi * 440 * t) * math.sin(2 * math.pi * 0.25 * t))
        frames.append(struct.pack("<hh", value, value))
    handle.writeframes(b"".join(frames))
PY
if [ -x harness/audio-effects/build/audio-effects ]; then
    if harness/audio-effects/build/audio-effects "$TMP/signal.wav" "$TMP/dsp-out" > "$TMP/dsp.log" 2>&1; then
        if grep -q "all passed: 0 failed" "$TMP/dsp.log"; then
            echo "ok    audio effects engine CLI"
        else
            echo "FAIL  audio effects engine CLI (no pass line)"
            tail -10 "$TMP/dsp.log"
            FAIL=1
        fi
    else
        echo "FAIL  audio effects engine CLI"
        tail -25 "$TMP/dsp.log"
        FAIL=1
    fi
else
    echo "FAIL  audio effects engine CLI (binary missing)"
    FAIL=1
fi

# Regression: metadata name notes from outside the player must not raise on non-string arguments.
python3 - <<'PY'
from pathlib import Path
text = Path("tweak/Sources/Shared/LyricsSources/LyricsSources.m").read_text(encoding="utf-8")
note = text[text.index("void SGLyricsNoteTrackNames"):]
note = note[:note.index("\n}\n") + 3]
assert "isKindOfClass:NSString.class" in note.split("setUp();")[0], "SGLyricsNoteTrackNames checks types before use"
forget = text[text.index("void SGLyricsForgetTrack"):]
forget = forget[:forget.index("\n}\n") + 3]
assert "[trackID isKindOfClass:NSString.class]" in forget, "SGLyricsForgetTrack checks the track id type"
print("ok    lyrics name-note guards")
PY
if [ "$FAIL" -ne 0 ]; then
    echo "Phase 9 checks: FAILED" >&2
    exit 1
fi
echo "Phase 9 checks: OK"
