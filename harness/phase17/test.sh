#!/bin/sh
# Phase 17 checks: host guard rules, the real LocalLyrics.m paste/import suite and the head gesture
# detector on the booted iOS simulator, the Safari content script, and static wiring checks for every
# feature Phase 17 claims complete. No Spotify runtime, signing, install or device is used.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/spotium-phase17.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

echo "== host guard tests =="
xcrun --sdk macosx clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation \
    -I tweak/Sources -o "$TMP/guards" \
    harness/phase17/guard_main.m \
    tweak/Sources/Core/SGEnvironment.m \
    tweak/Sources/Shared/Privacy/PrivacyGuard.m
"$TMP/guards" > "$TMP/guards.out" || GUARD_STATUS=$?
tail -1 "$TMP/guards.out"
if grep -q '^FAIL' "$TMP/guards.out"; then cat "$TMP/guards.out"; exit 1; fi
if [ "${GUARD_STATUS:-0}" != 0 ]; then cat "$TMP/guards.out"; exit "$GUARD_STATUS"; fi

echo "== simulator: pasted and imported lyrics (real LocalLyrics.m) =="
if ! xcrun simctl list devices booted 2>/dev/null | grep -q "Booted"; then
    echo "ERROR: the Phase 17 simulator tests need a booted iOS simulator (xcrun simctl boot <udid>)" >&2
    exit 1
fi
SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"
ARCH="$(uname -m)"
xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios16.4-simulator" -fobjc-arc \
    -I tweak/Sources -isysroot "$SDK" -Wall -Wno-deprecated-declarations -Wno-incompatible-pointer-types \
    harness/phase17/paste_test.m tweak/Sources/Shared/LyricsSources/LocalLyrics.m \
    -framework Foundation -framework UIKit -o "$TMP/paste_test"
xcrun simctl spawn booted "$TMP/paste_test" > "$TMP/paste.out" 2>&1 || PASTE_STATUS=$?
grep -c 'ok:' "$TMP/paste.out" | sed 's/^/paste checks passed: /'
tail -1 "$TMP/paste.out"
if grep -q 'FAIL' "$TMP/paste.out"; then cat "$TMP/paste.out"; exit 1; fi
if [ "${PASTE_STATUS:-0}" != 0 ] || ! grep -q 'Phase 17 paste tests: 0 failures' "$TMP/paste.out"; then
    cat "$TMP/paste.out"; exit 1
fi

echo "== simulator: head gesture detector =="
sh harness/head-gestures/test.sh > "$TMP/head.out" 2>&1 || HEAD_STATUS=$?
tail -1 "$TMP/head.out"
if grep -q '^FAIL' "$TMP/head.out" || [ "${HEAD_STATUS:-0}" != 0 ] || ! grep -q 'Head detector tests: 0 failures' "$TMP/head.out"; then
    cat "$TMP/head.out"; exit 1
fi

echo "== Safari content script =="
if ! command -v node >/dev/null 2>&1; then
    echo "ERROR: node is required for the Safari content tests" >&2
    exit 1
fi
sh harness/safari/test.sh

echo "== static wiring checks =="
python3 - <<'PY'
import re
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
    for n in needles:
        global checks
        checks += 1
        if n not in text:
            failures.append(f'{path}: missing {n!r}')

def lacks(path, *needles):
    text = read(path)
    for n in needles:
        global checks
        checks += 1
        if n in text:
            failures.append(f'{path}: unexpected {n!r}')

def exists(path):
    global checks
    checks += 1
    if not (root / path).is_file():
        failures.append(f'missing file {path}')

def feature(fid, fn):
    global features
    before = len(failures)
    fn()
    if len(failures) == before:
        features += 1
        print(f'PASS {fid}')
    else:
        print(f'FAIL {fid}')

def ac06():
    has('tweak/Sources/App/About/AppIcon.m', 'CFBundleAlternateIcons', 'supportsAlternateIcons',
        'setAlternateIconName:', 'catalogEntries', 'SGAppIconRow')
    has('tweak/Sources/App/About/AboutSettings.m', 'SGAppIconRow')
    exists('scripts/app-icons.py')
    images = [p for p in (root / 'icons').iterdir() if p.suffix.lower() in ('.png', '.jpg', '.jpeg')]
    global checks
    checks += 1
    if len(images) < 73:
        failures.append(f'icons picker: only {len(images)} images, expected at least 73')

def as05():
    global checks
    has('tweak/Sources/Shared/Privacy/Privacy.h', 'SGKeyShakeToReport', 'SGPrivacyTipsPage')
    has('tweak/Sources/Shared/Privacy/PrivacyShake.x', 'motionEnded:', 'SGShakeToReportShouldOpen',
        'SGProblemReportsPage', 'SGFlag(SGKeyShakeToReport')
    has('tweak/Sources/Shared/Privacy/PrivacyGuard.m', 'SGShakeToReportShouldOpen', 'kShakeCooldown')
    has('tweak/Sources/Shared/Privacy/PrivacySettings.m', 'SGPrivacyTipsPage', 'privacy.tips',
        'privacy.tips_subtitle', 'Block telemetry', 'SGReadProblemReports')
    has('tweak/Sources/Shared/AdBlock/AdBlockSettings.m', 'SGKeyShakeToReport',
        'privacy.shake_report', 'privacy.shake_report_subtitle')
    loc = read('tweak/Sources/Shared/Localization/SGLocalization.m')
    for key in ('privacy.shake_report', 'privacy.shake_report_subtitle', 'privacy.tips', 'privacy.tips_subtitle'):
        i = loc.find('@"' + key + '":')
        checks += 1
        if i < 0:
            failures.append(f'localization: missing {key}')
            continue
        j = loc.find('\n            @"', i + 1)
        segment = loc[i:j if j > 0 else i + 1200]
        for code in ('en', 'zh-Hans', 'nl', 'fr', 'de', 'it', 'ko', 'pt-BR', 'es', 'vi'):
            if f'@"{code}":' not in segment:
                failures.append(f'localization: {key} has no {code}')

def ei01():
    for p in ('extension/OpenSpotify/Resources/manifest.json',
              'extension/OpenSpotify/Resources/content.js',
              'extension/OpenSpotify/SGLinksHandler.m',
              'scripts/build-safari-extension.sh',
              'scripts/safari-extension-plist.py',
              'harness/safari/content_test.js'):
        exists(p)
    has('scripts/pipeline.sh', 'SpotifyGlassLinks.appex', 'build-safari-extension.sh')
    has('extension/OpenSpotify/Resources/manifest.json', 'spotify', 'content.js')

def ei02():
    has('extension/LiveActivity/LiveActivityWidget.swift', 'LyricsView', 'QueueView', 'ControlsPage',
        'SGPlayQueuedTrackIntent', 'SGLiveActivityActionIntent', 'ActivityConfiguration')
    has('tweak/Sources/Shared/LiveActivity/LiveActivityBridge.swift', 'areActivitiesEnabled',
        'isShowing', 'SGLiveActivityBridge')
    has('tweak/Sources/Shared/LiveActivity/LiveActivity.x', 'SGLiveActivityBridge',
        'SGLiveActivityQueue', 'SGLiveActivityPanel', 'SGSetSleepTimer')
    has('tweak/Sources/Shared/LiveActivity/AppShortcuts.swift', 'SpotiumSleepTimerIntent')
    has('tweak/Sources/Shared/LiveActivity/LiveActivitySettings.m', 'SGOptionRow(@"Live Activity"',
        'SGKeySleepTimerFade')
    has('tweak/Sources/Shared/LiveActivity/LiveActivityShared.swift', 'SGLyricsAttributes')
    has('scripts/build-extension.sh', 'SpotifyGlassLiveActivity.appex', 'appintentsmetadataprocessor')
    has('scripts/pipeline.sh', 'SpotifyGlassLiveActivity.appex')
    has('tweak/Sources/App/ModSettings.x', 'SGLiveActivitySettingsPage')

def ei05():
    has('tweak/Sources/Shared/Diagnostics/SGProblemReportStore.m', 'SGWriteProblemReport',
        'SGRecordUncaughtException', 'SGLocalCrashReportsEnabled', 'SGReadProblemReports',
        'SGAskAfterCrashEnabled')
    has('tweak/Sources/App/About/ProblemReports.m', 'SGProblemReportsPage',
        'SGOfferPendingCrashReport', 'SGComposeDiagnosticReport', 'SGWatchForProblemReports')
    has('tweak/Sources/Shared/AdBlock/AdBlockSettings.m', 'SGKeyLocalCrashReports',
        'SGKeyAskAfterCrash', 'SGProblemReportsPage')
    exists('harness/phase15b/diagnostics_main.m')
    has('tweak/Sources/App/ModSettings.x', 'SGWatchForProblemReports')

def ei06():
    for p in ('tweak/Sources/App/About/Update.m', 'tweak/Sources/App/About/UpdateChannel.m',
              'tweak/Sources/App/About/UpdateNotice.m', 'tweak/Sources/App/About/UpdatePage.m'):
        exists(p)
    has('tweak/Sources/App/About/UpdateNotice.m', "What's new", 'SGWatchForUpdates')
    has('tweak/Sources/App/About/UpdatePage.m', 'SGUpdatePage')
    has('tweak/Sources/App/LookPages.m', 'SGLookUpdatesPage', 'SGUpdateStatus')
    has('tweak/Sources/App/ModSettings.x', 'SGLookUpdatesPage', 'Updates')

def ei07():
    has('tweak/Sources/App/LookPages.m', 'SGLookBackupPage', 'SGExportSettings', 'SGImportSettings',
        'SGConfirmResetSettings', 'about.backup_reset')
    has('tweak/Sources/App/About/Backup.m', 'SGExportSettings', 'SGImportSettings')
    has('tweak/Sources/App/About/About.h', 'SGConfirmResetSettings')
    has('tweak/Sources/App/ModSettings.x', 'SGLookBackupPage')
    has('tweak/Sources/App/About/AboutSettings.m', 'SGLookBackupPage')

def ei10():
    for p in ('tweak/Sources/Shared/HeadGestures/SGHeadDetector.h',
              'tweak/Sources/Shared/HeadGestures/SGHeadDetector.m',
              'tweak/Sources/Shared/HeadGestures/HeadGestures.h',
              'tweak/Sources/Shared/HeadGestures/HeadGestures.x',
              'tweak/Sources/Shared/HeadGestures/HeadGesturesSettings.m',
              'tweak/Sources/Shared/HeadGestures/HeadGesturesTeach.m',
              'tweak/Sources/Shared/Gestures/GestureZones.m',
              'harness/head-gestures/detector_test.m'):
        exists(p)
    has('tweak/Sources/Shared/HeadGestures/HeadGestures.x', 'CMHeadphoneMotionManager',
        'SGHeadGestureAction', 'SGKeyHeadGestures', 'SGHeadDetector')
    has('tweak/Sources/Shared/Gestures/GestureZones.m', 'SGGestureZones', 'SGSetGestureZone',
        'SGKeyGestureZones')
    has('tweak/Sources/Redesigned/Player/PlayerGestures.x', 'SGGestureAttach')
    has('tweak/Sources/App/Pages.m', 'SGHeadGesturesSettingsPage', 'SGGesturesSettingsPage',
        'AirPods gestures')

def ei11():
    for p in ('tweak/Sources/Core/SGEnvironment.h', 'tweak/Sources/Core/SGEnvironment.m'):
        exists(p)
    has('tweak/Sources/Core/SGEnvironment.m', 'SGLiveContainerBundle', 'SGLiveActivityExtensionInPlugIns',
        'LC_GLOBAL_TWEAKS_FOLDER', '.liveactivity', 'com.apple.widgetkit-extension')
    has('tweak/Sources/App/Onboarding/EnvironmentWarning.m', 'SGLiveContainerBundle',
        'SGLiveActivityExtensionInPlugIns', 'SGLiveActivitySystemEnabled',
        'Running inside LiveContainer', 'This copy has no Live Activity',
        'Live Activities are off for Spotify', 'Made for Spotify 9.2.4', 'Eevee' + 'Spotify')
    has('tweak/Sources/Shared/LiveActivity/LiveActivity.h', 'SGLiveActivitySystemEnabled')
    has('tweak/Sources/Shared/LiveActivity/LiveActivity.x', 'SGLiveActivitySystemEnabled',
        'areActivitiesEnabled')
    has('tweak/Sources/Shared/LiveActivity/LiveActivityBridge.swift', 'areActivitiesEnabled')

def ls03():
    has('tweak/Sources/App/LookPages.m', 'SGKeyLyricsLargestLine', 'SGLyricsTranslationLanguageRow',
        'SGTranslateEverySongRow', 'Largest line')
    has('tweak/Sources/Shared/LookExtras/SGLookPrefs.h', 'SGKeyLyricsLargestLine')
    has('tweak/Sources/Shared/Lyrics/Lyrics.h', 'SGLyricsTranslationLanguageRow')
    has('tweak/Sources/Shared/Lyrics/LyricsSettings.m', 'SGLyricsTranslationLanguageRow',
        'SGKeyLyricsTranslationLanguage')
    has('tweak/Sources/Shared/LyricsTranslation/OnDeviceTranslation.swift',
        '@objc(SGOnDeviceTranslation)', 'static func translate', 'translateWithAppleIntelligence')
    has('tweak/Sources/Shared/LyricsTranslation/LyricsTranslation.h', '+ (void)translate:',
        'translateWithAppleIntelligence:')
    has('tweak/Sources/Shared/LyricsTranslation/LyricsTranslation.m', 'SGTranslateEverySongRow')
    has('tweak/Sources/Shared/LyricsTranslation/CloudTranslation.m',
        'SGLyricsTranslateWithCloud', 'SGLyricsTranslateWithPublic', 'Gemini',
        'kSecAttrService', 'api-key', 'kSecClass')
    has('tweak/Sources/Shared/LyricsTranslation/CloudTranslation.h', 'Cloud')

def ls04():
    has('tweak/Sources/Shared/Lyrics/Lyrics.h', 'SGKeyLyricsAlphabet', 'SGLyricsReading',
        'SGLyricsAlphabetShown')
    has('tweak/Sources/Shared/Lyrics/Romanise.m', 'SGLyricsReading', 'Latin-Hangul')
    has('tweak/Sources/App/LookPages.m', 'looks.alphabet', 'SGKeyLyricsAlphabet', 'Hangul')
    has('tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m', 'SGLyricsReading', 'SGKeyLyricsFurigana',
        'readsRightToLeft', 'alignsRight', 'looksJapanese')
    has('tweak/Sources/Shared/LookExtras/SGLookPrefs.h', 'SGKeyLyricsFurigana')
    exists('harness/lyrics/romanise_test.m')
    exists('harness/lyrics/test-romanise.sh')

def ls05():
    has('tweak/Sources/Shared/LyricsMeanings/Meanings.m', 'genius.com', 'SGLyricsMeaningsRow',
        'SGLyricsMeaningsFor', 'SGLyricsMeaningsShown')
    has('tweak/Sources/Shared/LyricsMeanings/Meanings.h', 'SGLyricsMeaningsRow')
    has('tweak/Sources/Redesigned/Lyrics/MeaningSheet.m', 'SGRShowMeanings')
    has('tweak/Sources/Redesigned/Lyrics/MeaningSheet.h', 'SGRShowMeanings')
    has('tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m', 'SGRShowMeanings', '_bubble',
        'markMeaning:', 'Meaning', 'Copy', 'Share')
    has('tweak/Sources/App/Pages.m', 'SGLookLyricsMeaningsPage')
    has('tweak/Sources/App/LookPages.m', 'SGLookLyricsMeaningsPage', 'Genius annotations',
        'Explanations from Genius after the lines', 'SGKeyLyricsMeanings')

def ls06():
    exists('tweak/Sources/Shared/LockScreenLyrics/LockScreenLyrics.h')
    has('tweak/Sources/Shared/LockScreenLyrics/LockScreenLyrics.x', 'SGKeyLockScreenLyrics',
        'SGKeyLockScreenLyricsSplit', 'SGKeyLockScreenLyricsGap', '%hook')
    has('tweak/Sources/Shared/Lyrics/Lyrics.h', 'SGLockScreenLyricsRow')
    has('tweak/Sources/App/LookPages.m', 'SGLookLockScreenLyricsPage', 'SGKeyLockScreenLyrics',
        'Split long lines', 'Gap between lines')
    has('tweak/Sources/App/Pages.m', 'SGLookLockScreenLyricsPage')
    has('tweak/Sources/App/ModSettings.x', 'SGLookLockScreenLyricsPage')

def ls08():
    has('tweak/Sources/Shared/LyricsSources/LocalLyrics.h', 'SGImportLRCText', 'SGImportLRC',
        'SGImportedLRCFor', 'SGImportedLRCLink', 'SGDeleteImportedLRC')
    has('tweak/Sources/Shared/LyricsSources/LocalLyrics.m', 'SGImportLRCText', 'SGImportLRC',
        'SGImportedLRCFor', 'SGImportedLRCLinkedTo', 'SGImportedLRCDidChangeNotification',
        'kLRCMaxBytes')
    has('tweak/Sources/Shared/LyricsSources/LocalLyricsPage.m', 'SGImportLRCText',
        'pasteLyricsLinkedTo', 'Paste Lyrics', 'SGImportLRC')
    has('tweak/Sources/Shared/LyricsSources/LyricsSources.m', 'SGImportedLRCKey')
    has('tweak/Sources/Shared/LocalFiles/LocalFiles.m', 'SGLocalFileLyricsKey')
    has('tweak/Sources/Shared/LocalFiles/LocalFilesPages.m', 'SGImportedLRCPage')
    exists('harness/phase17/paste_test.m')

def mi01():
    has('tweak/Sources/Settings/SGLook.m', 'SGLookSelectionMarkView', 'SGLookRestartBar',
        'SGLookRestartBarView')
    has('tweak/Sources/Settings/SGLook.h', 'SGLookSelectionMarkView', 'SGLookRestartBar')
    has('tweak/Sources/Settings/SGModPage.m', 'SGRestartNote', 'placeRestartBar', '_restartBar')
    has('tweak/Sources/App/Pages.m', 'Redesigned UI', 'SGKeyRedesign')
    has('tweak/Sources/App/LookPages.m', 'SGLookGlassPage', 'SGLookCheckmarksPage')
    lacks('tweak/Sources/Settings/SGLook.m', 'SGLookPreviewCard', 'SGLookHeroPreview')
    lacks('tweak/Sources/Settings/SGLook.h', 'SGLookPreviewCard', 'SGLookHeroPreview')
    lacks('tweak/Sources/App/LookPages.m', 'SGLookPreviewCard', 'SGLookHeroPreview')
    has('tweak/Sources/App/Onboarding/Tour.m', 'Redesigned', 'SGRedesignAvailable')

def mi03():
    for p in ('tweak/Sources/Settings/SGSearchIndex.h', 'tweak/Sources/Settings/SGSearchIndex.m',
              'tweak/Sources/App/SettingsSearch.h', 'tweak/Sources/App/SettingsSearch.m'):
        exists(p)
    has('tweak/Sources/App/ModSettings.x', 'search.all', 'settingsSearchPage',
        'modSettingsRootSections')
    has('tweak/Sources/App/SettingsSearch.m', 'SGSettingsSearchPage', 'SGSearchIndex')
    has('tweak/Sources/App/About/AboutSettings.m', 'SGAboutPage', 'about.licenses', 'about.welcome',
        'about.backup_reset', 'SGShowOnboarding', 'SGLookBackupPage')
    has('tweak/Sources/App/LookPages.m', 'SGLookGlassPage', 'SGLookBackupPage')
    has('tweak/Sources/App/ModSettings.x', 'modSettingsRootSections', 'SGSpotiumIdentity()')
    lacks('tweak/Sources/App/ModSettings.x', 'pageRow(@"Mod Info"', 'SGAboutPage()')
    lacks('tweak/Sources/Shared/Privacy/PrivacySettings.m', 'Spotium account')

def mi07():
    has('tweak/Sources/Redesigned/Navbar/TabPicker.m', 'iconGrid', 'pickerPresets',
        'SGRLookLinkPage', 'SGRTabPickerPageMake', 'Choose a Link', 'SGSpotifyURIRoute')
    has('tweak/Sources/Redesigned/Navbar/Navbar.h', 'SGRTabPickerPageMake')
    has('tweak/Sources/Redesigned/Navbar/NavbarSettings.m', 'SGRTabPickerPageMake')

def mi20():
    has('tweak/Sources/App/Onboarding/Tour.m', 'SGLookCard', 'Redesigned',
        'redesignAvailable', 'picked:', 'SGRedesignAvailable')
    has('tweak/Sources/App/Onboarding/Onboarding.x', 'SGShowOnboarding')
    has('tweak/Sources/App/Onboarding/Onboarding.h', 'SGShowOnboarding')
    has('tweak/Sources/App/About/AboutSettings.m', 'SGShowOnboarding', 'about.welcome')
    exists('tweak/Sources/App/Onboarding/EnvironmentWarning.m')

def mp01():
    files = ['SGDSPEngine.h', 'SGDSPEngine.m', 'SGDSPFilters.m', 'SGDSPDynamics.m',
             'SGDSPConvolver.m', 'SGDSPReverb.m', 'SGDSPBalance.m', 'SGDSPCrossfeed.m',
             'SGDSPLiveprog.m', 'AudioEffects.x', 'AudioEffectsApply.h', 'AudioEffectsPresets.m',
             'AudioEffectsOutputs.m']
    for name in files:
        exists('tweak/Sources/Shared/AudioEffects/' + name)
    has('tweak/Sources/Shared/AudioEffects/AudioEffectsPage.m', 'Graphic EQ', 'Bass boost',
        'Multiband compander', 'Convolver', 'Reverb', 'Balance', 'Output control', 'ViPER DDC',
        'Liveprog', 'Reset all effects', 'SGDSPResetAll', 'SGKeyDSP')
    has('tweak/Sources/Shared/AudioEffects/AudioEffects.h', 'SGKeyDSP', 'SGKeyDSPReverb',
        'SGKeyDSPEqualizer', 'SGKeyDSPCompander', 'SGKeyDSPConvolver')
    exists('harness/audio-effects/main.m')

def mp04():
    has('tweak/Sources/Shared/AudioEffects/AutoEq.m', 'jaakkopasanen/AutoEq', 'SGAutoEqParseIndex',
        'GraphicEQ', 'raw.githubusercontent.com', 'MIT License')
    has('tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.h', 'SGAutoEqParseIndex',
        'SGAutoEqGraphicEqURL')
    has('tweak/Sources/Shared/AudioEffects/AudioEffectsPresetsPage.m', 'SGDSPHeadphonesPage',
        'From AutoEq by Jaakko Pasanen', 'MIT License')
    has('tweak/Sources/Shared/AudioEffects/AudioEffectsPage.m', 'SGDSPHeadphonesPage',
        'Headphones', "AutoEq's correction for yours", 'Preset per output')
    exists('harness/audio-effects/main.m')

for fid, fn in [('CH-AC-06', ac06), ('CH-AS-05', as05), ('CH-EI-01', ei01), ('CH-EI-02', ei02),
                ('CH-EI-05', ei05), ('CH-EI-06', ei06), ('CH-EI-07', ei07), ('CH-EI-10', ei10),
                ('CH-EI-11', ei11), ('CH-LS-03', ls03), ('CH-LS-04', ls04), ('CH-LS-05', ls05),
                ('CH-LS-06', ls06), ('CH-LS-08', ls08), ('CH-MI-01', mi01), ('CH-MI-03', mi03),
                ('CH-MI-07', mi07), ('CH-MI-20', mi20), ('CH-MP-01', mp01), ('CH-MP-04', mp04)]:
    feature(fid, fn)

for f in failures:
    print('  - ' + f)
print(f'Phase 17 static checks: {checks} checks, {features} features, {len(failures)} failures')
raise SystemExit(1 if failures else 0)
PY
