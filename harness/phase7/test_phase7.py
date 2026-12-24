#!/usr/bin/env python3
"""Phase 7 tests: Chroma 9.2.4 reconstructions, Vitrine ports, environment warnings and ODS intake.

Host tests compile and run the production Foundation-only code on macOS. Static tests check the
source wiring and the 9.2.4 reference binary symbols. UI, device behaviour and screenshot evidence
remain unverified: nothing here claims otherwise.
"""
import json
import os
import stat
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCES = ROOT / "tweak" / "Sources"
HERE = Path(__file__).resolve().parent
COMMIT = "25deb9a6c40ed23696f982c8744a3b7daf0757a8"
IPAS = [
    ("9.2.4", ROOT / "outputs" / "Spotium-v4-test.ipa"),
    ("9.1.90", Path("/Users/codeboy2012/Downloads/SpotifyIPAs/9.1.90-clean.ipa")),
    ("9.2.8", Path("/Users/codeboy2012/Downloads/SpotifyIPAs/com.spotify.client_v9.2.8_und3fined.ipa")),
]


def read(path):
    return Path(path).read_text(encoding="utf-8")


def clang():
    if os.access("/usr/bin/clang", os.X_OK):
        return "/usr/bin/clang"
    found = subprocess.run(["xcrun", "--find", "clang"], text=True, capture_output=True)
    return found.stdout.strip() if found.returncode == 0 else None


class Phase7Tests(unittest.TestCase):
    def compile_and_run(self, sources, main_text, includes=(), name="phase7-test", first_includes=(),
                        isolated_defaults=False):
        compiler = clang()
        if not compiler:
            self.skipTest("clang not available for host test")
        with tempfile.TemporaryDirectory(prefix="spotium-phase7-") as temp:
            temp = Path(temp)
            main = temp / "main.m"
            main.write_text(main_text, encoding="utf-8")
            binary = temp / name
            args = [compiler, "-fobjc-arc", "-fmodules", "-framework", "Foundation"]
            for inc in first_includes:
                args += ["-I", str(inc)]
            args += ["-I", str(SOURCES)]
            for inc in includes:
                args += ["-I", str(inc)]
            args += [str(Path(s) if os.path.isabs(str(s)) else SOURCES / s) for s in sources]
            args += [str(main), "-o", str(binary)]
            result = subprocess.run(args, text=True, capture_output=True, timeout=120)
            self.assertEqual(result.returncode, 0, f"compile failed:\n{result.stderr}")
            env = None
            if isolated_defaults:
                # Keep the test's NSUserDefaults writes out of the user's preferences.
                home = temp / "home"
                home.mkdir()
                env = os.environ.copy()
                env["CFFIXED_USER_HOME"] = str(home)
                env["HOME"] = str(home)
            run = subprocess.run([str(binary)], text=True, capture_output=True, timeout=60, env=env)
            self.assertEqual(run.returncode, 0, run.stdout + run.stderr)
            return run.stdout

    def test_core_helpers_host(self):
        out = self.compile_and_run(
            ["Shared/AIContent/AIContentCore.m", "Shared/AudioEffects/AudioEffectsOutputsCore.m",
             "Shared/Lyrics/LyricsDelayCore.m", HERE / "phase7_core_main.m"],
            "", name="phase7-core")
        self.assertIn("all passed", out)

    def test_audio_effects_host(self):
        out = self.compile_and_run(
            ["Core/SGPrefs.m", "Shared/AudioEffects/AudioEffectsSettings.m",
             "Shared/AudioEffects/AudioEffectsPresets.m", "Shared/AudioEffects/AudioEffectsOutputsCore.m",
             "Shared/AudioEffects/AudioEffectsOutputs.m", "Shared/Lyrics/LyricsDelayCore.m",
             HERE / "audio_outputs_main.m"],
            "", first_includes=[HERE / "stubs"], name="audio-effects", isolated_defaults=True)
        self.assertIn("all passed", out)
        self.assertNotIn("FAIL", out)

    def test_audio_harness_build_inputs(self):
        # Regression: the Mac engine harness builds for the host arch (it was arm64-only on an
        # x86_64 Mac) and the simulator/page harnesses compile the per-output preset objects their
        # sources reference. The builds themselves are run in the Phase 9 harness.
        makefile = read(ROOT / "vendor" / "audio" / "Makefile")
        self.assertIn("ARCH ?= $(shell uname -m)", makefile)
        self.assertIn("TARGET := $(ARCH)-apple-macos13.0", makefile)
        mac = read(HERE.parent / "audio-effects" / "build.sh")
        self.assertIn("ARCH=${ARCH:-$(uname -m)}", mac)
        self.assertIn("-target ${ARCH}-apple-macos13.0", mac)
        self.assertNotIn("-target arm64-apple-macos", mac)
        sim = read(HERE.parent / "audio-effects" / "build-sim.sh")
        for source in ("AudioEffectsOutputs.m", "AudioEffectsOutputsCore.m"):
            self.assertIn(source, sim)
        page = read(HERE.parent / "audio-effects-page" / "build.sh")
        for source in ("AudioEffectsOutputs.m", "AudioEffectsOutputsCore.m", "AudioEffectsOutputsPage.m"):
            self.assertIn(source, page)

    def test_listening_stats_host(self):
        out = self.compile_and_run(["Shared/ListeningStats/SGPlayLog.m", HERE / "listening_stats_main.m"], "",
                                   name="listening-stats")
        self.assertIn("all passed", out)

    def test_ods_intake_self_test(self):
        script = ROOT / "scripts" / "chroma-ods-intake.py"
        result = subprocess.run([sys.executable, str(script), "--self-test"], text=True, capture_output=True, timeout=60)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("all passed", result.stdout)
        # The expected screenshot directory is not fabricated by this repository or test.
        self.assertFalse((ROOT / "outputs" / "chroma-ods-evidence-index.json").exists() and
                         not (Path.home() / "Desktop" / "Chroma ODS").exists(),
                         "an evidence index must exist only after screenshots are received and indexed")

    def test_ai_content_wiring(self):
        core = read(SOURCES / "Shared" / "AIContent" / "AIContentCore.m")
        for flag in ("ios-creator-impl.is_ai_persona_badge_enabled", "ios-creator-impl.is_ai_attribution_enabled",
                     "ios-feature-search.ai_persona_badge_enabled",
                     "ios-listuxplatformconsumers-defaultrowslotplugins.ai_persona_badge_enabled",
                     "ios-creator-impl.is_likely_ai_persona_badge_enabled",
                     "ios-feature-search.likely_ai_persona_badge_enabled"):
            self.assertEqual(core.count(flag), 1, f"{flag} must be mapped once")
        ai = read(SOURCES / "Shared" / "AIContent" / "AIContent.m")
        self.assertIn("SGRegisterFlagForcer(NO, current, current)", ai)
        self.assertIn("SGAIContentFlagsFor(SGFlag(SGKeyAIBadge, NO), SGFlag(SGKeyAILikely, NO))", ai)
        for needle in ('@"AI badge"', '@"Include likely AI"', "@\"AI content\"", "likely.visible", "SGRestartNote"):
            self.assertIn(needle, ai)
        self.assertNotIn("SGL(", ai)
        mod = read(SOURCES / "App" / "ModSettings.x")
        self.assertIn('#import "Shared/AIContent/AIContent.h"', mod)
        self.assertIn("SGAIContentSettingsPage()", mod)
        self.assertIn("SGAIContentSummary()", mod)
        self.assertIn('#import "AIContentCore.h"', read(SOURCES / "Shared" / "AIContent" / "AIContent.h"))

    def test_key_commands_wiring_and_reference_classes(self):
        header = read(SOURCES / "Shared" / "Player" / "KeyCommands.h")
        for name in ("KeyCommands.h", "KeyCommands.m", "KeyCommands.x"):
            text = read(SOURCES / "Shared" / "Player" / name)
            self.assertIn("GPL-3.0", text, f"{name} lost GPL attribution")
            self.assertIn("Vitrine", text, f"{name} lost upstream attribution")
            self.assertIn(COMMIT, text, f"{name} lost the audited revision")
        x = read(SOURCES / "Shared" / "Player" / "KeyCommands.x")
        for needle in ('objc_getClass("ContainerUI_RootUIInternalImpl.RootViewController")',
                       "%init(ContainerUI_RootUIInternalImpl_RootViewController = root)",
                       "- (NSArray<UIKeyCommand *> *)keyCommands", "SGKeyCommandsAddingTo(%orig)",
                       "SGKeyCommandIsOurs(action)", "SGKeyCommandTypingIn(window)",
                       "SGPlayerTogglePlayPause()", "SGPlayerSkipToNext()", "SGPlayerSkipToPrevious()",
                       "SGPlayerInstance() != nil"):
            self.assertIn(needle, x)
        self.assertNotIn("SGNativeUI", x)
        self.assertNotIn("SGRedesignedUI", x)
        self.assertNotIn("SPTPlayer", x, "key commands use Spotium's guarded player commands")
        m = read(SOURCES / "Shared" / "Player" / "KeyCommands.m")
        for needle in ("UIKeyInputRightArrow", "UIKeyInputLeftArrow", "UIKeyModifierCommand",
                       "@\"Play/Pause\"", "@\"Next Track\"", "@\"Previous Track\"", "hasCommand(theirs",
                       "UITextInput", "sel_isEqual"):
            self.assertIn(needle, m)
        self.assertIn("if (!window isKindOfClass:UIWindow.class) return NO;" if False else
                      "if (![window isKindOfClass:UIWindow.class]) return NO;", m)
        ran = 0
        for version, ipa in IPAS:
            if not ipa.is_file():
                continue
            ran += 1
            with zipfile.ZipFile(ipa) as archive:
                blob = archive.read("Payload/Spotify.app/Spotify")
            self.assertIn(b"ContainerUI_RootUIInternalImpl.RootViewController", blob,
                          f"{version}: root view controller class missing")
            self.assertIn(b"keyCommands", blob, f"{version}: keyCommands selector missing")
        self.assertGreater(ran, 0, "no reference IPA available for key command symbol checks")

    def test_environment_warnings_wiring(self):
        header = read(SOURCES / "Core" / "SGSpotifySupport.h")
        for needle in ('return @[@"9.2.4"]', 'return @[@"9.1.90"]', "containsObject:version",
                       "SGSpotifySupportUnsupported"):
            self.assertIn(needle, header)
        env = read(SOURCES / "App" / "Onboarding" / "EnvironmentWarning.m")
        for needle in ('"EeveeSpotify"', "_TtC12EeveeSpotify27EeveeSettingsViewController",
                       "CFBundleShortVersionString", 'infoTrue(info, @"NSSupportsLiveActivities")',
                       'infoTrue(info, @"UIDesignRequiresCompatibility")', 'infoTrue(info, @"MusicHapticsSupported")',
                       "SGSpotiumSpotifySupportForVersion", "SGWarningRow", "SGLogEnvironmentState",
                       "SGRedesignedUIStored()"):
            self.assertIn(needle, env)
        mod = read(SOURCES / "App" / "ModSettings.x")
        self.assertIn('#import "App/Onboarding/EnvironmentWarning.h"', mod)
        self.assertIn("NSArray<SGModRow *> *environment = SGEnvironmentWarningRows();", mod)
        self.assertIn("if (environment.count) [sections addObject:SGSection(nil, environment)];", mod)
        self.assertIn("SGLogEnvironmentState();", mod)
        plist = read(ROOT / "plist" / "liquid-glass.plist")
        for key in ("<key>MusicHapticsSupported</key>", "<key>NSSupportsLiveActivities</key>",
                    "<key>UIDesignRequiresCompatibility</key>"):
            self.assertIn(key, plist)
        self.assertIn("<key>MusicHapticsSupported</key>\n\t<true/>", plist)
        # No launch alert: the only alerts are presented from the warning rows' tap actions.
        self.assertNotIn("SGShowOnboarding", env)
        self.assertEqual(env.count("showNotice("), 2, "showNotice is defined and called from warning() only")

    def test_listening_stats_port_wiring(self):
        for name in ("ListeningStats.h", "ListeningStats.m", "ListeningStatsPage.m", "SGPlayLog.h", "SGPlayLog.m"):
            text = read(SOURCES / "Shared" / "ListeningStats" / name)
            self.assertIn("GPL-3.0", text, f"{name} lost GPL attribution")
            self.assertIn("Vitrine", text, f"{name} lost upstream attribution")
            self.assertIn(COMMIT, text, f"{name} lost the audited revision")
        stats = read(SOURCES / "Shared" / "ListeningStats" / "ListeningStats.m")
        self.assertIn('@"Spotium/Listening.tsv"', stats)
        self.assertNotIn('@"Vitrine/Listening.tsv"', stats)
        self.assertIn("__attribute__((constructor)) static void startListeningStats(void)", stats)
        self.assertNotIn("%ctor", stats)
        self.assertIn("SGEnabled(SGKeyListeningStats)", stats)
        log_h = read(SOURCES / "Shared" / "ListeningStats" / "SGPlayLog.h")
        self.assertIn('#define SGKeyListeningStats @"spotifyglass.stats.record"', read(SOURCES / "Shared" / "ListeningStats" / "ListeningStats.h"))
        self.assertIn("spotium_counted", log_h)
        log_m = read(SOURCES / "Shared" / "ListeningStats" / "SGPlayLog.m")
        self.assertIn('static NSString *const kCountedKey = @"spotium_counted";', log_m)
        self.assertIn('static NSString *const kLegacyCountedKey = @"vitrine_counted";', log_m)
        page = read(SOURCES / "Shared" / "ListeningStats" / "ListeningStatsPage.m")
        for needle in ('@"Streaming_History_Audio_Spotium.json"', "showNotice(", "shareFile(",
                       "SGTopController()", "UIActivityViewController", "SGListeningStatsPage",
                       "SGSwitchRow(@\"Record plays\"", "SGListeningSummary"):
            self.assertIn(needle, page)
        for forbidden in ("SGL(", "SGShowNotice", "SGShareFile", "Streaming_History_Audio_Vitrine"):
            self.assertNotIn(forbidden, page, f"Vitrine-only helper or filename left in the page: {forbidden}")
        mod = read(SOURCES / "App" / "ModSettings.x")
        self.assertIn('#import "Shared/ListeningStats/ListeningStats.h"', mod)
        self.assertIn("SGListeningStatsPage()", mod)
        self.assertIn("SGListeningSummary()", mod)

    def test_lock_screen_lyrics_existing_wiring(self):
        # Phase 5 marked LS-06 missing, but Spotium already implements the current-line lock screen swap.
        lyrics_h = read(SOURCES / "Shared" / "Lyrics" / "Lyrics.h")
        self.assertIn('SGLockScreenLyricsRow(void);', lyrics_h)
        settings = read(SOURCES / "Shared" / "Lyrics" / "LyricsSettings.m")
        self.assertIn('SGKeyLockScreenLyrics @"spotifyglass.lockScreenLyrics"', read(SOURCES / "Shared" / "LockScreenLyrics" / "LockScreenLyrics.h"))
        self.assertIn('SGOptionRow(@"Lock screen lyrics", @"Current line in place of the artist", SGKeyLockScreenLyrics)', settings)
        pages = read(SOURCES / "App" / "Pages.m")
        self.assertIn("SGLockScreenLyricsRow()", pages)
        lock = read(SOURCES / "Shared" / "LockScreenLyrics" / "LockScreenLyrics.x")
        self.assertIn("%hook MPNowPlayingInfoCenter", lock)
        self.assertIn("SGKaraokeDelayMs()", lock)
        self.assertIn("SGKeyLockScreenLyrics", lock)

    def test_per_output_dsp_and_lyrics_delay_wiring(self):
        page = read(SOURCES / "Shared" / "AudioEffects" / "AudioEffectsPage.m")
        self.assertIn("if (section == 0) return 5;   // the switch, Presets, Headphones, Preset per output, Remember per song", page)
        self.assertIn('SGFillCell(cell, @"Preset per output", @"For this output only, while Audio effects are on", nil, nil);', page)
        self.assertIn('if (row == 4) {', page)
        self.assertIn('@selector(perSongToggled:)', page)
        self.assertIn("SGDSPOutputPresetsSummary()", page)
        self.assertIn("SGDSPOutputPresetsPage()", page)
        self.assertIn("path.row == 3", page)
        auto = read(SOURCES / "Shared" / "AudioEffects" / "AutoEq.m")
        self.assertIn('#import "AudioEffectsOutputs.h"', auto)
        self.assertIn("SGDSPOutputChanged(uid, sg_outputName);", auto)
        self.assertLess(auto.index("SGDSPOutputChanged(uid, sg_outputName);"), auto.index("NSDictionary *entry = outputs()[uid];"),
                        "the audio preset applies before the output's AutoEq correction")
        outputs = read(SOURCES / "Shared" / "AudioEffects" / "AudioEffectsOutputs.m")
        for needle in ("SGDSPValuesSnapshot()", "SGDSPRestoreValues(values)", "SGDSPOutputPresetForUID(uid)",
                       "SGDSPLoadBuiltInPreset", "SGDSPLoadUserPreset", "SGDSPLoadUserPreset",
                       "if (!SGDSPSwitch(SGKeyDSP)) SGDSPSetSwitch(SGKeyDSP, YES);",
                       "if (SGDSPSwitch(SGKeyDSP) != master) SGDSPSetSwitch(SGKeyDSP, master);"):
            self.assertIn(needle, outputs)
        page_out = read(SOURCES / "Shared" / "AudioEffects" / "AudioEffectsOutputsPage.m")
        for needle in ('@"Preset per output"', '@"Reset all outputs"', "SGDSPChooseOutputPreset",
                       "SGDSPResetAllOutputPresets", "SGDSPBuiltInPresetNames", "SGDSPUserPresetNames"):
            self.assertIn(needle, page_out)
        self.assertIn("For this output only, while Audio effects are on", page_out)
        presets_m = read(SOURCES / "Shared" / "AudioEffects" / "AudioEffectsPresets.m")
        self.assertIn("NSDictionary<NSString *, id> *SGDSPValuesSnapshot(void)", presets_m)
        self.assertIn("void SGDSPRestoreValues(NSDictionary<NSString *, id> *values)", presets_m)
        self.assertIn("values[SGKeyDSP] = @(SGDSPSwitch(SGKeyDSP));", presets_m)
        self.assertIn("if ([master isKindOfClass:NSNumber.class]) SGDSPSetSwitch(SGKeyDSP, [master boolValue]);", presets_m)
        karaoke = read(SOURCES / "Shared" / "Lyrics" / "KaraokeSource.x")
        for needle in ('#import "LyricsDelayCore.h"', '#import "Shared/AudioEffects/AudioEffectsPresets.h"',
                       "SGLyricsDelayForOutput(SGHidden(SGKeyLyricsDelayPerOutput), SGAutoEqOutputUID(), lyricsDelayMap(), SGInt(SGKeyLyricsDelay, 0))",
                       "SGKeyLyricsDelayByOutput", "SGLyricsDelaysSetting(lyricsDelayMap(), SGAutoEqOutputUID(), ms)",
                       "void SGKaraokeSetDelayMs(NSInteger ms)"):
            self.assertIn(needle, karaoke)
        settings = read(SOURCES / "Shared" / "Lyrics" / "LyricsSettings.m")
        self.assertIn("SGKaraokeSetDelayMs((NSInteger)lround(value))", settings)
        self.assertIn('SGOptionRow(@"Delay per output", @"Each audio output keeps its own delay", SGKeyLyricsDelayPerOutput)', settings)
        pages = read(SOURCES / "App" / "Pages.m")
        self.assertIn("SGLyricsDelayRow(), SGLyricsDelayPerOutputRow()", pages)

    def test_no_duplicate_new_preferences(self):
        keys = ["SGKeyAIBadge", "SGKeyAILikely", "SGKeyDSPOutputPresets", "SGKeyLyricsDelayByOutput",
                "SGKeyLyricsDelayPerOutput", "SGKeyListeningStats", "SGKeyDSPOutputPresets"]
        files = [p for p in SOURCES.rglob("*") if p.is_file() and p.suffix in (".h", ".m", ".x", ".swift")]
        for key in sorted(set(keys)):
            owners = [p.relative_to(SOURCES).as_posix() for p in files if f"#define {key} " in read(p)]
            self.assertEqual(len(owners), 1, f"{key} must be defined once, got {owners}")

    def test_new_shared_keys_use_spotium_namespace(self):
        for rel in ("Shared/AudioEffects/AudioEffectsOutputsCore.h", "Shared/Lyrics/LyricsDelayCore.h",
                    "Shared/ListeningStats/ListeningStats.h", "Shared/AIContent/AIContentCore.h"):
            for line in read(SOURCES / rel).splitlines():
                if line.startswith("#define SGKey"):
                    self.assertIn('@\"spotifyglass.', line, f"{rel}: key outside spotifyglass namespace: {line}")


if __name__ == "__main__":
    unittest.main(verbosity=2)
