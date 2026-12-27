#!/bin/sh
# Static navigation, settings and cleanup regression checks for the task's integration rules.
# Every check is recorded with a label so a failure names the rule that broke instead of only
# showing an assert line. Source checks compare whitespace-normalized text, so reflowing a line
# does not fail a rule that is about names and wiring. The coverage is the same as before.
set -e
REPO=$(cd "$(dirname "$0")/../.." && pwd)
cd "$REPO"
python3 - <<'PY'
import os
import re
import sys
import zipfile

checks = 0
failures = []


def check(ok, label):
    global checks
    checks += 1
    if not ok:
        failures.append(label)


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as handle:
            return handle.read()
    except OSError as error:
        failures.append("cannot read %s: %s" % (path, error))
        return ""


def flat(text):
    """Collapse all runs of whitespace, so a wrapped source line still matches its statement."""
    return re.sub(r"\s+", " ", text)


def has(text, needle, label=None):
    check(needle in text, label or ("missing %r" % needle))


def has_flat(text, needle, label=None):
    check(needle in flat(text), label or ("missing %r (whitespace-normalized)" % needle))


def lacks(text, needle, label=None, lower=False):
    haystack = text.lower() if lower else text
    target = needle.lower() if lower else needle
    check(target not in haystack, label or ("forbidden %r present" % needle))


mod = read("tweak/Sources/App/ModSettings.x")
about = read("tweak/Sources/App/About/AboutSettings.m")
appicon = read("tweak/Sources/App/About/AppIcon.m")
ads = read("tweak/Sources/Shared/AdBlock/AdBlockSettings.m")
adblock = read("tweak/Sources/Shared/AdBlock/AdBlock.m")
adnetwork = read("tweak/Sources/Shared/AdBlock/AdNetwork.x")
privacy = read("tweak/Sources/Shared/Privacy/Privacy.h")
clutter = read("tweak/Sources/Shared/Privacy/Clutter.m")
live = read("tweak/Sources/Shared/LiveActivity/LiveActivitySettings.m")
page = read("tweak/Sources/Settings/SGModPage.m")

has_flat(mod, 'pageRow(@"Premium, ads & privacy"', "Mod Settings Premium, ads & privacy row")
has_flat(mod, 'SGAdsSettingsPage()', "Mod Settings opens SGAdsSettingsPage")
lacks(mod, 'pageRow(@"Mod Info"', "Mod Settings must not keep the duplicate bottom Mod Info row")
lacks(mod, 'SGAboutPage()', "Mod Settings must not keep the duplicate About route")
has_flat(read("tweak/Sources/App/About/AboutSettings.m"), 'initWithTitle:@"Mod Info"', "About page title stays Mod Info")
lacks(read("tweak/Sources/Shared/Privacy/PrivacySettings.m"), '"Spotium account"', "Privacy must not keep the Spotium account row")
lacks(read("tweak/Sources/Settings/SGLook.m"), 'SGLookPreviewCard', "Settings look must not keep live preview cards")
lacks(read("tweak/Sources/App/LookPages.m"), 'SGLookPreviewCard', "Settings pages must not keep live preview cards")
has_flat(read("tweak/Sources/Core/SGVersion.h"), '@"Spotium v4"', "Spotium v4 identity helper")
has_flat(mod, 'pageRow(@"Web Player"', "Mod Settings Web Player row")
has_flat(mod, 'SGWebPlayerSettingsPage()', "Mod Settings opens SGWebPlayerSettingsPage")
has_flat(mod, 'pageRow(@"Local Files"', "Mod Settings Local Files row")
has_flat(mod, 'SGLocalFilesSettingsPage()', "Mod Settings opens SGLocalFilesSettingsPage")
has_flat(mod, 'SGWebPlayerSummary()', "Mod Settings Web Player summary")
has_flat(mod, 'topBanner = SGDevelopmentPreviewTopView(SGSpotiumBannerView())', "Mod Settings top banner wraps Spotium's banner (development warning is compile-gated)")
for forbidden in ('SGDonate', 'SGWatchForDonate', 'Join the Discord'):
    lacks(mod, forbidden, "Mod Settings must not contain %r" % forbidden)
check(not os.path.exists('tweak/Sources/App/Donate') and not os.path.exists('harness/donate'),
      "no Donate source or harness folder")
lacks(mod, 'SGPrivacySettingsPage', "Mod Settings must not reference SGPrivacySettingsPage")
lacks(mod, 'Privacy & clutter', "Mod Settings must not contain a 'Privacy & clutter' row")
has_flat(about, 'initWithTitle:@"Mod Info"', "About page title 'Mod Info'")
has_flat(about, 'SGAppIconRow()', "About page has the app icon row")
has(read("tweak/Sources/App/About/About.h"), "SGAppIconRow", "About.h declares SGAppIconRow")
for needle in ('setAlternateIconName', 'CFBundleAlternateIcons', 'SGAppIconCatalog'):
    has_flat(appicon, needle, "AppIcon.m uses %s" % needle)
has_flat(ads, 'initWithTitle:@"Premium, ads & privacy"', "AdBlock settings page title")
for text in ('Hide ads', 'Hide upsells', 'Hide the video carousel in Search', 'Hide social proof in Search',
             'Ad and upsell flags', 'Hide the player suggestions upsell', 'SGPrivacySection()', 'SGPrivacyCountersSection()'):
    has(ads, text, "AdBlock settings has %r" % text)
for needle in ('SGKeyHideAds', 'SGKeyHideUpsells', 'SGKeyHideSearchVideos'):
    has(adblock, needle, "AdBlock.m uses %s" % needle)
for forbidden in ('Spoof Premium', 'SGKeyFakePremium', 'SGPatchCustomize'):
    lacks(adblock, forbidden, "AdBlock.m must not contain %r" % forbidden)
lacks(ads, 'SGKeyFakePremium', "AdBlock settings must not keep the legacy fake-premium key")
for forbidden in ('Spoof Premium', 'SGKeySpoofPremium', 'Shared/Premium'):
    lacks(ads, forbidden, "AdBlock settings must not contain %r" % forbidden)
for forbidden in ('Spoof Premium', 'SGPremium', 'Shared/Premium', 'spotifyglass.premium'):
    lacks(adnetwork, forbidden, "AdNetwork.x must not contain %r" % forbidden)
has_flat(adnetwork, 'dataTaskWithRequest:(NSURLRequest *)request completionHandler:', "AdNetwork.x hooks completion-handler session requests")
for forbidden in ('isLogout', 'session/purge', 'token/revoke', 'auth/expire', 'signup/public', 'v1/customize'):
    lacks(adblock, forbidden, "AdBlock.m must not call %r" % forbidden)
for forbidden in ('SGKeyHideSearchVideos', 'SGPrivacySettingsPage'):
    lacks(privacy, forbidden, "Privacy.h must not contain %r" % forbidden)
lacks(clutter, 'SGKeyHideSearchVideos', "Clutter.m must not contain SGKeyHideSearchVideos")
has(clutter, 'SGKeyHideSocialProof', "Clutter.m uses SGKeyHideSocialProof")
for needle in ('topBanner', 'SGFitBanner'):
    has(page, needle, "SGModPage.m uses %s" % needle)
for needle in ('SGKeySleepTimerFade', 'SGSleepTimerFadeNames'):
    has(live, needle, "LiveActivitySettings.m uses %s" % needle)

plist = read("plist/liquid-glass.plist")
for key in ('<key>UIFileSharingEnabled</key>', '<key>LSSupportsOpeningDocumentsInPlace</key>', '<key>NSLocalNetworkUsageDescription</key>'):
    has(plist, key, "liquid-glass.plist has %s" % key)
has(plist, 'second-screen page', "plist describes the second-screen page")
lacks(plist, 'send requests', "plist must not say 'send requests'")
makefile = read("tweak/Makefile")
for framework in ('Network', 'PhotosUI'):
    has(makefile, framework, "tweak/Makefile links %s" % framework)
flags = read("tweak/Sources/Shared/Flags/Flags.x")
seed = read("tweak/Sources/Shared/Flags/SGLocalFilesSeed.m")
has(flags, 'SGSeedLocalFilesFlagOnce', "Flags.x calls local files flag seeding")
has(seed, 'ios-feature-localfiles.documents_enabled', "SGLocalFilesSeed.m targets local files documents flag")
has(seed, 'SGSetFlagOverride(SGLocalFilesFlagKey, @1)', "SGLocalFilesSeed.m enables local files documents flag")

onboarding = read("tweak/Sources/App/Onboarding/Onboarding.x")
has(onboarding, 'SGShowOnboarding()', "Onboarding.x shows the onboarding")
lacks(onboarding, 'SGDonate', "Onboarding.x must not contain SGDonate")
tour = read("tweak/Sources/App/Onboarding/Tour.m")
has(tour, 'Report a bug', "Tour has 'Report a bug'")
lacks(tour, 'Discord', "Tour must not contain Discord")
has(tour, '#define SG_DEVELOPMENT_PREVIEW 0', "Tour defaults preview flag safely off")
has(tour, 'SGIssueFormURL', "Tour bug report uses the structured issue form entry point")
check(re.search(r'link\(@"Report a bug", 32, SGIssueFormURL\)', tour) is not None,
      "Tour bug report opens the GitHub issue form in preview and the legacy Issues page in production")

localpages = read("tweak/Sources/Shared/LocalFiles/LocalFilesPages.m")
for needle in ('Open Your Files', 'SGYourFilesBrowserPage()', 'SGImportedLRCPage()'):
    has(localpages, needle, "Local Files pages have %r" % needle)
webpage = read("tweak/Sources/Shared/WebPlayer/WebPlayerSettingsPage.m")
for needle in ('SGWebPlayerApplyEnabled', 'Show QR code', 'Copy link'):
    has(webpage, needle, "Web Player settings have %r" % needle)
for needle in ('second screen', 'synchronized lyrics'):
    has(webpage, needle, "Web Player settings mention %r" % needle)
for forbidden in ('Guests', 'In the room', 'Up next', 'Requests', 'SGWebPlayerRequestsDidChangeNotification'):
    lacks(webpage, forbidden, "Web Player settings must not contain %r" % forbidden)

runtime = read("tweak/Sources/Shared/WebPlayer/WebPlayerRuntime.m")
for needle in ('SGPlayerStateObserver', 'SGKaraokeRequestLyrics', 'SGKaraokeLinesForTrack'):
    has(runtime, needle, "Web Player runtime uses %s" % needle)
for needle in ('controlHandler', 'artworkHandler', 'SGPlayerSkipToNext'):
    has(runtime, needle, "Web Player runtime uses %s" % needle)
for forbidden in ('SGPlayerPlayURI(next.uri)', 'requestDidFail:next', 'SGWebPlayerAudioStream', 'addRequestInput',
                  'touchGuest', 'canonicalURIForInput'):
    lacks(runtime, forbidden, "Web Player runtime must not contain %r" % forbidden)
model = read("tweak/Sources/Shared/WebPlayer/WebPlayerModel.m")
for required in ('lyricsJSONForLines', 'artworkTokenForURL', 'snapshotWithNow'):
    has(model, required, "Web Player model has %s" % required)
for forbidden in ('SGWebPlayerRequest', 'touchGuest', 'addRequestInput', 'SGWebPlayerAudioStream'):
    lacks(model, forbidden, "Web Player model must not contain %r" % forbidden)
http = read("tweak/Sources/Shared/WebPlayer/WebPlayerHTTP.m")
httpheader = read("tweak/Sources/Shared/WebPlayer/WebPlayerHTTP.h")
for route in ('"/state"', '"/artwork"', '"/control"'):
    has(http, route, "Web Player HTTP serves %s" % route)
for forbidden in ('"/audio"', '"/add"', 'audioHandler', 'addHandler'):
    lacks(http, forbidden, "Web Player HTTP must not contain %r" % forbidden)
    lacks(httpheader, forbidden, "Web Player HTTP header must not contain %r" % forbidden)
has(http, "media-src 'none'", "Web Player HTTP CSP blocks audio (media-src 'none')")
has(http, "img-src 'self' data:", "Web Player HTTP CSP allows self/data images")
pagehtml = read("tweak/Sources/Shared/WebPlayer/WebPlayerPage.html")
for required in ('id="lyricsTrack"', 'id="artwork"', 'id="progress"', 'id="nowTitle"', 'id="nowArtist"',
                 'fetch("/state"', 'fetch("/control"', '/artwork?v=', 'analyzeArtwork', 'word'):
    has(pagehtml, required, "Web Player page has %r" % required)
for forbidden in ('/audio', '/add', 'AudioContext', 'Web Jam', 'requestForm', 'listenBtn', 'https://i.scdn.co', 'https://'):
    lacks(pagehtml, forbidden, "Web Player page must not contain %r" % forbidden, lower=True)
hooks = read("tweak/Sources/Shared/WebPlayer/WebPlayerRuntimeHook.x")
has(hooks, 'SGWebPlayerStartIfEnabled()', "Web Player hooks start the server")
lacks(hooks, 'AudioOutputUnitStart', "Web Player hooks must not use AudioOutputUnitStart")
for removed in ('tweak/Sources/Shared/WebPlayer/WebPlayerAudioStream.h', 'tweak/Sources/Shared/WebPlayer/WebPlayerAudioStream.m',
                'tweak/Sources/Shared/WebPlayer/WebPlayerAudioHooks.x'):
    check(not os.path.exists(removed), "removed Web Player audio file is absent: %s" % removed)

karaoke = read("tweak/Sources/Shared/Lyrics/KaraokeSource.x")
lacks(karaoke, 'if (!SGRedesignedUI()', "lyrics hooks must start for Web Player (no redesign-only gate)")
check('Always on' in karaoke, "lyrics hooks must start for Web Player (Always on)")
localcore = read("tweak/Sources/Shared/LocalFiles/LocalFiles.m")
has(localcore, 'SGPlayerPlayURI', "Local Files plays through SGPlayerPlayURI")
lacks(localcore, 'AVAudioFile', "Local Files must not use AVAudioFile")
lacks(localcore, 'SGLocalFileForURI', "Local Files must not define SGLocalFileForURI")
lacks(localcore, 'LocalLyrics.h', "Local Files must not import LocalLyrics.h")
has(read("tweak/Sources/Shared/LyricsSources/LocalLyrics.m"), 'SGLocalFileEditsDidChangeNotification',
    "LocalLyrics.m posts SGLocalFileEditsDidChangeNotification")
control = read("tweak/Sources/Shared/Player/PlayerControl.m")
for forbidden in ('SGPlayerQueueTrackURI', 'trackWithURI'):
    lacks(control, forbidden, "PlayerControl.m must not contain %r" % forbidden)
for command in ('SGPlayerTogglePlayPause', 'SGPlayerSkipToNext', 'SGPlayerSkipToPrevious', 'SGPlayerSeekTo',
                'SGPlayerSetShuffle', 'SGPlayerSetRepeatMode'):
    has(control, command, "PlayerControl.m has %s" % command)

check(not os.path.exists('.github/FUNDING.yml'), ".github/FUNDING.yml is absent")
for root, _, files in os.walk('.github'):
    for name in files:
        path = os.path.join(root, name)
        text = open(path, encoding='utf-8', errors='ignore').read().lower()
        for forbidden in ('discord', 'ko-fi', 'ko_fi', 'kofi', 'patreon', 'donate', 'liberapay', 'open_collective', 'buy me a coffee'):
            lacks(text, forbidden, "%s must not contain %r" % (path, forbidden))

# No Chroma promotional strings or Plus-gated user-facing entries remain in the tweak sources.
for root, _, files in os.walk("tweak/Sources"):
    for name in files:
        if not name.endswith((".m", ".x", ".h", ".swift")):
            continue
        path = os.path.join(root, name)
        text = open(path, encoding="utf-8", errors="ignore").read()
        for forbidden in ('@"Join the Discord"', '@"Support Chroma"', '@"Chroma Plus"', '@"Chroma Hub"', '@"Sign In"'):
            lacks(text, forbidden, "%s must not contain %r" % (path, forbidden))
        for forbidden in ('discord', 'ko-fi', 'ko_fi', 'kofi', 'donate', 'support spotium', 'buy me a coffee', 'patreon',
                          'liberapay', 'open_collective', 'sgdiscordurl', 'sgdiscordcolor', 'sgdonaterow', 'sgwatchfordonate'):
            lacks(text, forbidden, "%s must not contain %r" % (path, forbidden), lower=True)

readme = read("README.md")
for forbidden in ('discord', 'ko-fi', 'ko_fi', 'donate', 'patreon'):
    lacks(readme, forbidden, "README.md must not contain %r" % forbidden, lower=True)

# Harness build scripts must resolve the repository relatively (no absolute /Users/ paths),
# and each repaired harness must keep the single thing that made it fail before Phase 9.
for root, _, files in os.walk("harness"):
    for name in files:
        if name not in ("build.sh", "build-sim.sh"):
            continue
        path = os.path.join(root, name)
        lacks(read(path), "/Users/", "%s must not contain an absolute /Users/ path" % path)
morph_build = read("harness/morph/build.sh")
has(morph_build, 'SRC=${SRC:-', "morph harness resolves tweak/Sources relative to the repository")
has_flat(morph_build, 'PlayerMorph.x', "morph harness compiles PlayerMorph.x")
player_build = read("harness/player/build.sh")
has(player_build, 'NaturalLanguage', "player harness links NaturalLanguage (NLLanguageRecognizer)")
player_stubs = read("harness/player/stubs.m")
for symbol in ('SGOnDeviceTranslation', 'SGLyricsMeaningsFor', 'SGLyricsRomanised', 'SGLyricsTranslationTarget',
               'SGLyricsTranslateWithCloud', 'SGLyricsTranslateWithPublic', 'SGLyricsSongName', 'SGKaraokeDelayMs',
               'SGImportedLRCDidChangeNotification', 'SGRPlayerShowLandscape', 'SGRPlayerLyricsOrientationChanged',
               'SGRShowMeanings', 'SGTopController'):
    has(player_stubs, symbol, "player harness stubs.m defines %s" % symbol)
update_build = read("harness/update/build.sh")
has(update_build, 'Usage.m', "update harness compiles the real About/Usage.m")
has(read("harness/update/main.m"), 'SGLyricsOrder', "update harness stubs SGLyricsOrder for Usage.m")
check(os.path.exists("harness/icons/test.sh"), "icons harness test exists")

if failures:
    for failure in failures:
        print("FAIL:", failure, file=sys.stderr)
    print("Regression checks: %d checks, %d failures" % (checks, len(failures)), file=sys.stderr)
    raise SystemExit(1)
print("Regression checks: %d checks, 0 failures" % checks)
PY
