#!/bin/sh
# Phase 15B host checks: diagnostics, localization, settings search index, page transition helper
# and the source wiring of the Phase 15B features. Runs on macOS with Foundation only.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/spotium-phase15b.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
CC="xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation -I tweak/Sources"

echo "== diagnostics =="
$CC -o "$TMP/diagnostics" harness/phase15b/diagnostics_main.m tweak/Sources/Shared/Diagnostics/SGProblemReportStore.m
"$TMP/diagnostics" > "$TMP/diagnostics.out" || DIAG_STATUS=$?
grep -c '^PASS' "$TMP/diagnostics.out" | sed 's/^/diagnostics passed: /'
if grep -q '^FAIL' "$TMP/diagnostics.out"; then cat "$TMP/diagnostics.out"; exit 1; fi
tail -1 "$TMP/diagnostics.out"
if [ "${DIAG_STATUS:-0}" != 0 ]; then exit "$DIAG_STATUS"; fi

echo "== localization =="
$CC -o "$TMP/localization" harness/phase15b/localization_main.m tweak/Sources/Shared/Localization/SGLocalization.m
"$TMP/localization" > "$TMP/localization.out" || LOC_STATUS=$?
grep -c '^PASS' "$TMP/localization.out" | sed 's/^/localization passed: /'
if grep -q '^FAIL' "$TMP/localization.out"; then cat "$TMP/localization.out"; exit 1; fi
"$TMP/localization" --keys > "$TMP/keys.txt"
tail -1 "$TMP/localization.out"
if [ "${LOC_STATUS:-0}" != 0 ]; then exit "$LOC_STATUS"; fi

echo "== settings search =="
$CC -o "$TMP/search" harness/phase15b/search_main.m tweak/Sources/Settings/SGSearchIndex.m
"$TMP/search" > "$TMP/search.out" || SEARCH_STATUS=$?
grep -c '^PASS' "$TMP/search.out" | sed 's/^/search passed: /'
if grep -q '^FAIL' "$TMP/search.out"; then cat "$TMP/search.out"; exit 1; fi
tail -1 "$TMP/search.out"
if [ "${SEARCH_STATUS:-0}" != 0 ]; then exit "$SEARCH_STATUS"; fi

echo "== page transition =="
$CC -o "$TMP/transition" harness/phase15b/transition_main.m tweak/Sources/Shared/Navigation/SGPageTransition.m
"$TMP/transition" > "$TMP/transition.out" || TRANSITION_STATUS=$?
grep -c '^PASS' "$TMP/transition.out" | sed 's/^/transition passed: /'
if grep -q '^FAIL' "$TMP/transition.out"; then cat "$TMP/transition.out"; exit 1; fi
tail -1 "$TMP/transition.out"
if [ "${TRANSITION_STATUS:-0}" != 0 ]; then exit "$TRANSITION_STATUS"; fi

echo "== source wiring =="
python3 - "$TMP/keys.txt" <<'PY'
import re
import sys
from pathlib import Path

root = Path('.')
keys = set(Path(sys.argv[1]).read_text(encoding='utf-8').split())
checks = 0
failures = []

def check(ok, label):
    global checks
    checks += 1
    if not ok:
        failures.append(label)

def read(path):
    p = root / path
    check(p.is_file(), f'missing {path}')
    return p.read_text(encoding='utf-8') if p.is_file() else ''

required = [
    'tweak/Sources/Shared/Diagnostics/SGProblemReportStore.h',
    'tweak/Sources/Shared/Diagnostics/SGProblemReportStore.m',
    'tweak/Sources/App/About/ProblemReports.m',
    'tweak/Sources/Shared/Localization/SGLocalization.h',
    'tweak/Sources/Shared/Localization/SGLocalization.m',
    'tweak/Sources/Settings/SGSearchIndex.h',
    'tweak/Sources/Settings/SGSearchIndex.m',
    'tweak/Sources/App/SettingsSearch.h',
    'tweak/Sources/App/SettingsSearch.m',
]
for rel in required:
    check((root / rel).is_file(), f'missing {rel}')

# Every key the shipped source asks SGLocalized to look up must be in the table.
used = set()
for path in (root / 'tweak/Sources').rglob('*'):
    if path.is_file() and path.suffix in ('.h', '.m', '.x'):
        text = path.read_text(encoding='utf-8', errors='ignore')
        used.update(re.findall(r'SGLocalized(?:Format)?\(@"([^"]+)"', text))
missing = sorted(used - keys)
check(not missing, f'SGLocalized keys missing from the table: {missing}')
check(len(used) >= 25, f'localized call sites found: {len(used)}')

about = read('tweak/Sources/App/About/AboutSettings.m')
reports = read('tweak/Sources/App/About/ProblemReports.m')
ads = read('tweak/Sources/Shared/AdBlock/AdBlockSettings.m')
check('SGProblemReportsPage()' in about and 'SGAppLanguagePage()' in about, 'Mod Info links the report and language pages')
check('SGAppLanguagePage' in reports and 'SGProblemReportsPage' in reports, 'language and report pages are defined')
check('SGKeyLocalCrashReports' in reports or 'SGKeyLocalCrashReports' in ads,
      'local crash capture switch is wired')

look = read('tweak/Sources/App/LookPages.m')
karaoke = read('tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m')
lyrics = read('tweak/Sources/Shared/Lyrics/Lyrics.h')
romanise = read('tweak/Sources/Shared/Lyrics/Romanise.m')
for needle in ('SGKeyLyricsAlphabet', '"looks.alphabet"', '"looks.alphabet_subtitle"', '"Hangul"'):
    check(needle in look, f'Pronunciation page has {needle}')
check('SGLyricsReading(line, YES, script)' not in look and 'tenjou de hikaru' not in look,
      'pronunciation page has no hardcoded live preview reading')
check('SGLyricsReading(SGKaraokeLineText(line), _japanese, alphabet)' in karaoke,
      'karaoke view uses the selected alphabet')
check('SGLyricsReading' in lyrics and 'SGLyricsAlphabetShown' in romanise,
      'Hangul reading is implemented in Shared/Lyrics')

mod = read('tweak/Sources/App/ModSettings.x')
search = read('tweak/Sources/App/SettingsSearch.m')
page = read('tweak/Sources/Settings/SGModPage.m')
check('SGLocalized(@"search.all")' in mod and 'settingsSearchPage' in mod, 'Mod Settings links settings-wide search')
check('modSettingsRootSections(NO)' in mod and 'SGAppearanceSection' in mod,
      'search uses the shared root sections builder including Appearance')
check('SGSearchEntriesMatchingIndices' in search and 'rootSections' in search and 'rootPage' in search,
      'search page walks SGModPage sections and opens the owning page')
check('searchHandler' in page and 'sections' in page, 'SGModPage exposes sections and a search handler')

print(f'phase15b source checks: {checks - len(failures)}/{checks} passed')
if failures:
    for failure in failures:
        print('FAIL', failure)
    raise SystemExit(1)
PY
echo "phase15b checks passed"
