#!/bin/sh
# Phase 16 host checks: Workshop content model, manifests, catalogue, adapters, preset apply and
# rollback, persistence, diagnostics lifecycle and static integration checks. Foundation only.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/spotium-phase16.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
CC="xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -I tweak/Sources -I harness/phase16"
VER='-DSG_VERSION="3.6.2"'

echo "== workshop host tests =="
$CC $VER -o "$TMP/workshop" \
    harness/phase16/workshop_main.m harness/phase16/audio_stubs.m \
    tweak/Sources/Shared/Workshop/SGWorkshopContent.m \
    tweak/Sources/Shared/Workshop/SGWorkshopManifest.m \
    tweak/Sources/Shared/Workshop/SGWorkshopCatalog.m \
    tweak/Sources/Shared/Workshop/SGWorkshopPreset.m \
    tweak/Sources/Shared/Workshop/SGWorkshopShaderAdapter.m \
    tweak/Sources/Shared/Workshop/SGWorkshopLyricsAdapter.m \
    tweak/Sources/Shared/Workshop/SGWorkshopTabBarAdapter.m \
    tweak/Sources/Shared/Workshop/SGWorkshopLockScreenAdapter.m \
    tweak/Sources/Shared/Workshop/SGWorkshopPresetAdapter.m \
    tweak/Sources/Shared/Workshop/SGWorkshopAudioPresetAdapter.m \
    tweak/Sources/Shared/Shader/SGShaderDefinition.m \
    tweak/Sources/Shared/Shader/SGShaderCatalog.m \
    tweak/Sources/Core/SGPrefs.m tweak/Sources/Core/SGLog.m
"$TMP/workshop" > "$TMP/workshop.out" || WORKSHOP_STATUS=$?
grep -c '^PASS' "$TMP/workshop.out" | sed 's/^/workshop passed: /'
if grep -q '^FAIL' "$TMP/workshop.out"; then cat "$TMP/workshop.out"; exit 1; fi
tail -1 "$TMP/workshop.out"
if [ "${WORKSHOP_STATUS:-0}" != 0 ]; then exit "$WORKSHOP_STATUS"; fi

echo "== diagnostics lifecycle =="
$CC $VER -o "$TMP/diagnostics" harness/phase16/diagnostics_lifecycle.m tweak/Sources/Shared/Diagnostics/SGProblemReportStore.m
"$TMP/diagnostics" > "$TMP/diagnostics.out" || DIAG_STATUS=$?
grep -c '^PASS' "$TMP/diagnostics.out" | sed 's/^/diagnostics passed: /'
if grep -q '^FAIL' "$TMP/diagnostics.out"; then cat "$TMP/diagnostics.out"; exit 1; fi
tail -1 "$TMP/diagnostics.out"
if [ "${DIAG_STATUS:-0}" != 0 ]; then exit "$DIAG_STATUS"; fi

echo "== static integration checks =="
python3 - <<'PY'
import re
from pathlib import Path

root = Path('.')
failures = []
checks = 0

def check(ok, label):
    global checks
    checks += 1
    if not ok:
        failures.append(label)

def read(path):
    p = root / path
    if not p.is_file():
        failures.append(f'missing {path}')
        return ''
    return p.read_text(encoding='utf-8')

source = 'tweak/Sources'
shared = source + '/Shared/Workshop'
expected_shared = [
    'SGWorkshopContent.h', 'SGWorkshopContent.m',
    'SGWorkshopManifest.h', 'SGWorkshopManifest.m',
    'SGWorkshopAdapter.h', 'SGWorkshopCatalog.h', 'SGWorkshopCatalog.m',
    'SGWorkshopPreset.h', 'SGWorkshopPreset.m',
    'SGWorkshopShaderAdapter.h', 'SGWorkshopShaderAdapter.m',
    'SGWorkshopLyricsAdapter.h', 'SGWorkshopLyricsAdapter.m',
    'SGWorkshopTabBarAdapter.h', 'SGWorkshopTabBarAdapter.m',
    'SGWorkshopLockScreenAdapter.h', 'SGWorkshopLockScreenAdapter.m',
    'SGWorkshopPresetAdapter.h', 'SGWorkshopPresetAdapter.m',
    'SGWorkshopAudioPresetAdapter.h', 'SGWorkshopAudioPresetAdapter.m',
]
for name in expected_shared:
    check((root / shared / name).is_file(), f'missing {shared}/{name}')
check((root / 'tweak/Sources/App/WorkshopPages.h').is_file(), 'missing App/WorkshopPages.h')
check((root / 'tweak/Sources/App/WorkshopPages.m').is_file(), 'missing App/WorkshopPages.m')

pages = read('tweak/Sources/App/WorkshopPages.m')
mod = read('tweak/Sources/App/ModSettings.x')
loc = read('tweak/Sources/Shared/Localization/SGLocalization.m')
catalog_header = read(shared + '/SGWorkshopCatalog.h')
adapter_header = read(shared + '/SGWorkshopAdapter.h')
preset = read(shared + '/SGWorkshopPreset.m')

# Real application navigation: Mod Settings row -> Workshop root page, built from SGModPage.
check('#import "App/WorkshopPages.h"' in mod, 'ModSettings imports WorkshopPages.h')
check('SGLocalized(@"workshop.title")' in mod and 'SGWorkshopPage()' in mod, 'Mod Settings has a localized Workshop entry point')
check('SGWorkshopSummary()' in mod, 'Workshop row shows the catalogue summary')
check('modSettingsPartRows' in mod and 'workshop' in mod, 'Workshop row is part of the shared settings part rows')
for needle in ['SGModPage', 'initWithTitle:SGLocalized(@"workshop.title")', 'SGWorkshopCatalog.sharedCatalog',
               'selectContent:', 'SGProblemReportsPage()', 'SGDSPPresetsPage()', 'SGShaderSettingsPage()',
               'SGShaderSummary()', 'SGRRefreshTabBar()', 'SGRLyricsTextDidChangeNotification',
               'saveLocalPresetWithName:', 'SGWorkshopPresetCurrentPayload()']:
    check(needle in pages, f'WorkshopPages.m uses {needle}')
check('SGLocalized(@"workshop.shaders_title")' in pages and 'SGLocalized(@"workshop.audio_title")' in pages,
      'Workshop categories have localized labels')
check('subtitle = ' in pages and 'validationMessage' in pages, 'Workshop pages show content state and errors')
check('SGWorkshopContentDisplayText(content)' in pages, 'Workshop rows use the shared content description helper')
check('content.author' not in pages and 'content.license' not in pages, 'Workshop pages do not append author or licence metadata')
check('GPL-3.0-or-later' not in pages, 'Workshop pages carry no licence suffix')
required_langs = ['en', 'zh-Hans', 'nl', 'fr', 'de', 'it', 'ko', 'pt-BR', 'es', 'vi']
localized_pairs = re.findall(r'@"([A-Za-z-]+)":\s*@"((?:[^"\\]|\\.)*)"', loc)
localized_langs = {lang for lang, _ in localized_pairs}
check(set(required_langs) <= localized_langs,
      f'localisation scan covers all ten languages ({sorted(localized_langs)})')
offending = [(lang, value) for lang, value in localized_pairs
             if 'GPL-3.0-or-later' in value or re.search(r'Spotium\s*[\u2022\u00b7|\u2013-]\s*GPL', value)]
if offending:
    print('localisation suffix offenders:', offending[:2])
check(not offending, 'all ten localisations are free of the redundant Spotium licence suffix')
audio_source = read('tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.m')
audio_presets = re.findall(r'^\s*add\(@"([^"]+)",\s*@"[^"]+",\s*@"([^"]+)"', audio_source, re.M)
check(len(audio_presets) > 0 and len({name for name, _ in audio_presets}) == len(audio_presets)
      and all(detail.strip() and 'Spotium' not in detail and 'GPL-3.0-or-later' not in detail
              for _, detail in audio_presets),
      f'production audio presets all have plain explanatory descriptions ({len(audio_presets)})')
audio_adapter = read(shared + '/SGWorkshopAudioPresetAdapter.m')
check('SGDSPBuiltInPresetDetail((NSInteger)i)' in audio_adapter and 'detail.length ? detail' in audio_adapter,
      'audio adapter uses the production preset description')
check('UIAlertController' in pages, 'Workshop errors and preset naming use alerts')
check('SGKeyShaderEnabled' in pages and 'sharedCatalog setEnabled' in pages, 'shader switch is wired to the shader catalogue')
check('enabled.noRestart = YES' in pages, 'shader switch applies live without a false restart marker')
check('SGLookNoteRestartNeededFor(SGKeyLockScreenLyrics)' not in pages,
      'lock-screen styles apply live without a false restart note')
check('SGLocalized(@"workshop.ok")' in pages and '@"OK"' not in pages, 'Workshop alert actions are localized')
check('NSURLSession' not in pages and 'NSURLConnection' not in pages, 'Workshop UI makes no network calls')

# Every SGLocalized key used by WorkshopPages.m exists in all ten languages.
used = set(re.findall(r'SGLocalized(?:Format)?\(@"([^"]+)"', pages))
for key in sorted(used):
    if key == 'problem.reports':
        continue
    entry = re.search(r'"' + re.escape(key) + r'":\s*@\{(.*?)\}', loc, re.S)
    check(entry is not None, f'localization is missing {key}')
    if entry:
        for lang in required_langs:
            check(f'"{lang}":' in entry.group(1), f'{key} is missing {lang}')
check(len(used) >= 35, f'Workshop uses the shared localization table ({len(used)} keys)')

# Extension mechanism and strict format rules.
check('@protocol SGWorkshopContentAdapter' in adapter_header, 'adapter protocol defines the extension point')
check('registerAdapter:' in catalog_header and 'SGWorkshopAdapter.h' in catalog_header, 'catalogue exposes adapter registration')
check('SGWorkshopMaxManifestBytes' in catalog_header or 'SGWorkshopMaxManifestBytes' in read(shared + '/SGWorkshopContent.h'),
      'catalogue limits live in the shared model')
check('Unknown content type' in read(shared + '/SGWorkshopCatalog.m'), 'unknown content types are recorded as load issues')
check('SGWorkshopManifestFormat' in read(shared + '/SGWorkshopManifest.m'), 'envelope format is validated')
check('SGWorkshopPresetApplyPayload' in preset and 'SGDSPRestoreValues' in preset, 'preset rollback restores audio state')
check('SGDSPSaveUserPreset' not in preset and 'SGDSPSaveUserPreset' not in pages, 'Workshop does not write audio presets behind the engine')
catalog = read(shared + '/SGWorkshopCatalog.m')
preset_adapter = read(shared + '/SGWorkshopPresetAdapter.m')
check('content.builtIn = YES' not in catalog, 'adapter-provided provenance flags are preserved')
check('SGWorkshopPresetValidatePayloadWithShaderCatalog' in preset_adapter
      and 'SGWorkshopPresetApplyPayloadWithShaderCatalog' in preset_adapter
      and 'initWithShaderCatalog:_shaderCatalog' in catalog,
      'preset validation uses the owning shader catalogue')
check('URLByAppendingPathComponent:component' in catalog, 'asset validation walks every path component for symlinks')

# No network or private endpoint use anywhere in the Workshop code.
for path in list((root / shared).glob('*')) + [root / 'tweak/Sources/App/WorkshopPages.m']:
    if path.suffix not in ('.h', '.m'):
        continue
    text = path.read_text(encoding='utf-8')
    for token in ('NSURLSession', 'NSURLConnection', 'CFStream', 'socket(', 'api.spotify.com', 'workshop.spotify.com'):
        check(token not in text, f'{path.name} must not use {token}')

# Diagnostics remains local and adds the malformed/oversized delete-all fix.
diag = read('tweak/Sources/Shared/Diagnostics/SGProblemReportStore.m')
check('SGDeleteAllProblemReportsInDirectory' in diag, 'delete-all works on every top-level JSON report')
check('includes malformed or' in diag or 'including malformed or' in diag, 'delete-all documents malformed file removal')
check('NSURLSession' not in diag and 'NSURLConnection' not in diag, 'diagnostics has no upload path')
check('CFBooleanGetTypeID' in diag and 'context' in diag, 'report validation rejects boolean formats safely')
check('dateFromString' in diag and 'sgTimestampIsValid' in diag, 'report timestamps are validated as ISO-8601')

# Shader loop: timer retained deliberately, with an unchanged-frame skip.
metal = read('tweak/Sources/Shared/Shader/SGShaderMetalView.m')
check('NSTimer *_frameTimer' in metal and 'CADisplayLink' not in re.sub(r'//.*', '', metal),
      'shader loop keeps NSTimer and does not add a display link')
check('_hasSubmittedFrame' in metal and 'memcmp(&state, &_lastSubmittedState' in metal,
      'shader loop skips identical frames before GPU work')
check(re.search(r'- \(void\)setArtworkImage:[\s\S]{0,900}?_hasSubmittedFrame = NO', metal) is not None,
      'artwork changes invalidate the unchanged-frame cache')
check('frameTimerFired' in metal and 'dispatch_async(_renderQueue' in metal,
      'shader rendering stays on the render queue')

# The lock-screen adapter maps only supported options, not unsupported CSS.
lock = read(shared + '/SGWorkshopLockScreenAdapter.m')
check('SGKeyLockScreenLyricsSplit' in lock and 'SGKeyLockScreenLyricsGap' in lock and 'lineGapSeconds' in lock,
      'lock-screen adapter maps supported lyrics options')
check('SGLockScreenLyricsSettingsChanged()' in lock and 'requiresRestart' not in lock,
      'lock-screen adapter applies live through the refresh entry point')
check('@"css"' not in lock.lower(), 'lock-screen adapter does not pretend to support CSS')

if failures:
    print(f'static checks: {checks} checks, {len(failures)} failed')
    for failure in failures:
        print('FAIL', failure)
    raise SystemExit(1)
print(f'static checks: {checks} checks passed')
PY

echo "== phase16 host checks passed =="
