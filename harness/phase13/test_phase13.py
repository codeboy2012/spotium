#!/usr/bin/env python3
"""Phase 13 checks: 22 look/feature targets, source wiring and UI structure.

Host/static checks only. The compiled helper verifies the Foundation-only pure helpers; these
checks verify that every selected feature has real settings keys, runtime wiring and the expected
look primitives. No device or simulator verification is claimed.
"""
from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCES = ROOT / "tweak" / "Sources"
DISPOSITION = ROOT / "outputs" / "phase8-chroma-disposition.json"

TARGETS = [
    ("CH-AC-02", "Automatic accent colour"),
    ("CH-AC-04", "Liquid Glass controls"),
    ("CH-AC-05", "Font page parity"),
    ("CH-AC-13", "Lyrics styles"),
    ("CH-AC-17", "Checkmarks and badges"),
    ("CH-DA-04", "Listening stats"),
    ("CH-DA-07", "AI content marker"),
    ("CH-EI-06", "In-app updates and What's New"),
    ("CH-EI-07", "Backup and reset"),
    ("CH-LS-01", "Word-by-word lyrics"),
    ("CH-LS-03", "Lyrics translation"),
    ("CH-LS-04", "Pronunciation and furigana"),
    ("CH-LS-05", "Line meanings"),
    ("CH-LS-06", "Lock-screen lyrics"),
    ("CH-MI-03", "Searchable settings and look primitives"),
    ("CH-MI-06", "Tab bar and mini player"),
    ("CH-MI-07", "Add a tab and tab icons"),
    ("CH-MI-08", "Home settings"),
    ("CH-MI-09", "Search settings"),
    ("CH-MI-10", "Library settings"),
    ("CH-MP-13", "Sleep timer"),
    ("CH-MP-14", "Vibrations"),
]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


class Phase13Tests(unittest.TestCase):
    def test_exactly_22_distinct_targets_selected(self) -> None:
        data = json.loads(DISPOSITION.read_text(encoding="utf-8"))
        features = {f["id"]: f for f in data["features"]}
        self.assertEqual(len(TARGETS), 22)
        self.assertEqual(len({fid for fid, _ in TARGETS}), 22)
        selected = [f for f in data["features"] if f.get("phase13_status")]
        self.assertEqual(len(selected), 22, "disposition must mark exactly 22 Phase 13 targets")
        self.assertEqual({f["id"] for f in selected}, {fid for fid, _ in TARGETS})
        for fid, _ in TARGETS:
            self.assertIn(fid, features)
            self.assertTrue(features[fid].get("phase13_source_paths"), f"{fid} needs source paths")
            self.assertTrue(features[fid].get("phase13_tests"), f"{fid} needs tests")
            self.assertNotIn("implemented_verified", features[fid].get("phase13_status", ""))
            self.assertFalse(features[fid].get("phase13_device_verified", False))

    def test_new_files_and_layer_ownership(self) -> None:
        for rel in (
            "tweak/Sources/Settings/SGLook.h",
            "tweak/Sources/Settings/SGLook.m",
            "tweak/Sources/Shared/LookExtras/SGLookPrefs.h",
            "tweak/Sources/Shared/LookExtras/SGLookPrefs.m",
            "tweak/Sources/App/LookPages.h",
            "tweak/Sources/App/LookPages.m",
            "tweak/Sources/Redesigned/Navbar/TabPicker.m",
            "harness/phase13/test.sh",
            "harness/phase13/phase13_prefs_main.m",
            "harness/phase13/test_phase13.py",
        ):
            self.assertTrue((ROOT / rel).is_file(), f"missing {rel}")
        # Settings primitives stay in Settings: UIKit only, no Shared/App imports.
        look = read("tweak/Sources/Settings/SGLook.m")
        for forbidden in ("Shared/", "App/", "Redesigned/", "Native/"):
            self.assertNotIn(f'#import "{forbidden}', look)
        # Shared pure helpers stay Foundation only.
        prefs = read("tweak/Sources/Shared/LookExtras/SGLookPrefs.h") + read("tweak/Sources/Shared/LookExtras/SGLookPrefs.m")
        self.assertIn("#import <Foundation/Foundation.h>", prefs)
        self.assertNotIn("UIKit", prefs)

    def test_look_primitives_match_reference_structure(self) -> None:
        look_h = read("tweak/Sources/Settings/SGLook.h")
        look_m = read("tweak/Sources/Settings/SGLook.m")
        mod_h = read("tweak/Sources/Settings/SGModPage.h")
        mod_m = read("tweak/Sources/Settings/SGModPage.m")
        for symbol in ("SGLookStyle", "SGLookCustomRow", "SGLookSwitchRow",
                       "SGLookPills", "SGLookChoiceCards", "SGLookSwatchGrid", "SGLookNoteRestartNeeded",
                       "SGLookSelectionMarkView", "SGLookSelectionMarkName",
                       "SGLookRestartBar", "SGLookSectionHeader", "SGLookSectionFooter", "SGLookTitleFont",
                       "SGLookSubtitleFont", "SGLookCard"):
            self.assertIn(symbol, look_h + look_m, f"missing look primitive {symbol}")
        for removed in ("SGLookPreviewCard", "SGLookHeroPreview", "SGLookLyricPreview", "SGLookTextSample"):
            self.assertNotIn(removed, look_h + look_m + read("tweak/Sources/App/LookPages.m"))
        self.assertIn("UIColor.blackColor", look_m, "pages use a pure black background")
        self.assertIn("kCACornerCurveContinuous", look_m, "cards use continuous corner curves")
        self.assertIn("uppercaseString", look_m, "section headers are uppercase")
        self.assertIn("Changes need a restart", look_m)
        self.assertIn("Restart", look_m)
        self.assertIn("UISearchController", mod_m, "settings pages are searchable")
        self.assertIn("self.look", mod_m)
        self.assertIn("lookView", mod_h + mod_m)
        self.assertIn("lookHeight", mod_h + mod_m)
        self.assertIn("replaceSections", mod_h + mod_m)
        # The root settings page uses the look, enables search and links the new pages.
        mod = read("tweak/Sources/App/ModSettings.x")
        self.assertIn("page.look = YES", mod)
        self.assertIn("page.searchable = YES", mod)
        for page in ("SGAIContentSettingsPage", "SGLookSleepTimerPage", "SGLookLockScreenLyricsPage",
                     "SGLookUpdatesPage", "SGLookBackupPage", "SGLookTabBarPage"):
            self.assertIn(page, mod)

    def test_feature_pages_and_runtime_wiring(self) -> None:
        pages = read("tweak/Sources/App/LookPages.m")
        look_m = read("tweak/Sources/Settings/SGLook.m")
        look_h = read("tweak/Sources/Settings/SGLook.h")
        mod = read("tweak/Sources/App/ModSettings.x")
        expected = [
            "SGLookAccentPickerPage", "SGLookGlassPage", "SGLookCheckmarksPage", "SGLookLyricsStylePage",
            "SGLookLyricsTimingPage", "SGLookLyricsTranslationsPage", "SGLookLyricsPronunciationPage",
            "SGLookLyricsMeaningsPage", "SGLookLockScreenLyricsPage", "SGLookHomeSettingsPage",
            "SGLookSearchSettingsPage", "SGLookLibrarySettingsPage", "SGLookTabBarPage",
            "SGLookUpdatesPage", "SGLookBackupPage", "SGLookSleepTimerPage", "SGLookVibrationsPage",
            "SGLookAIContentPage",
        ]
        for fn in expected:
            self.assertIn(f"UIViewController *{fn}(void)", pages, f"missing page {fn}")
        # Accent (CH-AC-02): swatches, automatic cover colour, custom and reset.
        self.assertIn("SGLookSwatchGrid", pages)
        self.assertIn("SGKeyAccentAuto", pages)
        self.assertIn("SGRPalette", pages)
        self.assertIn("SGRPickAccent", pages)
        self.assertIn("SGPickAccent", pages)
        self.assertIn("SGRNowPlayingArtworkDidChangeNotification", pages)
        self.assertIn("__attribute__((constructor))", pages)
        # Liquid Glass (CH-AC-04): pills, interactive glass key and availability line.
        self.assertIn("SGKeyLookTopEdge", pages)
        self.assertIn("SGKeyLookGlassTouch", pages)
        self.assertIn("SGLiquidGlassAvailable", pages)
        glass = read("tweak/Sources/Core/SGGlass.m")
        self.assertIn('@"spotifyglass.appearance.topEdge"', glass)
        self.assertIn('@"spotifyglass.appearance.glassTouch"', glass)
        self.assertIn('NSSelectorFromString(@"setInteractive:")', glass)
        self.assertIn("softStyle", glass)
        self.assertIn("hardStyle", glass)
        # Checkmarks and badges (CH-AC-17): style choice and consumers.
        self.assertIn("SGKeyLookCheckmarks", pages)
        mod_page = read("tweak/Sources/Settings/SGModPage.m")
        self.assertIn("SGLookSelectionMarkView", mod_page)
        self.assertNotIn("SGKeyLookCheckmarks", mod_page)
        self.assertIn("SGKeyLookCheckmarks", look_m)
        fonts = read("tweak/Sources/Shared/Fonts/FontImport.m")
        self.assertIn("SGLookSelectionMarkView", fonts)
        self.assertNotIn("SGKeyLookCheckmarks", fonts)
        self.assertNotIn("UITableViewCellAccessoryCheckmark", fonts)
        self.assertIn("SGLookSelectionMarkView", fonts)
        self.assertNotIn("SGLookPreviewCard", fonts)
        self.assertIn("SGLookSelectionMarkSymbol", look_m)
        self.assertNotIn("adjustsFontSizeToFitWidth", look_m)
        style_h = read("tweak/Sources/Settings/SGPageStyle.h")
        style_m = read("tweak/Sources/Settings/SGPageStyle.m")
        self.assertIn("SGConfigureWrappingLabel", style_h + style_m)
        self.assertIn("SGWrappedTextHeight", style_h + style_m)
        self.assertIn("NSLineBreakStrategyNone", style_m)
        # Spotium v4 identity, preview removals, Privacy cleanup and Liquid Glass keys.
        version_h = read("tweak/Sources/Core/SGVersion.h")
        self.assertIn('@"Spotium v4"', version_h)
        self.assertIn("SGSpotiumDevelopmentBuild", version_h + read("tweak/Sources/App/Banner/Banner.m"))
        self.assertIn("SGSpotiumIdentity()", mod)
        self.assertNotIn('pageRow(@"Mod Info"', mod)
        self.assertIn("SGDevelopmentPreviewTopView(SGSpotiumBannerView())", mod)
        self.assertIn("SGSpotiumVersionDisplay()", read("tweak/Sources/App/About/AboutSettings.m"))
        self.assertNotIn('"Spotium account"', read("tweak/Sources/Shared/Privacy/PrivacySettings.m"))
        self.assertIn("SGKeyLookGlass", look_h)
        self.assertIn("SGKeyLookGlassSpotify", look_h)
        self.assertIn("SGKeyLookGlassTabBar", look_h)
        self.assertIn("SGKeyLookGlassNowPlaying", look_h)
        self.assertIn("SGKeyLookGlassPlaylist", look_h)
        self.assertIn("SGKeyLookGlassLyrics", look_h)
        self.assertIn("SGLiquidGlassEnabled", read("tweak/Sources/Core/SGGlass.m"))
        self.assertIn("SGLiquidGlassPlaylistEnabled", read("tweak/Sources/Core/SGGlass.m"))
        self.assertIn("SGLiquidGlassLyricsEnabled", read("tweak/Sources/Core/SGGlass.m"))
        self.assertIn("SGLiquidGlassPlaylistEnabled", read("tweak/Sources/Redesigned/Playlist/PlaylistHeader.x"))
        self.assertIn("SGLiquidGlassLyricsEnabled", read("tweak/Sources/Redesigned/Lyrics/LyricsPage.x"))
        self.assertIn("SGKeySearchGlass", read("tweak/Sources/Redesigned/Navbar/SearchField.x"))
        self.assertIn("Needs Redesigned UI", pages)
        self.assertIn("Reset Liquid Glass options", pages)
        notice = read("tweak/Sources/App/About/UpdateNotice.m")
        self.assertIn("SGSpotiumVersionDisplay()", notice)
        self.assertNotIn("SG_VERSION", notice)
        loc = read("tweak/Sources/Shared/Localization/SGLocalization.m")
        self.assertNotIn("backup.preview_title", loc)
        self.assertNotIn("backup.preview_subtitle", loc)
        self.assertNotIn("backup.preview_headline", loc)
        self.assertIn("SGLiquidGlassSpotifyEnabled", read("tweak/Sources/Redesigned/Kit/SGRGlass.m") + read("tweak/Sources/Redesigned/Kit/SGRGlassDesign.x"))
        # Lyrics (CH-AC-13, CH-LS-01/03/04/05): pages read the keys and the renderer acts on them.
        karaoke = read("tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m")
        self.assertIn("SGKeyLyricsStyle", karaoke)
        self.assertIn("sg_look == 2", karaoke)
        self.assertIn("SGKeyLyricsWordTiming", karaoke)
        self.assertIn("SGLookSweepsWords", karaoke)
        self.assertIn("SGLookSimulatesWords", karaoke)
        self.assertIn("SGRLyricsTextOrder", karaoke)
        self.assertIn("SGLookOrderWithLargest", karaoke)
        self.assertIn("SGKeyLyricsFurigana", karaoke)
        self.assertIn("SGLyricsLooksJapanese", karaoke)
        self.assertIn("SGLyricsTranslationLanguageRow", read("tweak/Sources/Shared/Lyrics/Lyrics.h"))
        self.assertIn("SGLyricsWordTimingRow", read("tweak/Sources/Shared/Lyrics/Lyrics.h"))
        self.assertIn("SGLyricsRomanisedRow", read("tweak/Sources/Shared/Lyrics/Lyrics.h"))
        for fn in ("SGTranslateEverySongRow", "SGSavedTranslationsRow"):
            self.assertIn(fn, read("tweak/Sources/Shared/LyricsTranslation/LyricsTranslation.h"))
        self.assertIn("SGLyricsMeaningsRow", read("tweak/Sources/Shared/LyricsMeanings/Meanings.h"))
        self.assertIn("SGLyricsMeaningsShown", pages)
        # Lock-screen lyrics (CH-LS-06).
        lock = read("tweak/Sources/Shared/LockScreenLyrics/LockScreenLyrics.x")
        self.assertIn("SGKeyLockScreenLyricsSplit", lock)
        self.assertIn("SGKeyLockScreenLyricsGap", lock)
        self.assertIn("breakMs()", lock)
        # Stats (CH-DA-04).
        stats = read("tweak/Sources/Shared/ListeningStats/ListeningStatsPage.m")
        for needle in ("SGListeningChartView", "SGPlayStreaks(", "periodMs(", "refreshOverview", "updateCounts:",
                       '"Week"', '"Month"', '"Year"', '"All"', "History", "Export listening history",
                       "Import Spotify's data export", "Clear listening history"):
            self.assertIn(needle, stats)
        # Home, Search, Library (CH-MI-08/09/10).
        home = read("tweak/Sources/Redesigned/Home/HomeSections.x")
        for key in ("SGKeyHomeShortcuts", "SGKeyHomeDJ", "SGKeyHomeShelves"):
            self.assertIn(key, home)
        search_s = read("tweak/Sources/Redesigned/Search/SearchSections.x") + read("tweak/Sources/Redesigned/Search/SearchCards.x")
        for key in ("SGKeySearchCards", "SGKeySearchGlass"):
            self.assertIn(key, search_s)
        library = read("tweak/Sources/Redesigned/Library/LibraryHeader.x") + read("tweak/Sources/Redesigned/Library/LibraryRows.x")
        for key in ("SGKeyLibraryChips", "SGKeyLibraryRoundArt", "SGKeyLibraryHairlines"):
            self.assertIn(key, library)
        # Tab bar and mini player (CH-MI-06, CH-MI-07).
        navbar = read("tweak/Sources/Redesigned/Navbar/Navbar.x")
        self.assertIn("SGKeyTabBarAppleIcons", navbar)
        bar = read("tweak/Sources/Redesigned/NowPlayingBar/NowPlayingBar.x")
        for key in ("SGKeyMiniSquareCover", "SGKeyMiniControls"):
            self.assertIn(key, bar)
        picker = read("tweak/Sources/Redesigned/Navbar/TabPicker.m")
        for needle in ("Name", "Choose a Link", "SGSpotifyURIRoute", "openablePresets", "Add Tab",
                       "SGLookCustomRow", "iconGrid", "SGRTabPickerPageMake", "SGRSetNavbarLayout"):
            self.assertIn(needle, picker)
        self.assertNotIn("SGLookPreviewCard", picker)
        # Updates & What's New (CH-EI-06), backup/reset (CH-EI-07).
        for needle in ("SGCheckForUpdate", "SGUpdateReleases", "SGKeyUpdateNotice", "What's New", "release"):
            self.assertIn(needle, pages)
        about = read("tweak/Sources/App/About/About.h")
        for fn in ("SGExportSettings", "SGImportSettings", "SGConfirmResetSettings"):
            self.assertIn(fn, about)
            self.assertIn(fn, pages)
        # AI marker (CH-DA-07): the look page lives in Shared/AIContent to keep the legacy page
        # entry point wired, with the App look page forwarding to it.
        ai = read("tweak/Sources/Shared/AIContent/AIContent.m")
        for needle in ("SGKeyAIBadge", "SGKeyAILikely", "SGAIContentSummary", "AI badge", "Include likely AI",
                       "SGLookSwitchRowInfo"):
            self.assertIn(needle, ai)
        for removed in ("SGLookAIPreviewView", "SGLookPreviewCard", "SGLookPills", "Badge preview"):
            self.assertNotIn(removed, ai)
        self.assertIn("return SGAIContentSettingsPage();", pages)
        self.assertIn("SGAIContentSettingsPage()", read("tweak/Sources/App/ModSettings.x"))
        # Sleep timer (CH-MP-13) uses the one backend and fade key.
        self.assertIn("SGSetSleepTimer", pages)
        self.assertIn("SGKeySleepTimerFade", pages)
        self.assertIn("SGLookSleepTimerSummary", pages)
        # Haptics (CH-MP-14).
        for key in ("SGKeyControlHaptics", "SGKeyControlStrength", "SGKeyMusicHaptics", "SGKeyMusicFollows"):
            self.assertIn(key, pages)
        self.assertIn("SGPlayFeedback", pages)
        self.assertIn("SGMusicHapticsSettingsChanged", pages)

    def test_no_legacy_product_name_in_shipped_source(self) -> None:
        pattern = re.compile(r"\bchroma(?!tic)", re.I)
        offenders = []
        for path in SOURCES.rglob("*"):
            if path.is_file() and path.suffix in (".h", ".m", ".x", ".mm", ".c", ".cpp"):
                text = path.read_text(encoding="utf-8", errors="ignore")
                if pattern.search(text):
                    offenders.append(str(path.relative_to(ROOT)))
        self.assertEqual(offenders, [], f"shipped source names the legacy product: {offenders}")
        # Tweak descriptions stay clean: no redundant product/licence suffix. Full licence texts
        # and notices remain in the Licences page (checked by the Phase 11 and Phase 21 suites).
        control = read("tweak/control")
        descriptions = [line for line in control.splitlines() if line.startswith("Description:")]
        self.assertEqual(len(descriptions), 1, "tweak/control has one Description field")
        self.assertNotIn("GPL", descriptions[0])
        self.assertNotIn("\u2022", descriptions[0])
        for rel in ("tweak/control", "tweak/spotifyglass.plist",
                    "tweak/Sources/App/About/AboutSettings.m",
                    "tweak/Sources/App/WorkshopPages.m",
                    "tweak/Sources/Shared/Workshop/SGWorkshopContent.m",
                    "tweak/Sources/Shared/Localization/SGLocalization.m"):
            self.assertNotIn("Spotium \u2022 GPL-3.0-or-later", read(rel), rel)
            self.assertNotIn("Spotium \u00b7 GPL-3.0-or-later", read(rel), rel)

    def test_no_generic_substitution_for_reference_look(self) -> None:
        pages = read("tweak/Sources/App/LookPages.m")
        mod = read("tweak/Sources/App/ModSettings.x")
        # Pages must opt into the look, not leave default grouped styling.
        pages_count = len(re.findall(r"page\.look = YES|built\.look = YES", pages))
        self.assertGreaterEqual(pages_count, 17, "every new feature page enables the look")
        self.assertIn("SGLookStyle", read("tweak/Sources/Settings/SGLook.m"))
        self.assertIn("overrideUserInterfaceStyle = UIUserInterfaceStyleDark", read("tweak/Sources/Settings/SGLook.m"))
        # The SwiftUI/default grouped layout is not used for the new pages.
        for forbidden in ("SwiftUI", "UIHostingController"):
            self.assertNotIn(forbidden, pages)
            self.assertNotIn(forbidden, mod)

    def test_features_disposition_phase13_fields(self) -> None:
        data = json.loads(DISPOSITION.read_text(encoding="utf-8"))
        selected = {f["id"]: f for f in data["features"] if f.get("phase13_status")}
        self.assertEqual(set(selected), {fid for fid, _ in TARGETS})
        for fid, feature in selected.items():
            status = feature["phase13_status"]
            self.assertIn(status, ("implemented_unverified_in_spotium", "implemented_incomplete_in_spotium"))
            self.assertTrue(feature.get("phase13_changes"), f"{fid} has no change summary")
            self.assertTrue(feature.get("phase13_references"), f"{fid} has no references")
            self.assertTrue(feature.get("phase13_remaining"), f"{fid} has no remaining-limitations note")
            self.assertIn(feature.get("phase13_visual_comparison"), ("source-structure only", "not performed"))
            for path in feature["phase13_source_paths"]:
                self.assertTrue((ROOT / path).exists(), f"{fid} source path missing: {path}")
            for test in feature["phase13_tests"]:
                self.assertTrue((ROOT / test.split("::")[0].split(" ")[0]).exists(), f"{fid} test missing: {test}")
        summary = data["summary"]
        self.assertEqual(summary.get("phase13_selected"), 22)
        counts = summary.get("phase13_counts", {})
        self.assertEqual(sum(counts.values()), 22)


if __name__ == "__main__":
    unittest.main(verbosity=2)
