#!/bin/sh
# Experimental, read-only-base Pixie 1.5 build test. Copies an already-built Spotium IPA into /tmp,
# runs target selection, the upstream engine builder and scripts/verify-pixie.py, then deletes the
# /tmp copy. It does not touch canonical artifacts, signing, or the foundation gate.
#
#   sh harness/pixie/test-build.sh [path/to/base.ipa]
# Default base: outputs/Spotium-v4-test.ipa (Spotify 9.2.4).
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BASE="${1:-$ROOT/outputs/Spotium-v4-test.ipa}"
TOOLS="$ROOT/vendor/vitrine-pixie/NativeDownloads/tools"
[ -f "$BASE" ] || { echo "no base IPA: $BASE" >&2; exit 2; }
TMP="$(mktemp -d /tmp/spotium-pixie-build.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT INT TERM
cp "$BASE" "$TMP/base.ipa"
chmod u+w "$TMP/base.ipa"
echo "==> select target"
STATUS=0
REASON="$(python3 "$TOOLS/select_target.py" "$TMP/base.ipa" --profile-out "$TMP/profile.json" 2>&1)" || STATUS=$?
if [ "$STATUS" = 0 ]; then
  echo "    $REASON"
  echo "==> build Pixie 1.5 with target profile"
  PIXIE_TARGET_PROFILE="$TMP/profile.json" python3 "$TOOLS/build_vitrine_9190.py" "$TMP/base.ipa" --output "$TMP/out.ipa" > "$TMP/build.log" 2> "$TMP/error.log" || {
    cat "$TMP/error.log" "$TMP/build.log" >&2; echo "Pixie build failed" >&2; exit 1; }
elif [ "$STATUS" = 3 ]; then
  echo "==> no target profile; build Pixie 1.5 generic (code shape)"
  python3 "$TOOLS/build_vitrine_9190.py" "$TMP/base.ipa" --generic --output "$TMP/out.ipa" > "$TMP/build.log" 2> "$TMP/error.log" || {
    cat "$TMP/error.log" "$TMP/build.log" >&2; echo "Pixie generic build failed" >&2; exit 1; }
else
  printf '%s\n' "$REASON" >&2
  echo "select_target failed with status $STATUS" >&2
  exit 1
fi
python3 "$ROOT/scripts/pixie-report.py" "$TMP/build.log" -o "$TMP/report.json" || { cat "$TMP/build.log" >&2; exit 1; }
echo "==> verify output"
python3 "$ROOT/scripts/verify-pixie.py" "$TMP/out.ipa" --report "$TMP/report.json"
python3 - "$TMP/report.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
print("report:", json.dumps({k: r.get(k) for k in ("pixie_version", "generic", "spotify_version", "spotify_uuid")}, sort_keys=True))
for k in ("companion_dependency", "native_limits", "key_request_mode", "native_observation", "audio_export", "offline_backup", "offline_lyrics"):
    v = r.get(k)
    if isinstance(v, dict) and "applied" in v:
        print(f"  {k}: applied={v['applied']}")
    elif isinstance(v, dict):
        print(f"  {k}: {json.dumps(v)[:160]}")
    else:
        print(f"  {k}: {str(v)[:100]}")
PY
echo "==> Pixie build test passed on $(basename "$BASE")"
