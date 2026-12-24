#!/usr/bin/env python3
"""Build the Phase 6 update of the 85-ID Chroma feature disposition.

Input: outputs/phase5-chroma-disposition.json (preserved, unchanged).
Outputs: outputs/phase6-chroma-disposition.json and outputs/phase6-unified-feature-matrix.md.
Phase 6 only moves features that have new source and tests in this workspace; static-only
status is never runtime parity.
"""
import json
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "outputs"

UPDATES = {
    "CH-AC-05": {
        "phase6_status": "implemented_unverified_in_spotium",
        "phase6_evidence": (
            "Ported Vitrine Shared/Fonts (GPL-3.0, vitrine@25deb9a6c40ed23696f982c8744a3b7daf0757a8) "
            "into tweak/Sources/Shared/Fonts: Fonts.{h,x} hooks UIFont fontWithName:/fontWithDescriptor:/"
            "systemFontOfSize:/boldSystemFontOfSize: under both looks; FontImport.m adds built-in, iOS "
            "family and Files-imported fonts (Application Support/Spotium/Font); FontsCore.{h,m} holds "
            "SGFontSingleFamily with a host test. SGAppFontRows() is wired into both branches of "
            "SGAppearanceSection in App/Pages.m and CoreText is linked in tweak/Makefile. "
            "harness/vitrine/test.sh passes 5 tests; tweak gmake package compiled. UI rendering remains "
            "unverified on a device."
        ),
        "phase6_next_action": (
            "Verify the Font page and app-wide typography on a signed device build under both looks; "
            "confirm Spotify private text components follow the chosen font. Do not import Chroma "
            "Workshop fonts from proprietary assets."
        ),
        "phase6_changed": True,
    },
    "CH-EI-11": {
        "phase6_status": "implemented_incomplete_in_spotium",
        "phase6_evidence": (
            "Ported Vitrine Core/SGSpotifyBuild.h (GPL-3.0) into tweak/Sources/Core/SGSpotifyBuild.h. "
            "SGSpotifyUses92Architecture() now gates the 9.2-only nebula attributes and remote-config "
            "resolver rewrites in Shared/AdBlock/AdNetwork.x, keeping them off 9.1.90. Host tests compile "
            "the production header and verify 9.1.90=false, 9.2.0/9.2.4/9.2.8/9.2.10/9.10.0/10.0=true, "
            "and missing version=false. Install environment warnings "
            "(unsupported Spotify version, injected EeveeSpotify, missing IPA app changes) were not ported."
        ),
        "phase6_next_action": (
            "Port or adapt Spotium-specific install environment checks (supported/likely version lists, "
            "EeveeSpotify/conflicting-injection detection) and add device verification for 9.1.90/9.2.4/9.2.8."
        ),
        "phase6_changed": True,
    },
}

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


def main():
    phase5 = json.loads((OUT / "phase5-chroma-disposition.json").read_text())
    features = []
    changed = []
    for item in phase5["features"]:
        row = dict(item)
        update = UPDATES.get(item["id"])
        row["phase5_status"] = item["phase5_status"]
        if update:
            row["phase6_status"] = update["phase6_status"]
            row["phase6_status_label"] = STATUS_LABEL[update["phase6_status"]]
            row["phase6_evidence"] = update["phase6_evidence"]
            row["phase6_next_action"] = update["phase6_next_action"]
            row["phase6_changed"] = update["phase6_changed"]
            changed.append(item["id"])
        else:
            row["phase6_status"] = item["phase5_status"]
            row["phase6_status_label"] = item["phase5_status_label"]
            row["phase6_evidence"] = item.get("spotium_static_evidence", "")
            row["phase6_next_action"] = item.get("next_action", "")
            row["phase6_changed"] = False
        features.append(row)
    counts = Counter(row["phase6_status"] for row in features)
    result = {
        "schema": "spotium.phase6.chroma_disposition.v1",
        "generated": "2026-12-21",
        "source": "outputs/phase5-chroma-disposition.json (preserved)",
        "notes": "Phase 6 changes two IDs only; all other statuses are carried forward unchanged from Phase 5. Static status is not runtime parity.",
        "summary": {
            "total": len(features),
            "counts": dict(sorted(counts.items())),
            "changed_in_phase6": changed,
        },
        "status_labels": STATUS_LABEL,
        "features": features,
    }
    (OUT / "phase6-chroma-disposition.json").write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n")

    lines = [
        "# Spotium v4 — Phase 6 Updated Chroma 1.3.0 85-Feature Disposition",
        "",
        "Date: 21 December 2026. Companion data: `outputs/phase6-chroma-disposition.json` (all 85 IDs preserved).",
        "Phase 5 records remain unchanged in `outputs/phase5-chroma-disposition.json` and `outputs/phase5-unified-feature-matrix.md`.",
        "Statuses are static source status only; no device runtime was performed.",
        "",
        "## 1. Summary",
        "",
        "| Phase 6 status | Count | Meaning |",
        "|---|---:|---|",
    ]
    for status, count in sorted(counts.items(), key=lambda pair: (-pair[1], pair[0])):
        lines.append(f"| `{status}` | {count} | {STATUS_LABEL[status]} |")
    lines += [
        f"| **Total** | **{len(features)}** | |",
        "",
        f"Changed in Phase 6: {', '.join(changed)} (everything else is carried forward from Phase 5).",
        "",
        "## 2. Per-feature table (IDs preserved; Phase 5 status shown beside Phase 6 status)",
        "",
        "| ID | Feature | Phase 5 status | Phase 6 status | Phase 6 evidence / next action |",
        "|---|---|---|---|---|",
    ]
    for row in features:
        evidence = row.get("phase6_evidence") or ""
        nxt = row.get("phase6_next_action") or ""
        detail = (evidence + (" Next: " + nxt if nxt else "")).replace("|", "\\|").replace("\n", " ").strip()
        if not row["phase6_changed"]:
            detail = "Carried forward from Phase 5. " + detail
        lines.append(f"| {row['id']} | {row['name']} | `{row['phase5_status']}` | `{row['phase6_status']}` | {detail[:520]} |")
    lines += [
        "",
        "## 3. What changed and what did not",
        "",
        "- **CH-AC-05 App-wide font** — source implemented from Vitrine's GPL-3.0 Fonts module, wired into",
        "  both looks' Appearance card, compiles in the tweak and passes host tests. Runtime UI is unverified.",
        "- **CH-EI-11 Compatibility guards and environment checks** — the 9.2 architecture guard is ported",
        "  and applied to the Pixie network rewrites; install environment warnings are still open, so it is",
        "  marked partial, not implemented.",
        "- All Chroma-only, Plus/server, Chroma 1.3.0-only, missing-source and authorization items remain",
        "  blocked or unknown exactly as in Phase 5. Compiled Chroma binaries were not used as source.",
        "",
    ]
    (OUT / "phase6-unified-feature-matrix.md").write_text("\n".join(lines))
    print(json.dumps(result["summary"], indent=2))


if __name__ == "__main__":
    main()
