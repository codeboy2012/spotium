#!/bin/sh
# Phase 8 checks: documentation validation, feature-matrix freshness, branding audit, script syntax,
# Chroma evidence intake (self-test, library validation) and the Listening stats host test.
set -e
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
cd "$ROOT"

echo "== documentation validation =="
python3 scripts/validate-docs.py

echo "== feature matrix freshness =="
python3 scripts/generate-feature-matrix.py --check

echo "== branding audit self-test and workspace =="
python3 scripts/branding-audit.py --self-test
python3 scripts/branding-audit.py --quiet

echo "== script syntax =="
bash -n scripts/pipeline.sh
python3 -m py_compile scripts/generate-feature-matrix.py scripts/validate-docs.py scripts/branding-audit.py \
    scripts/chroma-ods-intake.py scripts/chroma-evidence-intake.py scripts/validate-chroma-evidence.py

echo "== Chroma evidence intake self-test =="
python3 scripts/chroma-evidence-intake.py --self-test

echo "== Chroma evidence library validation =="
python3 scripts/validate-chroma-evidence.py

echo "== Listening stats host test (Phase 8 helpers) =="
if command -v clang >/dev/null 2>&1; then
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/spotium-phase8.XXXXXX")
    trap 'rm -rf "$TMP"' EXIT
    clang -fobjc-arc -fmodules -framework Foundation -I tweak/Sources \
        tweak/Sources/Shared/ListeningStats/SGPlayLog.m harness/phase8/listening_stats_main.m \
        -o "$TMP/listening_stats"
    "$TMP/listening_stats"

    echo "== Listening stats edge-case host test (Phase 9) =="
    clang -fobjc-arc -fmodules -framework Foundation -I tweak/Sources \
        tweak/Sources/Shared/ListeningStats/SGPlayLog.m harness/phase8/stats_edges_main.m \
        -o "$TMP/stats_edges"
    python3 - "$TMP/history.zip" <<'PY'
import json, sys, zipfile
rows = [
    {"ts": "2024-05-01T18:04:12Z", "ms_played": 200000, "master_metadata_track_name": "Zip A",
     "master_metadata_album_artist_name": "Artist A", "master_metadata_album_album_name": "Album A",
     "spotify_track_uri": "spotify:track:zipA"},
    {"ts": "2024-05-01T18:08:00Z", "ms_played": 10000, "master_metadata_track_name": "Zip Skip",
     "master_metadata_album_artist_name": "Artist A", "master_metadata_album_album_name": "Album A",
     "spotify_track_uri": "spotify:track:zipS"},
]
basic = [
    {"endTime": "2024-05-02 09:00", "msPlayed": 120000, "trackName": "Zip Basic A", "artistName": "Artist B"},
    {"endTime": "2024-05-02 09:05", "msPlayed": 180000, "trackName": "Zip Basic B", "artistName": "Artist B"},
]
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("Spotify Account Data/Streaming_History_Audio_2024_0.json", json.dumps(rows))
    z.writestr("Spotify Account Data/StreamingHistory_music_0.json", json.dumps(basic))
    z.writestr("Spotify Account Data/Userdata.json", json.dumps({"username": "x"}))
PY
    TZ=America/New_York "$TMP/stats_edges" "$TMP/history.zip"
    TZ=America/New_York "$TMP/stats_edges" "$TMP/history.zip" -AppleLocale en_GB
    TZ=Asia/Tokyo "$TMP/stats_edges" "$TMP/history.zip"

    echo "== Preference migration host test (Phase 9) =="
    clang -fobjc-arc -fmodules -framework Foundation -I tweak/Sources \
        tweak/Sources/Core/SGPrefs.m harness/phase8/prefs_migration_main.m \
        -o "$TMP/prefs_migration"
    "$TMP/prefs_migration"
else
    echo "clang not available; Listening stats host tests skipped"
fi

echo "== Phase 8 source checks (static) =="
python3 - <<'PY'
from pathlib import Path

haptics = Path("tweak/Sources/Shared/Haptics/HapticsSettings.m").read_text(encoding="utf-8")
look_pages = Path("tweak/Sources/App/LookPages.m").read_text(encoding="utf-8")
assert 'SGSwitchRow(@"Button taps", @"Taps on playback controls and the scrubber", SGKeyControlHaptics)' in look_pages, \
    "Vibrations label is not Button taps"
assert 'SGSwitchRow(@"Controls"' not in look_pages and 'SGSwitchRow(@"Controls"' not in haptics, \
    "old Controls label is still present"
assert "SGHapticsStrength" in haptics and "SGMusicHapticsFollows" in haptics, \
    "shared haptics helpers are missing"

page = Path("tweak/Sources/Shared/ListeningStats/ListeningStatsPage.m").read_text(encoding="utf-8")
for needle in ("SGListeningChartView", '@"When you listen"', "SGStatsBetween(", "SGPlayStreaks(", 'SGSwitchRow(@"Record plays"',
               '@"Streaming_History_Audio_Spotium.json"', '@"This week so far"', '@"This month so far"', '@"This year so far"',
               '@"Current streak"', '@"Best streak"', '@"Mostly"', '@"Today"', "page.topBanner = chart"):
    assert needle in page, f"ListeningStatsPage.m is missing {needle}"
for forbidden in ("SGL(", "SGShowNotice", "SGShareFile", "busiestOf", "cachedMsForPeriod"):
    assert forbidden not in page, f"stale or duplicate helper left in the page: {forbidden}"
assert "SGBusiestHour(_counts)" in page, "chart view must use the shared SGBusiestHour helper"
assert "periodMs(" in page, "period totals must use the periodMs helper"

log_h = Path("tweak/Sources/Shared/ListeningStats/SGPlayLog.h").read_text(encoding="utf-8")
for symbol in ("SGStatsBetween", "topArtist", "SGDayStart", "SGWeekStart", "SGMonthStart", "SGYearStart", "SGPlayStreaks",
               "SGHourCounts", "SGBusiestHour"):
    assert symbol in log_h, f"SGPlayLog.h is missing {symbol}"

# Phase 9: Listening stats cache/refresh wiring and Vibrations key migration / no background switch.
assert "updateCounts:" in page and "refreshOverview" in page, "Listening stats overview and chart must refresh"
assert "SGKeyStock" not in page, "Listening stats must not special-case stock mode"
assert "timeIn(" in Path("tweak/Sources/Shared/ListeningStats/SGPlayLog.m").read_text(encoding="utf-8")

control = Path("tweak/Sources/Shared/Haptics/ControlHaptics.x").read_text(encoding="utf-8")
music = Path("tweak/Sources/Shared/Haptics/MusicHaptics.x").read_text(encoding="utf-8")
for symbol in ("SGMigrateKey(SGKeyControlHapticsWas, SGKeyControlHaptics)",
               "SGMigrateKey(SGKeyControlStrengthWas, SGKeyControlStrength)"):
    assert symbol in control, f"ControlHaptics.x is missing {symbol}"
for symbol in ("SGMigrateKey(SGKeyMusicHapticsWas, SGKeyMusicHaptics)",
               "SGMigrateKey(SGKeyMusicStrengthWas, SGKeyMusicStrength)",
               "SGMigrateKey(SGKeyMusicFollowsWas, SGKeyMusicFollows)",
               "SGFlag(SGKeyMusicHaptics, NO)", "UIApplicationWillResignActiveNotification"):
    assert symbol in music, f"MusicHaptics.x is missing {symbol}"
assert '@"In the background"' not in haptics and '@"Background"' not in haptics, \
    "Vibrations must not add an unimplemented background switch"

# Phase 9: static 9.2.4 reference binary checks for the six AI-content flags, when the reference is present.
import os, zipfile
ipa = Path(os.path.expanduser("~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa"))
if ipa.is_file():
    with zipfile.ZipFile(ipa) as archive:
        blob = archive.read("Payload/Spotify.app/Spotify")
    for flag in ("ios-creator-impl.is_ai_persona_badge_enabled", "ios-creator-impl.is_ai_attribution_enabled",
                 "ios-feature-search.ai_persona_badge_enabled",
                 "ios-listuxplatformconsumers-defaultrowslotplugins.ai_persona_badge_enabled",
                 "ios-creator-impl.is_likely_ai_persona_badge_enabled",
                 "ios-feature-search.likely_ai_persona_badge_enabled"):
        assert flag.encode() in blob, f"9.2.4 reference is missing AI flag {flag}"
    for name in (b"ContainerUI_RootUIInternalImpl.RootViewController", b"AudioOutputUnitStart"):
        assert name in blob, f"9.2.4 reference is missing {name!r}"
    print("9.2.4 reference checks: 6 AI flags, key command class and audio rebind symbol present")
else:
    print("9.2.4 reference IPA not present; binary checks skipped")
print("Phase 8 static source checks: OK")
PY

echo "Phase 8 checks: OK"
