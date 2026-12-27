#!/usr/bin/env python3
"""Phase 14 static and evidence checks.

Verifies the 22 Phase 13 targets individually, the Phase 14 completion artefacts, screenshot and
reference evidence links, the concrete fixes made in the look layer, and that Phase 7/8/13 fields
were preserved. UI runtime checks live in test_sim.py; helper checks live in phase14_prefs_main.m.
"""
from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCES = ROOT / "tweak" / "Sources"
DISPOSITION = next((ROOT / "outputs").glob("phase8-*-disposition.json"))
EVIDENCE = ROOT / "outputs" / "chroma-evidence-index.json"
AUDIT = ROOT / "outputs" / "phase14-feature-audit.json"
REPORT = ROOT / "outputs" / "phase14-completion-report.md"
VISUAL = ROOT / "outputs" / "phase14-visual-comparison.md"
TEST_RESULTS = ROOT / "outputs" / "phase14-test-results.md"
LIMITATIONS = ROOT / "outputs" / "phase14-known-limitations.md"

TARGETS = [
    "CH-AC-02", "CH-AC-04", "CH-AC-05", "CH-AC-13", "CH-AC-17", "CH-DA-04", "CH-DA-07",
    "CH-EI-06", "CH-EI-07", "CH-LS-01", "CH-LS-03", "CH-LS-04", "CH-LS-05", "CH-LS-06",
    "CH-MI-03", "CH-MI-06", "CH-MI-07", "CH-MI-08", "CH-MI-09", "CH-MI-10", "CH-MP-13", "CH-MP-14",
]

REQUIRED_FIELDS = [
    "id", "name", "phase13_status", "ui_implementation", "runtime_implementation", "persistence",
    "test_coverage", "visual_evidence", "remaining_gaps", "phase14_result", "phase14_changes",
    "screenshots", "tests",
]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


class Phase14Tests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.disposition = json.loads(DISPOSITION.read_text(encoding="utf-8"))
        cls.evidence = json.loads(EVIDENCE.read_text(encoding="utf-8"))
        cls.audit = json.loads(AUDIT.read_text(encoding="utf-8"))
        cls.evidence_ids = {r["evidence_id"] for r in cls.evidence["evidence_records"]}

    def test_outputs_exist(self) -> None:
        for path in (AUDIT, REPORT, VISUAL, TEST_RESULTS, LIMITATIONS,
                     ROOT / "harness/phase14/test.sh", ROOT / "harness/phase14/test_sim.py",
                     ROOT / "harness/phase14/phase14_prefs_main.m"):
            self.assertTrue(path.is_file(), f"missing {path.relative_to(ROOT)}")

    def test_audit_covers_all_22_targets_individually(self) -> None:
        features = self.audit.get("features", [])
        self.assertEqual(len(features), 22)
        self.assertEqual({f["id"] for f in features}, set(TARGETS))
        self.assertEqual(self.audit.get("summary", {}).get("targets"), 22)
        phase13 = {f["id"]: f for f in self.disposition["features"] if f.get("phase13_status")}
        for feature in features:
            fid = feature["id"]
            for field in REQUIRED_FIELDS:
                self.assertIn(field, feature, f"{fid} missing {field}")
                value = feature[field]
                if field not in ("screenshots", "visual_evidence", "remaining_gaps", "phase14_changes", "tests"):
                    self.assertTrue(str(value).strip(), f"{fid} empty {field}")
            self.assertEqual(feature["phase13_status"], phase13[fid]["phase13_status"],
                             f"{fid} changed the historical Phase 13 status")
            self.assertIn(feature["phase14_result"], ("verified", "incomplete", "blocked", "not_verifiable"))
            self.assertTrue(feature["phase14_changes"], f"{fid} does not record Phase 14 work")
            self.assertTrue(feature["remaining_gaps"], f"{fid} does not record remaining gaps")
            self.assertTrue(feature["visual_evidence"], f"{fid} has no reference evidence")
            for evidence_id in feature["visual_evidence"]:
                self.assertIn(evidence_id, self.evidence_ids, f"{fid} references unknown {evidence_id}")
            self.assertTrue(feature["screenshots"], f"{fid} has no rendered screenshot")
            for shot in feature["screenshots"]:
                self.assertTrue((ROOT / "outputs/phase14-screenshots" / shot).is_file(), f"{fid} screenshot missing: {shot}")
            self.assertTrue(feature["tests"], f"{fid} has no tests")
            for test in feature["tests"]:
                path = test.split("::")[0].split(" ")[0]
                self.assertTrue((ROOT / path).exists(), f"{fid} test path missing: {test}")

    def test_audit_summary_matches_features(self) -> None:
        summary = self.audit["summary"]
        counts = summary.get("phase14_counts", {})
        self.assertEqual(sum(counts.values()), 22)
        for result, count in counts.items():
            self.assertEqual(count, sum(1 for f in self.audit["features"] if f["phase14_result"] == result))
        self.assertEqual(summary.get("phase13_counts"), self.disposition["summary"].get("phase13_counts"))
        # Only the sleep timer is marked verified, and its scope is scoped to the simulator harness.
        verified = [f["id"] for f in self.audit["features"] if f["phase14_result"] == "verified"]
        self.assertEqual(verified, ["CH-MP-13"])
        timer = next(f for f in self.audit["features"] if f["id"] == "CH-MP-13")
        self.assertIn("simulator", timer.get("phase14_scope", "").lower())
        self.assertIn("device", timer.get("phase14_scope", "").lower())

    def test_phase13_fields_and_matrix_baseline_preserved(self) -> None:
        selected = [f for f in self.disposition["features"] if f.get("phase13_status")]
        self.assertEqual(len(selected), 22)
        self.assertEqual(set(f["id"] for f in selected), set(TARGETS))
        self.assertEqual(self.disposition["summary"].get("phase13_selected"), 22)
        for feature in selected:
            self.assertIn(feature["phase13_status"], ("implemented_unverified_in_spotium", "implemented_incomplete_in_spotium"))
            self.assertFalse(feature.get("phase13_device_verified", False))
            self.assertIn(feature.get("phase13_visual_comparison"), ("source-structure only", "not performed"))

    def test_phase14_fixes_are_present_in_shipped_source(self) -> None:
        look_h = read("tweak/Sources/Settings/SGLook.h")
        look_m = read("tweak/Sources/Settings/SGLook.m")
        mod_h = read("tweak/Sources/Settings/SGModPage.h")
        mod_m = read("tweak/Sources/Settings/SGModPage.m")
        pages = read("tweak/Sources/App/LookPages.m")
        ai = read("tweak/Sources/Shared/AIContent/AIContent.m")
        fonts = read("tweak/Sources/Shared/Fonts/FontImport.m")
        picker = read("tweak/Sources/Redesigned/Navbar/TabPicker.m")
        prefs_h = read("tweak/Sources/Shared/LookExtras/SGLookPrefs.h")

        # Responsive primitives, shared marks and card containers instead of 320pt frames.
        for symbol in ("SGLookSelectionMarkView", "SGLookSelectionMarkName", "SGLookSwitchRowInfo",
                       "SGLookSwitchRowHeightForTitle", "SGLookNoteRestartNeededFor", "SGLookRestartChangeCount", "SGLookRestartTitle"):
            self.assertIn(symbol, look_h + look_m)
        for removed in ("SGLookPreviewCard", "SGLookHeroPreview", "SGLookLyricPreview", "SGLookTextSample"):
            self.assertNotIn(removed, look_h + look_m + pages)
        self.assertGreaterEqual(look_m.count("layoutSubviews"), 8, "look primitives lay out from bounds")
        self.assertIn("self.label.frame = CGRectMake(4, 14, MAX(0, self.bounds.size.width - 8), 14);", look_m)
        self.assertNotIn("control.frame = CGRectMake(20", look_m)
        self.assertIn("SGLookNoteRestartNeededFor", mod_m)
        self.assertIn("noRestart", mod_h + mod_m)
        self.assertIn("sectionEmptied", mod_m)
        self.assertIn("self.navigationController.view ?: self.view.window", mod_m)
        self.assertIn("SGLookRestartBar(^{ SGRestartSpotify(); })", mod_m)
        self.assertIn("SGLookRestartTitle()", mod_m)

        # Restart count is distinct-identifier based, with singular/plural title.
        self.assertIn("@\"1 change needs a restart\"", look_m)
        self.assertIn("@\"%lu changes need a restart\"", look_m)
        self.assertNotIn("(void)restart;", look_m)
        self.assertIn("onRestart", look_m)

        # Accent presets include the redesign default; custom pages reload the real page, not a detached holder.
        self.assertIn("@0x37F200", pages)
        self.assertNotIn("SGModPage *holder", pages)
        self.assertNotIn("weakPage = holder", pages + ai)
        self.assertGreaterEqual((pages + ai).count("weakPage = page;"), 7)
        self.assertIn("weakPage = built;", pages)
        self.assertNotIn("weakPage = holder", ai)

        # Checkmarks and badges: four plain-language marks with one shared symbol helper.
        self.assertIn("@\"Filled badge\"", look_m + pages)
        self.assertIn("@\"Dot\"", look_m + pages)
        self.assertIn("SGLookSelectionMarkSymbol", look_m + pages)
        self.assertIn("SGLookSelectionMarkView", mod_m + fonts)
        self.assertIn("@\"checkmark.circle.fill\"", look_m)
        self.assertIn("@\"circle.fill\"", look_m)
        self.assertIn("Spotify's own screens are unchanged", pages)

        # Timing page uses the real delay row; lock screen is live; Home/Search/Library are live.
        self.assertIn("SGLyricsDelayRow()", pages)
        self.assertIn("static NSArray<NSNumber *> *accentPresets", pages)
        self.assertIn("iconsOnly.noRestart = YES", pages)
        self.assertIn("SGRRefreshTabBar()", pages)
        self.assertIn("controls.noRestart = YES", pages)
        self.assertIn("music.noRestart = YES", pages)
        self.assertIn("music.info =", pages)
        self.assertIn("SGLookSwitchRowInfo", ai)
        self.assertIn("Include likely AI", ai)
        self.assertIn("likely.noRestart = YES", ai)
        for removed in ("SGLookPills", "SGLookAIPreviewView", "SGLookPreviewCard", "Badge preview"):
            self.assertNotIn(removed, ai)
        self.assertNotIn("intro:SGRestartNote", pages)

        # Font page: preview header removed; footer still fits without reassignment loops.
        self.assertNotIn("fitPreviewForWidth", fonts)
        self.assertNotIn("SGLookPreviewCard", fonts)
        self.assertIn("_footerText", fonts)
        self.assertIn("SGLookSelectionMarkView", fonts)
        self.assertIn("self.tableView.tintColor = SGLookBlue();", fonts)
        view_layout = fonts.split("- (void)viewWillLayoutSubviews", 1)[1].split("\n}", 1)[0]
        self.assertNotIn("tableHeaderView", view_layout)
        self.assertNotIn("_preview", fonts)
        # Add a Tab: preview block removed.
        self.assertNotIn("SGLookPreviewCard", picker)
        self.assertNotIn("SGLookHeroPreview", picker)

        # Add a Tab: icon-only grid, no clipped text labels.
        self.assertIn("SGRLookIconHost", picker)
        self.assertIn("iconLabel(", picker)
        self.assertNotIn('label.font = [UIFont systemFontOfSize:9', picker)

        # Duplicate lyric keys are now aliases of the live redesign keys.
        self.assertIn('SGKeyLyricsTranslationOn @"spotifyglass.redesign.lyricsTranslation"', prefs_h)
        self.assertIn('SGKeyLyricsPronunciationOn @"spotifyglass.redesign.lyricsPronunciation"', prefs_h)
        self.assertNotIn('"spotifyglass.lyrics.translationOn"', prefs_h)
        self.assertNotIn('"spotifyglass.lyrics.pronunciationOn"', prefs_h)

    def test_visual_comparison_maps_every_target_and_screenshot(self) -> None:
        text = VISUAL.read_text(encoding="utf-8")
        for fid in TARGETS:
            self.assertIn(fid, text, f"visual comparison does not cover {fid}")
        for feature in self.audit["features"]:
            for shot in feature["screenshots"]:
                self.assertIn(shot, text, f"visual comparison does not mention {shot}")
        self.assertIn("CH-ODS-", text)
        self.assertIn("iOS 26.3", text)
        self.assertIn("not pixel-perfect", text.lower())

    def test_reports_and_limitations_are_complete(self) -> None:
        report = REPORT.read_text(encoding="utf-8")
        for letter in "ABCDEFGHI":
            self.assertRegex(report, rf"(?m)^##+ {letter}\.", f"report missing section {letter}")
        for fid in TARGETS:
            self.assertIn(fid, report, f"completion report missing {fid}")
        limitations = LIMITATIONS.read_text(encoding="utf-8").lower()
        for needle in ("foundation gate", "9.2.4", "device", "no full spotium", "tab bar", "fade", "artist under", "background", "alphabet", "shader"):
            self.assertIn(needle, limitations, f"known limitations missing {needle!r}")
        results = TEST_RESULTS.read_text(encoding="utf-8")
        self.assertIn("harness/sleep-timer/test.sh", results)
        self.assertIn("0 failures", results)
        self.assertIn("21/21", results)
        self.assertIn("tests OK", results)
        self.assertIn("verify-source-foundation.py", results)
        self.assertIn("BLOCKED", results)
        self.assertIn("phase14", results.lower())

    def test_chroma_reconstruction_and_channel_boundary_present(self) -> None:
        look_h = read("tweak/Sources/Settings/SGLook.h")
        look_m = read("tweak/Sources/Settings/SGLook.m")
        pages = read("tweak/Sources/App/LookPages.m")
        accent = read("tweak/Sources/Redesigned/Kit/SGRAccent.x")
        channel_h = read("tweak/Sources/App/About/UpdateChannel.h")
        channel_m = read("tweak/Sources/App/About/UpdateChannel.m")
        update_m = read("tweak/Sources/App/About/Update.m")
        makefile = read("tweak/Makefile")
        dock = read("harness/phase14/main.m")

        # Reference palette and surfaces: rose-red default, blue actions, no preview art tile,
        # no full-card accent gradient.
        self.assertIn("UIColor *SGLookBlue(void)", look_h)
        self.assertIn("0xFF375F", look_m)
        self.assertIn("0x0A84FF", look_m)
        self.assertNotIn("SGLookArtTile", look_m)
        self.assertIn("if (rgb == -1) rgb = 0x1ED760;", look_m)
        self.assertNotIn("addCardGradient", look_m)
        self.assertIn("kDefaultAccent = 0xFF375F", accent)
        self.assertIn("static NSInteger accentRGB(void) { return SGInt(accentKey(), SGRedesignedUIStored() ? 0xFF375F : -1); }", pages)

        # Reference navigation and bars: round back bar item, restart bar above the floating bars,
        # blue restart button, and a live mini-player/tab-bar dock in the simulator harness.
        self.assertIn("sgLookBackTapped", look_m)
        self.assertIn("SGLookBlue()", look_m)
        self.assertIn("SGBarsHeight", read("tweak/Sources/Settings/SGPageStyle.h") + read("tweak/Sources/Settings/SGPageStyle.m"))
        mod_page = read("tweak/Sources/Settings/SGModPage.m")
        self.assertIn("MAX(host.safeAreaInsets.bottom, SGBarsHeight(host))", mod_page)
        self.assertIn("@interface NowPlaying_BarPageImpl", dock)
        self.assertIn("Johann Sebastian Bach", dock)
        self.assertIn("Your Library", dock)

        # Update/testing boundary: production keeps PwEevee, testing fails closed, resource base is
        # reachable only with both the testing channel and the explicit resource flag.
        self.assertIn("SG_UPDATE_CHANNEL ?= production", makefile)
        self.assertIn("SG_ENABLE_TESTING_RESOURCES ?= 0", makefile)
        self.assertIn("codeboy2012/PwEevee", channel_h)
        self.assertIn("codeboy2012/spotium", channel_m)
        self.assertIn("SGUpdateChannelUnknown", channel_m)
        self.assertIn("return [SGUpdateChannelCompiled() isEqualToString:SGUpdateChannelProduction];", channel_m)
        self.assertIn("SGUpdateChannelAllowsUpdateChecks()", update_m)
        self.assertIn("SGUpdateChannelUpdateURL()", update_m)
        # The preview repository URL must be owned by UpdateChannel.h; a comment naming it is harmless.
        self.assertNotIn('@"https://github.com/codeboy2012/spotium', update_m)
        self.assertNotIn('@"https://api.github.com/repos/codeboy2012/spotium', update_m)
        self.assertNotIn('@"codeboy2012/spotium"', update_m)
        self.assertIn("disabled in testing build", update_m)
        self.assertIn("SG_UPDATE_CHANNEL_PRODUCTION_URL", channel_m)

        # New full-pass deliverables: 85-ID audit, 85-row plan, reconstruction comparison,
        # simulator evidence manifest and testing-repository audit stay in sync.
        full_audit = json.loads((ROOT / "outputs/phase14-full-feature-audit.json").read_text(encoding="utf-8"))
        full_ids = [entry["id"] for entry in full_audit["features"]]
        self.assertEqual(len(full_ids), 85)
        self.assertEqual(len(set(full_ids)), 85)
        for field in ("chroma_evidence", "existing_spotium_implementation", "required_ui",
                      "required_runtime", "dependencies", "api_availability", "licensing_provenance",
                      "difficulty", "testability", "phase14_action", "final_disposition"):
            self.assertTrue(all(entry.get(field) not in (None, "", []) for entry in full_audit["features"]),
                            f"full audit has empty {field}")
        plan = read("outputs/phase14-feature-implementation-plan.md")
        for fid in full_ids:
            self.assertIn(f"| {fid} |", plan, f"implementation plan missing {fid}")
        chroma_cmp = read("outputs/phase14-chroma-visual-comparison.md")
        self.assertIn("not pixel-perfect", chroma_cmp.lower())
        self.assertIn("FF375F", chroma_cmp)
        manifest = json.loads((ROOT / "outputs/phase14-simulator-evidence/manifest.json").read_text(encoding="utf-8"))
        self.assertEqual(manifest["count"], len(manifest["captures"]))
        self.assertGreaterEqual(manifest["count"], 22)
        for capture in manifest["captures"]:
            self.assertTrue((ROOT / "outputs/phase14-simulator-evidence" / capture["file"]).is_file(),
                            f"missing evidence {capture['file']}")
        repo_audit = read("outputs/phase14-testing-repository-audit.md")
        for needle in ("SG_UPDATE_CHANNEL=testing", "SG_ENABLE_TESTING_RESOURCES=1", "Actions", "forking",
                       "Establish the official repository", "Remove the temporary repository"):
            self.assertIn(needle, repo_audit)
        test_sh = read("harness/phase14/test.sh")
        self.assertIn("exit 1", test_sh)
        self.assertNotIn("SKIP simulator cases", test_sh)

    def test_simulator_test_plan_names_all_pages(self) -> None:
        sim = read("harness/phase14/test_sim.py")
        for page in ("accent", "glass", "checkmarks", "timing", "vibrations", "lock", "home", "tabbar",
                     "ai", "addtab", "sleep", "updates", "backup", "font"):
            self.assertIn(f"page={page}", sim, f"simulator plan does not exercise {page}")


if __name__ == "__main__":
    unittest.main(verbosity=2)
