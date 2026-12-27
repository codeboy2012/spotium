#!/usr/bin/env python3
"""Phase 14 simulator interaction tests for the rendered look pages.

Runs the built Phase14LookHarness app on a booted iOS simulator and checks real control actions,
stored preferences, restart bookkeeping, live rows and the Add a Tab flow through the app's own
log output. These verify the settings UI and local wiring against stubs; they do not run Spotify.
"""
from __future__ import annotations

import os
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BUNDLE = "com.vojta.phase14lookharness"


def simctl(*args: str, check: bool = True) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["xcrun", "simctl", *args], check=check, text=True, capture_output=True)


def booted_udid() -> str:
    wanted = os.environ.get("PHASE14_SIM_UDID")
    devices = simctl("list", "devices", "booted").stdout.splitlines()
    for line in devices:
        match = re.search(r"\(([0-9A-F-]{36})\) \(Booted\)", line)
        if match:
            if wanted and match.group(1) != wanted:
                continue
            return match.group(1)
    return ""


def run_case(udid: str, name: str, args: list[str], checks: list[tuple[str, bool | int]]) -> list[str]:
    launched = simctl("launch", "--terminate-running-process", udid, BUNDLE, *args)
    pid_match = re.search(r":\s*(\d+)\s*$", launched.stdout.strip().splitlines()[-1] if launched.stdout.strip() else "")
    if not pid_match:
        raise RuntimeError(f"could not parse pid from simctl launch: {launched.stdout!r} {launched.stderr!r}")
    pid = pid_match.group(1)
    actions = [a for a in args if "=" in a or a == "dump"]
    wait = 1.2 + 0.7 * max(0, len(actions) - 1) + 1.0
    time.sleep(wait)
    show = simctl("spawn", udid, "log", "show", "--last", f"{int(wait + 10)}s", "--style", "compact",
                  "--predicate", 'process == "Phase14LookHarness"', check=False)
    lines = []
    for line in show.stdout.splitlines():
        if "Phase14LookHarness[" not in line or f"[{pid}:" not in line:
            continue
        if "[phase14]" in line or "[harness]" in line or "[spotifyglass]" in line:
            lines.append(line)
    text = "\n".join(lines)
    failures = []
    for check, expectation in checks:
        if isinstance(expectation, bool):
            ok = expectation == (check in text)
        elif isinstance(expectation, int):
            ok = sum(1 for line in lines if check in line) == expectation
        else:
            ok = expectation in text
        if not ok:
            failures.append(f"  expected {check!r} ({expectation!r}) in output")
    print(f"{'PASS' if not failures else 'FAIL'} {name}")
    for failure in failures:
        print(failure)
    if failures:
        print("  --- captured output ---")
        for line in lines[-18:]:
            print("  " + line)
    return failures


CASES: list[tuple[str, list[str], list[tuple[str, bool | int]]]] = [
    ("accent_swatch_restart", ["page=accent", "swatch=0.0:1", "dump"], [
        ("[phase14] stored spotifyglass.redesign.accent = 16726876", True),
        ("[phase14] stored spotifyglass.redesign.accent.auto = 0", True),
        ("count=1 title=1 change needs a restart", True),
        ("restartBar not shown", False),
        ("[phase14] lookAccent=#FF3B5C", True),
        ("dock=1", True),
        ("restartBarAboveDock=1", True),
    ]),
    ("default_accent_is_reference_red", ["page=accent", "dump"], [
        ("[phase14] lookAccent=#FF375F", True),
        ("dock=1", True),
        ("dockInsetBottom=112", True),
    ]),
    ("back_button_returns_to_root", ["page=home", "tap=24,84", "dump"], [
        ("hits _UIButtonBarButton", True),
        ("dump top=SGModPage sections=0", True),
    ]),
    ("accent_counts_changes_once", ["page=accent", "swatch=0.0:1", "toggle=1.0", "toggle=1.0", "dump"], [
        ("[phase14] stored spotifyglass.redesign.accent = 16726876", True),
        ("[phase14] stored spotifyglass.redesign.accent.auto = 0", True),
        ("count=2 title=2 changes need a restart", True),
        ("restartBar not shown", False),
    ]),
    ("accent_automatic_switch", ["page=accent", "toggle=1.0", "dump"], [
        ("[phase14] stored spotifyglass.redesign.accent.auto = 1", True),
        ("count=1 title=1 change needs a restart", True),
    ]),
    ("timing_delay_slider", ["page=timing", "slider=1.0:500", "dump"], [
        ("[phase14] stored spotifyglass.lyricsDelay = 500", True),
        ("restart=0 count=0", True),
        ("restartBar not shown", True),
    ]),
    ("timing_mode_pills", ["page=timing", "pill=0.0:1", "dump"], [
        ("[phase14] stored spotifyglass.lyrics.wordTiming = 1", True),
        ("[phase14] stored spotifyglass.lyricsSimulateWords = 1", True),
        ("restart=0 count=0", True),
    ]),
    ("vibrations_live_no_restart", ["page=vibrations", "toggle=0.0", "toggle=2.0", "dump"], [
        ("[phase14] stored spotifyglass.haptics.controls = 0", True),
        ("[phase14] stored spotifyglass.haptics.music = 1", True),
        ("[harness] music haptics 1", True),
        ("restart=0 count=0", True),
        ("restartBar not shown", True),
    ]),
    ("library_filter_chips_default_on_toggle", ["page=library", "toggle=0.0", "dump"], [
        ("section 0 [SHOW IN LIBRARY]: Filter chips", True),
        ("[phase14] stored spotifyglass.redesign.library.filterChips = 0", True),
        ("restart=0 count=0", True),
        ("restartBar not shown", True),
    ]),
    ("library_filter_chips_relaunch_keeps_off", ["page=library", "keep", "dump"], [
        ("[phase14] stored spotifyglass.redesign.library.filterChips = 0", True),
        ("restart=0 count=0", True),
        ("restartBar not shown", True),
    ]),
    ("labs_local_files_flag_toggle", ["page=labs", "toggle=1.0", "dump"], [
        ("section 1 [Library]: Local files from the Files app", True),
        ("[phase14] stored spotifyglass.flag.ios-feature-localfiles.documents_enabled = 1", True),
        ("restart=0 count=0", True),
    ]),
    ("lock_screen_live_rows", ["page=lock", "toggle=0.0", "toggle=0.1", "dump"], [
        ("[phase14] stored spotifyglass.lockScreenLyrics = 1", True),
        ("[phase14] stored spotifyglass.lockScreenLyrics.splitLines = 0", True),
        ("Split long lines", True),
        ("Gap between lines", True),
        ("restart=0 count=0", True),
    ]),
    ("home_live_setting", ["page=home", "toggle=0.0", "dump"], [
        ("[phase14] stored spotifyglass.redesign.home.shortcuts = 0", True),
        ("restart=0 count=0", True),
        ("restartBar not shown", True),
    ]),
    ("pronunciation_alphabet_hangul", ["page=pronunciation", "select=0.1", "select=0.1", "dump"], [
        ("[phase14] page pronunciation -> SGModPage", True),
        ("[phase14] selected 0.1 -> SGChoicePage", True),
        ("[phase14] stored spotifyglass.lyrics.alphabet = 1", True),
        ("restart=0 count=0", True),
    ]),
    ("settings_search_finds_appearance_row", ["page=settingssearch", "search=accent", "dump"], [
        ("[phase14] searched accent", True),
        ("section 0 [Mod Settings › Appearance]: Accent colour", True),
    ]),
    ("settings_search_opens_page_row", ["page=settingssearch", "search=accent", "select=0.0", "dump"], [
        ("[phase14] selected 0.0 -> SGSearchFixtureAccentPage", True),
    ]),
    ("settings_search_opens_root_for_switch", ["page=settingssearch", "search=redesigned", "dump", "select=0.0", "dump"], [
        ("section 0 [Mod Settings › Appearance]: Redesigned UI", True),
        ("[phase14] selected 0.0 -> SGSearchFixtureRootPage", True),
    ]),
    ("settings_search_nested_result_opens_subpage", ["page=settingssearch", "search=hangul", "dump", "select=0.0", "dump"], [
        ("section 0 [Player › Pronunciation]: Alphabet", True),
        ("[phase14] selected 0.0 -> SGSearchFixturePronunciationPage", True),
        ("[phase14] dump top=SGSearchFixturePronunciationPage", True),
    ]),
    ("settings_search_no_match", ["page=settingssearch", "search=zzzz", "dump"], [
        ("No matching settings", True),
    ]),
    ("tabbar_refreshes_live", ["page=tabbar", "toggle=0.0", "toggle=0.1", "dump"], [
        ("[phase14] stored spotifyglass.redesign.navbar.hideLabels = 1", True),
        ("[phase14] stored spotifyglass.redesign.tabBar.appleIcons = 1", True),
        ("[harness] refresh tab bar", 2),
        ("restart=0 count=0", True),
    ]),
    ("tabbar_fade_follows_live", ["page=tabbar", "toggle=0.2", "dump"], [
        ("section 0 [TAB BAR]: Icons only", True),
        ("Fade under the tab bar", True),
        ("[phase14] stored spotifyglass.redesign.tabBar.fade = 1", True),
        ("[harness] refresh tab bar", 1),
        ("restart=0 count=0", True),
    ]),
    ("mini_artist_and_cover_follow_live", ["page=tabbar", "toggle=1.0", "toggle=1.2", "dump"], [
        ("section 1 [MINI PLAYER]: Square cover", True),
        ("Artist under the title", True),
        ("[phase14] stored spotifyglass.redesign.miniPlayer.squareCover = 1", True),
        ("[phase14] stored spotifyglass.redesign.miniPlayer.artistUnderTitle = 1", True),
        ("[harness] refresh now playing bar", 2),
        ("restart=0 count=0", True),
    ]),
    ("hook_helpers_keep_artist_and_fade", ["hooktest"], [
        ("[harness] hook checks: PASS", True),
        ("0 failures", True),
        ("[harness] FAIL", False),
        ("artist overlay stays visible after repeated layout pass", True),
        ("fade covers the glass host frame", True),
    ]),
    ("ai_badge_and_live_likely_row", ["page=ai", "toggle=0.0", "toggle=0.1", "dump"], [
        ("[phase14] stored spotifyglass.ai.artistBadge = 1", True),
        ("[phase14] stored spotifyglass.ai.likelyBadge = 1", True),
        # Phase 21 card switches measure their wrapped note (76pt for this two-line subtitle).
        ("AI badge (76pt), Include likely AI (53pt)", True),
        ("count=1 title=1 change needs a restart", True),
        ("restartBar not shown", False),
    ]),
    ("checkmarks_mark_choice_restart", ["page=checkmarks", "select=0.1", "dump"], [
        ("[phase14] stored spotifyglass.appearance.checkmarks = 1", True),
        ("Filled badge", True),
        ("Dot", True),
        ("count=1 title=1 change needs a restart", True),
        ("restartBar not shown", False),
    ]),
    ("glass_edge_pill_restart", ["page=glass", "pill=2.0:1", "dump"], [
        ("[phase14] stored spotifyglass.appearance.topEdge = 1", True),
        ("count=1 title=1 change needs a restart", True),
        ("restartBar not shown", False),
    ]),
    ("addtab_link_picker_and_add", ["page=addtab", "select=0.1", "select=0.0", "select=2.0", "dump"], [
        ("[phase14] page addtab -> SGRTabPickerPage", True),
        ("[harness] set navbar layout", True),
        ("[harness] navbar entry Home -> spotify:home (home)", True),
        ("[spotifyglass] navbar: added tab (home)", True),
    ]),
    ("sleep_timer_quick_action", ["page=sleep", "select=1.0", "dump"], [
        ("[harness] sleep timer mode=1 seconds=900", True),
        ("restart=0 count=0", True),
    ]),
    ("updates_check_action", ["page=updates", "select=0.0", "dump"], [
        ("[harness] update check force=1", True),
    ]),
    ("backup_export_and_reset_actions", ["page=backup", "select=0.0", "select=1.0", "dump"], [
        ("[harness] export settings", True),
        ("[harness] confirm reset", True),
    ]),
    ("font_choice_stores_value", ["page=font", "select=0.2", "dump"], [
        ("[phase14] stored spotifyglass.font = 2", True),
    ]),
    ("accent_persists_across_launch", ["page=accent", "swatch=0.0:1", "dump"], [
        ("[phase14] stored spotifyglass.redesign.accent = 16726876", True),
        ("count=1 title=1 change needs a restart", True),
        ("restartBar not shown", False),
    ]),
    ("relaunch_keeps_accent_and_clears_pending_restart", ["page=accent", "keep", "dump"], [
        ("[phase14] stored spotifyglass.redesign.accent = 16726876", True),
        ("restart=0 count=0", True),
        ("restartBar not shown", True),
    ]),
    ("glass_persists_across_launch", ["page=glass", "pill=2.0:1", "dump"], [
        ("[phase14] stored spotifyglass.appearance.topEdge = 1", True),
    ]),
    ("relaunch_keeps_setting_and_clears_pending_restart", ["page=glass", "keep", "dump"], [
        ("[phase14] stored spotifyglass.appearance.topEdge = 1", True),
        ("restart=0 count=0", True),
        ("restartBar not shown", True),
    ]),
    ("glass_surface_switches_restart", ["page=glass", "toggle=1.1", "toggle=1.2", "dump"], [
        ("[phase14] stored spotifyglass.appearance.glassTabBar = 0", True),
        ("[phase14] stored spotifyglass.appearance.glassNowPlaying = 0", True),
        ("count=2 title=2 changes need a restart", True),
        ("restartBar not shown", False),
    ]),
    ("glass_master_off_restarts_and_disables_dependents", ["page=glass", "toggle=0.0", "dump"], [
        ("[phase14] stored spotifyglass.appearance.liquidGlass = 0", True),
        ("count=1 title=1 change needs a restart", True),
        ("section 1 [Surfaces]: Spotify glass", True),
        ("Glass now playing bar", True),
        ("Glass playlist", True),
        ("restartBar not shown", False),
    ]),
    ("glass_native_look_hides_surface_rows", ["page=glass", "set=spotifyglass.redesign:false", "dump"], [
        ("[phase14] stored spotifyglass.redesign = 0", True),
        ("section 1 [Surfaces]: Surface glass", True),
        ("Glass now playing bar", False),
        ("Glass playlist", False),
        ("Search glass", False),
        ("Reset Liquid Glass options", False),
    ]),
    ("glass_reset_restores_defaults", ["page=glass", "toggle=0.0", "select=4.0", "dump"], [
        ("[phase14] stored spotifyglass.appearance.liquidGlass = 1", True),
        ("restartBar not shown", False),
    ]),
    ("workshop_page_opens_as_mod_page", ["page=workshop", "dump"], [
        ("[phase14] page workshop -> SGModPage", True),
        ("section 0 [Content]: Shaders", True),
        ("Lyrics shaders", True),
        ("Tab-bar styles", True),
        ("Lock-screen styles", True),
        ("Presets", True),
        ("Audio presets", True),
        ("section 1 [Workshop status]:", True),
        ("Reload local content", True),
        ("Problem reports", True),
        ("restart=0 count=0", True),
    ]),
    ("workshop_apply_lyrics_style", ["page=workshop", "open=0.1", "select=0.1", "dump"], [
        ("[phase14] stored spotifyglass.lyrics.style = 1", True),
        ("[phase14] stored spotifyglass.workshop.selected.lyrics-shaders = lyrics-shaders/pillars", True),
        ("[phase14] selected 0.1 -> SGModPage", True),
    ]),
    ("workshop_apply_tabbar_style", ["page=workshop", "open=0.2", "select=0.2", "dump"], [
        ("[phase14] stored spotifyglass.redesign.navbar.hideLabels = 1", True),
        ("[phase14] stored spotifyglass.redesign.tabBar.appleIcons = 0", True),
        ("[phase14] stored spotifyglass.workshop.selected.tab-bar-styles = tab-bar-styles/icons-only", True),
        ("[harness] refresh tab bar", 1),
        ("restart=0 count=0", True),
    ]),
    ("workshop_apply_shader_selection", ["page=workshop", "open=0.0", "select=1.3", "dump"], [
        ("[phase14] stored spotifyglass.shader.selected = aurora", True),
        ("[phase14] stored spotifyglass.workshop.selected.shaders = shaders/aurora", True),
        ("section 1 [Content items]:", True),
    ]),
    ("workshop_apply_preset", ["page=workshop", "open=0.4", "select=0.0", "dump"], [
        ("[phase14] stored spotifyglass.shader.enabled = 1", True),
        ("[phase14] stored spotifyglass.shader.selected = aurora", True),
        ("[phase14] stored spotifyglass.lyrics.style = 2", True),
        ("[phase14] stored spotifyglass.redesign.tabBar.appleIcons = 1", True),
        ("[phase14] stored spotifyglass.workshop.selected.presets = presets/aurora-neon", True),
        ("[harness] refresh tab bar", 1),
    ]),
    ("workshop_diagnostics_link", ["page=workshop", "open=1.1", "dump"], [
        ("[phase14] page workshop -> SGModPage", True),
        ("[phase14] selected 1.1 -> SGModPage", True),
        ("dump top=SGModPage", True),
    ]),
    ("workshop_toggle_shader_applies_live", ["page=workshop", "open=0.0", "toggle=0.0", "dump"], [
        ("[phase14] stored spotifyglass.shader.enabled = 1", True),
        ("restart=0 count=0", True),
        ("restartBar not shown", True),
    ]),
    ("workshop_lock_style_applies_live", ["page=workshop", "open=0.3", "select=0.1", "dump"], [
        ("[phase14] stored spotifyglass.lockScreenLyrics = 1", True),
        ("[phase14] stored spotifyglass.workshop.selected.lock-screen-styles = lock-screen-styles/classic", True),
        ("[harness] lock screen lyrics settings changed", 1),
        ("restart=0 count=0", True),
        ("restartBar not shown", True),
    ]),
]

# Every Workshop category row shows the explanatory summary only. The Spotium licence is shown in
# Mod Info > Licenses, so no row subtitle may end with the redundant Spotium/GPL-3.0-or-later pair.
WORKSHOP_DESCRIPTION_SUMMARIES = [
    ("shaders", "Prism", "Flowing refracted colour bands over the cover's palette."),
    ("lyrics-shaders", "Default", "Bold, clean lyric look"),
    ("tab-bar-styles", "Spotify style", "Spotify's own tab icons with labels"),
    ("lock-screen-styles", "Off", "Keep the artist on the lock screen"),
    ("presets", "Aurora Neon", "Aurora player shader with Neon lyric glow and Apple tab icons"),
    ("audio-presets", "Bass boost", "Built-in audio preset"),
]
for index, (category, item_title, summary) in enumerate(WORKSHOP_DESCRIPTION_SUMMARIES):
    CASES.append((
        f"workshop_descriptions_{category.replace('-', '_')}",
        ["page=workshop", f"open=0.{index}", "describe"],
        [
            ("[phase14] page workshop -> SGModPage", True),
            (f"title={item_title} subtitle={summary} height=", True),
            ("GPL-3.0-or-later", False),
            ("Spotium \u00b7", False),
            ("Spotium \u2022", False),
            ("subtitle= ", False),
            ("height=0pt", False),
        ],
    ))



def main() -> int:
    udid = booted_udid()
    if not udid:
        print("SKIP: no booted simulator (boot one first, or set PHASE14_SIM_UDID).", file=sys.stderr)
        return 2
    simctl("install", udid, str(ROOT / "harness" / "phase14" / "build" / "Phase14LookHarness.app"))
    failures: list[str] = []
    passed = 0
    for name, args, checks in CASES:
        try:
            case_failures = run_case(udid, name, args, checks)
        except Exception as exc:  # noqa: BLE001 - report the simulator error as a failed case
            print(f"FAIL {name}: {exc}")
            case_failures = [str(exc)]
        if case_failures:
            failures.extend(f"{name}: {f}" for f in case_failures)
        else:
            passed += 1
    print(f"phase14 simulator cases: {passed}/{len(CASES)} passed, {len(failures)} failures")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
