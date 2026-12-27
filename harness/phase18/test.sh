#!/bin/sh
# Phase 18 focused checks for CH-MI-10 (Library settings and Filter chips) and CH-MP-12
# (Local files / Labs toggle): static source and documentation wiring, the real flag table and
# seeding behavior on the selected booted iOS simulator, and the existing real LocalFiles.m
# simulator harness. No Spotify runtime, signing, install or device is used.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/spotium-phase18.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

echo "== static wiring checks =="
python3 - <<'PY'
from pathlib import Path

root = Path('.')
failures = []
checks = 0
features = 0


def read(path):
    global checks
    checks += 1
    p = root / path
    if not p.is_file():
        failures.append(f'missing file {path}')
        return ''
    return p.read_text(encoding='utf-8', errors='replace')


def has(path, *needles):
    text = read(path)
    for needle in needles:
        global checks
        checks += 1
        if needle not in text:
            failures.append(f'{path}: missing {needle!r}')


def lacks(path, *needles):
    text = read(path)
    for needle in needles:
        global checks
        checks += 1
        if needle in text:
            failures.append(f'{path}: unexpected {needle!r}')

def exists(path):
    global checks
    checks += 1
    if not (root / path).is_file():
        failures.append(f'missing file {path}')


def feature(fid, fn):
    global features
    before = len(failures)
    fn()
    features += 1
    print(f'{"PASS" if len(failures) == before else "FAIL"} {fid}')


def mi10():
    for path in ('tweak/Sources/App/LookPages.m',
                 'tweak/Sources/Redesigned/Library/LibraryHeader.x',
                 'tweak/Sources/Redesigned/Library/LibraryRows.x',
                 'tweak/Sources/App/ModSettings.x',
                 'tweak/Sources/Shared/LookExtras/SGLookPrefs.h'):
        exists(path)
    # Settings page: SHOW IN LIBRARY section, Filter chips on by default (CH-ODS-220/221).
    has('tweak/Sources/App/LookPages.m', 'SGLookLibrarySettingsPage',
        'SGSwitchRow(@"Filter chips"', 'SGKeyLibraryChips', '"SHOW IN LIBRARY"',
        'SGKeyLibraryRoundArt', 'SGKeyLibraryHairlines')
    lacks('tweak/Sources/App/LookPages.m', 'SGLookPreviewCard', 'SGLookHeroPreview')
    has('tweak/Sources/Redesigned/Library/LibraryHeader.x',
        'YourLibraryHeaderContentFiltersView', 'applyChips',
        'SGFlag(SGKeyLibraryChips, YES)', 'chips.hidden = !show',
        'chips.accessibilityElementsHidden = !show')
    has('tweak/Sources/Redesigned/Library/LibraryRows.x', 'SGKeyLibraryRoundArt', 'SGKeyLibraryHairlines')
    has('tweak/Sources/App/ModSettings.x', 'SGLookLibrarySettingsPage', 'pageRow(@"Library"')
    has('tweak/Sources/Shared/LookExtras/SGLookPrefs.h',
        'SGKeyLibraryChips @"spotifyglass.redesign.library.filterChips"',
        'SGKeyLibraryRoundArt @"spotifyglass.redesign.library.roundArtwork"',
        'SGKeyLibraryHairlines @"spotifyglass.redesign.library.hairlines"')
    has('harness/phase14/main.m', 'SGLookLibrarySettingsPage', 'pageNamed')
    has('harness/phase14/test_sim.py', 'page=library', 'library_filter_chips_default_on_toggle',
        'library_filter_chips_relaunch_keeps_off', 'spotifyglass.redesign.library.filterChips = 0')
    has('docs/guides/settings-reference.md', 'Filter chips', 'Library')


def mp12():
    for path in ('tweak/Sources/Shared/LocalFiles/LocalFiles.h',
                 'tweak/Sources/Shared/LocalFiles/LocalFiles.m',
                 'tweak/Sources/Shared/LocalFiles/LocalFilesPages.m',
                 'tweak/Sources/Shared/Flags/FlagPages.m',
                 'tweak/Sources/Shared/Flags/SGFlagList.m',
                 'tweak/Sources/Shared/Flags/Flags.x',
                 'tweak/Sources/Shared/Flags/SGLocalFilesSeed.h',
                 'tweak/Sources/Shared/Flags/SGLocalFilesSeed.m',
                 'harness/phase18/seed_main.m',
                 'harness/local-files/local_test.m'):
        exists(path)
    # Exact Labs row and Spotify flag from the saved ODS screenshot CH-ODS-268.
    has('tweak/Sources/Shared/Flags/FlagPages.m', 'SGLabsPage',
        'SGFlagRow(@"Local files from the Files app", @"ios-feature-localfiles.documents_enabled")')
    has('tweak/Sources/Shared/Flags/SGFlagList.m',
        '{"ios-feature-localfiles.documents_enabled", SGFlagBool, 0, 0, 0}')
    has('tweak/Sources/Shared/Flags/Flags.x', 'SGSeedLocalFilesFlagOnce')
    has('tweak/Sources/Shared/Flags/SGLocalFilesSeed.m',
        '@"ios-feature-localfiles.documents_enabled"', '"spotifyglass.flags.localFilesSeeded"',
        'SGFlagOverride', 'SGSetFlagOverride', 'SGKeyStock')
    has('tweak/Sources/App/ModSettings.x', 'SGLocalFilesSettingsPage', 'pageRow(@"Local Files"')
    has('tweak/Sources/Shared/LocalFiles/LocalFiles.h', 'SGLocalScanDocuments', 'SGLocalImportURLs',
        'SGLocalPlayFile', 'SGLocalLibrary', 'SGLocalFileLyricsKey')
    has('tweak/Sources/Shared/LocalFiles/LocalFilesPages.m', 'SGLocalFilesSettingsPage',
        'Open Your Files', 'Imported lyrics files', 'Clear Downloaded Covers',
        'SGYourFilesBrowserPage', 'SGLocalEditController')
    has('harness/phase14/main.m', 'SGLabsPage', 'pageNamed')
    has('harness/phase14/test_sim.py', 'page=labs', 'labs_local_files_flag_toggle',
        'spotifyglass.flag.ios-feature-localfiles.documents_enabled = 1')
    has('harness/phase18/flag_table_main.m', 'ios-feature-localfiles.documents_enabled')
    has('docs/guides/settings-reference.md', 'Local files from the Files app',
        'ios-feature-localfiles.documents_enabled')


feature('CH-MI-10', mi10)
feature('CH-MP-12', mp12)
for failure in failures:
    print('  - ' + failure)
print(f'Phase 18 static checks: {checks} checks, {features} features, {len(failures)} failures')
raise SystemExit(1 if failures else 0)
PY

echo "== simulator: flag table =="
UDID="${PHASE18_SIM_UDID:-booted}"
if ! xcrun simctl list devices booted 2>/dev/null | grep -q "Booted"; then
    echo "ERROR: the Phase 18 simulator tests need a booted iOS simulator (xcrun simctl boot <udid>)" >&2
    exit 1
fi
SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"
ARCH="$(uname -m)"
xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.4-simulator" -fobjc-arc \
    -I tweak/Sources -isysroot "$SDK" -Wall -Werror \
    harness/phase18/flag_table_main.m tweak/Sources/Shared/Flags/SGFlagList.m \
    -framework Foundation -framework UIKit -o "$TMP/flag_table_test"
xcrun simctl spawn "$UDID" "$TMP/flag_table_test" > "$TMP/flag_table.out" 2>&1 || FLAG_STATUS=$?
cat "$TMP/flag_table.out"
if [ "${FLAG_STATUS:-0}" != 0 ] || ! grep -q 'Phase 18 flag table tests: .* 0 failures' "$TMP/flag_table.out"; then
    exit 1
fi

echo "== simulator: local-files seeding behavior (real SGLocalFilesSeed.m) =="
if ! xcrun simctl list devices booted 2>/dev/null | grep -q "Booted"; then
    echo "ERROR: the Phase 18 simulator tests need a booted iOS simulator (xcrun simctl boot <udid>)" >&2
    exit 1
fi
xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.4-simulator" -fobjc-arc \
    -I tweak/Sources -isysroot "$SDK" -Wall -Werror \
    harness/phase18/seed_main.m tweak/Sources/Shared/Flags/SGLocalFilesSeed.m \
    tweak/Sources/Core/SGPrefs.m -framework Foundation -o "$TMP/seed_test"
xcrun simctl spawn "$UDID" "$TMP/seed_test" > "$TMP/seed.out" 2>&1 || SEED_STATUS=$?
cat "$TMP/seed.out"
if [ "${SEED_STATUS:-0}" != 0 ] || ! grep -q 'Phase 18 seed tests: .* 0 failures' "$TMP/seed.out"; then
    exit 1
fi

echo "== simulator: Local Files module (real LocalFiles.m) =="
sh harness/local-files/test.sh > "$TMP/local_files.out" 2>&1 || LOCAL_STATUS=$?
tail -5 "$TMP/local_files.out"
if [ "${LOCAL_STATUS:-0}" != 0 ] || ! grep -q 'Local Files tests: 0 failures' "$TMP/local_files.out"; then
    cat "$TMP/local_files.out"
    exit 1
fi
echo "ok: Local Files harness passed"
