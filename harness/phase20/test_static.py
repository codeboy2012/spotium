#!/usr/bin/env python3
"""Phase 20 static checks: isolated preview/production update policy, per-song reverb room memory,
reconstructable-requirement dispositions, build metadata and repository notices."""
import json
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


channel_h = read("tweak/Sources/App/About/UpdateChannel.h")
channel_m = read("tweak/Sources/App/About/UpdateChannel.m")
parser_h = read("tweak/Sources/App/About/UpdateParser.h")
parser_m = read("tweak/Sources/App/About/UpdateParser.m")
update_m = read("tweak/Sources/App/About/Update.m")
notice_m = read("tweak/Sources/App/About/UpdateNotice.m")
page_m = read("tweak/Sources/App/About/UpdatePage.m")
look_m = read("tweak/Sources/App/LookPages.m")
about_h = read("tweak/Sources/App/About/About.h")
makefile = read("tweak/Makefile")
pipeline = read("scripts/pipeline.sh")

# --- Update channel isolation ---------------------------------------------------------------
check('SG_UPDATE_CHANNEL_PRODUCTION_URL @"https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20"' in channel_h,
      "production endpoint is unchanged and owned by UpdateChannel.h")
check('SG_UPDATE_DEVELOPMENT_PREVIEW_URL @"https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20"' in channel_h,
      "preview endpoint targets only codeboy2012/spotium")
check('SGUpdateChannelDevelopmentPreview = @"development-preview"' in channel_m, "development-preview policy constant exists")
check("SGUpdateChannelPolicy" not in channel_m and "SGUpdateChannelPolicy" not in channel_h and
      "#if SG_DEVELOPMENT_PREVIEW" in parser_m and "SGUpdatePolicyForBuild" in parser_m,
      "build policy selection is compile-gated with one owner in UpdateParser.m")
check("return [SGUpdateChannelCompiled() isEqualToString:SGUpdateChannelProduction];" in channel_m,
      "testing/unknown channels still fail closed")
check("SG_UPDATE_DEVELOPMENT_PREVIEW_URL" in channel_m and "SG_UPDATE_DEVELOPMENT_PREVIEW_URL" not in update_m,
      "preview endpoint is selected only in UpdateChannel.m")
check('@"https://github.com/codeboy2012/spotium' not in update_m and '@"https://api.github.com/repos/codeboy2012/spotium' not in update_m,
      "Update.m contains no hardcoded repository endpoint")
check("SG_UPDATE_CHANNEL_PRODUCTION_URL" not in update_m, "Update.m contains no hardcoded production endpoint")
check("SGUpdateChannelUpdateURL()" in update_m and "SGUpdateChannelAllowsUpdateChecks()" in update_m,
      "Update.m still respects the channel gate and endpoint owner")

# --- Parser policy separation ---------------------------------------------------------------
check("SGUpdatePolicyProduction" in parser_h and "SGUpdatePolicyDevelopmentPreview" in parser_h,
      "explicit production and development-preview policy names are exported")
check('#if SG_DEVELOPMENT_PREVIEW' in parser_m, "preview parser code is compiled only into preview builds")
check('"https://github.com/codeboy2012/spotium/"' in parser_m, "preview repository validation is in the preview-only block")
check("preview_policy_not_compiled" in parser_m, "production builds fail closed for the preview policy")
check('if ([policy isEqualToString:SGUpdatePolicyProduction])' in parser_m,
      "production policy remains a separate parser branch")
check('@"prerelease_release"' in parser_m and '@"draft_release"' in parser_m and
      'if (!booleanNumber(release[@"draft"], &draft) || !booleanNumber(release[@"prerelease"], &prerelease))' in parser_m and
      'if (draft)' in parser_m and 'if (prerelease)' in parser_m,
      "production parser rejects drafts and prereleases with type-safe boolean flags")
check("hasSuffix:@\".ipa\"" in parser_m, "production parser still never offers a proprietary IPA asset")
check("SGUpdatePreviewMarker = @\"Spotium development preview (unstable)\"" in parser_m,
      "preview release requires an explicit visible marker")
check('@"not_prerelease_stable_release"' in parser_m, "preview stable releases are rejected by policy")
check('@"not_marked_development_preview"' in parser_m, "unmarked preview prereleases are rejected")
check('@"missing_draft_flag"' in parser_m and 'else if ([draft boolValue]) reason = @"draft_release"' in parser_m,
      "preview drafts and missing draft flags are rejected")
check('@"missing_version_metadata"' in parser_m and '@"invalid_version_metadata"' in parser_m,
      "preview missing/invalid version metadata is rejected")
check('@"invalid_repository"' in parser_m and "apiRepositoryURL" in parser_m,
      "preview rejects invalid repository owner/repository URLs")
check('@"not_marked_development_preview"' in parser_m and "options:NSCaseInsensitiveSearch" in parser_m,
      "preview marker check is explicit")
check('@"missing_ipa_asset"' in parser_m and '[(NSArray *)assets count] != 1) reason = @"unexpected_asset"' in parser_m,
      "preview requires exactly one IPA asset")
check('@"incorrect_asset_name"' in parser_m and 'SGUpdatePreviewExpectedAssetName' in parser_m,
      "preview validates expected IPA asset name")
check('@"asset_not_uploaded"' in parser_m and 'isEqualToString:@"uploaded"' in parser_m,
      "preview validates asset upload state")
check('@"invalid_asset_size"' in parser_m and "SGUpdatePreviewMaxIPABytes" in parser_m and "floor(size) != size" in parser_m,
      "preview validates and bounds asset size")
check('@"invalid_asset_type"' in parser_m and 'application/octet-stream' in parser_m and 'application/x-ios-app' in parser_m,
      "preview validates asset content type")
check('@"invalid_asset_digest"' in parser_m and "sha256:" in parser_m and "hex.length != 64" in parser_m,
      "preview validates sha256 asset digest")
check('@"non_github_download_url"' in parser_m and 'isEqualToString:expectedURL' in parser_m,
      "preview validates exact GitHub download URL and rejects non-GitHub hosts")
check('@"invalid_asset_url"' in parser_m and 'hasPrefix:@"https://github.com/"' in parser_m,
      "preview rejects wrong-path GitHub download URLs")
check('@"isDevelopmentPreview": @YES' in parser_m and '@"channel": SGUpdatePolicyDevelopmentPreview' in parser_m,
      "preview entries are explicitly marked as preview")
check('(development preview — alpha)' in parser_m, "preview display label identifies public alpha")
check('status == 403 || status == 429 ? @"asked too often" : @"check failed"' in parser_m,
      "403/429 and 404/transport failures keep explicit user-facing messages")
check("SGUpdateResponseReleases" in parser_m and "status != 200" in parser_m,
      "non-200 responses never parse release data")
check('@"spotifyglass.update.preview."' in parser_m and '@"spotifyglass.update."' in parser_m,
      "preview and production cache namespaces stay distinct")
check('if (!markedPreview) return NO;' in parser_m and 'if (!markedPreview && SGUpdateTagIsStable(version))' in parser_m or
      'return !markedPreview && SGUpdateTagIsStable(version);' in parser_m,
      "cache entries are validated against the channel policy")
check("SGUpdateCacheEntryBelongsToPolicy" in update_m, "Update.m uses channel-aware cached entry validation")
check('SGUpdateCacheKey(@"releases")' in update_m and 'SGUpdateCacheKey(@"checked")' in update_m,
      "Update.m reads and writes scoped cache keys")
check('@\"spotifyglass.update.releases\"' not in update_m and 'kReleases' not in update_m,
      "Update.m never accesses the legacy production key directly")
check("dispatch_async(dispatch_get_main_queue(), ^{\\" not in update_m, "Update.m has no stray escape in its async block")
check("SGUpdateHandleResponse(status, data, &failure)" in update_m, "Update.m uses the host-testable response handler")
check("SGUpdateFailureMessage(status)" in update_m, "Update.m conflict/error path keeps the failure helper")
check("previewPolicy()" in update_m and "SGUpdatePreviewVersionIsNewer(version, SGUpdateCurrentPreviewVersion())" in update_m,
      "preview version comparisons are isolated from stable comparison")
check("SGUpdatePreviewDownloadURLIsValid" in parser_m and "SGUpdateCacheEntryBelongsToPolicy" in parser_h,
      "preview cached downloads are re-validated")
check("SGUpdateReleaseLabel" in update_m or "SGUpdateDisplayVersion" in update_m, "Update.m labels preview updates")
check('@"no stable releases"' in update_m and
      'return previewPolicy() ? @"no development previews" : @"no stable releases";' in update_m and
      update_m.count("#if SG_DEVELOPMENT_PREVIEW") >= 3,
      "empty channel state is reported honestly; preview-only empty text is compile-gated")
check('previewPolicy() ? @"no development previews" : @"no stable releases"' in update_m, "preview empty state is distinct")
check("SGSpotiumVersionDisplay()" in page_m and "development preview — alpha" in page_m and
      page_m.count("#if SG_DEVELOPMENT_PREVIEW") >= 2 and "@(SG_VERSION)" not in page_m,
      "Updates page identifies the Spotium v4 preview build and public-alpha previews in preview-gated code")
check("SGUpdateReleaseLabel(newest.version, newest.developmentPreview)" in page_m and "SGUpdateReleaseLabel(release.version, release.developmentPreview)" in page_m,
      "Updates page labels every preview release")
check("SGUpdateReleaseLabel(version, release.developmentPreview)" in notice_m, "update notice labels preview releases")
check("Development preview (alpha) from the temporary testing repository" in notice_m and
      "You can use it daily, but bugs and incomplete features are expected. Please report reproducible issues on GitHub Issues (Mod Info > Report an issue) or by email to codeboy2012@spotium.dpdns.org." in notice_m and
      "#if SG_DEVELOPMENT_PREVIEW" in notice_m,
      "update notice states public-alpha daily use and issue reporting in preview-gated code")
check("SGUpdateCacheKey(@\"told\")" in notice_m and "spotifyglass.update.told" not in notice_m,
      "update notice dedupe state is channel-scoped")
check("SGUpdateReleaseLabel(release.version, release.developmentPreview)" in look_m and
      "Development previews (alpha) from the temporary testing repository" in look_m and
      "#if SG_DEVELOPMENT_PREVIEW" in look_m,
      "redesigned Updates page labels public-alpha previews and gates preview copy")
check("developmentPreview" in about_h, "SGUpdateRelease exposes the preview flag")
check('newest.downloadURL.length ? newest.downloadURL : newest.url' in page_m, "Updates page keeps asset preference/fallback")
check('release.downloadURL.length ? release.downloadURL : release.url' in notice_m, "update notice keeps asset preference/fallback")
check("SGUpdateTagIsStable" in parser_m and "SGUpdatePreviewVersionStringIsValid" not in update_m,
      "stable/preview validation stays in the parser, not duplicated in Update.m")

# --- Per-song audio ------------------------------------------------------------------------
per_song_h = read("tweak/Sources/Shared/AudioEffects/PerSongAudio.h")
per_song_m = read("tweak/Sources/Shared/AudioEffects/PerSongAudio.m")
per_song_x = read("tweak/Sources/Shared/AudioEffects/PerSongAudio.x")
fx_h = read("tweak/Sources/Shared/AudioEffects/AudioEffects.h")
fx_m = read("tweak/Sources/Shared/AudioEffects/AudioEffectsSettings.m")
fx_page = read("tweak/Sources/Shared/AudioEffects/AudioEffectsPage.m")
check("reverbPreset" in per_song_h and "SGPerSongAudioMaxReverbPreset 8" in per_song_h,
      "per-song snapshot documents the optional reverb room parameter")
check("SGPerSongAudioStore(NSString *uri, double speed, float pitch, BOOL reverbOn, double reverbAmount, NSInteger reverbPreset)" in per_song_h,
      "store accepts the room preset")
check('@"reverbPreset": @(MAX(0, MIN(SGPerSongAudioMaxReverbPreset, (long)reverbPreset)))' in per_song_m,
      "room preset clamped on write")
check("lround(clamp(number, 0, SGPerSongAudioMaxReverbPreset))" in per_song_m,
      "persisted room preset validated and clamped on read")
check("if (preset) snapshot[@\"reverbPreset\"] = preset;" in per_song_m,
      "legacy entries without a room preset remain valid")
check("finiteNumber" in per_song_m and "isfinite(number)" in per_song_m,
      "persisted numeric values reject NaN/infinity")
check("clamp(isfinite(speed) ? speed : 1.0, 0.5, 2.0)" in per_song_m,
      "speed clamped to 0.5-2.0 with safe fallback")
check("SGPerSongAudioMaxEntries 500" in per_song_h and "sequence" in per_song_m,
      "per-song cap and monotonic recency sequence remain")
check("SGDSPSetReverbRestore(on, amount)" in per_song_x and "SGDSPSetReverbPresetRestore(preset.integerValue)" in per_song_x,
      "per-song watcher restores reverb state and room without the master-enabling setter")
check("SGDSPSetReverbAmount" not in per_song_x, "per-song watcher never calls the master-enabling reverb setter")
check("void SGDSPSetReverbPresetRestore(NSInteger preset)" in fx_h and "void SGDSPSetReverbPresetRestore(NSInteger preset)" in fx_m,
      "reverb room restore helper is declared and implemented")
check("SGDSPSetReverbPresetRestore" in fx_m and "Do not touch SGKeyDSP or SGKeyDSPReverb" in fx_m,
      "room restore preserves the Effects master and reverb switches")
check("Remember per song" in fx_page and "SGPerSongAudioEnabled" in fx_page, "Audio effects page exposes per-song memory switch")

# --- Reconstructable requirements & runtime checks -----------------------------------------
disp = json.loads(read("outputs/phase8-chroma-disposition.json"))
by_id = {f["id"]: f for f in disp["features"]}
for fid in ("CH-MI-16", "CH-DA-06"):
    check(by_id[fid].get("phase7_status") == "missing_reconstructable",
          f"{fid} stays missing_reconstructable for missing source/runtime evidence")
    check(by_id[fid].get("phase20_status") == "missing_reconstructable" and by_id[fid].get("changed_in_phase20") is False,
          f"{fid} records the Phase 20 review without changing status")
    check(bool(by_id[fid].get("phase20_review")), f"{fid} documents the missing-evidence limitation")
for fid in ("CH-MI-19", "CH-MI-21"):
    check(by_id[fid].get("phase8_status") == "missing_reconstructable",
          f"{fid} frozen Phase 8 status is preserved")
    check(by_id[fid].get("phase7_status") == "implemented_incomplete_in_spotium" and by_id[fid].get("changed_in_phase20") is True,
          f"{fid} reclassified to implemented_incomplete_in_spotium with limitations")
    check(bool(by_id[fid].get("phase20_limitations")) and bool(by_id[fid].get("phase20_evidence")),
          f"{fid} records Phase 20 evidence and limitations")
    check(all((ROOT / path).exists() for path in by_id[fid].get("phase20_source_paths", [])),
          f"{fid} evidence source paths exist")
check(bool(disp.get("phase20_note")), "disposition carries a Phase 20 note")
feature_status = json.loads(read("outputs/phase20-feature-status.json"))
fs_features = feature_status["features"]
required_features = [f for f in fs_features if f.get("exists_in_chroma_1_2")]
required_counts = {}
for f in required_features:
    required_counts[f["phase20_status"]] = required_counts.get(f["phase20_status"], 0) + 1
summary = feature_status["phase20_summary"]
breakdown = summary["breakdown"]
check(len(required_features) == 77 and sum(breakdown.values()) == summary["unmet"] == 45 and
      summary["complete_implemented_unverified_in_spotium"] + summary["unmet"] == summary["requirements_total"] == 77 and
      breakdown["blocked_authorization"] == 10,
      "Phase 20 feature-status breakdown sums to unmet 45 with 10 required-77 authorization blockers")
check(required_counts.get("implemented_unverified_in_spotium", 0) == 32 and
      required_counts.get("implemented_incomplete_in_spotium", 0) == 19 and
      required_counts.get("blocked_missing_source", 0) == 10 and
      required_counts.get("blocked_authorization", 0) == 10 and
      required_counts.get("missing_reconstructable", 0) == 2 and
      required_counts.get("implemented_in_vitrine_reusable", 0) == 1 and
      required_counts.get("unknown", 0) == 3,
      "Phase 20 feature-status required-77 feature rows match 32/45 accounting")
check(feature_status["phase20_summary"]["all_85_disposition_counts"]["blocked_authorization"] == 14 and
      feature_status["phase20_summary"]["all_85_disposition_counts"]["implemented_incomplete_in_spotium"] == 19 and
      feature_status["phase20_summary"]["all_85_disposition_counts"]["implemented_unverified_in_spotium"] == 33,
      "Phase 20 all-85 disposition counts are recorded separately from required-77 breakdown")
check(disp["summary"]["counts"]["implemented_incomplete_in_spotium"] == 19 and
      disp["summary"]["counts"]["missing_reconstructable"] == 2 and
      disp["summary"]["counts"]["implemented_unverified_in_spotium"] == 33,
      "disposition counts reflect 32 complete and 45 unmet (19 incomplete, 2 reconstructable)")
check(disp["summary"].get("phase20_reconstructable_review", {}).get("unmet") == 45,
      "Phase 20 reconstructable review records the 32/77 complete, 45 unmet accounting")
reports = read("tweak/Sources/App/About/ProblemReports.m")
loc_m = read("tweak/Sources/Shared/Localization/SGLocalization.m")
check("UIViewController *SGAppLanguagePage(void)" in reports and "SGChoiceRow" in reports,
      "app-language page exists with an Automatic + language picker")
check("Automatic" in loc_m and "Tiếng Việt" in loc_m and all(code in loc_m for code in
      ("zh-Hans", "nl", "fr", "de", "it", "ko", "pt-BR", "es", "vi")),
      "app-language table keeps Automatic and ten languages")
check("SGPageTransitionShouldTakeBarAtStart" in read("tweak/Sources/Shared/Navigation/SGPageTransition.m"),
      "page-transition helper remains present for CH-MI-21")

# --- Build pipeline and metadata -----------------------------------------------------------
check("SG_DEVELOPMENT_PREVIEW ?= 0" in makefile, "development preview stays default off")
check("-DSG_DEVELOPMENT_PREVIEW=$(SG_DEVELOPMENT_PREVIEW)" in makefile, "preview flag is passed to clang")
check("SG_DEVELOPMENT_PREVIEW_BUILD ?= 174" in makefile and "-DSG_DEVELOPMENT_PREVIEW_BUILD=$(SG_DEVELOPMENT_PREVIEW_BUILD)" in makefile,
      "preview build number defaults to 174 and is a compile define")
check("--development-preview" in pipeline and "DEV_PREVIEW=0" in pipeline, "pipeline keeps explicit preview flag")
check('DEV_BUILD="${SG_DEV_BUILD:-${SG_DEVELOPMENT_PREVIEW_BUILD:-174}}"' in pipeline and "Spotium-$MOD_VERSION-dev.${DEV_BUILD}-unstable.ipa" in pipeline,
      "pipeline defaults the dev build number to 174 and uses it in the artifact name")
check("disagree; refusing to choose one" in pipeline and
      '[ "$SG_DEV_BUILD" != "$SG_DEVELOPMENT_PREVIEW_BUILD" ]' in pipeline,
      "pipeline refuses conflicting SG_DEV_BUILD and SG_DEVELOPMENT_PREVIEW_BUILD instead of overwriting one")
check('SG_DEVELOPMENT_PREVIEW="$DEV_PREVIEW" SG_DEVELOPMENT_PREVIEW_BUILD="$DEV_BUILD"' in pipeline,
      "pipeline passes preview flag and build number to Theos")
check('data["SpotiumDevelopmentPreview"] = True' in pipeline and 'data["SpotiumBuildDesignation"]' in pipeline and
      'data["SpotiumDevelopmentPreviewBuild"] = int(sys.argv[4])' in pipeline,
      "pipeline writes preview metadata including build number")
check("verify-ipa.py" in pipeline and "--require-pixie" in pipeline and "verify-foundation.py" in pipeline,
      "existing verifiers remain mandatory/unchanged")

readme = read("README.md")
notice = ("Temporary public repository for Spotium v4 development and internal testing. This repository exists to preview the project and test GitHub-dependent functionality such as update checks. It is not an official release, supported update channel, or stable distribution. This repository is temporary and is expected to be taken down when Spotium v4 is officially released.")
check(notice in readme, "README carries the exact Phase 20 temporary-repository notice")
check("This repository is temporary and will be taken down when Spotium v4 officially releases." in readme or
      "This repository is temporary and is expected to be taken down when Spotium v4 is officially released." in readme,
      "README explains temporary lifetime")
warning = "%@. You can use this build daily, but bugs and incomplete features are expected. Please report any issues you encounter."
check(warning in loc_m, "development warning English template takes the Spotium v4 identity")
check("https://spotium.dpdns.org/" in readme, "README keeps the project website")

if FAIL:
    print("phase20 static: %d/%d checks failed" % (len(FAIL), CHECKS))
    for item in FAIL:
        print("FAIL:", item)
    sys.exit(1)
print("phase20 static: %d/%d checks passed" % (CHECKS, CHECKS))
