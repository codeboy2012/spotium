#!/usr/bin/env python3
"""Phase 21 static/source checks for the selected roadmap changes.

These checks prove the wiring and guard the exact defects fixed in this phase (no hidden dependent
rows, no two-line switch notes, no unsorted lyrics entering the cache or the page); the host and
simulator harnesses prove the behavior itself.
"""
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


localization = read("tweak/Sources/Shared/Localization/SGLocalization.m")
look_m = read("tweak/Sources/Settings/SGLook.m")
look_h = read("tweak/Sources/Settings/SGLook.h")
mod_h = read("tweak/Sources/Settings/SGModPage.h")
mod_m = read("tweak/Sources/Settings/SGModPage.m")
style_m = read("tweak/Sources/Settings/SGPageStyle.m")
licenses_m = read("tweak/Sources/App/About/Licenses.m")
look_pages_m = read("tweak/Sources/App/LookPages.m")
problem_m = read("tweak/Sources/App/About/ProblemReports.m")
web_m = read("tweak/Sources/Shared/WebPlayer/WebPlayerSettingsPage.m")
head_m = read("tweak/Sources/Shared/HeadGestures/HeadGesturesSettings.m")
cloud_m = read("tweak/Sources/Shared/LyricsTranslation/CloudTranslation.m")
lyrics_h = read("tweak/Sources/Shared/Lyrics/Lyrics.h")
timing_m = read("tweak/Sources/Shared/Lyrics/KaraokeTiming.m")
source_x = read("tweak/Sources/Shared/Lyrics/KaraokeSource.x")
sources_h = read("tweak/Sources/Shared/LyricsSources/LyricsSources.h")
sources_m = read("tweak/Sources/Shared/LyricsSources/LyricsSources.m")
hook_x = read("tweak/Sources/Shared/LyricsSources/LyricsHook.x")
offline_x = read("tweak/Sources/Shared/Pixie/OfflineLyrics.x")

# --- licenses ---------------------------------------------------------------------------------
check((ROOT / "tweak/Sources/Shared/Legal/SGLicenseCatalog.h").is_file() and
      (ROOT / "tweak/Sources/Shared/Legal/SGLicenseCatalog.m").is_file(),
      "licence catalogue header and implementation exist")
check((ROOT / "tweak/Sources/Shared/Legal/SGLicenseTexts.h").is_file() and
      (ROOT / "tweak/Sources/Shared/Legal/SGLicenseTexts.m").is_file(),
      "generated licence text header and implementation exist")
check((ROOT / "scripts/generate-license-texts.py").is_file(), "licence text generator script exists")
generator = read("scripts/generate-license-texts.py")
for rel in ("LICENSE", "vendor/audio/libbs2b/COPYING", "vendor/audio/wdl/LICENSE",
            "vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md",
            "vendor/cloudflare-tunnel/upstream/LICENSE-MIT", "vendor/cloudflare-tunnel/upstream/LICENSE-APACHE"):
    check(rel in generator, f"generator embeds tracked licence file {rel}")
check("Do not edit by hand." in read("tweak/Sources/Shared/Legal/SGLicenseTexts.m"),
      "generated licence texts carry the generated-file marker")
catalog = read("tweak/Sources/Shared/Legal/SGLicenseCatalog.m")
check("SGLicenseDocuments()" in catalog and "@\"spotium\"" in catalog and
      "@\"cloudflare-tunnel\"" in catalog, "catalogue lists Spotium and the third-party components")
check("@\"eeveespotify\", @\"EeveeSpotify\", @\"licenses.eevee_subtitle\"" in catalog and
      "@\"GPL-3.0\", SGLicenseTextGPLv3" in catalog,
      "catalogue lists EeveeSpotify with its GPL-3.0 notice")
check("SGLicenseDocuments()" in licenses_m and "SGLicenseTextViewController" in licenses_m,
      "licenses page builds from the catalogue and opens a text viewer")
check("@interface SGLicenseTextViewController : SGPage" in licenses_m and
      '#import "Settings/SGPage.h"' in licenses_m,
      "licence viewer subclasses SGPage so Spotify's navigation stack keeps SPTPageController conformance")
check("_textView.text = _document.text;" in licenses_m and "_textView.editable = NO;" in licenses_m and
      "_textView.selectable = YES;" in licenses_m and "_textView.dataDetectorTypes = UIDataDetectorTypeNone;" in licenses_m,
      "licence viewer is readable, selectable, non-editable and never rewrites the text")
check("SGSection(SGLocalized(@\"licenses.third_party\"), thirdParty)" in licenses_m and
      "licenses.footer" in licenses_m and "licenses.intro" in licenses_m,
      "licenses page has the localized intro, third-party section and footer")
check("stringByAppendingFormat:@\"\\n\\n%@\"" in read("tweak/Sources/Shared/Legal/SGLicenseCatalog.m"),
      "Cloudflare entry carries both MIT and Apache texts")

# --- localization: all ten languages present for every new key --------------------------------
NEW_KEYS = ["licenses.intro", "licenses.third_party", "licenses.footer", "licenses.mod_subtitle",
            "licenses.pixie_subtitle", "licenses.eevee_subtitle", "licenses.bs2b_subtitle",
            "licenses.wdl_subtitle", "licenses.stb_subtitle", "licenses.tunnel_subtitle",
            "settings.dependent_hint"]
LANG_CODES = ["en", "zh-Hans", "nl", "fr", "de", "it", "ko", "pt-BR", "es", "vi"]
for key in NEW_KEYS:
    marker = f'@"{key}": @{{'
    start = localization.find(marker)
    check(start != -1, f"localization table has key {key}")
    if start == -1:
        continue
    end = localization.find("},", start + len(marker))
    block = localization[start:end] if end != -1 else ""
    for code in LANG_CODES:
        check(f'@"{code}":' in block, f"{key} has a {code} string")
    check(not block.rstrip().endswith("@\"\""), f"{key} has no empty string entry")
check(localization.count('@"settings.dependent_hint":') == 1, "dependent hint key is defined once")
check(localization.count('@"licenses.intro":') == 1 and localization.count('@"licenses.footer":') == 1,
      "licenses keys are defined once")

# The four Premium overview strings are product localization only (no entitlement logic lives here);
# every supported language must define them so the overview never falls back to English only.
PREMIUM_OVERVIEW_KEYS = ["premium.plan_ad_free", "premium.plan_any_order", "premium.plan_queue",
                         "premium.plan_active"]
for key in PREMIUM_OVERVIEW_KEYS:
    marker = f'@"{key}": @{{'
    start = localization.find(marker)
    check(start != -1, f"localization table has key {key}")
    if start == -1:
        continue
    end = localization.find("},", start + len(marker))
    block = localization[start:end] if end != -1 else ""
    for code in LANG_CODES:
        check(f'@"{code}":' in block, f"{key} has a {code} string")
    check(not block.rstrip().endswith('@""'), f"{key} has no empty string entry")

# --- dependent settings stay disabled and nudge the controlling switch -------------------------
check("hidesWhenUnavailable" in mod_h and "controllingRow" in mod_h and "isSwitch" in mod_h,
      "SGModRow exposes dependent-row availability, controlling-switch and switch-role metadata")
check("SGModDependentHintProvider" in mod_h and "SGModPageSetDependentHintProvider" in mod_h,
      "Settings exposes a localization provider hook without importing Shared")
check("SGModPageSetDependentHintProvider(^NSString *(NSString *parentTitle)" in look_pages_m and
      'SGLocalizedFormat(@"settings.dependent_hint", parentTitle)' in look_pages_m,
      "App layer installs the localized dependent hint provider")
check(not any(line.startswith("#import") and "Shared/" in line for line in mod_m.splitlines()),
      "Settings/SGModPage.m stays below Shared")
check("row.hidesWhenUnavailable" in mod_m and "BOOL available = !row.visible || row.visible();" in mod_m,
      "unavailable rows are kept unless they opt into hiding")
check("_disabled" in mod_m and "rowDisabledAt:" in mod_m and "dependentHintForRow:" in mod_m,
      "SGModPage tracks per-row disabled state and computes the hint")
check("[self rowDisabledAt:path]" in mod_m and "[self nudgeParentForRow:row atPath:path];" in mod_m,
      "selecting a disabled row nudges its controlling switch instead of running its action")
check("CAKeyframeAnimation" in mod_m and '"sg.dependent.nudge"' in mod_m and
      "UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, hint)" in mod_m and
      "UIImpactFeedbackGenerator" in mod_m,
      "nudge uses a keyframe shake, haptic and VoiceOver announcement")
check("if (i < flags.count && flags[i].boolValue) continue;" in mod_m,
      "controlling-switch lookup skips another disabled dependent switch")
check("cell.contentView.alpha = disabled ? 0.42 : 1;" in mod_m and
      "toggle.enabled = !locked && !disabled;" in mod_m and
      "setDependentDisabled:disabled hint:hint" in mod_m and
      "_slider.userInteractionEnabled = !disabled;" in mod_m and
      "_slider.accessibilityHint = disabled ? hint : _row.subtitle;" in mod_m,
      "disabled rows and their controls are dimmed, disabled, and let slider taps reach the row")
check("cell.selectionStyle = disabled ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;" in mod_m,
      "disabled look rows still accept selection for the nudge")
for file_name, text in (("ProblemReports", problem_m), ("WebPlayerSettingsPage", web_m),
                        ("HeadGesturesSettings", head_m), ("CloudTranslation", cloud_m)):
    check("hidesWhenUnavailable = YES;" in text, f"{file_name} keeps transient/choice rows hidden via hidesWhenUnavailable")
check("row.controllingRow = toggle;" in head_m and "source.controllingRow = master;" in look_pages_m and
      "row.controllingRow = controls;" in look_pages_m,
      "cross-section dependent rows name their controlling switch")
check("automatic.hidesWhenUnavailable = YES;" in look_pages_m and "autoCheck.hidesWhenUnavailable = YES;" in look_pages_m,
      "look/channel rows stay hidden instead of turning into dead disabled rows")

# --- long notes wrap fully --------------------------------------------------------------------
switch_fn_start = look_m.find("SGModRow *SGLookSwitchRowInfo(")
switch_fn_end = look_m.find("#pragma mark - pills", switch_fn_start)
switch_fn = look_m[switch_fn_start:switch_fn_end] if switch_fn_start != -1 else ""
check("SGLookSwitchRowHeight(NSString *subtitle, BOOL hasInfo, CGFloat width)" in look_m and
      "CGFloat SGLookSwitchRowHeight(NSString *subtitle, BOOL hasInfo, CGFloat width);" in look_h,
      "card switch height helper is declared and implemented")
check("row.title = title;" in switch_fn and "row.subtitle = subtitle;" in switch_fn and
      "row.info = info;" in switch_fn and "row.isSwitch = YES;" in switch_fn,
      "card switch row carries title, subtitle, info and switch metadata")
check("SGConfigureWrappingLabel(note)" in switch_fn and "note.numberOfLines = 2" not in switch_fn and
      "adjustsFontSizeToFitWidth" not in look_m,
      "card switch text wraps without clipping or shrinking")
check("SGLookSwitchRowHeightForTitle(NSString *title, NSString *subtitle, BOOL hasInfo, CGFloat width)" in look_h + look_m and
      "SGConfigureWrappingLabel(label)" in switch_fn,
      "card switch heights measure wrapped titles and notes")
check("SGLookSwitchRowHeightForTitle(row.title, row.subtitle, row.info.length > 0, width)" in mod_m,
      "SGModPage sizes card switch rows from their title, subtitle and width")
check("heightFor:(SGModRow *)row width:(CGFloat)width" in mod_m and
      "heightFor:row width:width" in mod_m and
      "SGConfigureWrappingLabel(_subtitle)" in mod_m and
      "sliderSubtitleHeight(_row.subtitle, width)" in mod_m and
      "[SGModSliderCell heightFor:row]" not in mod_m,
      "slider rows measure wrapped subtitles and lay out below them")
check("content.secondaryTextProperties.numberOfLines = 0;" in style_m,
      "native SGFillCell subtitles wrap without a line limit")
# Section and page notes already wrap in SGPageStyle.m; guard that they stay unlimited.
check("label.numberOfLines = 0;" in style_m and "SGConfigureWrappingLabel(label)" in style_m and
      "NSLineBreakStrategyNone" in style_m,
      "SGNote and native section footers stay multiline without hyphenation")
check("SGConfigureWrappingLabel(_label)" in look_m and "NSLineBreakStrategyNone" in style_m,
      "look section footers stay multiline without hyphenation")
check("SGWrappedTextHeight" in style_m and "SGWrappedTextHeight" in look_m and "SGWrappedTextHeight" in mod_m,
      "notes, switch rows and footers share one wrapping measurement")
check("SGLookPreviewCard" not in look_m + look_h + look_pages_m + read("tweak/Sources/Shared/Fonts/FontImport.m") and
      "SGLookHeroPreview" not in look_m + look_pages_m and
      "SGLookAIPreviewViews" not in look_m,
      "settings live-preview primitives are removed")
check('"Spotium account"' not in read("tweak/Sources/Shared/Privacy/PrivacySettings.m"),
      "Privacy page has no Spotium account row")

# --- out-of-order synced lyrics hardening -----------------------------------------------------
check("SGKaraokeChronologicalLines" in lyrics_h and
      "NSArray<SGKaraokeLine *> *SGKaraokeChronologicalLines(NSArray<SGKaraokeLine *> *lines);" in lyrics_h,
      "chronological line helper is declared")
check("NSSortStable" in timing_m and "NSArray<SGKaraokeLine *> *SGKaraokeChronologicalLines" in timing_m and
      "SGKaraokeLinesTiming(clean) == SGKaraokeTimingNone" in timing_m,
      "timed lines sort stably while untimed lines keep their order")
check("NSArray<SGKaraokeLine *> *ordered = SGKaraokeChronologicalLines(lines);" in timing_m and
      "[lines indexOfObjectIdenticalTo:chosen]" in timing_m,
      "lead-line lookup handles unsorted input and returns an index into the caller's array")
check("lines = SGKaraokeChronologicalLines(lines);" in source_x and
      source_x.find("SGKaraokeChronologicalLines(lines)") < source_x.find("sg_lyrics[track] = lines;"),
      "karaoke cache sanitizes lines before storing them")
check("NSArray<SGKaraokeLine *> *ordered = SGKaraokeChronologicalLines(lines);" in sources_m and
      "lastEnd" in sources_m and "lastTime" in sources_m and "finalEnd" in sources_m and
      "lineStart = MAX(lastTime, start);" in sources_m,
      "Spotify page lines are sorted and emitted times stay monotonic")
check("if (chain.synced && chain.karaokeLines.count)" in hook_x and
      "SGLyricsPageLines(chain.karaokeLines, &starts, &texts);" in hook_x,
      "LyricsHook rebuilds synced page lines from sorted karaoke lines")
check("SGKaraokeKeepLines(track, SGKaraokeChronologicalLines(viewLines))" in hook_x,
      "LyricsHook sanitizes view lines before keeping them")
check("SGLyricsNormalizeTextsAndStarts(SGLyricsResult *result)" in sources_h and
      "void SGLyricsNormalizeTextsAndStarts(SGLyricsResult *result)" in sources_m and
      "SGLyricsNormalizeTextsAndStarts(merged);" in sources_m and
      "SGLyricsNormalizeTextsAndStarts(result);" in offline_x and
      offline_x.find("SGLyricsNormalizeTextsAndStarts(result);") < offline_x.find("SGOfflineLyricsStore save:trackID texts:result.texts"),
      "synced result starts/texts are sorted during merge and before the offline cache save")
check("for (id item in lines) if ([item isKindOfClass:SGKaraokeLine.class])" in timing_m and
      "for (id item in lines) {\n        if (![item isKindOfClass:SGKaraokeLine.class]) continue;" in timing_m,
      "chronological helpers skip malformed non-line entries without sending timing to them")
check("everyoneAsked && !failed" in sources_m and "atomic_fetch_add(&sg_failures, 1)" in sources_m,
      "failed-source walks remain un-cached while completed empty walks stay cached")

# --- player and lyrics experience hardening ---------------------------------------------------
view_m = read("tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m")
state_x = read("tweak/Sources/Shared/Player/PlayerState.x")
control_m = read("tweak/Sources/Shared/Player/PlayerControl.m")
player_lyrics_x = read("tweak/Sources/Redesigned/Player/PlayerLyrics.x")
live_x = read("tweak/Sources/Shared/LiveActivity/LiveActivity.x")
lock_x = read("tweak/Sources/Shared/LockScreenLyrics/LockScreenLyrics.x")
sp_player_h = read("tweak/Sources/Headers/SPTPlayer.h")
check("@property (nonatomic, readonly) double playbackSpeed;" in sp_player_h and
      "double SGKaraokePlaybackSpeed(void)" in lyrics_h and
      "double SGKaraokePlaybackSpeed(void)" in source_x and
      "state.playbackSpeed" in source_x,
      "production player exposes the playback rate to the lyric clock")
check("SGKaraokeClockNext(_clock, reported" in view_m and "rate:_clockRate at:" in view_m and
      "_clock.speed = rate;" in view_m and "_clock.beginTime = parent - local / rate;" in view_m and
      "double SGKaraokeClockNext" in timing_m,
      "lyric sweep and break dots follow the player's playback speed and re-anchor on rate changes")
check("SGKaraokeAccessibleLineText(line, style.pronunciation != nil, style.translation != nil)" in view_m and
      "self.isAccessibilityElement = YES;" in view_m and "label.isAccessibilityElement = NO;" in view_m and
      "view.accessibilityTraits = UIAccessibilityTraitButton;" in view_m and "view.activate = ^BOOL" in view_m and
      "UIAccessibilityCustomAction" in view_m and
      "SGKaraokeAccessibleLineText" in lyrics_h and "SGKaraokeAccessibleLineText" in timing_m,
      "VoiceOver reads one combined element per line, can seek timed lines and open line meanings")
check("SGPlayerStateChangeKey" in read("tweak/Sources/Shared/Player/PlayerState.h") and
      "SGPlayerStateChangeKey(state)" in state_x and
      "repeatingContext = [options respondsToSelector:@selector(repeatingContext)] && options.repeatingContext;" in control_m and
      "repeatingTrack = [options respondsToSelector:@selector(repeatingTrack)] && options.repeatingTrack;" in control_m and
      "shuffling, repeatingContext, repeatingTrack" in control_m,
      "player state changes include both repeat flags so observers hear repeat-only transitions")
check("NSUInteger generation = ++_generation;" in player_lyrics_x and
      "if (generation != self->_generation) return;" in player_lyrics_x,
      "player lyrics grace timers ignore stale track generations")
check("SGKaraokeSungEnd(current)" in live_x and "SGKaraokeSungEnd(lines[index])" in lock_x and
      "[player setRepeatingContext:NO];" in live_x and "result = [player setRepeatingTrack:YES];" in live_x,
      "lock screen and Live Activity use the sung end for breaks and clear repeat context for repeat-track")
check("status == 401 || status == 403" in sources_m and
      "SGLyricsOrderDidChangeNotification" in sources_h and
      "SGLyricsOrderDidChangeNotification" in sources_m and
      "SGLyricsOrderDidChangeNotification" in source_x and
      "SGLyricsOrderDidChangeNotification" in view_m and
      "SGKaraokeLinesForTrack(track) : nil" in view_m and "kept != _lines" in view_m and
      "atomic_store(&sg_orderEnabled" in sources_m and "os_unfair_lock" in sources_m and
      "sg_trackEpochs[trackID] = @(sg_trackEpochs[trackID].unsignedIntegerValue + 1);" in sources_m and
      "walkIsStale(walk)" in sources_m and "done(answer)" in sources_m and
      "if (walkIsStale(walk)) {\n        finish(walk);" in sources_m and
      "@property (nonatomic, strong) NSMutableArray *waiting;" in sources_m,
      "source changes drop kept answers, announce the change to the view, stop and nil stale walks and treat 401/403 as failures")
check("%init(SGLyricsReplies);" in hook_x and
      "if (!SGLyricsEnabled()) return;\n    %init(SGLyricsReplies);" not in hook_x and
      "if (!SGLyricsEnabled()) return nil;" in hook_x and
      "!SGLyricsEnabled() || has || !SGLyricsMayHave(track)" in hook_x and
      "if (objc_getAssociatedObject(task, &kStateKey) || !SGLyricsEnabled())" in hook_x,
      "lyrics hooks install once and pass requests through while every source is off")

# --- channels and repository notices untouched -------------------------------------------------
channel_h = read("tweak/Sources/App/About/UpdateChannel.h")
check("https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20" in channel_h and
      "https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20" in channel_h,
      "production and preview update endpoints stay isolated and unchanged")
readme = read("README.md")
check("Temporary public repository for Spotium v4 development and internal testing." in readme,
      "temporary repository notice stays intact in README")
preview_m = read("tweak/Sources/App/About/PreviewBanner.m") if (ROOT / "tweak/Sources/App/About/PreviewBanner.m").is_file() else ""
warning = read("tweak/Sources/Shared/Localization/SGLocalization.m")
check("%@. You can use this build daily, but bugs and incomplete features are expected. Please report any issues you encounter." in warning,
      "public-alpha warning text takes the Spotium v4 display identity and asks users to report issues")

# --- Phase 21 accounting and roadmap progress -----------------------------------------------
import json
feature_status = json.loads(read("outputs/phase21-feature-status.json"))
disposition = json.loads(read("outputs/phase8-chroma-disposition.json"))
summary = feature_status.get("phase21_summary", {})
check(len(feature_status.get("features", [])) == 85 and
      len({f["id"] for f in feature_status.get("features", [])}) == 85,
      "phase21 feature-status keeps all 85 unique feature IDs")
check(summary.get("requirements_total") == 77 and
      summary.get("complete_implemented_unverified_in_spotium") == 32 and
      summary.get("unmet") == 45 and
      summary.get("resolved_this_phase") == [] and
      summary.get("status_changes_this_phase") == [] and
      summary.get("runtime_or_device_verified") == [],
      "phase21 feature-status preserves 32/77 complete and 45 unmet with no promotions")
check(all(f.get("phase21_status") == f.get("phase20_status") and
          f.get("phase21_status_changed") is False and f.get("changed_in_phase21") is False
          for f in feature_status.get("features", [])),
      "phase21 changes no 85-ID feature status")
check(len(feature_status.get("phase21_roadmap_targets", [])) == 5 and
      all("chroma_version" in t and "source_url" in t and "verification_level" in t and
          "status_changed_in_85_id_inventory" in t and t["status_changed_in_85_id_inventory"] is False
          for t in feature_status.get("phase21_roadmap_targets", [])),
      "phase21 records all five roadmap targets with version, source, verification and no 85-ID status claim")
check("phase21_note" in disposition and
      all(f.get("phase8_status") is not None and f.get("phase21_status_changed") is not True
          for f in disposition.get("features", [])),
      "Phase 8 disposition keeps frozen statuses and adds only phase21 evidence notes")

print(f"phase21 static checks: {CHECKS - len(FAIL)}/{CHECKS} passed, {len(FAIL)} failures")
for failure in FAIL:
    print("FAIL:", failure)
sys.exit(1 if FAIL else 0)
