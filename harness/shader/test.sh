#!/bin/sh
# Shader workstream checks.
#   1. Host binary: manifest/catalog/audio checks (macOS, Foundation only).
#   2. Static source checks (no Chroma WGSL claim, no network/Workshop calls, fail-closed paths).
#   3. iOS simulator app: manifest/catalog/audio/lyrics/live Metal selftest, captures of every
#      built-in shader (raw and over a mock player), and the real Shaders settings page.
# Set SHADER_SKIP_SIM=1 to run only the host and static checks. Set SHADER_SIM_UDID to pick a
# booted simulator; otherwise the first booted iPhone simulator is used.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
cd "$ROOT"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/spotium-shader.XXXXXX")
trap 'rm -rf "$TMP"' EXIT

echo "== host checks =="
xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter \
  -I tweak/Sources -framework Foundation \
  -o "$TMP/shader_host" \
  harness/shader/host_main.m \
  tweak/Sources/Shared/Shader/SGShaderDefinition.m \
  tweak/Sources/Shared/Shader/SGShaderCatalog.m \
  tweak/Sources/Shared/Shader/SGShaderAudio.m \
  tweak/Sources/Core/SGPrefs.m tweak/Sources/Core/SGLog.m
"$TMP/shader_host" > "$TMP/host.out"
tail -1 "$TMP/host.out"
if grep -q '^FAIL' "$TMP/host.out"; then cat "$TMP/host.out"; exit 1; fi

echo "== static checks =="
python3 -m py_compile harness/shader/check_screenshots.py
python3 harness/shader/static_checks.py

if [ "${SHADER_SKIP_SIM:-0}" = "1" ]; then
  echo "simulator stage skipped (SHADER_SKIP_SIM=1)"
  exit 0
fi

echo "== simulator checks =="
UDID=${SHADER_SIM_UDID:-}
if [ -z "$UDID" ]; then
  UDID=$(xcrun simctl list devices booted 2>/dev/null | grep -E 'iPhone .*Booted' | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
fi
if [ -z "$UDID" ]; then
  echo "ERROR: no booted iPhone simulator; boot one or set SHADER_SKIP_SIM=1" >&2
  exit 1
fi
BUNDLE=com.vojta.shaderharness
sh harness/shader/build.sh > "$TMP/build.out" 2>&1 || { cat "$TMP/build.out"; exit 1; }
tail -1 "$TMP/build.out"
xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
xcrun simctl install "$UDID" harness/shader/build/ShaderHarness.app
DATA=$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data)
DOCS="$DATA/Documents"
mkdir -p "$DOCS"

echo "-- selftest --"
rm -f "$DOCS/selftest.json"
xcrun simctl launch "$UDID" "$BUNDLE" mode=selftest >/dev/null
i=0
while [ $i -lt 80 ] && [ ! -f "$DOCS/selftest.json" ]; do sleep 0.25; i=$((i + 1)); done
if [ ! -f "$DOCS/selftest.json" ]; then
  echo "ERROR: simulator selftest produced no result" >&2
  exit 1
fi
cp "$DOCS/selftest.json" "$TMP/selftest.json"
python3 - "$TMP/selftest.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
print(f"selftest: {data['count']} checks, {data['failures']} failed, passed={data['passed']}")
for check in data["checks"]:
    if not check["passed"]:
        print(f"FAIL {check['name']}: {check['detail']}")
if not data["passed"]:
    sys.exit(1)
PY
xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true

OUT="outputs/phase14-shader-screenshots"
mkdir -p "$OUT"
rm -f "$OUT"/shader-*.png "$OUT"/settings*.png "$OUT"/status-*.json "$OUT"/manifest.json

for shader in prism caustics pulse aurora liquid; do
  echo "-- render $shader --"
  # Raw full-screen output of SGShaderMetalView with deterministic preview time and synthetic
  # audio/lyric providers (status-<shader>.json is written by the harness app at 1.6 s).
  rm -f "$DOCS/render_$shader.json"
  xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
  xcrun simctl launch "$UDID" "$BUNDLE" mode=render "shader=$shader" time=4 audio=1 lyrics=1 >/dev/null
  i=0
  while [ $i -lt 40 ] && [ ! -f "$DOCS/render_$shader.json" ]; do sleep 0.25; i=$((i + 1)); done
  sleep 0.3
  xcrun simctl io "$UDID" screenshot "$OUT/shader-$shader.png" >/dev/null 2>&1
  cp "$DOCS/render_$shader.json" "$OUT/status-$shader.json"
  xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true

  # Same shader under the harness mock player UI (cover, labels, lyric line, progress, controls).
  rm -f "$DOCS/render_$shader.json"
  xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
  xcrun simctl launch "$UDID" "$BUNDLE" mode=render "shader=$shader" time=4 audio=1 lyrics=1 overlay=1 >/dev/null
  i=0
  while [ $i -lt 40 ] && [ ! -f "$DOCS/render_$shader.json" ]; do sleep 0.25; i=$((i + 1)); done
  sleep 0.3
  xcrun simctl io "$UDID" screenshot "$OUT/shader-$shader-player-mock.png" >/dev/null 2>&1
  if [ -f "$DOCS/render_$shader.json" ]; then cp "$DOCS/render_$shader.json" "$OUT/status-$shader-mock.json"; fi
  xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
done

capture_settings() {
  SHOT=$1
  EXTRA=$2
  rm -f "$DOCS/settings_ready.json"
  xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
  sleep 0.3
  if [ -n "$EXTRA" ]; then
    xcrun simctl launch "$UDID" "$BUNDLE" mode=settings shader=prism scroll=1 >/dev/null
  else
    xcrun simctl launch "$UDID" "$BUNDLE" mode=settings shader=prism >/dev/null
  fi
  j=0
  while [ $j -lt 48 ] && [ ! -f "$DOCS/settings_ready.json" ]; do sleep 0.25; j=$((j + 1)); done
  sleep 0.5
  xcrun simctl io "$UDID" screenshot "$OUT/$SHOT" >/dev/null 2>&1
}
echo "-- settings page --"
capture_settings settings.png ""
capture_settings settings-controls.png scroll
xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true

python3 harness/shader/check_screenshots.py "$OUT"
echo "shader checks passed (host + static + simulator)"
