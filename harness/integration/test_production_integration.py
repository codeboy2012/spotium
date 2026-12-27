#!/usr/bin/env python3
"""Production integration regression checks for the injected Spotium tweak.

These checks cover the class of defect where a simulator harness can pass while the real
Spotify-injected product is missing, disconnected or out of date:

  * production pages must be built from the real Sources tree and be reachable from Mod Settings;
  * hook code must be in Logos-processed .x files, not plain .m files;
  * settings exposed by look pages must have a real runtime consumer and live refresh path;
  * the compiled arm64 tweak must contain every production source and no harness fixtures;
  * the parity matrix must not claim Spotify-runtime or physical-device evidence it does not have.

Use --static-only (or set SPOTIUM_INTEGRATION_SKIP_BUILD=1) only when no Theos build is available.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "tweak" / "Sources"
OBJ = ROOT / "tweak" / ".theos" / "obj" / "arm64"
DYLIB = ROOT / "tweak" / ".theos" / "obj" / "arm64" / "spotifyglass.dylib"
MATRIX = ROOT / "outputs" / "simulator-tweak-integration" / "feature-parity-matrix.json"

checks = 0
failures: list[str] = []


def check(condition: bool, label: str) -> None:
    global checks
    checks += 1
    if not condition:
        failures.append(label)


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8", errors="replace")


def flat(text: str) -> str:
    return re.sub(r"\s+", " ", text)


def production_sources() -> list[Path]:
    return sorted(p for p in SRC.rglob("*") if p.is_file() and p.suffix in (".m", ".x", ".swift"))


def production_texts() -> dict[str, str]:
    return {str(p.relative_to(SRC)): read(p) for p in production_sources()}


def all_production_text() -> str:
    return "\n".join(production_texts().values())


def definitions(texts: dict[str, str], name: str) -> list[str]:
    pattern = re.compile(rf"\b(?:UIViewController|SGModPage)\s*\*\s*{re.escape(name)}\s*\([^;{{}}]*\)\s*\{{")
    return [path for path, text in texts.items() if pattern.search(text)]


def references(texts: dict[str, str], name: str, exclude_definition: bool = True) -> list[str]:
    found: list[str] = []
    for path, text in texts.items():
        for line in text.splitlines():
            if exclude_definition and re.search(
                rf"^(?:static\s+)?(?:UIViewController|SGModPage)\s*\*\s*{re.escape(name)}\s*\(", line
            ):
                continue
            if re.search(rf"\b{re.escape(name)}\b", line):
                found.append(f"{path}:{line.strip()[:100]}")
    return found


def check_target_membership_and_isolation() -> None:
    sources = production_sources()
    texts = production_texts()
    joined = "\n".join(texts.values())
    makefile = read(ROOT / "tweak" / "Makefile")
    check(len(sources) >= 280, f"expected the full tweak Sources tree, found {len(sources)} source files")
    check("include $(THEOS_MAKE_PATH)/tweak.mk" in makefile, "tweak/Makefile includes Theos tweak.mk")
    check("harness/" not in makefile, "tweak/Makefile does not compile harness paths")
    check(
        re.search(r"spotifyglass_FILES\s*:?=\s*\$\(shell find Sources[^\n]*\.m[^\n]*\.x[^\n]*\.swift", makefile) is not None,
        "tweak/Makefile compiles every .m/.x/.swift under Sources",
    )
    check("filter-out" not in makefile and "wildcard Sources" not in makefile, "tweak build does not exclude Sources files")
    check("UIKit" in makefile and "QuartzCore" in makefile, "tweak links UIKit and QuartzCore")

    required = [
        "App/ModSettings.x", "App/LookPages.m", "App/Pages.m", "App/WorkshopPages.m",
        "App/About/Licenses.m", "Settings/SGModPage.m", "Settings/SGLook.m",
        "Redesigned/Navbar/TabBar.x", "Redesigned/Navbar/Navbar.x",
        "Redesigned/NowPlayingBar/NowPlayingBar.x", "Shared/Player/PlayerState.x",
        "Shared/ListeningStats/ListeningStats.m", "Shared/Workshop/SGWorkshopCatalog.m",
        "Shared/Workshop/SGWorkshopPreset.m", "Shared/Localization/SGLocalization.m",
    ]
    for rel in required:
        check((SRC / rel).is_file(), f"required production source exists: {rel}")

    for rel, text in texts.items():
        if rel.endswith(".m"):
            check(
                not re.search(r"(?m)^\s*%(?:hook|ctor|group|subclass|end)\b", text),
                f"{rel}: Logos directives must be in a .x file, not a plain .m file",
            )
    x_with_hooks = sum(1 for rel, text in texts.items() if rel.endswith(".x") and re.search(r"(?m)^\s*%hook\b", text))
    check(x_with_hooks >= 50, f"Logos hooks present in .x sources ({x_with_hooks} files)")

    for forbidden in (
        "Phase14LookHarness", "phase14lookharness", "SGSearchFixture",
        "store_dump", "phase21ui", "[phase14]", "[harness]",
    ):
        check(forbidden not in joined, f"production source must not contain simulator fixture marker {forbidden!r}")
    check(
        not re.search(r"@(?:interface|implementation)\s+NowPlaying_BarPageImpl\b", joined),
        "production source does not define the harness-only NowPlaying_BarPageImpl class",
    )

    phase14_build = read(ROOT / "harness" / "phase14" / "build.sh")
    for real in ("App/LookPages.m", "Shared/AIContent/AIContent.m", "App/WorkshopPages.m", "Settings/SGModPage.m"):
        check(f'$SRC"/{real}' in phase14_build, f"Phase 14 harness compiles real production source {real}")
    phase21_build = read(ROOT / "harness" / "phase21" / "build_ui.sh")
    for real in ("App/About/Licenses.m", "Settings/SGModPage.m", "Shared/Legal/SGLicenseCatalog.m"):
        check(f'$SRC/{real}' in phase21_build, f"Phase 21 harness compiles real production source {real}")


def check_harness_pages_are_reachable() -> None:
    texts = production_texts()
    phase14_main = read(ROOT / "harness" / "phase14" / "main.m")
    named = re.findall(r"return ([A-Za-z_][A-Za-z0-9_]*)\(\);", phase14_main)
    production_pages = []
    for name in sorted(set(named)):
        if name.startswith("searchFixture"):
            continue
        if definitions(texts, name) or name in ("SGLabsPage", "SGListeningStatsPage", "SGWorkshopPage"):
            production_pages.append(name)
    check(len(production_pages) >= 20, f"Phase 14 harness exercises {len(production_pages)} production page builders")

    for name in production_pages:
        check(bool(definitions(texts, name)), f"harness page {name} is defined in production code")
        refs = references(texts, name)
        if name == "SGLookAIContentPage":
            check(
                "return SGAIContentSettingsPage();" in texts.get("App/LookPages.m", ""),
                "SGLookAIContentPage is a forwarding alias for the production AI content page",
            )
            check(
                bool(references(texts, "SGAIContentSettingsPage")),
                "SGAIContentSettingsPage is wired into production settings",
            )
            continue
        if name in ("SGLookGlassPage", "SGLookCheckmarksPage"):
            check(
                f"return {name}();" in texts.get("App/LookPages.m", ""),
                f"{name} is reached through SGLookAppearanceExtraRows in LookPages.m",
            )
            check(
                any(r.startswith("App/Pages.m:") for r in references(texts, "SGLookAppearanceExtraRows")),
                f"{name} has a production presentation path through Pages.m",
            )
            continue
        check(bool(refs), f"harness page {name} is registered or referenced outside its definition in production")

    for page in ("SGLookTabBarPage", "SGWorkshopPage", "SGListeningStatsPage", "SGLookHomeSettingsPage",
                 "SGLookSearchSettingsPage", "SGLookLibrarySettingsPage", "SGLabsPage"):
        check(
            any(r.startswith("App/ModSettings.x:") for r in references(texts, page)),
            f"{page} is reachable from the production Mod Settings root",
        )
    for page in ("SGLookAccentPickerPage", "SGLookLyricsStylePage", "SGLookLyricsTimingPage",
                 "SGLookLyricsTranslationsPage", "SGLookLyricsPronunciationPage", "SGLookLyricsMeaningsPage",
                 "SGLookVibrationsPage"):
        check(
            any(r.startswith("App/Pages.m:") for r in references(texts, page)),
            f"{page} is composed into the production settings pages in App/Pages.m",
        )
    check(bool(references(texts, "SGRTabPickerPageMake")), "Add a Tab picker is reachable from the navbar editor")
    check(bool(references(texts, "SGLicensesPage")), "Licenses page is reachable from Mod Info")
    check("SGLicensesPage" in read(ROOT / "harness" / "phase21" / "ui_main.m"), "Phase 21 harness exercises SGLicensesPage")


def key_definitions() -> dict[str, tuple[str, str]]:
    found: dict[str, tuple[str, str]] = {}
    for header in SRC.rglob("*.h"):
        text = read(header)
        for match in re.finditer(r'#define\s+((?:SG|SGR)Key[A-Za-z0-9_]+)\s+@"([^"]+)"', text):
            found[match.group(1)] = (match.group(2), str(header.relative_to(SRC)))
    return found


def key_consumers(macro: str, literal: str) -> list[str]:
    consumers: list[str] = []
    needle = f'@"{literal}"'
    macro_re = re.compile(rf"\b{re.escape(macro)}\b")
    for path in production_sources():
        # Headers define keys; only compiled sources are consumers, otherwise every definition
        # would count as a use and unused settings would never be found.
        if path.suffix == ".h":
            continue
        text = read(path)
        if macro_re.search(text) or needle in text:
            consumers.append(str(path.relative_to(SRC)))
    return consumers


def check_settings_wiring() -> None:
    texts = production_texts()
    pages = texts["App/LookPages.m"]
    tabbar_page = pages.split("UIViewController *SGLookTabBarPage(void)", 1)[1].split("\n}\n", 1)[0]
    for needle in (
        'SGOptionRow(@"Fade under the tab bar"', "SGKeyTabBarFade",
        'SGOptionRow(@"Square cover"', "SGKeyMiniSquareCover",
        'SGChoiceRow(@"Mini player controls"', "SGKeyMiniControls",
        'SGOptionRow(@"Artist under the title"', "SGKeyMiniArtist",
        'SGHideRow(@"Icons only"', "SGRKeyNavbarHideLabels",
        'SGOptionRow(@"Apple-style icons"', "SGKeyTabBarAppleIcons",
    ):
        check(needle in tabbar_page, f"Tab bar & mini player page contains {needle!r}")
    check(tabbar_page.count("noRestart = YES") >= 6, "all tab bar and mini player rows apply without a restart")
    check("SGRRefreshTabBar()" in tabbar_page, "tab bar rows refresh the bar through SGRRefreshTabBar")
    check("SGRRefreshNowPlayingBar()" in tabbar_page, "mini player rows refresh the card through SGRRefreshNowPlayingBar")
    check("apply after you restart Spotify" not in tabbar_page, "Tab bar & mini player page has no stale restart-only footer")
    for label, key, runtime_fallback in (
        ("Apple-style icons", "SGKeyTabBarAppleIcons", "SGFlag(SGKeyTabBarAppleIcons, NO)"),
        ("Fade under the tab bar", "SGKeyTabBarFade", "SGFlag(SGKeyTabBarFade, NO)"),
        ("Square cover", "SGKeyMiniSquareCover", "SGFlag(SGKeyMiniSquareCover, NO)"),
        ("Artist under the title", "SGKeyMiniArtist", "SGFlag(SGKeyMiniArtist, NO)"),
    ):
        check(f'SGOptionRow(@"{label}"' in flat(pages) and key in flat(pages),
              f"{label} is an opt-in row matching its off-by-default runtime key")
        check(runtime_fallback in flat(all_production_text()),
              f"{key} runtime fallback is off and matches its opt-in row")

    keys = key_definitions()
    check(len(keys) >= 150, f"settings key definitions are discoverable ({len(keys)})")
    runtime_expected = {
        "SGKeyTabBarFade": "Redesigned/Navbar/TabBar.x",
        "SGKeyMiniArtist": "Redesigned/NowPlayingBar/NowPlayingBar.x",
        "SGKeyMiniSquareCover": "Redesigned/NowPlayingBar/NowPlayingBar.x",
        "SGKeyMiniControls": "Redesigned/NowPlayingBar/NowPlayingBar.x",
        "SGKeyTabBarAppleIcons": "Redesigned/Navbar/Navbar.x",
        "SGRKeyNavbarHideLabels": "Redesigned/Navbar/TabBar.x",
        "SGKeyLyricsKeepAwake": "Shared/Lyrics/LyricsAwake.m",
        "SGKeyHoldSpeed": "Shared/Player/HoldSpeed.m",
        "SGKeyHideSwitchToVideo": "Redesigned/Player/PlayerLyrics.x",
    }
    for macro, runtime in runtime_expected.items():
        check(macro in keys, f"{macro} is defined")
        literal = keys.get(macro, ("", ""))[0]
        check(runtime in key_consumers(macro, literal), f"{macro} is consumed by {runtime}")

    now_playing = texts["Redesigned/NowPlayingBar/NowPlayingBar.x"]
    check("void SGRRefreshNowPlayingBar(void)" in now_playing, "NowPlayingBar.x defines the live refresh entry point")
    check("SGAddPlayerStateObserver" in now_playing, "NowPlayingBar.x observes track changes for the artist line")
    check("applyArtistUnderTitle" in now_playing, "NowPlayingBar.x updates the artist-under-title overlay")
    check("SGRApplyMiniArtistOverlay" in now_playing and "SGFlag(SGKeyMiniArtist, NO)" in now_playing,
          "NowPlayingBar.x delegates artist-under-title to the tested helper with the stored key")
    check("SGRRefreshNowPlayingBar" in read(SRC / "Redesigned/NowPlayingBar/NowPlayingBar.h"), "NowPlayingBar.h declares SGRRefreshNowPlayingBar")
    overlay = texts["Redesigned/NowPlayingBar/SGRMiniArtistOverlay.m"]
    check("v == artist" in overlay and "v == overlay" in overlay,
          "artist overlay excludes its own label from duplicate-artist and title scans")
    check("if (titleText.length) return exact;" in overlay and "wideCount == 1" in overlay,
          "artist overlay only falls back to a single unambiguous wide title label")
    tabbar = texts["Redesigned/Navbar/TabBar.x"]
    fade = texts["Redesigned/Navbar/SGRTabBarFade.m"]
    check("SGFlag(SGKeyTabBarFade, NO)" in tabbar, "TabBar.x reads SGKeyTabBarFade at runtime")
    check("SGRTabBarFadeView" in tabbar and "SGRTabBarFadeView" in fade and "CAGradientLayer" in fade,
          "TabBar.x uses the fade underlay helper with a gradient layer")
    check("userInteractionEnabled = NO" in fade, "tab bar fade does not take touches")
    check("if (!sources.count) return;" not in flat(tabbar) and
          flat(tabbar).count("SGRSyncTabBarFade(stockBar, SGFlag(SGKeyTabBarFade, NO), host)") >= 2,
          "tab bar fade stays synced when the tab item list is empty and after host layout")
    check((ROOT / "harness/phase14/hook_checks.m").is_file() and
          "SGPhase14RunHookChecks" in read(ROOT / "harness/phase14/hook_checks.m") and
          "hooktest" in read(ROOT / "harness/phase14/main.m") and
          "hook_helpers_keep_artist_and_fade" in read(ROOT / "harness/phase14/test_sim.py"),
          "Phase 14 runs executable UIKit tests for both hook helpers")

    app_pages = texts["App/Pages.m"]
    check('SGSwitchRow(@"Keep screen on"' in flat(app_pages) and "SGKeyLyricsKeepAwake" in flat(app_pages),
          "Lyrics page exposes Keep screen on with the default-on key")
    check('SGOptionRow(@"Hold cover for 2× speed"' in flat(app_pages) and "SGKeyHoldSpeed" in flat(app_pages),
          "Player page exposes Hold cover for 2x speed with the opt-in key")
    check("SGHideRow(@\"Switch to video\"" in flat(texts["Native/Player/PlayerSettings.m"]) and
          "SGHideRow(@\"Switch to video\"" in flat(texts["Redesigned/NowPlayingBar/NowPlayingBarSettings.m"]),
          "both looks expose the Switch to video hide row")
    check("SGLyricsAwakeSetOwner" in texts["Redesigned/Player/PlayerLyrics.x"] and
          "SGLyricsAwakeSetOwner" in texts["Redesigned/Lyrics/LyricsPage.x"] and
          "SGLyricsAwakeSetOwner" in texts["Native/Lyrics/LyricsPage.x"] and
          "SGLyricsAwakeSetOwner" in texts["Redesigned/Player/PlayerLandscape.m"],
          "keep-awake ownership is wired to player lyrics, both full-screen pages and landscape lyrics")
    check("SGHoldSpeedAttach" in texts["Native/Player/PlayerGestures.x"] and
          "SGHoldSpeedAttach" in texts["Redesigned/Player/PlayerGestures.x"] and
          "SGHoldSpeedCancel" in texts["Redesigned/Player/PlayerLyrics.x"],
          "hold-speed gesture is wired under both looks and cancelled when the player closes")
    check("SGApplyHideSwitchToVideo" in texts["Native/Player/PlayerDeclutter.x"] and
          "SGApplyHideSwitchToVideo" in texts["Redesigned/Player/PlayerLyrics.x"],
          "Switch to video chip hiding is wired under both looks")
    lyrics_sources = texts["Shared/LyricsSources/LyricsSources.m"]
    check('make(@"petitlyrics"' in lyrics_sources and 'make(@"genius"' in lyrics_sources and
          lyrics_sources.index('make(@"lrclib"') < lyrics_sources.index('make(@"petitlyrics"') < lyrics_sources.index('make(@"genius"'),
          "PetitLyrics and Genius are appended after LRCLIB in the production lyrics chain")
    check('make(@"qqmusic"' in lyrics_sources and 'make(@"kugou"' in lyrics_sources and
          lyrics_sources.index('make(@"petitlyrics"') < lyrics_sources.index('make(@"qqmusic"') <
          lyrics_sources.index('make(@"kugou"') < lyrics_sources.index('make(@"genius"'),
          "QQ Music and KuGou join the production lyrics chain before the untimed Genius fallback")
    check("defaultOrder()" in lyrics_sources and "legacy.count ? legacy : defaultOrder()" in flat(lyrics_sources),
          "fresh installs enable the default provider order while stored orders and legacy choices stay intact")
    check('make(@"amll"' in lyrics_sources and 'make(SGSpicyLyricsKey' in lyrics_sources and
          lyrics_sources.index('make(SGSpicyLyricsKey') < lyrics_sources.index('make(@"binilyrics"') <
          lyrics_sources.index('make(@"amll"') < lyrics_sources.index('make(@"musixmatch"'),
          "AMLL and Spicy Lyrics join the production lyrics chain as id-only providers")
    check("SGLyricsIsSpotifyID" in texts["Shared/LyricsSources/SGTTML.m"] and
          'role isEqualToString:@"x-translation"' in texts["Shared/LyricsSources/SGTTML.m"] and
          "SGLyricsPronunciation" in texts["Shared/LyricsSources/SGTTML.m"] and
          "SGLyricsBareText" in texts["Shared/LyricsSources/SGTTML.m"],
          "SGTTML.m supports AMLL inline translation/roman spans and shared pronunciation helpers")
    check("https://api.amll.dev/v1/lyrics/get" in texts["Shared/LyricsSources/AMLL.m"] and
          "SGLyricsGetJSONReply" in texts["Shared/LyricsSources/AMLL.m"] and
          "https://api.spicylyrics.org/v1/lyrics/" in texts["Shared/LyricsSources/SpicyLyrics.m"] and
          "SGSpicyLyricsKeyProblem" in texts["Shared/LyricsSources/SpicyLyrics.m"] and
          "SGSpicyLyricsKeyRow" in texts["Shared/Lyrics/LyricsSettings.m"],
          "AMLL and Spicy Lyrics providers, key validation/row and reply-aware HTTP helper are wired")
    check("SGLyricsCreditRequired" in texts["Shared/LyricsSources/LyricsSources.m"] and
          "SGLyricsCreditLinks" in texts["Shared/LyricsSources/LyricsSources.m"] and
          "SGLyricsCreditRequired(source)" in texts["Redesigned/Lyrics/SGRKaraokeView.m"] and
          "openCreditLinks" in texts["Redesigned/Lyrics/SGRKaraokeView.m"] and
          "SGLyricsOpenCreditLinks" not in texts["Shared/LyricsSources/LyricsSources.m"] and
          "SGLyricsCreditRequired(SGLyricsCreditFor(trackID))" in texts["Shared/LockScreenLyrics/LockScreenLyrics.x"] and
          "SGLyricsCreditRequired(SGLyricsCreditFor(trackID))" in texts["Shared/LiveActivity/LiveActivity.x"],
          "required credits and tappable credit links are wired into the lyrics view while unattributed surfaces omit them")
    check("SGLyricsPieceLines" in texts["Shared/LyricsSources/LyricsExtraParsers.m"] and
          "SGKuGouLines" in texts["Shared/LyricsSources/LyricsExtraParsers.m"] and
          "SGLyricsMatchKey" in texts["Shared/LyricsSources/LyricsExtraParsers.m"] and
          "SGLyricsLRCResult" in texts["Shared/LyricsSources/LrcLib.m"] and
          "SGLyricsPieceLines(yrc, NO)" in texts["Shared/LyricsSources/NetEase.m"],
          "QQ Music/KuGou shared helpers are compiled and used by the production providers")
    on_device = texts.get("Shared/LyricsTranslation/OnDeviceTranslation.swift", "")
    check(bool(on_device) and "@objc(SGOnDeviceTranslation)" in on_device and
          "import Translation" in on_device and "import FoundationModels" in on_device and
          "not available in this build" not in texts["Shared/LyricsTranslation/LyricsTranslation.m"],
          "on-device translation is the Vitrine-derived Swift implementation, not the old placeholder")
    clean_links = texts["Shared/Privacy/CleanLinks.x"]
    check('SGSwitchRow(@"Clean shared links"' in flat(texts["Shared/Privacy/PrivacySettings.m"]) and
          "SGKeyCleanLinks" in flat(texts["Shared/Privacy/PrivacySettings.m"]) and
          "%hook _UIConcretePasteboard" in clean_links and
          "%hook UIActivityViewController" in clean_links and
          "SGCleanLinkURL" in texts["Shared/Privacy/CleanLinks.m"],
          "Clean shared links setting, pasteboard and share-sheet hooks are wired")
    check('SGOptionRow(@"Game Mode"' in flat(app_pages) and "SGKeyGameMode" in flat(app_pages) and
          "SGGameModeSettingsChanged" in flat(app_pages) and
          "%hook AVAudioSession" in texts["Shared/Player/GameMode.x"] and
          "SGGameModeAdjustedOptions" in texts["Shared/Player/GameMode.m"],
          "Game Mode setting and AVAudioSession hook are wired")

    lock_header = read(SRC / "Shared/LockScreenLyrics/LockScreenLyrics.h")
    lock_source = texts["Shared/LockScreenLyrics/LockScreenLyrics.x"]
    lock_page = pages.split("UIViewController *SGLookLockScreenLyricsPage(void)", 1)[1].split("\n}\n", 1)[0]
    check("SGLockScreenLyricsSettingsChanged" in lock_header,
          "lock-screen lyrics declares the live settings refresh entry point")
    check("if (!SGFlag(SGKeyLockScreenLyrics, NO)) return;" not in flat(lock_source) and
          "%init;" in lock_source and "SGLockScreenLyricsSettingsChanged" in lock_source,
          "lock-screen lyrics installs its hooks at launch and checks the switch at runtime")
    check("SGLockScreenLyricsSettingsChanged()" in lock_page and "noRestart = YES" in lock_page,
          "lock-screen lyrics page refreshes live for its switch, split and gap")
    for rel in ("Shared/Lyrics/LyricsSettings.m", "Shared/Workshop/SGWorkshopLockScreenAdapter.m",
                "Shared/Workshop/SGWorkshopPreset.m"):
        check("SGLockScreenLyricsSettingsChanged" in texts[rel],
              f"{rel} calls the lock-screen lyrics live refresh")
    check("requiresRestart" not in all_production_text() and
          "SGLookNoteRestartNeededFor(SGKeyLockScreenLyrics)" not in texts["App/WorkshopPages.m"],
          "Workshop lock-screen styles apply live without a false restart marker or dead restart field")
    for dead in ("SGVibrationsSections", "SGRTabPickerPageLegacy", "SGNavbarEditorPage", "SGRNavbarEditorPage",
                 "SGSetPlayerLyricsOnly", "SGUnstableRow"):
        check(dead not in all_production_text(), f"dead duplicate {dead} is removed from production sources")
    check("SGLookVibrationsPage" in pages and "SGHapticsStrength" in pages and
          "SGHapticsStrength" in texts["Shared/Haptics/HapticsSettings.m"] and
          "SGMusicHapticsFollows" in texts["Shared/Haptics/HapticsSettings.m"],
          "the production Vibrations page owns the settings UI and shares the haptics helpers")
    # Row builders pinned by historical Phase 13/17 source-contract checks stay as a deliberate
    # compatibility exemption: production pages build their rows inline and never call them.
    legacy_row_builders = {
        "SGLyricsWordTimingRow": ("tweak/Sources/Shared/Lyrics/Lyrics.h", "Shared/Lyrics/LyricsSettings.m"),
        "SGLyricsRomanisedRow": ("tweak/Sources/Shared/Lyrics/Lyrics.h", "Shared/Lyrics/LyricsSettings.m"),
        "SGLyricsMeaningsRow": ("tweak/Sources/Shared/LyricsMeanings/Meanings.h", "Shared/LyricsMeanings/Meanings.m"),
    }
    for symbol, (header, implementation) in legacy_row_builders.items():
        check(symbol in (ROOT / header).read_text(encoding="utf-8"),
              f"legacy row builder {symbol} stays declared for contract checks")
        call_sites = [path for path, text in texts.items()
                      if path != implementation and re.search(rf"\b{re.escape(symbol)}\b", text)]
        check(not call_sites, f"legacy row builder {symbol} has no production call site")

    legacy_allowlist = {
        "SGKeyPlayerLyricsOnly": "legacy pre-redesign welcome-tour key; no runtime reader and no UI control",
    }
    for macro, (literal, header) in sorted(keys.items()):
        consumers = key_consumers(macro, literal)
        # A macro can be an alias whose shared literal is consumed under another key name.
        siblings = [other for other, (lit, _) in keys.items() if other != macro and lit == literal and key_consumers(other, literal)]
        if macro in legacy_allowlist:
            check(not consumers, f"{macro} stays an unused legacy key unless it is deliberately wired again")
            check(macro not in pages and macro not in tabbar_page, f"{macro} has no fake UI control")
            continue
        check(bool(consumers or siblings), f"settings key {macro} ({literal}) has a production consumer")
        if siblings and not consumers:
            check(True, f"alias {macro} shares a consumed literal ({header})")


def run(cmd: list[str]) -> tuple[int, str]:
    proc = subprocess.run(cmd, text=True, capture_output=True)
    return proc.returncode, proc.stdout + proc.stderr


def check_compiled_tweak() -> None:
    if os.environ.get("SPOTIUM_INTEGRATION_STATIC_ONLY") == "1":
        print("SKIP compiled tweak checks (static-only)")
        return
    check(DYLIB.is_file(), f"compiled arm64 dylib exists: {DYLIB.relative_to(ROOT)}")
    if not DYLIB.is_file():
        return
    code, kind = run(["file", str(DYLIB)])
    check(code == 0 and "Mach-O 64-bit" in kind and "arm64" in kind, "compiled tweak is an arm64 Mach-O dylib")

    sources = production_sources()
    missing = []
    stale = []
    for source in sources:
        rel = source.relative_to(ROOT / "tweak")
        folder = OBJ / rel.parent
        candidates = list(folder.glob(source.name + ".*.o")) if folder.is_dir() else []
        if not candidates:
            missing.append(str(rel))
            continue
        if max(p.stat().st_mtime for p in candidates) + 1.0 < source.stat().st_mtime:
            stale.append(str(rel))
    check(not missing, f"every production source has an arm64 object ({len(missing)} missing)")
    if missing:
        print("  missing objects: " + ", ".join(missing[:8]))
    check(not stale, f"every production object is at least as new as its source ({len(stale)} stale)")
    if stale:
        print("  stale objects: " + ", ".join(stale[:8]))

    nsymbols_req = [
        "_SGLookAccentPickerPage", "_SGLookGlassPage", "_SGLookCheckmarksPage", "_SGLookTabBarPage",
        "_SGWorkshopPage", "_SGListeningStatsPage", "_SGAIContentSettingsPage",
        "_SGLicensesPage", "_SGRRefreshTabBar", "_SGRRefreshNowPlayingBar",
        "_SGRApplyMiniArtistOverlay", "_SGRSyncTabBarFade",
        "_OBJC_CLASS_$_SGRTabBarFadeView",
        "_SGLyricsAwakeWanted", "_SGLyricsAwakeSetOwner", "_SGLyricsAwakeRefresh",
        "_SGHoldSpeedZoneAt", "_SGHoldSpeedAttach", "_SGHoldSpeedCancel",
        "_SGApplyHideSwitchToVideo",
        "_SGGeniusSongID", "_SGGeniusEmbedRows", "_SGGeniusAsk",
        "_SGPetitLyricsSongs", "_SGPetitLyricsLineStarts", "_SGPetitLyricsAsk",
        "_SGQQMusicAsk", "_SGKuGouAsk", "_SGLyricsLRCResult", "_SGLyricsPieceLines",
        "_SGAMLLAsk", "_SGSpicyLyricsAsk", "_SGSpicyLyricsKeyRow", "_SGLyricsGetJSONReply",
        "_SGLyricsCreditRequired", "_SGLyricsCreditLinks",
        "_SGLyricsIsSpotifyID", "_SGLyricsBareText", "_SGLyricsPronunciation", "_SGTTMLLines",
        "_SGKuGouLines", "_OBJC_CLASS_$_SGOnDeviceTranslation",
        "_SGCleanLinkURL", "_SGGameModeAdjustedOptions", "_SGLockScreenLyricsSettingsChanged",
        "_SGKaraokePlaybackSpeed", "_SGKaraokeClockNext", "_SGKaraokeAccessibleLineText",
        "_SGLyricsOrderDidChangeNotification", "_SGPlayerStateChangeKey",
    ]
    code, nm = run(["nm", "-gU", str(DYLIB)])
    check(code == 0, "nm reads the compiled dylib")
    for symbol in nsymbols_req:
        check(re.search(rf"\b{re.escape(symbol)}\b", nm) is not None, f"compiled dylib exports {symbol}")
    for symbol in ("_SGNavbarEditorPage", "_SGRNavbarEditorPage", "_SGVibrationsSections",
                   "_OBJC_CLASS_$_SGRTabPickerPageLegacy", "_SGSetPlayerLyricsOnly", "_SGUnstableRow"):
        check(re.search(rf"\b{re.escape(symbol)}\b", nm) is None, f"compiled dylib no longer exports dead symbol {symbol}")

    strings = run(["strings", "-a", str(DYLIB)])[1]
    for literal in (
        "spotifyglass.redesign.tabBar.fade",
        "spotifyglass.redesign.miniPlayer.artistUnderTitle",
        "spotifyglass.redesign.miniPlayer.squareCover",
        "spotifyglass.redesign.miniPlayer.controls",
        "spotifyglass.redesign.tabBar.appleIcons",
        "spotifyglass.lyrics.keepAwake",
        "spotifyglass.player.holdSpeed",
        "spotifyglass.hide.switchToVideo",
        "https://p1.petitlyrics.com/api/GetPetitLyricsData.php",
        "https://genius.com/songs/",
        "spotifyglass.cleanLinks",
        "spotifyglass.gamemode",
    ):
        check(literal in strings, f"compiled dylib contains settings key {literal}")
    for fixture in ("Phase14LookHarness", "SGSearchFixtureAccentPage", "phase21-ui-result.txt"):
        check(fixture not in strings, f"compiled dylib does not contain harness fixture {fixture}")


def check_parity_matrix() -> None:
    check(MATRIX.is_file(), f"parity matrix exists: {MATRIX.relative_to(ROOT)}")
    if not MATRIX.is_file():
        return
    data = json.loads(read(MATRIX))
    features = data.get("features")
    check(isinstance(features, list) and len(features) >= 40, "parity matrix inventories simulator-to-tweak features")
    if not isinstance(features, list):
        return
    allowed = {
        "Integrated", "Partially integrated", "Simulator-only", "Disconnected",
        "Outdated", "Broken", "Blocked", "Unverified",
    }
    levels = {"Source", "Build", "Host test", "Simulator", "Spotify runtime", "Physical device"}
    ids = set()
    counts = {status: 0 for status in allowed}
    levels_seen = {level: 0 for level in levels}
    for feature in features:
        fid = feature.get("id", "?")
        check(bool(feature.get("id")), f"feature {fid} has an id")
        check(fid not in ids, f"feature id {fid} is unique")
        ids.add(fid)
        status = feature.get("status")
        check(status in allowed, f"{fid}: status {status!r} is allowed")
        if status in allowed:
            counts[status] += 1
        verification = feature.get("verification", {})
        level = verification.get("level")
        check(level in levels, f"{fid}: verification level {level!r} is on the evidence scale")
        if level in levels:
            levels_seen[level] += 1
        for field in ("name", "category", "initialization_path", "registration_path", "spotify_connection", "gaps"):
            check(bool(str(feature.get(field, "")).strip()), f"{fid}: {field} is recorded")
        for field in ("simulator_implementation", "tweak_implementation", "dependencies"):
            check(feature.get(field) not in (None, "", []), f"{fid}: {field} is recorded")
        impls = feature.get("tweak_implementation")
        if isinstance(impls, list):
            for impl in impls:
                check(isinstance(impl, str) and (ROOT / impl).exists(), f"{fid}: implementation path exists: {impl}")
        check(isinstance(feature.get("newly_integrated"), bool), f"{fid}: newly_integrated is boolean")
        if feature.get("newly_integrated"):
            check(status == "Integrated", f"{fid}: newly integrated feature is Integrated")
        evidence = verification.get("evidence") if isinstance(verification, dict) else None
        check(evidence not in (None, "", []), f"{fid}: verification evidence is recorded")
        if isinstance(evidence, list):
            for item in evidence:
                check(isinstance(item, str) and (ROOT / item).exists(), f"{fid}: evidence path exists: {item}")
        if level in ("Spotify runtime", "Physical device"):
            check(bool(feature.get("runtime_evidence")), f"{fid}: {level} claim has explicit runtime evidence")

    summary = data.get("summary", {})
    check(summary.get("total_features") == len(features), "parity summary total matches feature rows")
    for status in allowed:
        check(summary.get(status, 0) == counts[status], f"parity summary {status} count matches rows")
    check(sum(summary.get("by_status", {}).values()) == len(features), "parity by_status covers every feature")
    check(summary.get("verified_inside_spotify", 0) == levels_seen["Spotify runtime"],
          "verified_inside_spotify equals features with Spotify runtime evidence")
    check(summary.get("verified_on_physical_device", 0) == levels_seen["Physical device"],
          "verified_on_physical_device equals features with physical-device evidence")
    check(summary.get("verified_inside_spotify", 0) == 0, "no feature falsely claims Spotify runtime verification")
    check(summary.get("verified_on_physical_device", 0) == 0, "no feature falsely claims physical-device verification")
    gate = summary.get("foundation_gate", {})
    check(gate.get("complete") == 32 and gate.get("required") == 77 and gate.get("unmet") == 45,
          "foundation gate remains 32/77 complete with 45 unmet")
    check(str(gate.get("status", "")).upper() == "BLOCKED", "foundation gate remains BLOCKED")
    target = data.get("target", {})
    check(target.get("spotify") == "9.2.4" and target.get("build") == "920402656",
          "parity target remains Spotify 9.2.4 build 920402656")
    unsupported = target.get("unsupported", [])
    check(isinstance(unsupported, list) and "9.2.8" in unsupported, "Spotify 9.2.8 stays unsupported")
    by_status = summary.get("by_status", {})
    check(by_status.get("Integrated") == counts["Integrated"], "Integrated count agrees with rows")
    check(by_status.get("Blocked") == counts["Blocked"], "Blocked count agrees with rows")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--static-only", action="store_true", help="skip compiled dylib checks")
    args = parser.parse_args()
    if args.static_only:
        os.environ["SPOTIUM_INTEGRATION_STATIC_ONLY"] = "1"
    check_target_membership_and_isolation()
    check_harness_pages_are_reachable()
    check_settings_wiring()
    check_compiled_tweak()
    check_parity_matrix()
    passed = checks - len(failures)
    print(f"integration checks: {passed} passed, {len(failures)} failures")
    for failure in failures:
        print(f"FAIL: {failure}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
