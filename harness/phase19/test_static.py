#!/usr/bin/env python3
"""Static checks for the Phase 19 development warning, temporary repository configuration,
development IPA pipeline and update-check parser boundary."""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
FAIL = []
CHECKS = 0


def read(rel):
    return (ROOT / rel).read_text(encoding="utf-8")


def check(ok, what):
    global CHECKS
    CHECKS += 1
    if not ok:
        FAIL.append(what)


makefile = read("tweak/Makefile")
check("SG_DEVELOPMENT_PREVIEW ?= 0" in makefile, "tweak/Makefile defaults SG_DEVELOPMENT_PREVIEW to 0")
check("-DSG_DEVELOPMENT_PREVIEW=$(SG_DEVELOPMENT_PREVIEW)" in makefile, "tweak/Makefile passes the preview flag to clang")
check("-DSG_UPDATE_CHANNEL=\\\"$(SG_UPDATE_CHANNEL)\\\"" in makefile, "update channel flag remains present")
check("-DSG_ENABLE_TESTING_RESOURCES=$(SG_ENABLE_TESTING_RESOURCES)" in makefile, "testing resource flag remains present")

banner = read("tweak/Sources/App/Banner/DevelopmentBanner.m")
check("SG_DEVELOPMENT_PREVIEW" in banner, "banner is compile-gated")
check('SGLocalizedFormat(@"devpreview.warning", SGSpotiumVersionDisplay())' in banner, "banner uses the Spotium v4 display identity, not a duplicate literal")
check("SGDevelopmentPreviewWarning" in banner and "SGDevelopmentPreviewEnabled" not in banner, "banner exports only the warning used by the UI")
check("colorWithRed:1.0 green:0.78 blue:0.12 alpha:1.0" in banner, "banner uses amber/yellow fill")
check("colorWithWhite:0.06 alpha:1.0" in banner, "banner uses dark readable foreground on amber")
check("UIAccessibilityTraitStaticText" in banner, "banner is an accessibility static-text element")
check("addTarget" not in banner and "UIButton" not in banner, "banner has no dismiss button or tap control")
check("colorWithRed:0.0 green:0.6" not in banner and "systemGreenColor" not in banner, "banner has no green success styling")
check("#if SG_DEVELOPMENT_PREVIEW" in banner and "return existing;" in banner, "official build path returns existing banner unchanged")
check("lineBreakMode = NSLineBreakByWordWrapping" in banner and "numberOfLines = 0" in banner, "warning wraps for accessibility text sizes")
check("width - 32" in banner and "sizeThatFits" in banner, "banner lays out responsively")
check("UIFontMetrics" in banner and "adjustsFontForContentSizeCategory = YES" in banner, "banner fonts scale with Dynamic Type")
check("_title.numberOfLines = 0" in banner, "banner title can wrap for long translations and large text")
check("kTopInset + warningHeight + kCardGap + bannerSize.height" in banner, "header height includes the top inset and gap")
check("_banner.frame = CGRectMake(0, kTopInset + warningHeight + kCardGap" in banner, "banner is placed below the warning card without overlap")

mod = read("tweak/Sources/App/ModSettings.x")
check('#import "App/Banner/DevelopmentBanner.h"' in mod, "ModSettings imports development banner")
check("page.topBanner = SGDevelopmentPreviewTopView(SGSpotiumBannerView());" in mod, "Mod Settings top banner is wrapped")
check("page.topBanner" in mod and "SGModPage" in mod, "banner remains in existing Mod Settings page architecture")
check("NSUserDefaults" not in banner and "dismiss" not in banner.lower().replace("dismiss button", ""), "banner has no persisted dismiss state")

loc = read("tweak/Sources/Shared/Localization/SGLocalization.m")
exact = "%@. You can use this build daily, but bugs and incomplete features are expected. Please report any issues you encounter."
check(exact in loc, "English public-alpha warning text is exact and takes the display identity")
for code in ("zh-Hans", "nl", "fr", "de", "it", "ko", "pt-BR", "es", "vi"):
    check(f'@"{code}"' in loc, f"localization table keeps language {code}")
for key in ("devpreview.title", "devpreview.warning", "devpreview.designation", "devpreview.about_row", "devpreview.about_value"):
    check(f'@"{key}"' in loc, f"localization key present: {key}")
check("%@ — Development Preview (Alpha)" in loc, "development designation takes the display identity and alpha status")
check('@"en": @"Alpha — use daily; report bugs"' in loc, "preview About row shows daily use and bug reporting")

about = read("tweak/Sources/App/About/AboutSettings.m")
check("SGDevelopmentPreviewTopView" not in about and "SGDevelopmentPreviewEnabled" not in about, "About page uses compile gate, not runtime toggle")
check("#if SG_DEVELOPMENT_PREVIEW" in about, "About page development row is compile-gated")
check('SGLocalized(@"devpreview.about_value")' in about, "About page shows the short development-preview warning value")
check('SGLinkRow(SGLocalized(@"about.report_issue"), @"GitHub Issues", SGIssueFormURL)' in about,
      "About page points users to the structured GitHub issue form")
check('SGLinkRow(SGLocalized(@"about.email_support"), @"codeboy2012@spotium.dpdns.org", @"mailto:codeboy2012@spotium.dpdns.org")' in about,
      "About page keeps the email reporting channel as a fallback")
check('@"about.report_issue"' in loc and '@"about.email_support"' in loc, "GitHub and email reporting rows are localized")
check('SGLocalized(@"about.version")' in about and 'SGSpotiumVersionDisplay()' in about, "About version row shows the Spotium v4 identity")
version_h = read("tweak/Sources/Core/SGVersion.h")
check('@"Spotium v4"' in version_h and 'Development Build %ld' in version_h and '#if SG_DEVELOPMENT_PREVIEW' in version_h,
      "Spotium v4 identity and build number come from compile-time preview metadata")
check("#define SG_DEVELOPMENT_PREVIEW_BUILD 159" in version_h and "? SG_DEVELOPMENT_PREVIEW_BUILD : 159" in version_h,
      "SGVersion.h fallback development build number is 159")
check("#define SG_DEVELOPMENT_PREVIEW_BUILD 159" in read("tweak/Sources/App/About/UpdateParser.m"),
      "UpdateParser.m fallback development build number is 159")
check("SG_DEVELOPMENT_PREVIEW_BUILD ?= 159" in makefile,
      "tweak/Makefile default development build number is 159")
check((ROOT / "version.txt").read_text(encoding="utf-8").strip() == "4.0.0", "internal version is 4.0.0")

channel_h = read("tweak/Sources/App/About/UpdateChannel.h")
channel_m = read("tweak/Sources/App/About/UpdateChannel.m")
update_m = read("tweak/Sources/App/About/Update.m")
parser_m = read("tweak/Sources/App/About/UpdateParser.m")
check('https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20' in channel_h, "development update endpoint targets codeboy2012/spotium")
check('https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20' in channel_h, "default production endpoint is retained separately")
check("#if SG_DEVELOPMENT_PREVIEW" in channel_m, "preview endpoint selection is compile-gated")
check("SG_UPDATE_DEVELOPMENT_PREVIEW_URL" in channel_m, "channel returns temporary repository endpoint only for preview")
check("return [SGUpdateChannelCompiled() isEqualToString:SGUpdateChannelProduction];" in channel_m, "testing/unknown channels still fail closed")
check("SGUpdateChannelIsDevelopmentPreview" in channel_m, "preview state is inspectable for tests")
check("SG_UPDATE_CHANNEL_PRODUCTION_URL" in channel_h and "SG_UPDATE_CHANNEL_PRODUCTION_URL" not in update_m, "UpdateChannel.h is the single production endpoint owner")
check("SG_UPDATE_DEVELOPMENT_PREVIEW_URL" in channel_h and "SG_UPDATE_DEVELOPMENT_PREVIEW_URL" not in update_m, "Update.m gets the preview endpoint from UpdateChannel")
check('#import "UpdateParser.h"' in update_m, "Update.m uses the host-testable parser")
check("SGUpdateHandleResponse(status, data, &failure)" in update_m, "Update.m parses releases through the policy-aware shared response handler")
check("SGUpdateFailureMessage(status)" in update_m, "rate-limit and error handling use the host-testable helper")
check('status == 403 || status == 429 ? @"asked too often" : @"check failed"' in parser_m, "rate-limit handling remains explicit in the parser")
check("SGUpdateChannelAllowsUpdateChecks()" in update_m, "update checks still respect channel gate")
check('SGUpdateCacheKey(@"releases")' in update_m and 'SGUpdateCacheKey(@"checked")' in update_m, "update cache reads and writes the channel-scoped keys")
check('@"spotifyglass.update.releases"' not in update_m and 'kReleases' not in update_m, "preview Update.m never reads the legacy production release cache")
check('@"no stable releases"' in update_m, "empty/prerelease-only repository is reported honestly")
check("SGUpdateHasChecked" in update_m, "checked state distinguishes no releases from never checked")

parser_h = read("tweak/Sources/App/About/UpdateParser.h")
check("SGUpdateTagIsStable" in parser_h and "SGUpdateVersionIsNewer" in parser_h, "parser exports tag and version rules")
check("draft" in parser_m and "prerelease" in parser_m, "parser filters draft and prerelease releases")
check("SGUpdateTagIsStable(tag)" in parser_m, "parser rejects prerelease tags even if GitHub flag is false")
check("hasSuffix:@\".ipa\"" in parser_m, "parser never selects a proprietary IPA as update asset")
check("https://" in parser_m, "parser validates https URLs")
check("download" in parser_m, "parser extracts optional asset download URL")
check("SGUpdateParseChanges" in parser_m, "parser extracts changelog sections")

page = read("tweak/Sources/App/About/UpdatePage.m")
notice = read("tweak/Sources/App/About/UpdateNotice.m")
check("newest.downloadURL.length ? newest.downloadURL : newest.url" in page, "Updates page prefers asset download URL and falls back to release page")
check("release.downloadURL.length ? release.downloadURL : release.url" in notice, "update notice prefers asset download URL and falls back")
check("SGUpdateHasChecked" in page, "Updates page distinguishes empty stable feed")

style = read("tweak/Sources/Settings/SGPageStyle.m")
signing = read("tweak/Sources/App/About/Signing.m")
lrc = read("tweak/Sources/Shared/LyricsSources/LrcLib.m")
pixie = read("tweak/Sources/Shared/Pixie/PixieSettings.m")
check('@\"https://github.com/codeboy2012/spotium\"' in style, "development build GitHub link points to temporary repository")
check("#if SG_DEVELOPMENT_PREVIEW" in style and 'codeboy2012/PwEevee' in style, "default repository link remains compile-gated")
check("#if SG_DEVELOPMENT_PREVIEW" in signing, "signing help link is compile-gated")
check("codeboy2012/PwEevee" not in lrc and "spotium.dpdns.org" in lrc, "LRCLIB User-Agent no longer carries PwEevee branding")
check("codeboy2012/PwEevee" not in pixie, "Pixie build link no longer carries PwEevee branding")

pipeline = read("scripts/pipeline.sh")
check("--development-preview" in pipeline, "pipeline accepts explicit development-preview flag")
check('DEV_PREVIEW=0' in pipeline, "pipeline default is not development preview")
check('DEV_BUILD="${SG_DEV_BUILD:-${SG_DEVELOPMENT_PREVIEW_BUILD:-159}}"' in pipeline,
      "pipeline development build number defaults to 159")
check("disagree; refusing to choose one" in pipeline, "pipeline refuses disagreeing build-number variables")
meta_at = pipeline.index('data["SpotiumDevelopmentPreview"] = True')
check('if [ "$DEV_PREVIEW" = 1 ]; then' in pipeline[:meta_at],
      "development preview metadata is written only inside the preview-only block")
check('SG_DEVELOPMENT_PREVIEW="$DEV_PREVIEW"' in pipeline, "pipeline passes preview flag to Theos build")
check("Spotium-$MOD_VERSION-dev." in pipeline and "-unstable.ipa" in pipeline, "development IPA naming includes dev build and unstable marker")
check("verify-foundation.py" in pipeline, "foundation verifier remains invoked for official builds")
check("source-foundation gate skipped for this unstable artifact only" in pipeline, "dev mode skips only the source foundation gate, with disclosure")
check("if [ \"$DEV_PREVIEW\" = 1 ]; then" in pipeline, "foundation skip is gated on dev flag")
check("verify-ipa.py" in pipeline, "IPA verifier remains mandatory")
check("--require-pixie" in pipeline and "refusing --development-preview with --no-pixie" in pipeline, "development preview requires Pixie")
check("check-publishable.sh" in pipeline, "publishable input check remains mandatory")
check("SpotiumDevelopmentPreview" in pipeline and "SpotiumBuildDesignation" in pipeline, "development IPA writes build metadata keys")
check("Development Preview (Alpha)" in pipeline, "development IPA build designation includes public-alpha label")
check("VERIFY_STATUS" in pipeline and 'exit "$VERIFY_STATUS"' in pipeline, "IPA verifier failure stops publishing")

per_song = read("tweak/Sources/Shared/AudioEffects/PerSongAudio.x")
per_song_m = read("tweak/Sources/Shared/AudioEffects/PerSongAudio.m")
check("SGPlayerStateObserver" in per_song, "per-song watcher observes player track changes")
check("UIApplicationDidEnterBackgroundNotification" in per_song and "UIApplicationWillTerminateNotification" in per_song, "per-song memory captures on background and termination")
check("SGPerSongAudioStore" in per_song and "SGSetPlayerSpeed" in per_song and "SGSetPlayerPitch" in per_song, "per-song watcher saves and restores speed and pitch")
check("SGDSPSetReverbRestore(on, amount)" in per_song and "SGDSPSetReverbAmount" not in per_song, "per-song watcher restores reverb without the master-enabling setter")
check("SGPerSongAudioMaxEntries" in per_song_m and "clamp(isfinite(speed) ? speed : 1.0, 0.5, 2.0)" in per_song_m, "per-song store caps entries and values")
check("SGPerSongAudioEnabled" in read("tweak/Sources/Shared/AudioEffects/AudioEffectsPage.m") and "Remember per song" in read("tweak/Sources/Shared/AudioEffects/AudioEffectsPage.m"), "Audio effects page exposes the per-song memory switch")

readme = read("README.md")
check("Temporary public repository for Spotium v4 development and internal testing. This repository exists to preview the project and test GitHub-dependent functionality such as update checks. It is not an official release, supported update channel, or stable distribution. This repository is temporary and is expected to be taken down when Spotium v4 is officially released." in readme,
      "README carries the exact Phase 20 temporary-repository notice")
check("This repository is temporary and is expected to be taken down when Spotium v4 is officially released." in readme,
      "README explains temporary lifetime")
check("development previews, not official releases" in readme, "README calls distributed builds development previews")
check("https://spotium.dpdns.org/" in readme, "README keeps existing website URL")

if FAIL:
    print("phase19 static: %d/%d checks failed" % (len(FAIL), CHECKS))
    for item in FAIL:
        print("FAIL:", item)
    sys.exit(1)
print("phase19 static: %d/%d checks passed" % (CHECKS, CHECKS))
