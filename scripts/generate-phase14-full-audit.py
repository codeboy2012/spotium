#!/usr/bin/env python3
"""Generates outputs/phase14-full-feature-audit.json from the authoritative 85-ID disposition.

Every feature record keeps the Phase 7/8 baseline status as history and adds an explicit Phase 14
audit: Chroma evidence, existing Spotium implementation, required UI/runtime, dependencies, API
availability, licensing, difficulty, testability, Phase 14 action and final disposition.
"""
from __future__ import annotations

import json
from collections import Counter
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "outputs" / "phase8-chroma-disposition.json"
OUT = ROOT / "outputs" / "phase14-full-feature-audit.json"

PHASE14_TARGETS = {
    "CH-AC-02", "CH-AC-04", "CH-AC-05", "CH-AC-13", "CH-AC-17", "CH-DA-04", "CH-DA-07",
    "CH-EI-06", "CH-EI-07", "CH-LS-01", "CH-LS-03", "CH-LS-04", "CH-LS-05", "CH-LS-06",
    "CH-MI-03", "CH-MI-06", "CH-MI-07", "CH-MI-08", "CH-MI-09", "CH-MI-10", "CH-MP-13", "CH-MP-14",
}

# What the full Phase 14 pass actually changed or found for the 22 Phase 13 targets.
TARGET_ACTION = {
    "CH-AC-02": "Reconstructed Accent colour: rose-red #FF375F default, six-swatch reference row, neutral preview card with live accent play badge/fake switch, blue custom-colour value, circular back button, blue Restart button and live dock context. Runtime accent default changed in SGRAccent.x; runtime swap inside Spotify unverified.",
    "CH-AC-04": "Reconstructed Liquid Glass settings page with neutral hero preview, grey segmented pill, accent switch, availability footer, blue chevrons and dock context; retained Core/SGGlass.m top-edge/touch implementation. iOS 26 glass inside Spotify unverified.",
    "CH-AC-05": "Retained existing font engine, imported UI and all built-in and iOS family choices; restyled preview card, grouped rows, blue checkmarks and Add-font action. Font application inside Spotify unverified.",
    "CH-AC-13": "Reconstructed Lyrics style page preview as a centred near-black lyric sample with accent underline, grey secondary line and uppercase caption; grey option cards and dock context. Added clean-room Metal lyric-reactive shader templates that follow the existing lyric line, word progress and line-change energy. Chroma's lyric-shader store/WGSL and exact Chroma font assets remain unavailable.",
    "CH-AC-17": "Retained four checkmark/badge styles (Checkmark, Dots, X, Icon), reconstructed preview and choice cards, moved list ticks to blue and accent switches to rose-red. Cross-Spotify marking remains partial/unverified.",
    "CH-DA-04": "Reconstructed Listening stats page visual state (grey period pill, rose-red radio chart, grouped listening rows, circular back button and dock context) while keeping local play-log maths; recap/Plus features remain unavailable.",
    "CH-DA-07": "Retained AI/Likely AI preview, live likely row and badge flags; restyled badge pill contrast and page shell. Spotify flag rendering inside the app unverified.",
    "CH-EI-06": "Added build-time update/testing channel boundary (UpdateChannel.h/.m): production keeps the PwEevee Releases endpoint, testing builds fail closed and show 'disabled in testing build'; restyled Updates preview/shell. Multi-version Chroma installer timeline remains unavailable.",
    "CH-EI-07": "Retained local JSON export/import and reset; reconstructed Backup & reset preview and grouped action rows. Cloud/Plus backup unavailable.",
    "CH-LS-01": "Reconstructed Word-by-word lyrics page with neutral lyric preview, grey timing pills and live accent slider; existing word/estimated/line timing source retained. Real Spotify sweep animation unverified; Chroma 1.3 automatic timing/Sync-and-Share blocked.",
    "CH-LS-03": "Retained translations, largest-line order helper and provider rows; reconstructed translations preview with accent underline, compact rows and blue chevrons. Plus Gemini/on-device flow unavailable.",
    "CH-LS-04": "Retained pronunciation, Romanized lyrics, furigana and largest-line controls; reconstructed pronunciation preview and shell. Alphabet Latin/Hangul picker still missing and planned.",
    "CH-LS-05": "Retained Genius line meanings, master switch and source filter; reconstructed meanings preview/shell. Network/Genius sheet not exercised in Spotify.",
    "CH-LS-06": "Retained lock-screen lyric swap, split/gap controls and live rows; reconstructed lock-screen preview/shell. Locked-device rendering unverified; Chroma lock-screen styles blocked.",
    "CH-MI-03": "Reconstructed shared settings design system (SGLook): pure black pages, #1C1C1E grouped cards, small spaced uppercase section labels, 15pt rows, 11pt spaced captions, neutral mock Spotify previews, grey pills, rose-red controls, blue chevrons/Restart button, circular glass back button and counted restart bar above floating bars. Root settings already had search; full Chroma tree/account/Hub cards remain absent.",
    "CH-MI-06": "Retained tab bar icon/label, Apple-style icons, square mini-player cover and Play-only controls (live refresh); reconstructed page preview/shell. Chrome fade-under-tab-bar and artist-under-title keys remain unwired; real Spotify bar appearance unverified.",
    "CH-MI-07": "Retained Add a Tab custom name/link and icon grid; reconstructed hero preview, blue Add Tab action and icon selection accent. Full Chroma link browser/preset catalogue remains reduced; real tab insertion unverified.",
    "CH-MI-08": "Retained Home feed shortcut/shelf/DJ hooks; reconstructed Home page preview and grouped switches with reference accent. Colour behind Top picks and deeper feed options remain unimplemented; Home runtime unverified.",
    "CH-MI-09": "Retained Search category-card and glass-card hooks; reconstructed Search page preview and grouped switches. Chroma suggestion/row/top-result/completion options remain unimplemented; Search runtime unverified.",
    "CH-MI-10": "Retained Library filter chips, rounded artwork and hairline hooks; reconstructed Library page preview and grouped switches. Grid/layout options remain unimplemented; Library runtime unverified.",
    "CH-MP-13": "Retained sleep timer and simulator harness; restyled page shell, blue Fade-out chevron, grey pills and dock context. Re-ran harness on booted iOS 26.3 simulator; ambient-sound integration and physical-device timing unverified.",
    "CH-MP-14": "Retained haptics settings, live no-restart controls, strength sliders and no-restart music haptics; restyled shell/slider accent. Background Music Haptics remains intentionally omitted; device haptics unverified.",
}

# Shader workstream (follow-up pass in the same mandatory workstream): updates the audit dispositions
# for the shader IDs now that a clean-room Metal engine exists, without claiming Chroma format or
# Workshop compatibility.
SHADER_OVERRIDES = {
    "CH-AC-13": {
        "final": "partially_implemented_clean_room_lyrics_reactive_shaders_spotify_runtime_unverified",
        "action": "Reconstructed Lyrics style page preview as a centred near-black lyric sample with accent underline, grey secondary line and uppercase caption; grey option cards and dock context. Added clean-room Metal lyric-reactive shader templates that receive the current line progress, word progress and line-change energy from the existing SGKaraoke* pipeline. Chroma's lyric-shader store/WGSL and exact Chroma font assets remain unavailable.",
        "required_ui": "Lyrics style page already reconstructed; Chroma lyric-shader store (Browse shaders / My shaders) remains proprietary and unavailable.",
        "required_runtime": "Lyric state is read from the existing lyrics pipeline (SGKaraokePlayingTrack, SGKaraokeLinesForTrack, SGKaraokePositionMs, SGKaraokeDelayMs, SGKaraokeLeadLine); no duplicate timing. Real Spotify karaoke runtime remains unverified.",
        "testability": "Host/static checks and the iOS 26.3 simulator shader harness (lyric progress adapter plus lyric-reactive captures); real Spotify runtime, device and pixel parity unverified.",
        "paths": ["tweak/Sources/Shared/Lyrics/Lyrics.h", "tweak/Sources/Shared/Shader/SGShaderLyrics.h", "tweak/Sources/Shared/Shader/SGShaderLyrics.m"],
        "tests": ["harness/shader/test.sh", "harness/shader/host_main.m", "harness/shader/main.m", "harness/shader/static_checks.py"],
        "gaps": ["Chroma WGSL lyric shaders and its Plus/server shader store are unavailable; only clean-room lyric-reactive templates are implemented."],
    },
    "CH-AC-14": {
        "final": "partially_implemented_clean_room_metal_player_shaders_simulator_verified_spotify_runtime_unverified",
        "action": "Built a real runtime-compiled Metal shader engine in Shared/Shader (Prism, Caustics, Pulse, Aurora and Liquid templates), added approximate audio analysis fed from the existing RemoteIO render notify, lyric-aware uniforms from the existing lyrics pipeline, artwork textures, a Shaders settings page (live Metal preview, selection, shuffle, per-shader sliders, favourites, JSON manifest import/export, reset/remove), and embedded SGShaderMetalView in the full-screen player background plane behind the existing artwork field. Disabling, Metal failure or compile failure hides the view and keeps the existing player background. Chroma's WGSL format, its Hub/Workshop service, Visualizer backgrounds and HDR remain unavailable or unimplemented.",
        "required_ui": "Clean-room Shaders settings page implemented under Settings > Player for the redesigned look; Chroma's own player shader stores/Workshop and Visualizer/HDR controls remain unavailable.",
        "required_runtime": "SGShaderMetalView is added to the SGRArtworkField background plane in Redesigned/Player/PlayerField.x; audio is fed from the MusicHaptics RemoteIO render notify; lyrics come from the existing SGKaraoke* functions. Real Spotify 9.2.4 runtime and physical GPU/battery behaviour are unverified; the full app build remains blocked by the foundation gate.",
        "testability": "Host 66 checks, static 130 checks and iOS 26.3 simulator 60 checks (live five-template Metal pipelines), plus 5 raw shader captures, 5 mock-player captures and 2 settings screenshots; physical device unverified.",
        "paths": ["tweak/Sources/Shared/Shader/SGShaderDefinition.h", "tweak/Sources/Shared/Shader/SGShaderCatalog.m", "tweak/Sources/Shared/Shader/SGShaderAudio.m", "tweak/Sources/Shared/Shader/SGShaderLyrics.m", "tweak/Sources/Shared/Shader/SGShaderSource.m", "tweak/Sources/Shared/Shader/SGShaderRenderer.m", "tweak/Sources/Shared/Shader/SGShaderMetalView.m", "tweak/Sources/Shared/Haptics/MusicHaptics.x", "tweak/Sources/Redesigned/Player/PlayerField.x", "tweak/Sources/App/ShaderPages.m", "tweak/Sources/App/Pages.m"],
        "tests": ["harness/shader/test.sh", "harness/shader/host_main.m", "harness/shader/main.m", "harness/shader/static_checks.py", "harness/shader/check_screenshots.py"],
        "gaps": ["Chroma WGSL shader format and Workshop/Hub service are proprietary/unavailable; Spotium uses its own validated manifest and five clean-room templates. Player Visualizer backgrounds and HDR are not implemented. Real Spotify player integration is not runnable until the foundation gate is unblocked; physical-device GPU load, frame pacing and battery impact are unverified."],
    },
    "CH-AC-15": {
        "action": "Audited; tab-bar shaders and HDR remain unimplemented. The clean-room Metal shader engine added for the full-screen player is reusable, but Chroma's tab-bar shader store/HDR service is unavailable and no tab-bar shader rendering or HDR output was added.",
        "existing": "Baseline source evidence: no tab-bar shader store in Spotium. Phase 14 shader follow-up added a reusable clean-room Metal engine for the full-screen player only; the tab bar is not wired to it.",
        "paths": ["tweak/Sources/Shared/Shader/SGShaderRenderer.m", "tweak/Sources/Shared/Shader/SGShaderMetalView.m"],
        "gaps": ["Tab-bar shaders and HDR remain blocked on the unavailable Chroma store/service and are not integrated with the tab bar; no fake tab-bar shaders were added."],
    },
    "CH-AC-16": {
        "final": "partially_implemented_constrained_manifest_import_export_simulator_verified_spotify_runtime_unverified",
        "action": "Implemented a constrained declarative shader manifest (format spotium.shader, version 1): validated JSON manifests up to 32 KB with whitelisted keys, a template allow-list, safe identifier regex, palette and numeric range checks, a 64-shader limit, an isolated Application Support/spotium/shaders folder, no symlink following and no arbitrary source or scripts; added document-picker import and share-sheet export. No arbitrary WGSL/MSL editor, on-device compiler debugging or Chroma server compile contract was implemented because that private service is unavailable.",
        "required_ui": "Local manifest import/export and per-shader settings implemented in the Shaders page; no misleading source-code editor or fake Workshop browser.",
        "required_runtime": "Runtime MSL compiles through MTLDevice newLibraryWithSource on a background render queue; compile and pipeline failures hide the shader view and fall back to the existing player field. Chroma's server compile/debug endpoints remain unavailable.",
        "testability": "Host 66 checks, static 130 checks and simulator 60 checks cover validation, rejection cases, import/export round trips, catalog limits and compilation; real Spotify runtime unverified.",
        "paths": ["tweak/Sources/Shared/Shader/SGShaderDefinition.m", "tweak/Sources/Shared/Shader/SGShaderCatalog.m", "tweak/Sources/App/ShaderPages.m"],
        "tests": ["harness/shader/test.sh", "harness/shader/host_main.m", "harness/shader/main.m", "harness/shader/static_checks.py"],
        "gaps": ["Arbitrary shader source authoring, Chroma WGSL compilation, on-device debug attach/stream/report and Workshop sharing remain unimplemented; the constrained manifest format is not compatible with Chroma's shader packages."],
    },
}

FINAL_BY_BASELINE = {
    "blocked_authorization": "blocked_authorization",
    "blocked_missing_source": "blocked_missing_source",
    "incompatible_with_current_target": "blocked_incompatible_with_current_target",
    "missing_reconstructable": "not_implemented_reconstructable",
    "unknown": "not_implemented_unknown_evidence",
    "implemented_in_vitrine_reusable": "reusable_from_vitrine_not_integrated",
    "implemented_unverified_in_spotium": "implemented_source_host_tested_spotify_runtime_unverified",
    "implemented_incomplete_in_spotium": "partially_implemented_source_host_tested_spotify_runtime_unverified",
}

DEPENDENCIES = {
    "blocked_authorization": "Authorized Chroma account/Plus entitlement, server contract or explicit redistribution permission; see notes.",
    "blocked_missing_source": "Authorized original source, engine code, assets or dependencies; none are present with a reusable license in this repository.",
    "incompatible_with_current_target": "Spotify 9.2.8 (or newer) adapter work and evidence; current target is Spotify 9.2.4 build 920402656.",
    "missing_reconstructable": "Reference screenshots/frames, clean-room implementation time, Spotify 9.2.4 runtime hooks and device verification.",
    "unknown": "More Chroma reference evidence and a Spotify 9.2.4 runtime probe before design or implementation.",
    "implemented_in_vitrine_reusable": "Vitrine GPL-3.0 source port, attribution record, integration into Spotium settings, simulator and device tests.",
    "implemented_unverified_in_spotium": "Existing Spotium source and tests; Spotify 9.2.4 runtime/device verification.",
    "implemented_incomplete_in_spotium": "Existing Spotium source and tests; remaining reference sub-features; Spotify 9.2.4 runtime/device verification.",
}

DIFFICULTY = {
    "blocked_authorization": "very_high (authorization/backend dependency)",
    "blocked_missing_source": "very_high (missing source/assets)",
    "incompatible_with_current_target": "blocked on target change",
    "missing_reconstructable": "medium_to_high (clean-room UI + runtime hooks)",
    "unknown": "unknown (evidence gap)",
    "implemented_in_vitrine_reusable": "medium",
    "implemented_unverified_in_spotium": "low_to_medium",
    "implemented_incomplete_in_spotium": "medium (residual sub-features)",
}

REQUIRED_UI_HINT = {
    "CH-LS-04": "Alphabet picker (Latin/Hangul) and complete furigana/pronunciation display.",
    "CH-AC-05": "Chroma's Plus font store and any remaining reference families.",
    "CH-MI-06": "Fade under the tab bar, artist-name variants and remaining mini-player control sets.",
    "CH-MI-07": "Full icon/link browser search and Chroma page presets.",
    "CH-MI-08": "Colour behind Top picks and remaining Home feed options.",
    "CH-MI-09": "Suggestions (Chips/Rows/Off), Top result card size, completion and Add button options.",
    "CH-MI-10": "Remaining Library grid/layout options.",
    "CH-DA-04": "Time range editor, recaps list, Play as recap/All recaps, announce recaps, shareable recap cards.",
    "CH-EI-06": "Chroma multi-version installer timeline, build picker, beta channel and compatibility cards.",
    "CH-EI-07": "Cloud/Plus backup.",
    "CH-AC-02": "No new UI requirement for local accent picker; verify live result inside Spotify.",
    "CH-AC-04": "Other per-control glass toggles and Plus glass options.",
    "CH-AC-13": "Shader store and exact Chroma font assets are proprietary/unavailable.",
    "CH-AC-17": "Full cross-Spotify checkmark/badge application beyond selection pages.",
    "CH-LS-01": "Spotify runtime sweep verification; Chroma 1.3 automatic timing/Sync-and-Share unavailable.",
    "CH-LS-03": "Chroma Plus Gemini/on-device translation path unavailable; existing providers retained.",
    "CH-LS-05": "Spotify runtime Genius sheet verification.",
    "CH-LS-06": "Chroma lock-screen styles/Plus extras unavailable; locked-device verification.",
    "CH-MI-03": "Remaining Chroma settings tree pages tied to account/Plus/Hub.",
    "CH-MP-13": "Ambient-sound sleep integration unavailable; physical-device timing verification.",
    "CH-MP-14": "Background Music Haptics intentionally omitted without verified implementation.",
}

REQUIRED_RUNTIME_HINT = {
    "CH-AC-02": "SGRAccent.x swaps Spotify green at launch; automatic accent listens for artwork changes and stores the cover colour for next launch. Live in-Spotify swap unverified.",
    "CH-AC-04": "Core/SGGlass.m applies UIScrollEdgeEffect top-edge modes and interactive UIGlassEffect when available, with iOS 18 blur fallback.",
    "CH-AC-05": "Fonts.x applies the chosen family across Spotify labels; imported fonts register with Core Text.",
    "CH-LS-01": "SGRKaraokeView sweeps timed words or estimates line starts; line-by-line disables sweep.",
    "CH-LS-04": "Karaoke romanisation honours SGKeyLyricsFurigana and existing Latin romanisation; Hangul/Latin alphabet switching is not implemented.",
    "CH-MI-06": "Navbar.x swaps Apple-style icons; NowPlayingBar.x rounds/square-cover and Play-only controls; tab bar refresh callback exists. Fade/artist keys unwired.",
    "CH-MI-08": "HomeSections.x keeps/drops shortcut, DJ and shelf sections based on prefs.",
    "CH-MI-09": "SearchSections.x keeps category cards and drops other browse cells; SearchCards.x applies tinted glass when available.",
    "CH-MI-10": "LibraryHeader.x toggles chips; LibraryRows.x applies round artwork and row hairlines.",
    "CH-MP-13": "Sleep timer starts/cancels/fades playback through the existing timer engine; tested with sleep-timer simulator harness.",
}

LICENSING_BLOCKED_SOURCE = (
    "No proprietary Chroma binaries, artwork, fonts or uncopyrightable assets are copied; "
    "clean-room Spotium code only. Required source/assets are unavailable or unlicensed."
)
LICENSING_BLOCKED_AUTH = (
    "No Chroma service access, Plus catalogue, account data or proprietary binaries are reused; "
    "implementing or copying it requires explicit authorization and a documented server contract."
)
LICENSING_IMPLEMENTED = (
    "Clean-room Spotium implementation in this repository; existing GPL/vendor attribution and "
    "third-party licences preserved. No Chroma proprietary components injected."
)


def text_list(value) -> list[str]:
    if isinstance(value, list):
        return [str(v) for v in value if str(v).strip()]
    if value:
        return [str(value)]
    return []


def build_record(entry: dict) -> dict:
    fid = entry["id"]
    baseline = entry["phase8_status"]
    evidence = entry.get("phase8_evidence") or {}
    is_target = fid in PHASE14_TARGETS
    shows = (entry.get("phase8_chroma_shows") or entry.get("chroma_evidence") or "").strip()
    spotium_shows = (entry.get("phase8_spotium_shows") or entry.get("spotium_static_evidence") or "").strip()
    missing = (entry.get("phase8_missing") or "").strip()
    p13_changes = text_list(entry.get("phase13_changes"))
    p13_paths = text_list(entry.get("phase13_source_paths"))
    p13_tests = text_list(entry.get("phase13_tests"))
    p13_remaining = text_list(entry.get("phase13_remaining"))

    final = FINAL_BY_BASELINE[baseline]
    if is_target:
        final = "reconstructed_settings_ui_simulator_verified_spotify_runtime_unverified"
        if fid == "CH-MP-13":
            final = "implemented_and_simulator_harness_verified_spotify_runtime_unverified"
    if fid == "CH-MI-05":
        final = "partially_implemented_settings_search_present_spotify_runtime_unverified"
    if fid == "CH-EI-06":
        final = "partially_implemented_plus_testing_channel_boundary_spotify_runtime_unverified"

    if is_target:
        action = TARGET_ACTION[fid]
    elif baseline == "implemented_in_vitrine_reusable":
        action = "Audited; not integrated in Phase 14. Existing Vitrine code/tests remain the reuse path; next step is porting into Spotium settings with attribution and device verification."
    elif baseline in ("implemented_unverified_in_spotium", "implemented_incomplete_in_spotium"):
        action = "Audited existing implementation, source paths and tests; no new 85-ID-scope runtime code added in this pass. Gaps listed for the dependency-ordered continuation plan."
    elif baseline == "blocked_authorization":
        action = "Audited; remains blocked on explicit authorization/server contract/Plus entitlement. No fake local substitute introduced; documented in the continuation plan."
    elif baseline == "blocked_missing_source":
        action = "Audited; remains blocked on unavailable authorized source/assets/engine. Only legitimate local portions, if any, are listed for future work."
    elif baseline == "missing_reconstructable":
        action = "Audited and planned from reference evidence; not implemented in this pass. Continuation plan orders it behind the foundation gate and high-priority feasible UI/runtime work."
    elif baseline == "incompatible_with_current_target":
        action = "Audited; not portable to current Spotify 9.2.4 target. Deferred until a supported target adapter exists."
    else:
        action = "Audited; evidence is insufficient for a safe implementation. Deferred pending reference capture and a Spotify 9.2.4 runtime probe."

    if is_target:
        status = f"Phase 13 implemented ({entry.get('phase13_status')}); Phase 14 rendered settings UI and simulator-tested; Spotify runtime and device unverified."
    else:
        status = f"Phase 8 baseline: {baseline}; Phase 13 untouched or not a selected target; Phase 14 audited, no device verification."

    existing_parts = [f"Baseline source evidence: {spotium_shows}" if spotium_shows else ""]
    if p13_changes:
        existing_parts.append("Phase 13 work: " + " ".join(p13_changes))
    if is_target:
        existing_parts.append("Phase 14 work: reconstructed settings UI/preview/shell in SGLook/LookPages and re-rendered on the iOS simulator harness.")
    existing = " ".join(part for part in existing_parts if part) or "No Spotium implementation found in the audited source."

    if is_target:
        required_ui = REQUIRED_UI_HINT.get(fid, missing or "Reference settings UI reconstructed; remaining gaps are in the Phase 14 limitations.")
        required_runtime = REQUIRED_RUNTIME_HINT.get(fid, entry.get("phase13_compatibility") or entry.get("phase8_needs_implementation") or "Existing Spotium runtime wiring retained; live Spotify behavior still needs device verification.")
    else:
        required_ui = missing or shows or "No missing UI identified beyond existing Spotium implementation."
        required_runtime = entry.get("phase8_needs_implementation") or entry.get("next_action") or "Verify existing runtime behavior on Spotify 9.2.4."

    if baseline == "blocked_authorization":
        api = "Not available locally: requires authorized Chroma account/Plus/server API or explicit permission; no endpoint may be invented."
        licensing = LICENSING_BLOCKED_AUTH
    elif baseline == "blocked_missing_source":
        api = "Not available: required engine/source/assets are not present with reusable licensing on the current target."
        licensing = LICENSING_BLOCKED_SOURCE
    elif baseline == "incompatible_with_current_target":
        api = "Not compatible with current Spotify 9.2.4 target; requires newer Spotify adapter/evidence."
        licensing = LICENSING_IMPLEMENTED
    elif baseline == "unknown":
        api = "Unknown: reference and API availability not established."
        licensing = LICENSING_IMPLEMENTED
    else:
        api = entry.get("phase13_compatibility") or "Spotium source exists for Spotify 9.2.4; local host/static checks pass where present; real Spotify runtime unverified."
        licensing = LICENSING_IMPLEMENTED

    if is_target:
        testability = ("Host helpers + static/audit checks + rendered iOS 26.3 simulator harness tests (harness/phase14, 23 cases overall) "
                       "cover this page/control; real Spotify runtime, device and visual pixel parity are not verified.")
    elif baseline == "blocked_authorization":
        testability = "Not locally testable without authorized backend/entitlement; would require contract tests and device verification."
    elif baseline == "blocked_missing_source":
        testability = "Blocked pending authorized source/assets; future implementation needs unit, simulator and device tests."
    elif baseline == "missing_reconstructable":
        testability = "Reconstructable: static/host tests plus simulator UI harness and Spotify device verification once implemented."
    elif baseline == "incompatible_with_current_target":
        testability = "Not testable on Spotify 9.2.4; requires a supported newer target."
    elif baseline == "unknown":
        testability = "Not testable yet: evidence and runtime hooks unknown."
    else:
        testability = "Existing host/static tests and full regression; no Spotify runtime or device test in Phase 14."

    references = sorted(set(evidence.get("evidence_ids", []) + text_list(entry.get("phase13_references"))))
    record = {
        "id": fid,
        "name": entry["name"],
        "category": entry.get("category", ""),
        "chroma_evidence": {
            "research_level": entry.get("chroma_evidence", ""),
            "summary": shows or entry.get("chroma_evidence", ""),
            "screenshot_ids": evidence.get("screenshot_ids", []),
            "video_ids": evidence.get("video_ids", []),
            "screenshot_count": len(evidence.get("screenshot_ids", [])),
            "video_count": len(evidence.get("video_ids", [])),
            "reference_ids": references,
        },
        "existing_spotium_implementation": existing,
        "existing_source_paths": sorted(set(p13_paths)),
        "current_status": {
            "phase8_baseline": baseline,
            "phase13_status": entry.get("phase13_status"),
            "phase14_result": entry.get("phase14_result"),
            "spotify_runtime_verified": False,
            "physical_device_verified": False,
        },
        "required_ui": required_ui,
        "required_runtime": required_runtime,
        "dependencies": DEPENDENCIES[baseline],
        "api_availability": api,
        "licensing_provenance": licensing,
        "difficulty": DIFFICULTY[baseline],
        "testability": testability,
        "phase14_action": action,
        "final_disposition": final,
        "remaining_gaps": (p13_remaining or ([missing] if missing else [])),
        "phase13_tests": p13_tests,
        "phase8_priority": entry.get("phase8_priority_label", entry.get("phase8_priority", "")),
        "device_verified": False,
    }
    shader_override = SHADER_OVERRIDES.get(fid)
    if shader_override:
        if shader_override.get("final"):
            record["final_disposition"] = shader_override["final"]
        if shader_override.get("action"):
            record["phase14_action"] = shader_override["action"]
        if shader_override.get("required_ui"):
            record["required_ui"] = shader_override["required_ui"]
        if shader_override.get("required_runtime"):
            record["required_runtime"] = shader_override["required_runtime"]
        if shader_override.get("testability"):
            record["testability"] = shader_override["testability"]
        if shader_override.get("existing"):
            record["existing_spotium_implementation"] = shader_override["existing"]
        if shader_override.get("paths"):
            record["existing_source_paths"] = sorted(set(record["existing_source_paths"] + shader_override["paths"]))
        if shader_override.get("tests"):
            record["phase13_tests"] = sorted(set(record["phase13_tests"] + shader_override["tests"]))
        if shader_override.get("gaps"):
            record["remaining_gaps"] = shader_override["gaps"]
    return record


def main() -> None:
    source = json.loads(SOURCE.read_text(encoding="utf-8"))
    features = [build_record(entry) for entry in source["features"]]
    assert len(features) == 85, len(features)
    assert len({f["id"] for f in features}) == 85
    disposition_counts = Counter(f["final_disposition"] for f in features)
    baseline_counts = Counter(f["current_status"]["phase8_baseline"] for f in features)
    payload = {
        "schema": "spotium.phase14.full-feature-audit.v1",
        "generated": date.today().isoformat(),
        "source": "docs/detailed/verification/feature-matrix.md + outputs/phase8-chroma-disposition.json + outputs/chroma-evidence-index.json",
        "scope_note": (
            "Complete audit of all 85 Chroma feature IDs. Audio-visual evidence is from the preserved Chroma "
            "reference collection; no proprietary Chroma components were copied. Phase 14 work was verified at "
            "source, host/static and rendered-simulator-harness levels only. No physical-device verification was "
            "performed, and the full Spotium app could not be built or launched because the foundation gate "
            "remains blocked. No completion percentage is claimed."
        ),
        "verification_levels": {
            "source": "present in tweak/Sources and built into the tweak package",
            "host_static": "host helpers, static/audit tests, regression suite",
            "simulator": "rendered Phase14LookHarness and ShaderHarness on booted iPhone 16e iOS 26.3; real shipped sources with Spotify stubs",
            "spotify_runtime": "NOT verified in this phase (foundation gate blocked)",
            "physical_device": "NOT performed (prohibited in this session)",
            "visual": "rendered simulator captures compared with Chroma reference screenshots; not pixel-perfect",
        },
        "summary": {
            "total_ids": len(features),
            "phase14_targets": len(PHASE14_TARGETS),
            "other_ids_audited": len(features) - len(PHASE14_TARGETS),
            "baseline_status_counts": dict(sorted(baseline_counts.items())),
            "final_disposition_counts": dict(sorted(disposition_counts.items())),
            "phase14_simulator_cases": 23,
            "phase14_shader_harness_checks": {"host": 66, "static": 130, "simulator": 60, "screenshots": 12},
            "physical_device_verified": 0,
            "spotify_runtime_verified": 0,
        },
        "features": features,
    }
    OUT.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}: {len(features)} features; dispositions: {dict(sorted(disposition_counts.items()))}")


if __name__ == "__main__":
    main()
