#!/usr/bin/env python3
"""Build the Phase 5 per-feature disposition of the 85 Chroma feature IDs (IDs preserved).

Inputs: outputs/chroma-feature-matrix.md (status + notes), outputs/chroma-feature-inventory.json
(applies_to and names). Outputs: outputs/phase5-chroma-disposition.json and
outputs/phase5-unified-feature-matrix.md. The mapping below is a Phase 5 assessment from the
Phase 1-4 evidence plus the Phase 5 Vitrine/Pixie audits; it does not change the original IDs.
"""
import json
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "outputs"

# Cross-project capability mapping, per feature ID. Only IDs listed here get a special mapping;
# the rest follow the rule table below.
VITRINE_REUSABLE = {
    "CH-AC-05", "CH-AC-17", "CH-MI-01", "CH-MI-03", "CH-MI-05", "CH-MI-06", "CH-MI-07", "CH-MI-08",
    "CH-MI-09", "CH-MI-10", "CH-MI-11", "CH-MI-12", "CH-MI-13", "CH-MI-19", "CH-MI-20", "CH-MI-21",
    "CH-EI-05", "CH-EI-06", "CH-EI-07", "CH-EI-11", "CH-LS-02",
}
BLOCKED_AUTHORIZATION = {
    "CH-AC-01", "CH-AC-09", "CH-AC-10", "CH-AC-11", "CH-AC-12",
    "CH-AS-01", "CH-AS-02", "CH-AS-03", "CH-AS-04",
    "CH-DA-03", "CH-DA-05", "CH-EI-08", "CH-LS-05", "CH-LS-09",
    "CH-MI-04",
}
BLOCKED_MISSING_SOURCE = {
    "CH-AC-08", "CH-AC-14", "CH-AC-15", "CH-AC-16",
    "CH-DA-02", "CH-MP-02", "CH-MP-08", "CH-MP-09", "CH-MP-10", "CH-MP-11",
}
MISSING_RECONSTRUCTABLE = {
    "CH-AC-05", "CH-DA-01", "CH-DA-06", "CH-DA-07", "CH-EI-05", "CH-EI-06", "CH-EI-11",
    "CH-LS-06", "CH-LS-10", "CH-MI-14", "CH-MI-16", "CH-MI-19", "CH-MI-21", "CH-MP-06",
}
UNKNOWN = {"CH-DA-04", "CH-EI-09", "CH-MI-17", "CH-MI-18", "CH-MP-07"}
INCOMPATIBLE_NOTE = {
    "CH-MP-08": "Chroma AutoMix helper dylibs are compiled-only and tied to Spotify 9.2.8; not reusable on 9.2.4.",
    "CH-MP-09": "Sing model assets/licence unverified; no source implementation available.",
    "CH-MP-10": "Stem mixer source absent; stem-list conflict unresolved (U-06).",
    "CH-MP-11": "Stage depends on unavailable Sing models and Plus/server state.",
    "CH-MI-04": "Chroma Hub/Workshop store depends on the Chroma server account/entitlement layer.",
    "CH-MI-05": "Hub/Workshop discovery depends on the Chroma server; settings search alone is Vitrine-reusable.",
}
PIXIE_NOTE_IDS = set()  # Chroma 1.3.0 feature inventory has no download-manager feature; Pixie is a Spotium-only requirement.

STATUS_LABEL = {
    "implemented_unverified_in_spotium": "Implemented in Spotium (static source exists; runtime unverified)",
    "implemented_incomplete_in_spotium": "Partially implemented in Spotium (or conflicting implementation; needs source-level merge)",
    "implemented_in_vitrine_reusable": "Implemented in Vitrine and potentially reusable",
    "implemented_in_pixie_required": "Implemented in Pixie and required for Spotium",
    "missing_reconstructable": "Missing and reconstructable from legitimate source / documented behaviour",
    "incompatible_with_current_target": "Blocked: incompatible with current Spotify 9.2.4 target (needs 9.2.8 adapter work)",
    "blocked_missing_source": "Blocked: unavailable source / dependencies / proprietary assets",
    "blocked_authorization": "Blocked: licensing, authorization, server contract or Plus entitlement",
    "unknown": "Unknown: evidence insufficient",
}

NEXT_ACTION = {
    "implemented_unverified_in_spotium": "Keep the current Spotium implementation; add a static or runtime check and verify on device before claiming parity.",
    "implemented_incomplete_in_spotium": "Diff the Spotium implementation against the Chroma inventory entry and merge the missing Chroma parts (or document the chosen Spotium behaviour) without duplicating hooks or state.",
    "implemented_in_vitrine_reusable": "Port the Vitrine module (GPL-3.0) into the matching Spotium layer; adapt keys, state and hooks; keep attribution.",
    "implemented_in_pixie_required": "Keep the Pixie engine enabled and verified; do not add a second download engine.",
    "missing_reconstructable": "Implement from public behaviour/legitimate source in a Spotium module; add tests; do not copy Chroma compiled binaries.",
    "incompatible_with_current_target": "Add a Spotify 9.2.8 compatibility adapter first (UUID/pattern evidence required) or defer until the target includes 9.2.8.",
    "blocked_missing_source": "Wait for legitimate source/models/assets and licence clarity; do not reuse compiled Chroma or unlicensed Taurus/PwEevee assets.",
    "blocked_authorization": "Requires explicit authorization/server contract/Plus rules or the Chroma account service; do not bypass gates.",
    "unknown": "Establish static/runtime evidence before implementation.",
}


def parse_matrix():
    rows = []
    for line in (OUT / "chroma-feature-matrix.md").read_text().splitlines():
        if not line.startswith("| CH-"):
            continue
        cols = [c.strip() for c in line.strip().strip("|").split("|")]
        fid, name, evidence, spotium, status, note = cols[:6]
        rows.append({"id": fid, "name": name, "chroma_evidence": evidence, "spotium_evidence": spotium,
                     "matrix_status": status.strip("`"), "matrix_note": note})
    return rows


def main():
    inventory = json.loads((OUT / "chroma-feature-inventory.json").read_text())
    by_id = {f["id"]: f for f in inventory["features"]}
    rows = parse_matrix()
    assert len(rows) == 85 and len(by_id) == 85, (len(rows), len(by_id))
    disposition = []
    for row in rows:
        fid = row["id"]
        inv = by_id[fid]
        applies = inv.get("applies_to", [])
        one_three_only = applies == ["1.3.0-beta.4"]
        status = row["matrix_status"]
        if status == "SHARED":
            key = "implemented_unverified_in_spotium"
        elif status in ("PARTIAL", "CONFLICT"):
            key = "implemented_incomplete_in_spotium"
        elif fid in UNKNOWN or status == "UNKNOWN":
            key = "unknown"
        elif fid in BLOCKED_AUTHORIZATION:
            key = "blocked_authorization"
        elif fid in BLOCKED_MISSING_SOURCE:
            key = "incompatible_with_current_target" if one_three_only and fid == "CH-MP-08" else "blocked_missing_source"
        elif fid in MISSING_RECONSTRUCTABLE:
            key = "incompatible_with_current_target" if one_three_only else "missing_reconstructable"
        elif status in ("MISSING_IN_SPOTIUM",):
            key = "missing_reconstructable"
        elif fid in VITRINE_REUSABLE:
            key = "implemented_in_vitrine_reusable"
        else:
            key = "missing_reconstructable" if not one_three_only else "incompatible_with_current_target"
        vitrine = fid in VITRINE_REUSABLE
        note_parts = [row["matrix_note"]]
        if vitrine:
            note_parts.append("Vitrine source audit (VIT-FEAT) identifies a reusable GPL-3.0 implementation.")
        if fid in INCOMPATIBLE_NOTE:
            note_parts.append(INCOMPATIBLE_NOTE[fid])
        if fid in PIXIE_NOTE_IDS:
            note_parts.append("Pixie provides the required download engine path for Spotium.")
        if one_three_only:
            note_parts.append("Chroma 1.3.0-only feature: requires Spotify 9.2.8 evidence before targeting Spotium's current 9.2.4 baseline.")
        disposition.append({
            "id": fid, "name": row["name"], "category": inv.get("category"),
            "chroma_evidence": row["chroma_evidence"], "chroma_research_status": inv.get("research_status"),
            "chroma_applies_to": applies, "chroma_1_3_only": one_three_only,
            "original_matrix_status": row["matrix_status"],
            "phase5_status": key, "phase5_status_label": STATUS_LABEL[key],
            "vitrine_reusable": vitrine,
            "pixie_required": fid in PIXIE_NOTE_IDS,
            "spotium_static_evidence": row["spotium_evidence"],
            "notes": " ".join(note_parts),
            "next_action": NEXT_ACTION[key],
        })
    counts = Counter(item["phase5_status"] for item in disposition)
    by_category = Counter((item["category"], item["phase5_status"]) for item in disposition)
    result = {
        "schema": "spotium.phase5.chroma_disposition.v1",
        "generated": "2026-12-21",
        "source_inventory": "outputs/chroma-feature-inventory.json (85 IDs preserved)",
        "source_matrix": "outputs/chroma-feature-matrix.md",
        "notes": "Assessment only; compiled Chroma 1.3.0 binaries are not a source substitute. Static status is not runtime parity.",
        "status_labels": STATUS_LABEL,
        "summary": {
            "total": len(disposition),
            "counts": dict(counts),
            "vitrine_reusable_count": sum(1 for item in disposition if item["vitrine_reusable"]),
            "chroma_1_3_only_count": sum(1 for item in disposition if item["chroma_1_3_only"]),
            "by_category": {cat: {st: n for (c, st), n in sorted(by_category.items()) if c == cat} for cat in sorted({item["category"] for item in disposition})},
        },
        "features": disposition,
    }
    (OUT / "phase5-chroma-disposition.json").write_text(json.dumps(result, indent=2) + "\n")

    # Unified feature matrix markdown: Chroma 85 status summary + cross-project capability comparison.
    lines = [
        "# Spotium v4 — Phase 5 Unified Feature Matrix",
        "",
        "Date: 21 December 2026. Companion data: `outputs/phase5-chroma-disposition.json` (all 85 Chroma IDs preserved) and",
        "`outputs/chroma-feature-inventory.json`. This matrix maps Chroma 1.3.0 features against Spotium/PwEevee, Vitrine and Pixie.",
        "All statuses are static unless explicitly marked tested; no device runtime was performed.",
        "",
        "## 1. Chroma 1.3.0 85-feature disposition (summary)",
        "",
        "| Phase 5 status | Count | Meaning |",
        "|---|---:|---|",
    ]
    for key in ("implemented_unverified_in_spotium", "implemented_incomplete_in_spotium", "implemented_in_vitrine_reusable",
                "implemented_in_pixie_required", "missing_reconstructable", "incompatible_with_current_target",
                "blocked_missing_source", "blocked_authorization", "unknown"):
        lines.append(f"| `{key}` | {counts.get(key, 0)} | {STATUS_LABEL[key]} |")
    lines += [
        f"| **Total** | **{len(disposition)}** | Vitrine-reusable IDs: {result['summary']['vitrine_reusable_count']}; Chroma 1.3.0-only IDs: {result['summary']['chroma_1_3_only_count']}. |",
        "",
        "Note: the 85-feature Chroma inventory contains no Download Manager feature. Pixie is a Spotium v4 requirement",
        "outside that inventory (carried from the PwEevee/Spotium side and now integrated; see §3).",
        "",
        "## 2. Per-feature table (IDs preserved; details in JSON)",
        "",
        "| ID | Feature | Chroma applies to | Original status | Phase 5 status | Vitrine reusable | Notes |",
        "|---|---|---|---|---|---|---|",
    ]
    for item in disposition:
        applies = ", ".join(item["chroma_applies_to"])
        notes = " ".join([item["notes"]]).replace("|", "/")
        lines.append(f"| {item['id']} | {item['name'].replace('|', '/')} | {applies} | `{item['original_matrix_status']}` | `{item['phase5_status']}` | {'yes' if item['vitrine_reusable'] else 'no'} | {notes} |")
    lines += [
        "",
        "## 3. Cross-project capability comparison (source-level, Phase 5)",
        "",
        "| Capability | Chroma 1.3.0 | Spotium/PwEevee | Vitrine | Pixie 1.5 | Spotium v4 decision |",
        "|---|---|---|---|---|---|",
        "| Native downloads (track/album/artist/playlist), export M4A/Ogg, sharing, offline devices, diagnostics | Not in the 85-feature inventory (Chroma has no Pixie engine) | PwEevee had trimmed Pixie 1.2 on 9.2.4; Spotium base had no engine | Pixie 1.5 engine + host bridge (optional) | Full engine (required) | **Integrated and required** in Spotium via vendored engine + host bridges; no second download engine. |",
        "| Offline backup (`core-offline.offline_playable_cache`) + account-attributes rewrite | No equivalent source | None | Host hooks in `AdNetwork.x` | Engine rewrite + build patches | Adopted into Spotium `AdNetwork.x`; runs even when ad blocking is off. |",
        "| Offline lyrics (saved into Spotify's `lyrics_offline.sqlite3`) | Compiled Chroma lyrics features only; no offline store source | None | Pixie bridge + store | Engine patch + metadata fetch | Adopted with Spotium sources/cache; reversible Spotium ownership table. |",
        "| Player context-menu download row + artist picker | Not documented in inventory | No native PlayerDownload | Native player menu + redesigned menu; artist header action | Engine UI picker/banner | Player row under both Spotium looks; artist entry via artist page context menu (Spotium redesign Kit lacks Vitrine's generic action slot). |",
        "| Settings integration | Chroma Settings (partial in Spotium) | Spotium Mod Settings | Auto-injected row into `Vitrine`-titled page | `SAPCreateDownloadsSettings()` | Explicit Spotium Mod Settings row opening the engine page; fallback explanatory page when engine absent. |",
        "| Flag forcing for remote downloads | n/a | n/a | Forces remote-downloads flags while Pixie loaded | Engine | Adopted (`PixieDownloads.m`), All-flags override still wins. |",
        "| Redesigned UI/glass, Home/Search/Library/Playlist/Album/Artist, Kit, Settings search, Fonts, Languages, backup, diagnostics, onboarding, lyrics sources | 85-feature inventory (various statuses) | Spotium has own Redesign + PwEevee additions; many PARTIAL/CONFLICT entries | Source-level implementations across all areas (GPL-3.0) | n/a | Use Vitrine as source reference/port for reusable modules (see JSON `vitrine_reusable`); do not merge blindly. |",
        "| Safari extension, Live Activity, Web Player, haptics, sleep timer, local files, audio effects | Chroma entries (mostly CONFLICT) | Spotium has own implementations | Vitrine has own implementations | n/a | Reconcile per feature: one implementation/state/hook per capability; keep existing Spotium where parity evidence is absent. |",
        "| AutoMix, Sing, Stem mixer, Stage, Chroma shaders/models/audio files, Hub/Workshop, account/Plus | Chroma 1.3.0 compiled-only/server-backed | Held PwEevee copies not authorized | Not Chroma-equivalent | n/a | Blocked: do not copy Chroma compiled binaries/assets or bypass Plus/server gates; document per ID in JSON. |",
        "",
        "## 4. Status rules",
        "",
        "- `implemented_unverified_in_spotium`: static source in Spotium matches the Chroma evidence; not runtime-tested.",
        "- `implemented_incomplete_in_spotium`: existing Spotium/PwEevee source is partial or conflicts with Chroma; needs a deliberate merge.",
        "- `implemented_in_vitrine_reusable`: Vitrine has GPL-3.0 source that can be ported; not yet ported unless separately listed in the completion report.",
        "- `implemented_in_pixie_required`: provided by the Pixie engine; required in every Spotium v4 build (default-on pipeline).",
        "- Blocked/unknown statuses follow the labels in §1; none are claimed as implemented.",
        "",
    ]
    (OUT / "phase5-unified-feature-matrix.md").write_text("\n".join(lines))
    print(json.dumps(result["summary"], indent=2))


if __name__ == "__main__":
    main()
