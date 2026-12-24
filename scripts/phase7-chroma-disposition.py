#!/usr/bin/env python3
"""Build the Phase 7 update of the 85-ID Chroma feature disposition.

Input: outputs/phase6-chroma-disposition.json (preserved, unchanged).
Outputs:
  outputs/phase7-chroma-disposition.json
  outputs/phase7-unified-feature-matrix.md
  docs/detailed/research-and-evidence/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md

Phase 7 moves only features with new source and tests in this workspace. Static and host-test
status is never runtime or device parity. Chroma 1.3.0-only features remain blocked for the
Spotify 9.2.4 target; Chroma 1.2.0 is the 9.2.4 compatibility reference.
"""
import json
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "outputs"
DOCS = ROOT / "docs" / "detailed" / "research-and-evidence" / "chroma"

# Features that Chroma 1.3.0 introduced (outputs/chroma-1.3.0-vs-1.2.0.md §3.1–3.2).
INTRODUCED_1_3 = {
    "CH-DA-01": "Music Recognition (ShazamKit, Plus; 1.3.0-alpha.1)",
    "CH-AC-01": "Light theme and Themes page (applying Plus; 1.3.0-alpha.1)",
    "CH-MI-14": "Liked Songs blue look (1.3.0-alpha.1)",
    "CH-DA-05": "Playlist games (six games; 1.3.0-alpha.1)",
    "CH-AC-14": "HDR shaders for the player and tab bar (Plus; 1.3.0-alpha.1)",
    "CH-AC-15": "HDR shader brightness (Plus; 1.3.0-alpha.1)",
    "CH-MP-11": "Stage spatial audio (Plus; 1.3.0-alpha.4)",
    "CH-EI-01": "Open in Chroma Safari web extension (1.3.0-beta.1)",
    "CH-LS-09": "Word timing, Sync and Share (Plus; 1.3.0-beta.2)",
    "CH-LS-10": "Rhyme highlighting (Plus; 1.3.0-beta.2)",
    "CH-AC-11": "Looks (Plus; 1.3.0-beta.2)",
}

# Existing features Chroma 1.3.0 changed or extended (same source).
CHANGED_1_3 = {
    "CH-MI-21": "Music-app player drawing; karaoke line transitions; full-screen added cover; line over covers; smooth song changes (alpha.1, alpha.4, beta.1)",
    "CH-AC-07": "Player background, text and controls drawn as the Music app; added cover fills the player (alpha.1)",
    "CH-LS-01": "Karaoke lyrics pass line to line as the Music app does (alpha.1)",
    "CH-AC-08": "Artist photos and album covers source/order choices; added cover in full-screen player; animated song-change toggle (alpha.1, alpha.4, beta.1)",
    "CH-AC-09": "Cover picking extended by 1.3.0 player changes (alpha.4)",
    "CH-MI-13": "Artist pages show albums, singles and compilations in rows of large covers with a round Play button (alpha.1)",
    "CH-MI-12": "Artist photo and album cover sources and order (alpha.1)",
    "CH-MI-08": "Top picks can show any Home shelf (alpha.1)",
    "CH-MI-06": "Tab bar/mini player glass colour; mini player depth and sideways swipe (alpha.1, beta.1)",
    "CH-AC-04": "Shortcut tiles can leave Liquid Glass; tab bar and mini player glass colour (alpha.1)",
    "CH-MI-04": "Hub store look and Shared by You (Plus; alpha.1)",
    "CH-MI-05": "Shared by You live/pending review list (Plus; alpha.1)",
    "CH-MP-07": "Device button with Apple's icon option; hide X beside playlist title (alpha.4, beta.4)",
    "CH-MP-14": "Tab bar taps on the Vibrations page (alpha.4)",
    "CH-MP-09": "Sing model choice (Studio cleanest) and Sing/Stage player button (beta.1, beta.4)",
    "CH-MP-10": "Stem mixer model choice (beta.1, beta.4)",
    "CH-MP-05": "Hide Spotify's AI chat button; faster-than-1.2x playback stutter fixed (beta.1)",
    "CH-MI-11": "Search field in playlists and Liked Songs; pull to open search with keyboard (beta.2)",
    "CH-MI-09": "Liked Songs search entry point (beta.2)",
}

UPDATES = {
    "CH-DA-07": {
        "phase7_status": "implemented_unverified_in_spotium",
        "phase7_evidence": (
            "Phase 7 source implementation: Shared/AIContent/AIContentCore.{h,m} maps two switches to six "
            "Spotify 9.2.4 AI flags (ios-creator-impl.is_ai_persona_badge_enabled, "
            "ios-creator-impl.is_ai_attribution_enabled, ios-feature-search.ai_persona_badge_enabled, "
            "ios-listuxplatformconsumers-defaultrowslotplugins.ai_persona_badge_enabled for 'AI badge'; "
            "ios-creator-impl.is_likely_ai_persona_badge_enabled, ios-feature-search.likely_ai_persona_badge_enabled "
            "for 'Include likely AI', only while AI badge is on). AIContent.m registers a non-overriding flag forcer "
            "(preference keys spotifyglass.ai.artistBadge and spotifyglass.ai.likelyBadge), adds the AI content page "
            "with SGRestartNote, and App/ModSettings.x adds the row plus summary. Host tests (harness/phase7/test.sh, "
            "test_ai_content_wiring + phase7_core_main) pass; tweak gmake package compiled. All six flag strings are "
            "present in the 9.2.4 reference executable. Runtime badge rendering on a device is NOT verified."
        ),
        "phase7_next_action": (
            "On a signed 9.2.4 device, open Search and an AI-labelled artist with each switch, confirm Spotify's own "
            "badge appears/disappears, and check that likely-only does not mark anything with AI badge off. If Spotify "
            "9.2.4 gates the badges behind another flag, force it in AIContentCore.m and re-test."
        ),
        "phase7_changed": True,
    },
    "CH-DA-04": {
        "phase7_status": "implemented_unverified_in_spotium",
        "phase7_evidence": (
            "Phase 7 port from Vitrine Shared/ListeningStats (GPL-3.0; vitrine@25deb9a6c40ed23696f982c8744a3b7daf0757a8; "
            "attribution kept in all five files) into tweak/Sources/Shared/ListeningStats: SGPlayLog.{h,m} is Foundation "
            "only and unchanged in logic except the export marker (spotium_counted; legacy vitrine_counted still read); "
            "ListeningStats.m records plays via SGPlayerStateObserver under spotifyglass.stats.record, with the log at "
            "Application Support/Spotium/Listening.tsv; ListeningStatsPage.m uses Spotium's alert/share helpers and writes "
            "Streaming_History_Audio_Spotium.json; App/ModSettings.x adds the Listening stats row and On/Off summary. "
            "Host test harness/phase7/listening_stats_main.m compiles the production SGPlayLog.m and passes (extended/basic "
            "export shapes, short-play markers, merge dedupe, record/flush/reload, export round-trip, top lists); "
            "harness/phase7/test.sh passes 11 tests; tweak gmake package compiled. Device UI and real exports are NOT tested."
        ),
        "phase7_next_action": (
            "On a signed 9.2.4 device, play tracks past 30 s and short tracks past half their length, import Spotify's "
            "StreamingHistory_music and Streaming_History_Audio exports (JSON and zip), export/share, erase, and check the "
            "log survives relaunch and background memory release. Known limits: repeat-one replays are not counted and a "
            "play cut off by app termination is lost."
        ),
        "phase7_changed": True,
    },
    "CH-EI-09": {
        "phase7_status": "implemented_unverified_in_spotium",
        "phase7_evidence": (
            "Phase 7 source implementation adapted from Vitrine Shared/KeyCommands/KeyCommands.x (GPL-3.0; "
            "vitrine@25deb9a6c40ed23696f982c8744a3b7daf0757a8; attribution in KeyCommands.{h,m,x}) into "
            "Shared/Player/KeyCommands.{h,m,x}. KeyCommands.x hooks ContainerUI_RootUIInternalImpl.RootViewController, "
            "resolved with objc_getClass and %init(ContainerUI_RootUIInternalImpl_RootViewController = root), under "
            "both looks. Space = play/pause, Cmd+Right = next, Cmd+Left = previous, using Spotium's guarded "
            "SGPlayerTogglePlayPause/SGPlayerSkipToNext/SGPlayerSkipToPrevious and SGPlayerInstance; canPerformAction: "
            "refuses the shortcuts while the first responder conforms to UITextInput; duplicate input/modifier commands "
            "are not added. Static test harness/phase7/test_phase7.py checks the wiring and confirms the class string "
            "and keyCommands selector exist in the 9.2.4, 9.1.90 and 9.2.8 reference executables. Host Core/Foundation "
            "tests pass; tweak package compiled. Real keyboard/IPad behavior is NOT tested."
        ),
        "phase7_next_action": (
            "On a signed 9.2.4 device with a hardware keyboard, verify Space and Cmd+Left/Right in the player, check the "
            "shortcut list under the Cmd key, and confirm typing in Search keeps Space and cursor movement. Device test pending."
        ),
        "phase7_changed": True,
    },
    "CH-EI-11": {
        "phase7_status": "implemented_incomplete_in_spotium",
        "phase7_evidence": (
            "Phase 6 ported SGSpotifyUses92Architecture (SGSpotifyBuild.h) and gated AdNetwork.x 9.2-only rewrites. "
            "Phase 7 adds App/Onboarding/EnvironmentWarning.{h,m}: Mod Settings shows red warning rows (tap alert; no launch "
            "alert) for an unsupported Spotify version (Core/SGSpotifySupport.h: exact-match supported 9.2.4, likely 9.1.90, "
            "anything else unsupported including 9.2.8; unknown/missing version stays silent), an injected EeveeSpotify "
            "dylib/class, missing NSSupportsLiveActivities (iOS 17+), missing MusicHapticsSupported, and "
            "UIDesignRequiresCompatibility=true while the redesign is stored; SGLogEnvironmentState logs once from "
            "App/ModSettings.x's constructor. plist/liquid-glass.plist now declares MusicHapticsSupported=true (the "
            "existing 9.2.4 test IPA predates this and still lacks the key, which its warning will report). Host tests cover "
            "SGSpotiumSpotifySupportForVersion; static wiring tests pass; tweak package compiled. Still incomplete: old IPAs "
            "need a rebuild for plist fixes, and no device verification exists."
        ),
        "phase7_next_action": (
            "Rebuild a signed 9.2.4 IPA from the pipeline so the new plist key is present, verify the warning rows disappear "
            "on a clean 9.2.4 build, verify alerts appear on 9.2.8 and with EeveeSpotify injected, and keep 9.2.8 fail-closed."
        ),
        "phase7_changed": True,
    },
    "CH-LS-06": {
        "phase7_status": "implemented_incomplete_in_spotium",
        "phase7_evidence": (
            "Phase 6's 'missing' disposition was incorrect: Spotium already ships Shared/LockScreenLyrics/LockScreenLyrics.{h,x} "
            "(flag spotifyglass.lockScreenLyrics, row SGLockScreenLyricsRow 'Lock screen lyrics' offered in Shared/Lyrics/"
            "LyricsSettings.m and included by App/Pages.m for both looks) and redraws MPNowPlayingInfoCenter with the current "
            "karaoke line in place of the artist, honouring SGKaraokeDelayMs. Phase 7 adds static regression coverage in "
            "harness/phase7/test_phase7.py. Incomplete against Chroma's lock-screen styles/full-screen presentation: Spotium "
            "has the current-line swap only, not Chroma's lock-screen style picker or styling."
        ),
        "phase7_next_action": (
            "Verify the current-line swap on a signed 9.2.4 device with the screen locked under both looks. Treat lock-screen "
            "style selection as a separate appearance feature; do not copy Chroma's compiled lock-screen style code."
        ),
        "phase7_changed": True,
    },
    "CH-MP-06": {
        "phase7_status": "implemented_incomplete_in_spotium",
        "phase7_evidence": (
            "Phase 7 adds the per-output half: Shared/AudioEffects/AudioEffectsOutputsCore.{h,m} stores uid -> {name, preset} "
            "under spotifyglass.audioOutputPresets (outside the dsp. prefix so user presets never capture it); "
            "AudioEffectsOutputs.m applies a remembered output's built-in or user preset when AutoEq.m's single route "
            "observer calls SGDSPOutputChanged, keeps Audio effects' master state on route changes, restores the pre-preset "
            "settings snapshot (SGDSPValuesSnapshot/SGDSPRestoreValues in AudioEffectsPresets) when an unremembered output "
            "connects, and applies AutoEq's per-output correction on top; AudioEffectsOutputsPage.m adds the 'Preset per "
            "output' page (current output, per-output picker, remembered outputs, confirm Reset all outputs). AudioEffectsPage.m "
            "adds the fourth section-0 row with value summary. Per-output lyrics delay: Shared/Lyrics/LyricsDelayCore.{h,m} + "
            "keys spotifyglass.lyricsDelayPerOutput and spotifyglass.lyrics.output; KaraokeSource.x SGKaraokeDelayMs/"
            "SGKaraokeSetDelayMs read/write the current output's delay when the option is on; LyricsSettings.m and App/Pages.m "
            "add the switch under Delay. Host tests (preset table normalization/update, delay selection/clamping) and static "
            "wiring tests pass; tweak package compiled. Per-song speed/pitch/reverb memory is NOT implemented; device route "
            "changes and UI are NOT tested."
        ),
        "phase7_next_action": (
            "On a signed 9.2.4 device, switch between AirPods/CarPlay/speaker with Audio effects on/off and confirm presets "
            "and delays restore correctly, including a deleted user preset. Implement per-song speed/pitch/reverb memory "
            "separately (SpeedPitch menu/state keys) before marking CH-MP-06 complete."
        ),
        "phase7_changed": True,
    },
    "CH-DA-06": {
        "phase7_status": "missing_reconstructable",
        "phase7_evidence": (
            "Examined in Phase 7 and deferred: Spotium's 0.22.0-era base has no redesign podcast/episode pages, episode "
            "player controls (skip 15, speed, sleep timer, chapters, transcript, queue) or hide-Podcasts/audiobook switches; "
            "implementing them needs 9.2.4 private page/player hooks plus new UI. Not attempted so the session stayed on "
            "implementable features. No placeholder page or dummy switches were added."
        ),
        "phase7_next_action": (
            "Next milestone: map 9.2.4 podcast page and episode player classes in the test IPA, implement hide-Podcasts/"
            "audiobook switches under Shared first (independent of server), then the redesign episode page/player. Blocked "
            "for server-backed parts; do not copy Chroma compiled binaries or fabricate UI."
        ),
        "phase7_changed": True,
    },
    "CH-EI-05": {
        "phase7_status": "missing_reconstructable",
        "phase7_evidence": (
            "Examined in Phase 7 and deferred: no problem/crash report system exists in Spotium source; account-backed "
            "reporting needs a server contract, and the screenshot/screen-recording prompt plus trimming UX are large. "
            "Vitrine's audit lists a reusable GPL-3.0 candidate (VIT-FEAT), not inspected or ported in Phase 7. Not "
            "attempted; no placeholder report button was added."
        ),
        "phase7_next_action": (
            "Next milestone: inspect Vitrine's problem-report module for a local-only draft/export path that does not "
            "require Chroma's account service; if account reporting is required, keep blocked on server contract and "
            "authorization. Do not claim crash reporting without a real backend."
        ),
        "phase7_changed": True,
    },
}

STATUS_LABEL = {
    "implemented_unverified_in_spotium": "Implemented in Spotium (static source and host/static tests exist; runtime unverified)",
    "implemented_incomplete_in_spotium": "Partially implemented in Spotium (some subfeatures missing; runtime unverified)",
    "implemented_in_vitrine_reusable": "Implemented in Vitrine and potentially reusable",
    "implemented_in_pixie_required": "Implemented in Pixie and required for Spotium",
    "missing_reconstructable": "Missing and reconstructable from legitimate source / documented behaviour",
    "incompatible_with_current_target": "Blocked: incompatible with current Spotify 9.2.4 target (needs 9.2.8 adapter work)",
    "blocked_missing_source": "Blocked: unavailable source / dependencies / proprietary assets",
    "blocked_authorization": "Blocked: licensing, authorization, server contract or Plus entitlement",
    "unknown": "Unknown: evidence insufficient",
}

ORIGIN_LABEL = {
    "already_exists_in_spotium": "Already exists in Spotium (before Phase 7 or implemented in Phase 7)",
    "introduced_or_changed_in_chroma_1_3": "Introduced or changed in Chroma 1.3.0",
    "exists_in_chroma_1_2_adaptable": "Exists in Chroma 1.2.0; adaptable to 9.2.4",
    "exists_in_vitrine": "Exists in Vitrine (reusable module)",
    "needs_independent_or_blocked": "Needs independent Spotium work or remains blocked",
}


def origin_for(row, status):
    in_spotium = status in ("implemented_unverified_in_spotium", "implemented_incomplete_in_spotium",
                            "implemented_in_pixie_required")
    introduced = row["id"] in INTRODUCED_1_3 or bool(row.get("chroma_1_3_only")) or row["id"] in CHANGED_1_3
    changed = row["id"] in CHANGED_1_3
    in_12 = "1.2.0" in row.get("chroma_applies_to", [])
    in_vitrine = bool(row.get("vitrine_reusable"))
    evidence_text = (row.get("notes") or "") + " " + (row.get("spotium_static_evidence") or "")
    pweevee = "pweevee" in evidence_text.lower()
    if in_spotium:
        route = "already_exists_in_spotium"
    elif introduced:
        route = "introduced_or_changed_in_chroma_1_3"
    elif in_vitrine:
        route = "exists_in_vitrine"
    elif in_12:
        route = "exists_in_chroma_1_2_adaptable"
    else:
        route = "needs_independent_or_blocked"
    delta = INTRODUCED_1_3.get(row["id"]) or CHANGED_1_3.get(row["id"]) or ""
    return {
        "route": route,
        "route_label": ORIGIN_LABEL[route],
        "already_in_spotium": in_spotium,
        "exists_in_chroma_1_2": in_12,
        "introduced_in_chroma_1_3": row["id"] in INTRODUCED_1_3 or bool(row.get("chroma_1_3_only")),
        "changed_in_chroma_1_3": changed,
        "chroma_1_3_delta": delta,
        "exists_in_vitrine": in_vitrine,
        "earlier_pweevee_reference_noted": pweevee,
        "needs_independent_spotium_work": not in_spotium,
    }


def main():
    phase6 = json.loads((OUT / "phase6-chroma-disposition.json").read_text())
    features = []
    changed = []
    status_moved = []
    for item in phase6["features"]:
        row = dict(item)
        update = UPDATES.get(item["id"])
        row["phase6_status"] = item["phase6_status"]
        if update:
            new_status = update["phase7_status"]
            row["phase7_status"] = new_status
            row["phase7_status_label"] = STATUS_LABEL[new_status]
            row["phase7_evidence"] = update["phase7_evidence"]
            row["phase7_next_action"] = update["phase7_next_action"]
            row["phase7_changed"] = True
            changed.append(item["id"])
            if new_status != item["phase6_status"]:
                status_moved.append(item["id"])
        else:
            row["phase7_status"] = item["phase6_status"]
            row["phase7_status_label"] = STATUS_LABEL[item["phase6_status"]]
            row["phase7_evidence"] = item.get("phase6_evidence", "")
            row["phase7_next_action"] = item.get("phase6_next_action", "")
            row["phase7_changed"] = False
        row["phase7_origin"] = origin_for(row, row["phase7_status"])
        features.append(row)

    counts = Counter(row["phase7_status"] for row in features)
    route_counts = Counter(row["phase7_origin"]["route"] for row in features)
    result = {
        "schema": "spotium.phase7.chroma_disposition.v1",
        "generated": "2026-12-21",
        "source": "outputs/phase6-chroma-disposition.json (preserved)",
        "notes": (
            "Phase 7 updates six IDs with new source and tests; the other 79 carry Phase 6 forward. "
            "Implemented_unverified means source + host/static tests only, not device runtime. "
            "Chroma 1.3.0-only features remain blocked on the Spotify 9.2.4 target. "
            "No compiled Chroma binaries were used as source; Chroma ODS screenshots were not received."
        ),
        "summary": {
            "total": len(features),
            "counts": dict(sorted(counts.items())),
            "changed_in_phase7": changed,
            "status_moved_in_phase7": status_moved,
            "origin_routes": dict(sorted(route_counts.items())),
            "chroma_1_3_introduced_ids": sorted(INTRODUCED_1_3),
            "chroma_1_3_changed_ids": sorted(CHANGED_1_3),
        },
        "status_labels": STATUS_LABEL,
        "origin_labels": ORIGIN_LABEL,
        "features": features,
    }
    (OUT / "phase7-chroma-disposition.json").write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n")

    # Unified feature matrix.
    lines = [
        "# Spotium v4 — Phase 7 Updated Chroma 1.3.0 85-Feature Disposition",
        "",
        "Date: 21 December 2026. Companion data: `outputs/phase7-chroma-disposition.json` (all 85 IDs preserved).",
        "Phase 5 and Phase 6 records remain unchanged in `outputs/phase5-*` and `outputs/phase6-*`.",
        "Statuses are static source and host/static test status only. No device runtime, UI, or screenshot verification was performed.",
        "Primary target: Spotify 9.2.4. Spotify 9.2.8 stays unsupported and fail-closed.",
        "",
        "## 1. Summary",
        "",
        "| Phase 7 status | Count | Meaning |",
        "|---|---:|---|",
    ]
    for status, count in sorted(counts.items(), key=lambda pair: (-pair[1], pair[0])):
        lines.append(f"| `{status}` | {count} | {STATUS_LABEL[status]} |")
    lines += [
        f"| **Total** | **{len(features)}** | |",
        "",
        f"Changed in Phase 7: {', '.join(changed)}.",
        f"Status moved in Phase 7: {', '.join(status_moved)}. CH-EI-11, CH-LS-06 and CH-MP-06 changed evidence but kept `implemented_incomplete_in_spotium`.",
        "",
        "## 2. Origin routes (Chroma 1.2.0 vs 1.3.0 vs Spotium/Vitrine/PwEevee)",
        "",
        "| Origin route | Count | Meaning |",
        "|---|---:|---|",
    ]
    for route, count in sorted(route_counts.items(), key=lambda pair: (-pair[1], pair[0])):
        lines.append(f"| `{route}` | {count} | {ORIGIN_LABEL[route]} |")
    lines += [
        "",
        "Full per-ID reasoning is in `outputs/phase7-chroma-disposition.json` (`phase7_origin`) and",
        "`docs/detailed/research-and-evidence/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md`.",
        "",
        "## 3. Phase 7 implementations",
        "",
        "| ID | Feature | Phase 7 status | Key source | Verification |",
        "|---|---|---|---|---|",
        "| CH-DA-07 | AI content marker | `implemented_unverified_in_spotium` | `tweak/Sources/Shared/AIContent/*`, `App/ModSettings.x` | `harness/phase7/test.sh` (AI core host + wiring); 9.2.4 flag strings checked; package compiled |",
        "| CH-DA-04 | Listening stats (Vitrine port, GPL-3.0) | `implemented_unverified_in_spotium` | `tweak/Sources/Shared/ListeningStats/*`, `App/ModSettings.x` | `harness/phase7/test.sh` (SGPlayLog host + wiring); package compiled |",
        "| CH-EI-09 | Hardware keyboard shortcuts (Vitrine-adapted, GPL-3.0) | `implemented_unverified_in_spotium` | `tweak/Sources/Shared/Player/KeyCommands.{h,m,x}` | static wiring + class/selector check in 3 reference IPAs; package compiled |",
        "| CH-EI-11 | Environment warnings + plist key | `implemented_incomplete_in_spotium` | `tweak/Sources/Core/SGSpotifySupport.h`, `App/Onboarding/EnvironmentWarning.{h,m}`, `ModSettings.x`, `plist/liquid-glass.plist` | version-kind host test + static wiring; package compiled |",
        "| CH-LS-06 | Lock-screen lyrics (existing; Phase 6 disposition corrected) | `implemented_incomplete_in_spotium` | `tweak/Sources/Shared/LockScreenLyrics/*`, `Shared/Lyrics/LyricsSettings.m`, `App/Pages.m` | static regression test; current-line swap only |",
        "| CH-MP-06 | Per-output audio presets + per-output lyrics delay (per-song still missing) | `implemented_incomplete_in_spotium` | `Shared/AudioEffects/AudioEffectsOutputs*.{h,m}`, `AudioEffectsPresets.*`, `AudioEffectsPage.*`, `AutoEq.m`; `Shared/Lyrics/LyricsDelayCore.{h,m}`, `KaraokeSource.x`, `LyricsSettings.m`, `App/Pages.m` | pure-table/delay host tests + static wiring; package compiled; per-song speed/pitch/reverb not implemented |",
        "",
        "## 4. Per-feature table (IDs preserved)",
        "",
        "| ID | Feature | Phase 6 status | Phase 7 status | Origin route | Phase 7 evidence / next action |",
        "|---|---|---|---|---|---|",
    ]
    for row in features:
        evidence = row.get("phase7_evidence") or ""
        nxt = row.get("phase7_next_action") or ""
        detail = (evidence + (" Next: " + nxt if nxt else "")).replace("|", "\\|").replace("\n", " ").strip()
        if not row["phase7_changed"]:
            detail = "Carried forward from Phase 6. " + detail
        lines.append(
            f"| {row['id']} | {row['name']} | `{row['phase6_status']}` | `{row['phase7_status']}` | "
            f"`{row['phase7_origin']['route']}` | {detail[:620]} |")
    lines += [
        "",
        "## 5. What did not change",
        "",
        "- No Chroma-only, server-backed, Plus-gated, Chroma 1.3.0-only or 9.2.8-dependent feature was unblocked or",
        "  given a compatibility fallback. Compiled Chroma binaries were not used as source or injected.",
        "- CH-DA-06 (podcasts/audiobooks) and CH-EI-05 (problem/crash reports) remain `missing_reconstructable` with",
        "  concrete next steps; no placeholder UI was added.",
        "- Full settings search, app language/localization and Profile remain held (Profile depends on Vitrine Kit not",
        "  present in Spotium).",
        "- Runtime/device verification, visual comparison and Chroma ODS screenshot intake remain pending.",
        "",
    ]
    (OUT / "phase7-unified-feature-matrix.md").write_text("\n".join(lines))

    # Chroma 1.2.0 vs 1.3.0 origin analysis.
    origin_lines = [
        "# Chroma 1.2.0 vs 1.3.0 — Feature Origin Analysis for the Spotify 9.2.4 Target",
        "",
        "Date: 21 December 2026. Sources: `outputs/chroma-1.3.0-vs-1.2.0.md`, `outputs/chroma-1.3.0-vs-1.2.0` string",
        "evidence (C12/C13 dylibs), `outputs/chroma-research.md`, `outputs/chroma-feature-inventory.json`, Phase 6",
        "disposition, and Phase 7 static checks of the 9.2.4 reference executable and workspace source.",
        "",
        "Scope: every one of the 85 CH-* IDs is classified in `outputs/phase7-chroma-disposition.json` (`phase7_origin`).",
        "This document records the version-origin findings and the resulting implementation route. Nothing here was run",
        "on a device; Chroma 1.3.0 target evidence is Spotify 9.2.8 (beta.4) while Spotium's primary target is Spotify 9.2.4.",
        "",
        "## 1. What differs between Chroma 1.2.0 and 1.3.0",
        "",
        "- **1.2.0 (public baseline, Spotify 9.2.4, C12, 906 named classes)** is the usable 9.2.4 compatibility reference.",
        "  Its main dylib targets 9.2.4 and its public release notes / 23 in-app What's New entries describe: redesign",
        "  podcasts, covers and animated covers, own logos/editor/sharing, free tab bar/editor/mini player, landscape player,",
        "  Music-app player sheet/full-screen cover/devices button, lyrics source picker/timing shift/word-timing merge,",
        "  search colours/suggestions/top card, song colours, page headers, upcoming albums, per-output balance, Disco icon,",
        "  welcome screen and screenshot report prompt.",
        "- **1.3.0-beta.4 (compiled reference, Spotify 9.2.8, C13, 1,070 named classes, +164)** adds: Themes/light theme,",
        "  Hub redesign + Shared by You, six Playlist games, ShazamKit Music Recognition, Stage spatial audio, Sing/stem model",
        "  choices, word timing/Sync and Share, rhyme highlighting, Looks, HDR shaders, Safari 'Open in Chroma' extension,",
        "  Liked Songs blue look, Apple device icon option, playlist/Liked Songs search, AI chat hide button, tab bar taps,",
        "  mini-player depth/swipe, artists & albums cover rows/sources, Home/tab bar glass colour and Music-app player drawing.",
        "- **Not 9.2.4-compatible:** C13-specific classes, 22 1.3.0 What's New entries, server endpoints and model files are",
        "  for 9.2.8/Plus; they cannot be reconstructed from the supplied 1.2.0 kit and are not in Spotium's 9.2.4 baseline.",
        "  Logo effects (CH-AC-10) remain unresolved between 1.2.0 and 1.3.0 (U-13).",
        "- **Same in both:** the Phase 7 implemented features (AI content, listening stats, hardware keyboard shortcuts,",
        "  environment checks, lock-screen lyrics, per-output settings) have string/flag evidence in both C12 and C13, so",
        "  the 1.2.0 (Spotify 9.2.4) reference applies and no 1.3.0-only dependency is needed.",
        "",
        "## 2. Origin routes for all 85 IDs",
        "",
        "| Origin route | Count | Meaning |",
        "|---|---:|---|",
    ]
    for route, count in sorted(route_counts.items(), key=lambda pair: (-pair[1], pair[0])):
        origin_lines.append(f"| `{route}` | {count} | {ORIGIN_LABEL[route]} |")
    origin_lines += [
        "",
        "Notes on the routes:",
        "- `already_exists_in_spotium` includes features present before Phase 7 (some partial, see status) and the six",
        "  features with Phase 7 evidence.",
        "- `introduced_or_changed_in_chroma_1_3` covers the 11 features introduced in 1.3.0 and any of the 19 existing",
        "  features 1.3.0 changed that are not already in Spotium; all remain constrained by the 9.2.4 target and the",
        "  1.2.0 kit's missing source.",
        "- `exists_in_vitrine` marks features the Phase 5/6 audit listed as reusable from Vitrine (GPL-3.0). Only",
        "  CH-AC-05 (Fonts), CH-DA-04 (Listening stats) and CH-EI-09 (Key commands, from Chroma evidence pattern adapted",
        "  through Vitrine's approach) were ported; CH-EI-11's 9.2 guard came from Vitrine's SGSpotifyBuild.h.",
        "- `earlier_pweevee_reference_noted` is a text-evidence flag only (the inventory notes or Spotium evidence mention",
        "  PwEevee); PwEevee is the Spotium 3.6.2 predecessor, already reused throughout Spotium's source.",
        "- Every ID not already present in Spotium is flagged `needs_independent_spotium_work: true`; its route says",
        "  whether the reference comes from Chroma 1.2.0, Chroma 1.3.0, Vitrine, or whether it remains blocked or unknown.",
        "  The Phase 7 features (CH-DA-07, CH-EI-09, CH-LS-06, CH-MP-06, CH-EI-11, CH-DA-04) are Spotium original or",
        "  adapted source, not copied Chroma code.",
        "",
        "## 3. Per-feature origin table",
        "",
        "| ID | Feature | Chroma 1.2.0 | Chroma 1.3.0 introduced | Chroma 1.3.0 changed | Vitrine reusable | PwEevee noted | Spotium already | Origin route | 1.3.0 delta |",
        "|---|---|---|---|---|---|---|---|---|---|",
    ]
    for row in features:
        o = row["phase7_origin"]
        yn = lambda v: "yes" if v else "no"
        delta = (o.get("chroma_1_3_delta") or "").replace("|", "\\|")
        origin_lines.append(
            f"| {row['id']} | {row['name']} | {yn(o['exists_in_chroma_1_2'])} | {yn(o['introduced_in_chroma_1_3'])} | "
            f"{yn(o['changed_in_chroma_1_3'])} | {yn(o['exists_in_vitrine'])} | {yn(o['earlier_pweevee_reference_noted'])} | "
            f"{yn(o['already_in_spotium'])} | `{o['route']}` | {delta} |")
    origin_lines += [
        "",
        "## 4. Decisions for the Spotify 9.2.4 target",
        "",
        "- Use Chroma 1.2.0 evidence for 9.2.4 behaviour; every 1.3.0-only entry stays blocked or documented, not",
        "  silently back-ported or simulated.",
        "- Implement features that depend only on public behaviour and 9.2.4 symbols present in the test IPA (AI flags,",
        "  keyboard shortcuts, environment checks, lock-screen current line, per-output presets/delay, listening stats).",
        "- Do not inject compiled C12/C13 binaries; do not claim parity from strings/classes alone; keep runtime claims open.",
        "",
    ]
    DOCS.mkdir(parents=True, exist_ok=True)
    (DOCS / "chroma-1.2.0-vs-1.3.0-origin-analysis.md").write_text("\n".join(origin_lines))
    print(json.dumps(result["summary"], indent=2))


if __name__ == "__main__":
    main()
