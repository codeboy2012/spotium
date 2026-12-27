#!/usr/bin/env python3
"""Generate docs/detailed/verification/feature-matrix.md from the Phase 8 85-ID disposition and evidence index.

The authoritative machine-readable status data is outputs/phase8-chroma-disposition.json (which keeps
every Phase 7 status unchanged and adds Phase 8 evidence, comparison classes and priorities; Phase 13
adds separate phase13_* fields for the 22 selected implementation targets without changing the
Phase 7/8 baseline; Phase 14 adds separate phase14_* audit/result fields evaluated here). When the Phase 8 file is absent the Phase 7 disposition is used. This script
never changes a baseline status, never invents a test, and never marks a feature as device-verified:
every status is source/static/host-test only.

Usage:
    python3 scripts/generate-feature-matrix.py
    python3 scripts/generate-feature-matrix.py --check   # fail if the doc is out of date
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "outputs" / "phase8-chroma-disposition.json"
FALLBACK_DATA = ROOT / "outputs" / "phase7-chroma-disposition.json"
EVIDENCE = ROOT / "outputs" / "chroma-evidence-index.json"
FULL_AUDIT = ROOT / "outputs" / "phase14-full-feature-audit.json"
OUT = ROOT / "docs" / "detailed" / "verification" / "feature-matrix.md"

CATEGORY_LABELS = {
    "appearance_customization": "Appearance and customization",
    "account_subscription": "Account and subscription",
    "discovery_additional": "Discovery and extras",
    "extensions_integrations": "Extensions and integrations",
    "lyrics_singing": "Lyrics and singing",
    "main_interface": "Main interface",
    "music_playback": "Playback and audio",
}

# Explicit primary source locations for implemented or partially implemented features.
# Blocked/missing features use "-" unless their evidence names a real local path.
SOURCE_HINTS: dict[str, list[str]] = {
    "CH-AC-02": ["tweak/Sources/Native/Appearance/Accent.x", "tweak/Sources/Redesigned/Kit/SGRAccent.x"],
    "CH-AC-03": ["tweak/Sources/Native/Appearance/Amoled.x", "tweak/Sources/Redesigned/Kit/SGRAmoled.x"],
    "CH-AC-04": ["tweak/Sources/Core/SGGlass.m", "tweak/Sources/Native/Player/LyricsCard.x", "tweak/Sources/Native/Lyrics/LyricsPage.x", "tweak/Sources/Redesigned/Kit/SGRGlass.m"],
    "CH-AC-05": ["tweak/Sources/Shared/Fonts"],
    "CH-AC-06": ["tweak/Sources/App/About/AppIcon.m", "scripts/app-icons.py", "icons/"],
    "CH-AC-07": ["tweak/Sources/Native/Player/Player.x", "tweak/Sources/Redesigned/Player"],
    "CH-AC-13": ["tweak/Sources/Native/Lyrics/LyricsPage.x", "tweak/Sources/Redesigned/Lyrics"],
    "CH-AC-17": ["tweak/Sources/App/Pages.m", "tweak/Sources/Native/Appearance", "tweak/Sources/Redesigned/Kit"],
    "CH-AS-05": ["tweak/Sources/Shared/Privacy", "tweak/Sources/Shared/AdBlock", "tweak/Sources/App/ModSettings.x"],
    "CH-DA-04": ["tweak/Sources/Shared/ListeningStats"],
    "CH-DA-07": ["tweak/Sources/Shared/AIContent", "tweak/Sources/App/ModSettings.x"],
    "CH-EI-01": ["extension/OpenSpotify", "scripts/build-safari-extension.sh"],
    "CH-EI-02": ["tweak/Sources/Shared/LiveActivity", "extension/LiveActivity"],
    "CH-EI-03": ["tweak/Sources/Shared/LiveActivity/AppShortcuts.swift", "tweak/Sources/Shared/LiveActivity/Shortcuts.m"],
    "CH-EI-04": ["tweak/Sources/Shared/WebPlayer", "vendor/cloudflare-tunnel"],
    "CH-EI-07": ["tweak/Sources/App/About/Backup.m", "tweak/Sources/Core/SGPrefs.m", "tweak/Sources/App/ModSettings.x"],
    "CH-EI-09": ["tweak/Sources/Shared/Player/KeyCommands.x", "tweak/Sources/Shared/Player/KeyCommands.m"],
    "CH-EI-10": ["tweak/Sources/Shared/HeadGestures"],
    "CH-EI-11": ["tweak/Sources/Core/SGSpotifySupport.h", "tweak/Sources/App/Onboarding/EnvironmentWarning.m", "tweak/Sources/Core/SGSpotifyBuild.h", "plist/liquid-glass.plist"],
    "CH-LS-01": ["tweak/Sources/Shared/Lyrics", "tweak/Sources/Redesigned/Lyrics", "tweak/Sources/Native/Lyrics"],
    "CH-LS-02": ["tweak/Sources/Shared/LyricsSources", "tweak/Sources/Shared/Lyrics/KaraokeSource.x"],
    "CH-LS-03": ["tweak/Sources/Shared/LyricsTranslation", "tweak/Sources/Shared/LyricsSources/SGTTML.m"],
    "CH-LS-04": ["tweak/Sources/Shared/Lyrics/Romanise.m", "tweak/Sources/Shared/LyricsSources/SGTTML.m", "tweak/Sources/Shared/Lyrics/KaraokeTiming.m"],
    "CH-LS-06": ["tweak/Sources/Shared/LockScreenLyrics", "tweak/Sources/Shared/Lyrics/LyricsSettings.m"],
    "CH-LS-07": ["tweak/Sources/Redesigned/Player/PlayerLandscape.m", "tweak/Sources/Redesigned/Lyrics/LyricsPage.x"],
    "CH-LS-08": ["tweak/Sources/Shared/LyricsSources/LocalLyrics.m", "tweak/Sources/Shared/LyricsSources/LocalLyricsPage.m"],
    "CH-MI-01": ["tweak/Sources/Redesigned", "tweak/Sources/App/Pages.m"],
    "CH-MI-02": ["tweak/Sources/Native", "tweak/Sources/App/Pages.m"],
    "CH-MI-03": ["tweak/Sources/Settings", "tweak/Sources/App/ModSettings.x"],
    "CH-MI-06": ["tweak/Sources/Native/Navbar", "tweak/Sources/Redesigned/Navbar", "tweak/Sources/Redesigned/NowPlayingBar"],
    "CH-MI-07": ["tweak/Sources/Native/Navbar/NavbarLayout.m", "tweak/Sources/Redesigned/Navbar/NavbarLayout.m"],
    "CH-MI-08": ["tweak/Sources/Redesigned/Home", "tweak/Sources/Native/Home"],
    "CH-MI-09": ["tweak/Sources/Redesigned/Search"],
    "CH-MI-10": ["tweak/Sources/Redesigned/Library"],
    "CH-MI-11": ["tweak/Sources/Redesigned/Playlist", "tweak/Sources/Native/Playlist"],
    "CH-MI-12": ["tweak/Sources/Redesigned/Album", "tweak/Sources/Native/Album"],
    "CH-MI-13": ["tweak/Sources/Redesigned/Artist", "tweak/Sources/Native/Artist"],
    "CH-MI-15": ["tweak/Sources/Native/Player", "tweak/Sources/Shared/Player/PlayerState.x"],
    "CH-MI-20": ["tweak/Sources/App/Onboarding"],
    "CH-MI-21": ["tweak/Sources/Shared/Navigation"],
    "CH-MP-01": ["tweak/Sources/Shared/AudioEffects"],
    "CH-MP-03": ["tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.m", "tweak/Sources/Shared/AudioEffects/AudioEffectsPresetsPage.m"],
    "CH-MP-04": ["tweak/Sources/Shared/AudioEffects/AutoEq.m", "tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.h"],
    "CH-MP-05": ["tweak/Sources/Shared/Player/SpeedPitch.x", "tweak/Sources/Shared/Player/SpeedPitchMenu.x", "tweak/Sources/Shared/Player/SGTimePitch.m"],
    "CH-MP-06": ["tweak/Sources/Shared/AudioEffects/PerSongAudio.m", "tweak/Sources/Shared/AudioEffects/PerSongAudio.x", "tweak/Sources/Shared/AudioEffects/AudioEffectsOutputs.m", "tweak/Sources/Shared/AudioEffects/AudioEffectsOutputsCore.m", "tweak/Sources/Shared/AudioEffects/AudioEffectsPage.m", "tweak/Sources/Shared/Lyrics/LyricsDelayCore.m"],
    "CH-MP-12": ["tweak/Sources/Shared/LocalFiles"],
    "CH-MP-13": ["tweak/Sources/Shared/Player/SleepTimer.m", "tweak/Sources/Shared/Player/SpotifySleepTimer.m"],
    "CH-MP-14": ["tweak/Sources/Shared/Haptics"],
}

PATH_RE = re.compile(r"`([^`]+)`")
PATH_TOKEN_RE = re.compile(
    r"(?:tweak/Sources/[\w./*-]+|(?:Shared|Native|Redesigned|App|Core|Settings)/[\w./*-]+|"
    r"tweak/[\w./*-]+|scripts/[\w./*-]+|harness/[\w./*-]+|vendor/[\w./*-]+|extension/[\w./*-]+|"
    r"outputs/[\w./*-]+|docs/[\w./*-]+|plist/[\w./*-]+)"
)


def cell(text: object) -> str:
    value = "" if text is None else str(text)
    value = value.replace("\\", "\\\\").replace("|", "\\|")
    value = re.sub(r"\s+", " ", value).strip()
    return value or "-"


def source_paths(feature: dict) -> str:
    fid = feature["id"]
    if fid in SOURCE_HINTS:
        paths = list(SOURCE_HINTS[fid])
    else:
        found: list[str] = []
        text = feature.get("phase7_evidence", "")
        for token in PATH_RE.findall(text):
            for match in PATH_TOKEN_RE.findall(token):
                match = match.rstrip(".,;:)")
                if match and match not in found:
                    found.append(match)
        paths = found
    for path in (feature.get("phase13_source_paths", []) + feature.get("phase17_source_paths", [])
                 + feature.get("phase18_source_paths", []) + feature.get("phase20_source_paths", [])
                 + feature.get("phase21_source_paths", [])):
        if path not in paths:
            paths.append(path)
    if not paths:
        return "-"
    return ", ".join(f"`{p}`" if is_tracked_source_path(p) else p for p in paths)


def is_tracked_source_path(path: str) -> bool:
    """Format a path as code only when Git tracks it, not when a local ignored folder exists.

    Ignored build inputs such as icons/ change how a file-existence test would format the same
    matrix row on different machines, which made validate-docs disagree between clean checkouts
    and build trees. Tracking is deterministic for the repository contents.
    """
    if not (ROOT / path).exists():
        return False
    result = subprocess.run(["git", "-C", str(ROOT), "ls-files", "--", path],
                            capture_output=True, text=True)
    if result.returncode != 0:
        return True
    return bool(result.stdout.strip())


def compact_ids(ids: list[str]) -> str:
    """CH-ODS-023..038, CH-ODS-108 style ranges for the matrix cells."""
    if not ids:
        return "-"
    parts = []
    for label in ids:
        try:
            prefix, number = label.rsplit("-", 1)
            parts.append((prefix, int(number)))
        except (ValueError, AttributeError):
            parts.append((label, None))
    runs: list[str] = []
    start = prev = parts[0]
    for part in parts[1:] + [(None, None)]:
        if part[0] == prev[0] and part[1] is not None and prev[1] is not None and part[1] == prev[1] + 1:
            prev = part
            continue
        if start[1] is None:
            runs.append(str(start[0]))
        elif start[1] == prev[1]:
            runs.append(f"{start[0]}-{start[1]:03d}")
        else:
            runs.append(f"{start[0]}-{start[1]:03d}..{prev[1]:03d}")
        start = prev = part
    return ", ".join(runs)


def tests_for(feature: dict) -> str:
    status = feature["phase7_status"]
    evidence = feature.get("phase7_evidence", "")
    evidence += " " + str(feature.get("phase17_evidence", "")) + " " + " ".join(feature.get("phase17_tests", []))
    names: list[str] = []
    if feature.get("phase13_tests"):
        names.append("`harness/phase13` (host/static + package build)")
    if feature.get("phase17_tests"):
        names.append("`harness/phase17` (host/simulator/static)")
    if feature.get("phase18_tests"):
        names.append("`harness/phase18` (static + simulator flag check + Local Files harness)")
        evidence += " " + " ".join(str(t) for t in feature.get("phase18_tests", []))
    if feature.get("phase20_tests"):
        names.append("`harness/phase20` (static/host) and `harness/phase15b` where recorded")
        evidence += " " + " ".join(str(t) for t in feature.get("phase20_tests", []))
    if feature.get("phase21_tests"):
        names.append("`harness/phase21` (static/host/simulator)")
        evidence += " " + " ".join(str(t) for t in feature.get("phase21_tests", []))
    if feature["id"] in {"CH-DA-04", "CH-MP-14"}:
        names.append("`harness/phase8` (host/static)")
    if "harness/phase7" in evidence or feature["id"] in {
        "CH-AC-05", "CH-DA-04", "CH-DA-07", "CH-EI-09", "CH-EI-11", "CH-LS-06", "CH-MP-06",
    }:
        names.append("`harness/phase7` (host/static)")
    if "harness/vitrine" in evidence or feature["id"] == "CH-AC-05":
        names.append("`harness/vitrine`")
    if "harness/pixie" in evidence:
        names.append("`harness/pixie`")
    for harness in re.findall(r"harness/[a-z0-9-]+", evidence):
        label = f"`{harness}`"
        if not any(name == label or name.startswith(label + " ") for name in names):
            names.append(label)
    if names:
        return "; ".join(names) + "; package build"
    if status.startswith("implemented"):
        return "Source/static inspection and tweak package build; no dedicated test recorded"
    return "None recorded (not implemented)"


def current_implementation(feature: dict) -> str:
    """Current implementation text; later phase fields supersede stale Phase 7 wording."""
    if feature.get("phase21_summary"):
        text = str(feature["phase21_summary"]).strip()
        limits = str(feature.get("phase21_limitations", "")).strip()
        if limits:
            text += " Limits: " + limits
        return text
    if feature.get("phase20_summary"):
        text = str(feature["phase20_summary"]).strip()
        limits = str(feature.get("phase20_limitations", "")).strip()
        if limits:
            text += " Limits: " + limits
        return text
    if feature.get("phase18_summary"):
        text = str(feature["phase18_summary"]).strip()
        limits = str(feature.get("phase18_limitations", "")).strip()
        if limits:
            text += " Limits: " + limits
        return text
    if feature.get("phase17_summary"):
        text = str(feature["phase17_summary"]).strip()
        limits = str(feature.get("phase17_limitations", "")).strip()
        if limits:
            text += " Limits: " + limits
        return text
    if feature.get("phase8_changes"):
        parts = [
            str(feature.get(key, "")).strip()
            for key in ("phase8_spotium_shows", "phase8_spotium_does")
            if str(feature.get(key, "")).strip()
        ]
        if parts:
            text = " ".join(parts)
            if "vitrine" in str(feature.get("phase7_evidence", "")).lower():
                text = "Phase 7 Vitrine port (GPL-3.0; attribution kept in the files) plus Phase 8 additions: " + text
            return text
    return feature.get("phase7_evidence", "")


def device_status(feature: dict) -> str:
    status = feature["phase7_status"]
    if status.startswith("implemented"):
        return "Not verified on a device"
    return "Not applicable (not implemented)"


def render(data: dict, evidence_index: dict) -> str:
    features = data["features"]
    summary = data["summary"]
    evidence_features = evidence_index.get("features", {}) if evidence_index else {}
    counts = evidence_index.get("counts", {}) if evidence_index else {}
    lines: list[str] = []
    lines.append("# Spotium Chroma feature matrix (85 IDs)")
    lines.append("")
    lines.append("Generated by `scripts/generate-feature-matrix.py` from the authoritative Phase 8 disposition")
    lines.append("(`outputs/phase8-chroma-disposition.json`, 24 December 2026, Phase 13, Phase 14, Phase 17, Phase 18, Phase 19, Phase 20 and Phase 21 fields added) and the")
    lines.append("Phase 8 evidence index (`outputs/chroma-evidence-index.json`). Do not edit this file by hand:")
    lines.append("change the generator or the source data and regenerate it. Phase 5–8 reports and detailed")
    lines.append("evidence remain in `outputs/phase5-*` … `outputs/phase8-*`, `outputs/phase13-*`, `outputs/phase14-*`,")
    lines.append("`outputs/chroma-*` and `docs/detailed/research-and-evidence/chroma/`.")
    lines.append("")
    lines.append("## How to read this matrix")
    lines.append("")
    lines.append("- **Target:** Spotify 9.2.4 (build 920402656). Chroma 1.3.0 features that need Spotify 9.2.8")
    lines.append("  are not implementable on the current target and stay blocked/incompatible. The Phase 8 ")
    lines.append("  screenshots confirm the reference device runs Chroma 1.2.0 on Spotify 9.2.4 (CH-ODS-009).")
    lines.append("- **Statuses** are the Phase 7 statuses, unchanged in Phase 8. `implemented_unverified_in_spotium` and")
    lines.append("  `implemented_incomplete_in_spotium` mean source exists and host/static checks and the tweak")
    lines.append("  package build passed. They do **not** mean the feature was exercised on a device, viewed on a")
    lines.append("  device, or behaves like Chroma. No feature has device verification.")
    lines.append("- **Phase 17/18/20 status:** Phase 17, Phase 18 and Phase 20 updated `phase7_status` for features whose source,")
    lines.append("  tests or documented independent behaviour satisfied the requirement; `phase8_status` stays frozen")
    lines.append("  as the Phase 8 baseline. Phase 21 added roadmap-target evidence to four related features without")
    lines.append("  changing any status; the selected roadmap entries have no `related_chroma_feature_id` and are")
    lines.append("  tracked in `outputs/phase21-roadmap-progress.md`. Phase 20 reclassified `CH-MI-19` (app language) and `CH-MI-21` (page")
    lines.append("  transitions) to `implemented_incomplete_in_spotium` and preserved `CH-DA-06` and `CH-MI-16` as")
    lines.append("  `missing_reconstructable` for missing Spotify 9.2.4 contracts; no feature has Spotify 9.2.4 runtime or physical-device verification.")
    lines.append("- **Phase 13 status** is a separate column for the 22 selected implementation targets. It is")
    lines.append("  recorded in `phase13_status` and never overwrites the Phase 7/8 baseline status. Phase 13")
    lines.append("  adds real source, host/static tests (`harness/phase13`) and a passing tweak package build,")
    lines.append("  but no rendered screenshot comparison and no device verification; the")
    lines.append("  `implemented_incomplete_in_spotium` status marks reference sub-features that remain unimplemented.")
    lines.append("- **Phase 14 result** is a separate audit field for the same 22 targets after rendered settings-page")
    lines.append("  capture/comparison on an iOS 26.3 iPhone 16e simulator harness and simulator interaction tests.")
    lines.append("  `verified` (CH-MP-13) means verified only in that simulator harness; the other 21 are `incomplete`.")
    lines.append("  No Phase 14 result is device verification or a claim of full Spotify runtime parity.")
    lines.append("- **Phase 8 comparison** is the evidence-based class from `outputs/chroma-ods-mapping.json`:")
    lines.append("  `MATCH`, `VISUAL_DIFFERENCE`, `FUNCTIONAL_DIFFERENCE`, `PARTIAL_MATCH`, `MISSING`, `UNVERIFIED` or")
    lines.append("  `INSUFFICIENT_EVIDENCE`. See `outputs/phase8-chroma-visual-comparison.md` and")
    lines.append("  `outputs/phase8-chroma-functional-comparison.md`.")
    lines.append("- **Evidence columns:** screenshots are `DEVICE_SCREENSHOT` IDs (`CH-ODS-###`), clips are")
    lines.append("  `OFFICIAL_WEBSITE_VIDEO` IDs (`CH-VID-###`, official chroma.pw homepage media, not device")
    lines.append("  recordings). Provenance and full indexes: `outputs/chroma-evidence-index.json/.md`.")
    if counts:
        lines.append(f"- **Phase 8 evidence library:** {counts.get('screenshots', 0)} on-device screenshots ")
        lines.append(f"  (`CH-ODS-001`–`CH-ODS-{counts.get('screenshots', 0):03d}`), {counts.get('videos', 0)} official")
        lines.append(f"  homepage clips (`CH-VID-001`–`CH-VID-{counts.get('videos', 0):03d}`), ")
        lines.append(f"  {counts.get('reference_stills', 0)} unconfirmed-origin reference stills, ")
        lines.append(f"  {counts.get('video_frames_extracted', 0)} extracted frames and {counts.get('contact_sheets', 0)} contact sheets.")
    lines.append("- **Tests:** only harnesses or checks actually present in the repository are named. `harness/phase7`,")
    lines.append("  `harness/phase8` and `harness/vitrine` are host/static suites; `harness/pixie` is source/static plus")
    lines.append("  temporary build verification. Simulator/device results are not claimed.")
    lines.append("- **Device verification:** no Phase 5–8 feature has real-device verification. The unexecuted")
    lines.append("  checklists are `docs/detailed/spotify-compatibility/spotify-924-device-validation.md` and")
    lines.append("  `outputs/spotium-v4-test-plan.md`.")
    lines.append("")
    lines.append("## Summary")
    lines.append("")
    lines.append("| Status | Count | Meaning |")
    lines.append("|---|---:|---|")
    meaning = data.get("status_labels", {})
    for status, count in sorted(summary["counts"].items(), key=lambda item: (-item[1], item[0])):
        lines.append(f"| `{status}` | {count} | {cell(meaning.get(status, status))} |")
    lines.append(f"| **Total** | **{summary['total']}** | |")
    lines.append("")
    lines.append("Origin routes: " + ", ".join(
        f"`{route}` {count}" for route, count in sorted(summary.get("origin_routes", {}).items())
    ) + ".")
    lines.append("")
    if summary.get("phase8_comparison_counts"):
        lines.append("Phase 8 comparison classes (new evidence, statuses unchanged): " + ", ".join(
            f"`{name}` {count}" for name, count in sorted(summary["phase8_comparison_counts"].items())
        ) + ".")
        lines.append("")
    if summary.get("phase8_priority_counts"):
        labels = data.get("priority_labels", {})
        lines.append("| Phase 8 priority | Count | Meaning |")
        lines.append("|---|---:|---|")
        for key, count in sorted(summary["phase8_priority_counts"].items(), key=lambda item: (-item[1], item[0])):
            lines.append(f"| `{key}` | {count} | {cell(labels.get(key, key))} |")
        lines.append("")
    phase13 = [f for f in features if f.get("phase13_status")]
    if phase13:
        lines.append("## Phase 13 targets (22)")
        lines.append("")
        lines.append("Selected Phase 13 targets, their separate Phase 13 status and what changed in Spotium-owned source.")
        lines.append("Rendered visual comparison was not performed and no target is verified on a device.")
        lines.append("")
        lines.append("| ID | Feature | Phase 13 status | Phase 13 changes | References | Source paths | Tests | Visual comparison | Remaining limitations and compatibility |")
        lines.append("|---|---|---|---|---|---|---|---|---|")
        for f in phase13:
            refs = compact_ids(f.get("phase13_references", []))
            paths = ", ".join(f"`{p}`" for p in f.get("phase13_source_paths", [])) or "-"
            tests = ", ".join(f"`{t}`" for t in f.get("phase13_tests", [])) or "-"
            limits = f.get("phase13_remaining", "-")
            if f.get("phase13_compatibility"):
                limits += " Compatibility: " + f["phase13_compatibility"]
            row = [
                f"`{f['id']}`",
                f["name"],
                f"`{f['phase13_status']}`",
                "; ".join(f.get("phase13_changes", [])) or "-",
                refs,
                paths,
                tests,
                f.get("phase13_visual_comparison", "not performed"),
                limits,
            ]
            lines.append("| " + " | ".join(cell(value) for value in row) + " |")
        lines.append("")
        counts13: dict[str, int] = {}
        for f in phase13:
            counts13[f["phase13_status"]] = counts13.get(f["phase13_status"], 0) + 1
        lines.append("Phase 13 status counts (of 22, not a share of all 85): " + ", ".join(
            f"`{name}` {count}" for name, count in sorted(counts13.items(), key=lambda item: (-item[1], item[0]))
        ) + ". Phase 13 targets verified on a device: 0. Visual comparison: source structure only.")
        lines.append("")
    phase14 = [f for f in features if f.get("phase14_result")]
    if phase14:
        lines.append("## Earlier Phase 14 verification pass targets (22) — preserved rendered audit results")
        lines.append("")
        lines.append("Preserved results of the earlier Phase 14 verification pass (separate Phase 14 fields). That pass used the old look (green accent, ten presets) and its 21 simulator interaction cases; the full Chroma reconstruction pass below supersedes the look, preset count and counts (6 presets, rose-red default `#FF375F`, 9/9 static tests, 23/23 simulator cases, 22 new captures in `outputs/phase14-simulator-evidence/`). Full Spotify runtime and all physical-device checks remain unverified; no baseline Phase 7/8/13 status is overwritten.")
        lines.append("")
        lines.append("| ID | Feature | Phase 13 status | Phase 14 result | Scope | Phase 14 changes | Screenshots | Tests | Remaining gaps |")
        lines.append("|---|---|---|---|---|---|---|---|---|")
        for f in phase14:
            shots = ", ".join(f"`{p}`" for p in f.get("phase14_screenshots", [])) or "-"
            tests = ", ".join(f"`{t}`" for t in f.get("phase14_tests", [])) or "-"
            gaps = "; ".join(f.get("phase14_remaining", [])) or "-"
            row = [
                f"`{f['id']}`", f["name"], f"`{f['phase13_status']}`", f"`{f['phase14_result']}`",
                f.get("phase14_scope", "-"), "; ".join(f.get("phase14_changes", [])) or "-",
                shots, tests, gaps,
            ]
            lines.append("| " + " | ".join(cell(value) for value in row) + " |")
        lines.append("")
        counts14: dict[str, int] = {}
        for f in phase14:
            counts14[f["phase14_result"]] = counts14.get(f["phase14_result"], 0) + 1
        lines.append("Phase 14 result counts (of 22): " + ", ".join(
            f"`{name}` {count}" for name, count in sorted(counts14.items())
        ) + ". Verified in simulator harness only: CH-MP-13 (sleep timer backend harness + page action). Device verified: 0. Full Spotify runtime unverified for all 22; visual comparison covers rendered settings pages only, not pixel-perfect parity.")
        lines.append("")
    if FULL_AUDIT.exists():
        audit = json.loads(FULL_AUDIT.read_text(encoding="utf-8"))
        audit_features = audit.get("features", [])
        lines.append("## Phase 14 full 85-ID disposition (reconstruction pass)")
        lines.append("")
        lines.append("Generated from `outputs/phase14-full-feature-audit.json` (backed by `outputs/phase8-chroma-disposition.json`); see `outputs/phase14-feature-implementation-plan.md` for the dependent continuation order. This is a separate disposition field and does not change the Phase 7/8/13 statuses below. No completion percentage is claimed.")
        lines.append("")
        lines.append("| Final disposition | Count | IDs |")
        lines.append("|---|---:|---|")
        grouped: dict[str, list[str]] = {}
        for entry in audit_features:
            grouped.setdefault(entry.get("final_disposition", "unknown"), []).append(entry.get("id", ""))
        for disposition, ids in sorted(grouped.items()):
            lines.append(f"| {disposition} | {len(ids)} | " + ", ".join(f"`{fid}`" for fid in ids) + " |")
        lines.append(f"| **Total** | **{len(audit_features)}** | |")
        lines.append("")
        lines.append("Device verified: 0. Spotify 9.2.4 runtime verified: 0. Settings reconstruction was rendered in the iOS 26.3 simulator harness only; not pixel-perfect and not full in-Spotify UI.")
        lines.append("")
    lines.append("## All 85 features")
    lines.append("")
    lines.append("| ID | Feature and user-facing purpose | Status | Phase 13 status | Phase 8 comparison | Screenshot evidence | Video evidence | Current Spotium implementation | Phase 8 changes | Relevant source paths | Chroma evidence and provenance | Spotify compatibility | Tests | Device verification | Remaining work |")
    lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    for f in features:
        category = CATEGORY_LABELS.get(f.get("category", ""), f.get("category", ""))
        purpose = f"{f['name']} ({category})"
        origin = f.get("phase7_origin", {})
        applies = ", ".join(f.get("chroma_applies_to", [])) or "not recorded"
        delta = origin.get("chroma_1_3_delta") or ""
        evidence = f.get("chroma_evidence", "") + f"; applies to: {applies}"
        if delta:
            evidence += f"; 1.3 delta: {delta}"
        evidence += f"; origin route: `{origin.get('route', 'unknown')}`"
        compat = f.get("notes") or ""
        if f.get("chroma_1_3_only"):
            compat = "Chroma 1.3.0-only; " + compat
        compat = "Target Spotify 9.2.4; " + compat
        agg = evidence_features.get(f["id"], {})
        phase8 = f.get("phase8_evidence", {})
        shots = compact_ids(phase8.get("screenshot_ids", agg.get("screenshot_ids", [])))
        videos = compact_ids(phase8.get("video_ids", agg.get("video_ids", [])))
        comparison = f.get("phase8_comparison", agg.get("comparison", "UNVERIFIED"))
        remaining = f.get("phase21_next_action") or f.get("phase20_next_action") or f.get("phase18_next_action") or f.get("phase8_next_action") or f.get("phase7_next_action", "")
        row = [
            f"`{f['id']}`",
            purpose,
            f"`{f['phase7_status']}`",
            f"`{f['phase13_status']}`" if f.get("phase13_status") else "-",
            f"`{comparison}`",
            shots,
            videos,
            current_implementation(f),
            "; ".join(f.get("phase8_changes", [])) or "-",
            source_paths(f),
            evidence,
            compat,
            tests_for(f),
            device_status(f),
            remaining,
        ]
        lines.append("| " + " | ".join(cell(value) for value in row) + " |")
    lines.append("")
    lines.append("## Notes on status meaning")
    lines.append("")
    lines.append("- No status in this matrix means verified on a device; device verification is pending for")
    lines.append("  every implemented feature.")
    lines.append("- `implemented_in_vitrine_reusable` (CH-MI-05) means a Vitrine implementation exists as a reference,")
    lines.append("  not that Spotium has ported it.")
    lines.append("- Blocked statuses are not implementation gaps that can be fixed by more UI code: they need")
    lines.append("  authorization, missing legitimate source/assets, a server contract, or Spotify 9.2.8 evidence.")
    lines.append("- Chroma parity is not claimed by this matrix. Correct a status only with new source, test or")
    lines.append("  device evidence, and regenerate this file.")
    lines.append("- Phase 8 changed no status. `CH-DA-04` (Listening stats) and `CH-MP-14` (Vibrations label")
    lines.append("  \"Button taps\") have source-level changes covered by host/static checks; device behaviour is")
    lines.append("  still unverified.")
    lines.append("- Phase 13 selected 22 targets and added real source, the `harness/phase13` host/static checks")
    lines.append("  and a passing tweak package build. Its statuses live in the separate Phase 13 column; the")
    lines.append("  Phase 7/8 baseline is unchanged and no target is marked verified on a device.")
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="fail if the generated file differs")
    args = parser.parse_args()
    data_path = DATA if DATA.exists() else FALLBACK_DATA
    data = json.loads(data_path.read_text(encoding="utf-8"))
    evidence_index = json.loads(EVIDENCE.read_text(encoding="utf-8")) if EVIDENCE.exists() else {}
    if len(data["features"]) != 85 or len({f["id"] for f in data["features"]}) != 85:
        print("disposition data must contain 85 unique feature IDs", file=sys.stderr)
        return 1
    if data_path == DATA and FALLBACK_DATA.exists():
        baseline = json.loads(FALLBACK_DATA.read_text(encoding="utf-8"))
        base = {f["id"]: f["phase7_status"] for f in baseline["features"]}
        current = {f["id"]: f.get("phase8_status") for f in data["features"]}
        if base != current:
            print("Phase 8 disposition statuses differ from the Phase 7 baseline", file=sys.stderr)
            return 1
    phase13 = [f for f in data["features"] if f.get("phase13_status")]
    allowed13 = {"implemented_unverified_in_spotium", "implemented_incomplete_in_spotium"}
    if len(phase13) != 22 or len({f["id"] for f in phase13}) != 22:
        print("Phase 13 must mark exactly 22 unique feature IDs", file=sys.stderr)
        return 1
    if any(f["phase13_status"] not in allowed13 for f in phase13):
        print("Phase 13 statuses must be implemented_unverified_in_spotium or implemented_incomplete_in_spotium", file=sys.stderr)
        return 1
    if any(f.get("phase13_device_verified") for f in phase13):
        print("Phase 13 targets cannot be marked device-verified", file=sys.stderr)
        return 1
    content = render(data, evidence_index)
    if args.check:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != content:
            print("docs/detailed/verification/feature-matrix.md is out of date; run scripts/generate-feature-matrix.py", file=sys.stderr)
            return 1
        print("feature-matrix.md is up to date (85 IDs)")
        return 0
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(content, encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)} ({len(data['features'])} IDs)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
