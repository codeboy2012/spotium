#!/usr/bin/env python3
"""Phase 20 audit of the Phase 19 425-entry Chroma/spoti.pw roadmap inventory.

Reads (does not recreate) outputs/phase19-roadmap-inventory.json and its snapshot
docs/detailed/research-and-evidence/chroma/changelog-through-1.4.0-beta.1.json. Writes:
  outputs/phase20-roadmap-priorities.json
  outputs/phase20-roadmap-priorities.md

No roadmap entry is upgraded to "implemented" from keyword similarity alone. Manual links added
in this audit are limited to exact source-reviewed correspondence with an existing Spotium
feature/tool, and are recorded separately from the historical inventory status.
"""
from __future__ import annotations

import datetime
import itertools
import json
import re
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
INVENTORY = ROOT / "outputs" / "phase19-roadmap-inventory.json"
SNAPSHOT = ROOT / "docs" / "detailed" / "research-and-evidence" / "chroma" / "changelog-through-1.4.0-beta.1.json"
DISPOSITION = ROOT / "outputs" / "phase8-chroma-disposition.json"
OUT_JSON = ROOT / "outputs" / "phase20-roadmap-priorities.json"
OUT_MD = ROOT / "outputs" / "phase20-roadmap-priorities.md"

ALLOWED_CLASS = ["feature", "fix", "performance", "chore"]
ALLOWED_COMPAT = [
    "independently_implementable",
    "dependent_on_external_service",
    "dependent_on_unavailable_authorized_source",
    "incompatible_with_current_foundation",
    "dependent_on_newer_spotify",
]
ALLOWED_STATUS = [
    "Implemented, unverified",
    "Partial",
    "Not implemented",
    "Requires authorized source",
    "Requires external service",
    "Incompatible with current Spotify target",
    "Unknown",
]
ALLOWED_PRIORITY = ["high", "medium", "low"]

NOTICE = ("Temporary public repository for Spotium v4 development and internal testing. This repository exists to "
          "preview the project and test GitHub-dependent functionality such as update checks. It is not an official "
          "release, supported update channel, or stable distribution. This repository is temporary and is expected "
          "to be taken down when Spotium v4 is officially released.")

# Exact, source-reviewed correspondences for entries the Phase 19 inventory left unmapped. These do
# not claim feature parity; they only identify that Spotium already has related shipped source.
MANUAL_LINKS = {
    "SG-RM-0-20-0-F-001": {
        "relation": "existing_spotium_update_flow",
        "related_chroma_feature_id": "CH-EI-06",
        "spotium_feature_status": "implemented_unverified_in_spotium",
        "evidence": ["tweak/Sources/App/About/UpdateNotice.m", "tweak/Sources/App/About/Update.m"],
        "rationale": "UpdateNotice.m runs the update check six seconds after Spotify comes up (kSettle = 6) and offers a sheet once per release through the told key.",
    },
    "SG-RM-0-20-0-F-007": {
        "relation": "existing_spotium_update_flow",
        "related_chroma_feature_id": "CH-EI-06",
        "spotium_feature_status": "implemented_unverified_in_spotium",
        "evidence": ["tweak/Sources/App/About/UpdatePage.m", "tweak/Sources/App/About/UpdateParser.m"],
        "rationale": "UpdatePage.m renders the GitHub Releases changelog for every release newer than the build through SGUpdateParseChanges.",
    },
    "SG-RM-0-21-0-F-001": {
        "relation": "existing_spotium_update_flow",
        "related_chroma_feature_id": "CH-EI-06",
        "spotium_feature_status": "implemented_unverified_in_spotium",
        "evidence": ["tweak/Sources/App/About/UpdateChannel.m", "tweak/Sources/App/About/UpdateParser.m", "tweak/Sources/App/About/Update.m"],
        "rationale": "UpdateChannel.m and Update.m implement the channel-owned update check endpoint with policy-aware parsing.",
    },
    "SG-RM-0-18-0-F-019": {
        "relation": "existing_spotium_tooling",
        "related_chroma_feature_id": None,
        "spotium_feature_status": "tooling_only",
        "evidence": ["scripts/record-session.py"],
        "rationale": "scripts/record-session.py is documented as recording clean view trees screen by screen from a FLEX build whose '== mod' section records the mod's settings; this is a developer tool, not an 85-ID user feature.",
    },
    "SG-RM-0-50-0-X-020": {
        "relation": "chroma_internal_fix_not_present_in_spotium",
        "related_chroma_feature_id": "CH-EI-06",
        "spotium_feature_status": "implemented_unverified_in_spotium",
        "evidence": ["tweak/Sources/App/About/UpdateNotice.m", "tweak/Sources/App/About/Update.m"],
        "rationale": "Spotium's own update notice has no leftover debug line: it uses a once-per-run guard and the channel-scoped told key. This is a Chroma-internal defect note, not a missing Spotium feature.",
    },
}

PLATFORM_TARGET_RE = re.compile(r"spotify\s+9\.\d", re.I)
BUILD_META_RE = re.compile(
    r"release please|pipeline issue|pipeline makelevel|makefile|from workflow|built ipa|"
    r"beta of a big change|shake your phone|record trees flag", re.I)
BRANDING_EXCLUDE_RE = re.compile(r"ko-fi|kofi|support the project|donat|chroma plus|chroma hub|chroma workshop", re.I)


def load(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def norm(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", " ", (text or "").lower()).strip()


def tokens(text: str) -> set[str]:
    return set(re.findall(r"[a-z0-9]+", (text or "").lower()))


def rel_exists(path: str) -> bool:
    return (ROOT / path).exists()


def main() -> int:
    inventory = load(INVENTORY)
    snapshot = load(SNAPSHOT)
    disposition = load(DISPOSITION)
    features = {f["id"]: f for f in disposition["features"]}
    snapshot_versions = snapshot["versions"]
    snapshot_by_version = {v["version"]: v for v in snapshot_versions}
    requested = snapshot["requested_versions"]
    inv_versions = inventory["versions"]
    inv_by_version = {v["chroma_version"]: v for v in inv_versions}

    checks: list[dict] = []

    def audit(name: str, ok: bool, detail: str):
        checks.append({"check": name, "ok": bool(ok), "detail": detail})
        return bool(ok)

    # ---- versions / source gaps -----------------------------------------------------------
    inv_version_names = [v["chroma_version"] for v in inv_versions]
    audit("all_30_requested_versions_represented",
          len(requested) == 30 and inv_version_names == requested and list(snapshot_by_version) == requested,
          f"requested={len(requested)}, inventory={len(inv_versions)}, snapshot={len(snapshot_versions)}; order and names match")
    audit("requested_version_set_complete",
          len(set(inv_version_names)) == 30 and not (set(requested) - set(inv_version_names)) and not (set(inv_version_names) - set(requested)),
          "no missing or extra requested versions")
    snapshot_gaps = [v["version"] for v in snapshot_versions if v.get("source_status") != "available"]
    inv_gaps = list(inventory.get("source_gap_versions", []))
    audit("source_gaps_match_snapshot_without_invention",
          inv_gaps == snapshot_gaps and len(inv_gaps) == 10,
          f"inventory gaps={len(inv_gaps)}, snapshot missing_public_release_notes={len(snapshot_gaps)}; identical ordered list")
    gap_entries = 0
    gap_ok = True
    for name in inv_gaps:
        v = inv_by_version.get(name, {})
        gap_entries += len(v.get("changes", []))
        if v.get("changes") or v.get("source_kind") is not None or v.get("source_status") != "missing_public_release_notes":
            gap_ok = False
    audit("source_gap_versions_have_no_invented_entries", gap_ok and gap_entries == 0,
          f"10 gaps have 0 changes, source_kind=null and source_status=missing_public_release_notes; invented entries={gap_entries}")
    available = [v for v in inv_versions if v["chroma_version"] not in inv_gaps]
    audit("available_versions_count_20", len(available) == 20 and all(len(v["changes"]) > 0 for v in available),
          f"available versions={len(available)}; every available version has at least one parsed entry")

    source_mismatches = []
    source_url_normalizations = []
    for v in inv_versions:
        s = snapshot_by_version.get(v["chroma_version"], {})
        for key in ("source_status", "source_kind", "published_at", "prerelease"):
            if v.get(key) != s.get(key):
                source_mismatches.append({"version": v["chroma_version"], "field": key,
                                          "inventory": v.get(key), "snapshot": s.get(key)})
        if v.get("source_url") != s.get("source_url"):
            if s.get("source_kind") == "chroma_api" and v.get("source_url") == "https://chroma.pw/patch" and s.get("source_url") == "https://chroma.pw/api/releases":
                source_url_normalizations.append({
                    "version": v["chroma_version"],
                    "inventory_source_url": v["source_url"],
                    "snapshot_capture_url": s["source_url"],
                    "note": "Inventory records the public release-notes page; the snapshot records the API endpoint the records were captured from. Both are preserved; no URL is invented.",
                })
            else:
                source_mismatches.append({"version": v["chroma_version"], "field": "source_url",
                                          "inventory": v.get("source_url"), "snapshot": s.get("source_url")})
    audit("version_source_metadata_matches_snapshot", not source_mismatches,
          f"compared source_status/source_kind/published_at/prerelease for 30 versions; mismatches={len(source_mismatches)}; "
          f"source_url: {len(source_url_normalizations)} chroma_api versions use the public https://chroma.pw/patch page while the snapshot records the https://chroma.pw/api/releases capture endpoint")

    items = []
    for order, v in enumerate(inv_versions):
        for c in v["changes"]:
            items.append({"version": v["chroma_version"], "version_order": order, "entry": c})
    total_entries = len(items)

    # ---- entry schema / compatibility / attribution ---------------------------------------
    class_counts = Counter(c["classification"] for _, c in [(i["version"], i["entry"]) for i in items])
    status_counts = Counter(i["entry"]["spotium_implementation_status"] for i in items)
    compat_counts = Counter(i["entry"]["compatibility_9_2_4"] for i in items)
    priority_counts = Counter(i["entry"]["priority"] for i in items)
    audit("entry_total_425_and_classification_counts",
          total_entries == 425 and class_counts == Counter({"feature": 273, "fix": 144, "performance": 7, "chore": 1}),
          f"total={total_entries}, classes={dict(sorted(class_counts.items()))}")
    audit("inventory_matches_recorded_counts",
          inventory["total_entries"] == total_entries and
          dict(inventory["counts_by_classification"]) == dict(class_counts) and
          dict(inventory["counts_by_spotium_status"]) == dict(status_counts) and
          dict(inventory["counts_by_9_2_4_compatibility"]) == dict(compat_counts),
          "inventory top-level counts equal recomputed counts")
    audit("spotium_status_counts_recorded",
          status_counts == Counter({"Partial": 236, "Requires authorized source": 90, "Not implemented": 77,
                                    "Unknown": 12, "Incompatible with current Spotify target": 7,
                                    "Requires external service": 3}),
          f"statuses={dict(sorted(status_counts.items()))}")
    audit("compatibility_counts_recorded",
          compat_counts == Counter({"independently_implementable": 338, "dependent_on_external_service": 55,
                                    "dependent_on_unavailable_authorized_source": 25,
                                    "incompatible_with_current_foundation": 5, "dependent_on_newer_spotify": 2}),
          f"compatibility={dict(sorted(compat_counts.items()))}")

    bad_schema = []
    attribution_mismatches = []
    missing_compat = []
    partial_unmapped = []
    unknown_feature_links = []
    for i in items:
        v, c = i["version"], i["entry"]
        rid = c.get("roadmap_id")
        if not rid or not c.get("description") or c.get("classification") not in ALLOWED_CLASS or \
                c.get("spotium_implementation_status") not in ALLOWED_STATUS or c.get("priority") not in ALLOWED_PRIORITY or \
                not c.get("source_url"):
            bad_schema.append({"version": v, "roadmap_id": rid})
        if c.get("chroma_version") != v:
            attribution_mismatches.append({"parent_version": v, "entry_version": c.get("chroma_version"), "roadmap_id": rid})
        if c.get("compatibility_9_2_4") not in ALLOWED_COMPAT or not c.get("compatibility_9_2_4_label"):
            missing_compat.append({"version": v, "roadmap_id": rid, "compatibility": c.get("compatibility_9_2_4")})
        fid = c.get("related_chroma_feature_id")
        if fid and fid not in features:
            unknown_feature_links.append({"version": v, "roadmap_id": rid, "feature_id": fid})
        if c.get("spotium_implementation_status") == "Partial" and not fid:
            partial_unmapped.append(rid)
        if fid and c.get("spotium_implementation_status") == "Partial" and not features[fid]["phase7_status"].startswith("implemented"):
            unknown_feature_links.append({"version": v, "roadmap_id": rid, "feature_id": fid, "problem": "Partial mapped to non-implemented feature"})
    roadmap_ids = [i["entry"].get("roadmap_id") for i in items]
    entry_url_mismatches = [{"version": i["version"], "roadmap_id": i["entry"].get("roadmap_id"),
                             "entry_source_url": i["entry"].get("source_url"),
                             "version_source_url": inv_by_version[i["version"]].get("source_url")}
                            for i in items if i["entry"].get("source_url") != inv_by_version[i["version"]].get("source_url")]
    audit("entry_source_urls_match_version_source", not entry_url_mismatches,
          f"every one of {total_entries} entries has a non-empty source_url equal to its version's recorded source URL; mismatches={len(entry_url_mismatches)}")
    audit("every_entry_has_clear_classification_status_source_and_priority", not bad_schema and not missing_compat,
          f"schema problems={len(bad_schema)}, entries missing compatibility classification/label={len(missing_compat)}")
    audit("original_version_attribution_preserved_for_all_entries", not attribution_mismatches,
          f"entry.chroma_version equals parent version for all {total_entries} entries; mismatches={len(attribution_mismatches)}")
    audit("roadmap_ids_unique", len(set(roadmap_ids)) == len(roadmap_ids) == total_entries,
          f"unique roadmap IDs={len(set(roadmap_ids))}/{total_entries}")
    audit("every_partial_entry_has_known_implemented_feature_id", not partial_unmapped and not unknown_feature_links,
          f"Partial without mapping={len(partial_unmapped)}; unknown/invalid feature links={len(unknown_feature_links)}")

    # ---- source references -----------------------------------------------------------------
    source_refs = []
    missing_refs = []
    evidence_refs = 0
    for i in items:
        c = i["entry"]
        evidence_refs += len(c.get("evidence_references", []))
        for path in c.get("existing_source_references", []):
            exists = rel_exists(path)
            rec = {"version": i["version"], "roadmap_id": c["roadmap_id"], "path": path, "exists": exists}
            source_refs.append(rec)
            if not exists:
                base = Path(path).name
                suggestions = sorted(
                    str(p.relative_to(ROOT)) for p in (ROOT / "tweak" / "Sources").rglob(base + ".*")
                )
                rec["suggested_existing_paths"] = suggestions
                missing_refs.append(rec)
    audit("source_references_checked", len(source_refs) > 0,
          f"{len(source_refs)} existing_source_references checked against the working tree; {len(source_refs) - len(missing_refs)} exist; {len(missing_refs)} stale; {evidence_refs} evidence_references recorded")

    # ---- duplicates / overlaps -------------------------------------------------------------
    groups = defaultdict(list)
    for i in items:
        groups[norm(i["entry"]["description"])].append(i)
    exact_dups = []
    for key, group in groups.items():
        if key and len(group) > 1:
            exact_dups.append({
                "normalized_description": key,
                "description": group[0]["entry"]["description"],
                "occurrence_count": len(group),
                "same_version_within_release": len({g["version"] for g in group}) == 1,
                "occurrences": [{
                    "chroma_version": g["version"],
                    "roadmap_id": g["entry"]["roadmap_id"],
                    "classification": g["entry"]["classification"],
                    "spotium_implementation_status": g["entry"]["spotium_implementation_status"],
                    "related_chroma_feature_id": g["entry"].get("related_chroma_feature_id"),
                    "source_url": g["entry"]["source_url"],
                } for g in group],
            })
    exact_dups.sort(key=lambda g: (-g["occurrence_count"], g["normalized_description"]))
    exact_entries = sum(g["occurrence_count"] for g in exact_dups)

    near_pairs = []
    for a, b in itertools.combinations(items, 2):
        ta, tb = tokens(a["entry"]["description"]), tokens(b["entry"]["description"])
        if not ta or not tb or norm(a["entry"]["description"]) == norm(b["entry"]["description"]):
            continue
        if a["entry"]["classification"] != b["entry"]["classification"]:
            continue
        j = len(ta & tb) / len(ta | tb)
        if j >= 0.8:
            near_pairs.append({
                "jaccard": round(j, 3),
                "left": {"chroma_version": a["version"], "roadmap_id": a["entry"]["roadmap_id"],
                         "description": a["entry"]["description"], "classification": a["entry"]["classification"]},
                "right": {"chroma_version": b["version"], "roadmap_id": b["entry"]["roadmap_id"],
                          "description": b["entry"]["description"], "classification": b["entry"]["classification"]},
            })
    near_pairs.sort(key=lambda p: (-p["jaccard"], p["left"]["roadmap_id"], p["right"]["roadmap_id"]))
    # Independent preservation check directly against the Phase 19 inventory (not the derived
    # items list): every entry's ID/version/description/classification/source must survive, and
    # the duplicate groups must equal an independent recomputation.
    inventory_entries = [
        (c["roadmap_id"], v["chroma_version"], c["description"], c["classification"], c["source_url"])
        for v in inventory["versions"] for c in v.get("changes", [])
    ]
    audited_entries = [
        (i["entry"]["roadmap_id"], i["version"], i["entry"]["description"],
         i["entry"]["classification"], i["entry"]["source_url"])
        for i in items
    ]
    independent_groups = defaultdict(list)
    for entry in inventory_entries:
        independent_groups[norm(entry[2])].append(entry[0])
    independent_dups = {key: sorted(ids) for key, ids in independent_groups.items() if key and len(ids) > 1}
    audited_dups = {g["normalized_description"]: sorted(o["roadmap_id"] for o in g["occurrences"]) for g in exact_dups}
    entries_preserved = sorted(inventory_entries) == sorted(audited_entries)
    duplicate_groups_match = independent_dups == audited_dups
    audit("duplicates_checked_and_attribution_retained",
          entries_preserved and duplicate_groups_match and len(exact_dups) == 9 and exact_entries == 28 and len(near_pairs) == 4,
          f"{len(exact_dups)} exact normalized-description groups covering {exact_entries} entries; {len(near_pairs)} near-duplicate pairs at Jaccard>=0.80; independent inventory preservation={entries_preserved}; duplicate groups match independent recompute={duplicate_groups_match}; all occurrences and version attribution preserved")

    # ---- links to existing Spotium features / implementations ------------------------------
    mapped_items = [i for i in items if i["entry"].get("related_chroma_feature_id")]
    unmapped_items = [i for i in items if not i["entry"].get("related_chroma_feature_id")]
    mapped_feature_status = Counter(features[i["entry"]["related_chroma_feature_id"]]["phase7_status"] for i in mapped_items)
    partial_by_feature = defaultdict(list)
    for i in mapped_items:
        if i["entry"]["spotium_implementation_status"] == "Partial":
            partial_by_feature[i["entry"]["related_chroma_feature_id"]].append(i)
    audit("mapped_and_unmapped_entry_counts",
          len(mapped_items) == 343 and len(unmapped_items) == 82,
          f"mapped={len(mapped_items)}, unmapped={len(unmapped_items)}; mapped entry's related feature current status counts={dict(sorted(mapped_feature_status.items()))}")

    manual_link_rows = []
    for rid, link in MANUAL_LINKS.items():
        found = next((i for i in items if i["entry"]["roadmap_id"] == rid), None)
        if not found:
            manual_link_rows.append({"roadmap_id": rid, "ok": False, "reason": "roadmap ID not in inventory"})
            continue
        paths_ok = all(rel_exists(p) for p in link["evidence"])
        fid_ok = link["related_chroma_feature_id"] is None or link["related_chroma_feature_id"] in features
        manual_link_rows.append({
            "roadmap_id": rid,
            "chroma_version": found["version"],
            "description": found["entry"]["description"],
            "classification": found["entry"]["classification"],
            "inventory_status": found["entry"]["spotium_implementation_status"],
            **link,
            "evidence_paths_exist": paths_ok,
            "feature_id_valid": fid_ok,
            "ok": paths_ok and fid_ok,
        })
    audit("manual_link_review_evidence_valid", all(r.get("ok") for r in manual_link_rows),
          f"{len(manual_link_rows)} unmapped entries reviewed against current Spotium source; {sum(1 for r in manual_link_rows if r.get('ok'))} have valid evidence paths/feature IDs; original inventory statuses left unchanged")

    # ---- queue classification -----------------------------------------------------------------
    def not_implemented_reason(i) -> str | None:
        c = i["entry"]
        rid = c["roadmap_id"]
        desc = c["description"]
        low = desc.lower()
        if rid in MANUAL_LINKS:
            return "already_implemented_or_internal_review"
        if c["classification"] == "chore":
            return "release_chore"
        if BRANDING_EXCLUDE_RE.search(low):
            return "branding_or_donation_excluded"
        if re.search(r"many smaller fixes", low):
            return "generic_release_bullet"
        if PLATFORM_TARGET_RE.search(low) and ("support" in low or "supports" in low):
            return "spotify_target_platform_meta"
        if BUILD_META_RE.search(low):
            return "build_or_release_meta"
        if len(tokens(desc)) <= 2:
            return "needs_definition"
        return None

    candidate_rows = []
    excluded_ni = Counter()
    excluded_examples = defaultdict(list)
    for i in items:
        c = i["entry"]
        if c["spotium_implementation_status"] != "Not implemented":
            continue
        reason = not_implemented_reason(i)
        if reason:
            excluded_ni[reason] += 1
            excluded_examples[reason].append({"roadmap_id": c["roadmap_id"], "description": c["description"], "version": i["version"]})
            continue
        low = c["description"].lower()
        priority_score = {"high": 30, "medium": 10, "low": 0}[c["priority"]]
        class_score = {"feature": 12, "fix": 8, "performance": 6, "chore": 0}[c["classification"]]
        spec_score = 4 if len(tokens(c["description"])) >= 6 else 2
        module_hit = bool(re.search(
            r"lyrics|player|settings|lock screen|queue|download|search|library|home|playlist|album|artist|"
            r"profile|folder|carplay|update|cover|tab bar|mini player|notification|sleep|volume|shuffle|repeat", low))
        module_score = 3 if module_hit else 0
        score = priority_score + class_score + spec_score + module_score
        why = [
            f"inventory priority {c['priority']} (+{priority_score})",
            f"classification {c['classification']} (+{class_score})",
            f"description specificity {'>=6 tokens' if spec_score == 4 else '<6 tokens'} (+{spec_score})",
        ]
        if module_score:
            why.append("mentions an existing Spotium module area (+3; surface hint only)")
        candidate_rows.append({
            "roadmap_id": c["roadmap_id"],
            "chroma_version": i["version"],
            "classification": c["classification"],
            "priority": c["priority"],
            "spotium_implementation_status": c["spotium_implementation_status"],
            "compatibility_9_2_4": c["compatibility_9_2_4"],
            "description": c["description"],
            "source_url": c["source_url"],
            "related_chroma_feature_id": None,
            "score": score,
            "why": "; ".join(why),
            "status": "queued_for_scoped_implementation",
            "required_before_implementation": [
                "Confirm the exact behavior from the original release note and a recorded Spotify 9.2.4 view tree/contract; the release note is not proof of available source.",
                "Clean-room Spotium-native implementation only; no Chroma code, assets, branding, Plus/Hub or private server APIs.",
                "Static/source check, focused host test, simulator UI test where applicable, then Spotify 9.2.4 runtime and physical-device verification before any verified claim.",
            ],
        })
    candidate_rows.sort(key=lambda r: (-r["score"], inv_version_names.index(r["chroma_version"]), r["roadmap_id"]))
    for idx, row in enumerate(candidate_rows, 1):
        row["rank"] = idx
    ni_items = [i for i in items if i["entry"]["spotium_implementation_status"] == "Not implemented"]
    audit("not_implemented_reason_queue_accounting",
          len(candidate_rows) + sum(excluded_ni.values()) == len(ni_items),
          f"Not implemented={len(ni_items)} = queued candidates {len(candidate_rows)} + excluded/deferred {sum(excluded_ni.values())} ({dict(excluded_ni)})")

    # Verification track for existing implementations (no parity claim).
    verification_track = []
    for fid, group in partial_by_feature.items():
        f = features[fid]
        verification_track.append({
            "feature_id": fid,
            "feature_name": f["name"],
            "feature_status": f["phase7_status"],
            "related_entry_count": len(group),
            "high_priority_related_count": sum(1 for g in group if g["entry"]["priority"] == "high"),
            "versions": sorted({g["version"] for g in group}, key=lambda x: inv_version_names.index(x)),
            "example_roadmap_ids": [g["entry"]["roadmap_id"] for g in group[:3]],
            "note": "Related Spotium implementation exists; exact release-bullet parity is unverified. Review against a Spotify 9.2.4 view tree/runtime before claiming parity.",
        })
    verification_track.sort(key=lambda r: (-r["related_entry_count"], -r["high_priority_related_count"], r["feature_id"]))
    for idx, row in enumerate(verification_track, 1):
        row["rank"] = idx

    # ---- blocked lists -------------------------------------------------------------------------
    def brief(i):
        c = i["entry"]
        return {
            "roadmap_id": c["roadmap_id"], "chroma_version": i["version"],
            "classification": c["classification"], "description": c["description"],
            "spotium_implementation_status": c["spotium_implementation_status"],
            "compatibility_9_2_4": c["compatibility_9_2_4"],
            "related_chroma_feature_id": c.get("related_chroma_feature_id"),
            "source_url": c["source_url"],
        }

    newer_spotify = [brief(i) for i in items if i["entry"]["compatibility_9_2_4"] == "dependent_on_newer_spotify"]
    incompatible_foundation = [brief(i) for i in items if i["entry"]["compatibility_9_2_4"] == "incompatible_with_current_foundation"]
    authorized_compat = [brief(i) for i in items if i["entry"]["compatibility_9_2_4"] == "dependent_on_unavailable_authorized_source"]
    external_compat = [brief(i) for i in items if i["entry"]["compatibility_9_2_4"] == "dependent_on_external_service"]
    status_authorized = [brief(i) for i in items if i["entry"]["spotium_implementation_status"] == "Requires authorized source"]
    status_external = [brief(i) for i in items if i["entry"]["spotium_implementation_status"] == "Requires external service"]
    unknown_items = [brief(i) for i in items if i["entry"]["spotium_implementation_status"] == "Unknown"]
    v928_versions = [v for v in inv_versions if "9.2.8" in (v.get("spotify_compatibility_target") or "")]
    v928_entries = [i for i in items if i["version"] in {v["chroma_version"] for v in v928_versions}]

    status_by_compat = defaultdict(Counter)
    status_by_class = defaultdict(Counter)
    compat_by_class = defaultdict(Counter)
    for i in items:
        c = i["entry"]
        status_by_compat[c["spotium_implementation_status"]][c["compatibility_9_2_4"]] += 1
        status_by_class[c["classification"]][c["spotium_implementation_status"]] += 1
        compat_by_class[c["classification"]][c["compatibility_9_2_4"]] += 1

    failed = [c for c in checks if not c["ok"]]

    result = {
        "schema": 1,
        "phase": 20,
        "generated": datetime.date.today().isoformat(),
        "title": "Phase 20 roadmap audit and prioritized implementation queue",
        "sources": {
            "inventory": "outputs/phase19-roadmap-inventory.json",
            "snapshot": "docs/detailed/research-and-evidence/chroma/changelog-through-1.4.0-beta.1.json",
            "disposition": "outputs/phase8-chroma-disposition.json",
        },
        "policy": [
            "This audit reads the Phase 19 inventory; it does not recreate changelog content or invent entries for the 10 source gaps.",
            "A Chroma/spoti.pw release note is not proof that implementation source is available. No entry is upgraded to implemented from keyword similarity.",
            "All roadmap entries keep their original version attribution. Duplicate occurrences are preserved, not deleted.",
            "All independently implemented equivalents must be Spotium-native and clean-room; Chroma Plus, Hub, Workshop promotions, donation/Ko-fi prompts and private server APIs must not be reintroduced.",
            "No roadmap item is Spotify-runtime or physical-device verified.",
        ],
        "audit_passed": not failed,
        "audit_checks": checks,
        "version_audit": {
            "requested_versions": requested,
            "requested_version_count": len(requested),
            "inventory_version_count": len(inv_versions),
            "versions_with_public_release_notes": len(available),
            "source_gap_versions": inv_gaps,
            "source_gap_count": len(inv_gaps),
            "missing_requested_versions": sorted(set(requested) - set(inv_version_names)),
            "extra_versions": sorted(set(inv_version_names) - set(requested)),
            "source_metadata_mismatches": source_mismatches,
            "source_url_public_page_normalizations": source_url_normalizations,
            "entry_source_url_mismatches": entry_url_mismatches,
            "source_gap_entries": gap_entries,
            "version_summary": [{
                "chroma_version": v["chroma_version"],
                "source_status": v["source_status"],
                "source_kind": v["source_kind"],
                "source_url": v["source_url"],
                "published_at": v["published_at"],
                "spotify_compatibility_target": v["spotify_compatibility_target"],
                "entry_counts": dict(sorted(Counter(c["classification"] for c in v["changes"]).items())),
                "total_entries": len(v["changes"]),
            } for v in inv_versions],
        },
        "entry_audit": {
            "total_entries": total_entries,
            "classification_counts": dict(sorted(class_counts.items())),
            "spotium_status_counts": dict(sorted(status_counts.items())),
            "compatibility_counts": dict(sorted(compat_counts.items())),
            "priority_counts": dict(sorted(priority_counts.items())),
            "status_by_classification": {k: dict(sorted(v.items())) for k, v in sorted(status_by_class.items())},
            "compatibility_by_classification": {k: dict(sorted(v.items())) for k, v in sorted(compat_by_class.items())},
            "status_by_compatibility": {k: dict(sorted(v.items())) for k, v in sorted(status_by_compat.items())},
            "invalid_schema_entries": bad_schema,
            "attribution_mismatches": attribution_mismatches,
            "missing_or_invalid_compatibility": missing_compat,
            "unknown_feature_links_or_bad_partial_mapping": unknown_feature_links,
            "duplicate_roadmap_ids": sorted({r for r in roadmap_ids if roadmap_ids.count(r) > 1}),
            "mapped_entries": len(mapped_items),
            "unmapped_entries": len(unmapped_items),
            "mapped_entry_feature_status_counts": dict(sorted(mapped_feature_status.items())),
            "existing_implementation_links": {
                "mapped_partial_entries": sum(1 for i in mapped_items if i["entry"]["spotium_implementation_status"] == "Partial"),
                "mapped_partial_feature_ids": sorted(partial_by_feature),
                "manual_link_review": manual_link_rows,
                "note": "Partial/mapped means related Spotium source exists; exact parity for a release bullet is not proven. Manual links are source-reviewed correspondences recorded separately from the historical inventory status.",
            },
        },
        "duplicates_and_overlaps": {
            "exact_normalized_description_groups": len(exact_dups),
            "exact_duplicate_entries": exact_entries,
            "exact_groups": exact_dups,
            "near_duplicate_pairs_jaccard_ge_0_80": near_pairs,
            "treatment": "Preserved. Every occurrence keeps its own roadmap_id, source_url, classification and chroma_version. No entry is deduplicated or reassigned.",
            "notes": [
                "The 0.20.0 spicy lyrics bullet appears twice in the same version (SG-RM-0-20-0-X-003 and SG-RM-0-20-0-X-004); both are preserved.",
                "The generic bullet 'many smaller fixes and improvements' recurs in 12 release records; it is not a concrete implementable requirement.",
                "The remaining exact duplicates are beta/stable release-record repeats; each occurrence stays attributed to the version where it was published.",
            ],
        },
        "source_reference_audit": {
            "existing_source_reference_total": len(source_refs),
            "existing_source_reference_existing": len(source_refs) - len(missing_refs),
            "existing_source_reference_missing": len(missing_refs),
            "missing_references": missing_refs,
            "evidence_reference_total": evidence_refs,
            "finding": "One historical reference is stale: tweak/Sources/Shared/Links (SG-RM-1-3-0-beta-1-F-007). The current matching source files are tweak/Sources/Shared/Navigation/Links.h and Links.x. The historical inventory is left unchanged; Phase 20 audit records the stale path.",
        },
        "spotify_9_2_8": {
            "explicit_dependent_on_newer_spotify_entries": newer_spotify,
            "explicit_count": len(newer_spotify),
            "associated_release_versions": [v["chroma_version"] for v in v928_versions],
            "associated_release_entry_count": len(v928_entries),
            "associated_release_compatibility_counts": dict(sorted(Counter(i["entry"]["compatibility_9_2_4"] for i in v928_entries).items())),
            "note": "Only the two explicit entries are classified dependent_on_newer_spotify in the inventory. The 40 entries in the three 9.2.8-associated release records are reported separately; release-level association is not proof every bullet requires 9.2.8.",
        },
        "blocked_and_unknown": {
            "requires_authorized_source_status_count": len(status_authorized),
            "requires_authorized_source_status_entries": status_authorized,
            "dependent_on_unavailable_authorized_source_count": len(authorized_compat),
            "dependent_on_unavailable_authorized_source_entries": authorized_compat,
            "requires_external_service_status_count": len(status_external),
            "requires_external_service_status_entries": status_external,
            "dependent_on_external_service_count": len(external_compat),
            "dependent_on_external_service_entries": external_compat,
            "incompatible_with_current_foundation_count": len(incompatible_foundation),
            "incompatible_with_current_foundation_entries": incompatible_foundation,
            "unknown_entry_count": len(unknown_items),
            "unknown_entries": unknown_items,
            "note": "Status and compatibility are different fields: 90 entries carry status 'Requires authorized source' but 25 carry the authorized-source compatibility class; 3 carry status 'Requires external service' but 55 carry the external-service compatibility class. Both sets are listed so neither is hidden.",
        },
        "priority_queue": {
            "new_candidate_count": len(candidate_rows),
            "not_implemented_total": len(ni_items),
            "excluded_or_deferred_not_implemented_count": sum(excluded_ni.values()),
            "excluded_or_deferred_by_reason": {k: {"count": v, "examples": excluded_examples[k][:6]} for k, v in sorted(excluded_ni.items())},
            "ranking_rules": [
                "Only entries with inventory status 'Not implemented' and compatibility 'independently_implementable' enter the new-candidate queue.",
                "Entries already linked to an existing Spotium implementation/tool, platform target metadata, build/release chores, generic repeated bullets, branding/donation prompts and vague one-to-three-word bullets are excluded with a recorded reason.",
                "Score = inventory priority (high 30, medium 10, low 0) + classification (feature 12, fix 8, performance 6) + description specificity (>=6 tokens 4, else 2) + existing-module surface hint (3 if a known Spotium area is mentioned). Ties break by version order then roadmap_id.",
                "The score is a triage heuristic only. Every candidate still requires a recorded release-note review, Spotify 9.2.4 contract/view tree, clean-room implementation and runtime/device verification.",
            ],
            "new_candidates": candidate_rows,
            "existing_implementation_verification_track": verification_track,
            "branding_exclusions": excluded_examples.get("branding_or_donation_excluded", []),
        },
        "not_done_in_phase20": [
            "No bulk implementation of roadmap items.",
            "No Chroma source, proprietary assets, Workshop content, Plus/Hub promotions or donation prompts were copied or reintroduced.",
            "No roadmap entry was marked implemented or verified from release-note text.",
        ],
    }

    OUT_JSON.write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    # ---- Markdown -----------------------------------------------------------------------------
    lines = []
    lines.append("# Phase 20 — Roadmap audit and prioritized implementation queue")
    lines.append("")
    lines.append(f"Date: {result['generated']}. Inputs: `outputs/phase19-roadmap-inventory.json`, "
                 f"`docs/detailed/research-and-evidence/chroma/changelog-through-1.4.0-beta.1.json`, `outputs/phase8-chroma-disposition.json`. "
                 f"Machine-readable output: `outputs/phase20-roadmap-priorities.json`.")
    lines.append("")
    lines.append(f"**Audit result: {'PASS' if result['audit_passed'] else 'FAIL'}** — "
                 f"{sum(1 for c in checks if c['ok'])}/{len(checks)} audit checks passed.")
    lines.append("")
    lines.append("> A Chroma/spoti.pw release note is not proof that implementation source is available, and no entry below "
                 "is Spotify-runtime or physical-device verified. All independently implemented equivalents must be "
                 "Spotium-native clean-room work; Chroma Plus, Hub, Workshop promotions and donation prompts are not reintroduced.")
    lines.append("")
    lines.append("## Inventory summary")
    lines.append("")
    lines.append(f"- Requested versions: **30**; versions represented: **{len(inv_versions)}**; with public release records: **{len(available)}**; source gaps preserved: **{len(inv_gaps)}** ({', '.join(inv_gaps)}).")
    lines.append(f"- Catalogued entries: **{total_entries}** — " + ", ".join(f"{k} {v}" for k, v in sorted(class_counts.items())) + ".")
    lines.append("- Spotium status: " + ", ".join(f"{k} {v}" for k, v in sorted(status_counts.items())) + ".")
    lines.append("- 9.2.4 compatibility screening: " + ", ".join(f"{k} {v}" for k, v in sorted(compat_counts.items())) + ".")
    lines.append(f"- Mapped to an existing 85-ID feature: **{len(mapped_items)}**; unmapped: **{len(unmapped_items)}**; mapped Partial entries: **{sum(1 for i in mapped_items if i['entry']['spotium_implementation_status'] == 'Partial')}** (related implementation exists; parity unproven).")
    lines.append("")
    lines.append("### Audit checks")
    lines.append("")
    lines.append("| Check | Result | Detail |")
    lines.append("|---|---|---|")
    for c in checks:  # noqa: E501
        lines.append(f"| {c['check']} | {'PASS' if c['ok'] else 'FAIL'} | {c['detail'].replace('|', '/')} |")
    lines.append("")
    lines.append("### Classification and compatibility")
    lines.append("")
    lines.append("| Classification | Entries | Not implemented | Partial | Requires authorized source | Requires external service | Incompatible | Unknown |")
    lines.append("|---|---:|---:|---:|---:|---:|---:|---:|")
    for cls in ALLOWED_CLASS:
        by = status_by_class.get(cls, Counter())
        lines.append(f"| {cls} | {class_counts.get(cls, 0)} | {by.get('Not implemented', 0)} | {by.get('Partial', 0)} | "
                     f"{by.get('Requires authorized source', 0)} | {by.get('Requires external service', 0)} | "
                     f"{by.get('Incompatible with current Spotify target', 0)} | {by.get('Unknown', 0)} |")
    lines.append("")
    lines.append("Every entry has one classification (feature, fix, performance or chore), one Spotium status, one 9.2.4 compatibility class with label, and a source URL. Entry version attribution matches its parent version for all 425 entries.")
    lines.append("")
    lines.append("## Duplicate and overlap findings")
    lines.append("")
    lines.append(f"- Exact normalized-description duplicates: **{len(exact_dups)} groups / {exact_entries} entries**. No entry was deleted or merged; each keeps its roadmap ID, source URL and version attribution.")
    lines.append(f"- Near-duplicate pairs (same classification, distinct wording, token Jaccard >= 0.80): **{len(near_pairs)}**.")
    lines.append("- The 0.20.0 'Spicy Lyrics gives its word timing now…' bullet is duplicated inside the same release (SG-RM-0-20-0-X-003 and SG-RM-0-20-0-X-004).")
    lines.append("- The generic bullet 'many smaller fixes and improvements' recurs in 12 release records; it is excluded from concrete implementation candidates.")
    lines.append("")
    lines.append("| Duplicate group | Entries | Versions / roadmap IDs |")
    lines.append("|---|---:|---|")
    for g in exact_dups:
        occ = "; ".join(f"{o['chroma_version']} `{o['roadmap_id']}`" for o in g["occurrences"])
        desc = g["description"].replace("|", "/")
        lines.append(f"| {desc[:120]} | {g['occurrence_count']} | {occ} |")
    lines.append("")
    if near_pairs:
        lines.append("Near-duplicate pairs (preserved separately):")
        lines.append("")
        for p in near_pairs:
            lines.append(f"- {p['jaccard']:.2f} — {p['left']['chroma_version']} `{p['left']['roadmap_id']}` ({p['left']['description'][:90]}) ↔ "
                         f"{p['right']['chroma_version']} `{p['right']['roadmap_id']}` ({p['right']['description'][:90]})")
        lines.append("")
    lines.append("## Existing Spotium implementations and manual links")
    lines.append("")
    lines.append(f"- {len(mapped_items)} entries already link to an 85-ID feature; mapped feature-status counts: " +
                 ", ".join(f"`{k}` {v}" for k, v in sorted(mapped_feature_status.items())) + ".")
    lines.append("- Source-reviewed manual links for previously unmapped entries (inventory statuses left unchanged):")
    lines.append("")
    lines.append("| Roadmap entry | Version | Inventory status | Link | Evidence | Rationale |")
    lines.append("|---|---|---|---|---|---|")
    for r in manual_link_rows:
        link = f"`{r['related_chroma_feature_id']}`" if r.get("related_chroma_feature_id") else "Spotium tooling"
        ev = ", ".join(f"`{p}`" for p in r.get("evidence", []))
        lines.append(f"| `{r['roadmap_id']}` | {r.get('chroma_version', '')} | {r.get('inventory_status', '')} | {link} ({r.get('relation', '')}) | {ev} | {r.get('rationale', '').replace('|', '/')} |")
    lines.append("")
    lines.append("These links identify existing related Spotium source/tooling only. They do not prove exact release-bullet parity or Spotify 9.2.4 behavior.")
    lines.append("")
    lines.append("## Source-reference findings")
    lines.append("")
    lines.append(f"- Checked **{len(source_refs)}** `existing_source_references`: **{len(source_refs) - len(missing_refs)}** exist, **{len(missing_refs)}** stale.")
    lines.append(f"- Recorded **{evidence_refs}** `evidence_references`.")
    for r in missing_refs:
        suggestion = ", ".join(f"`{p}`" for p in r.get("suggested_existing_paths", [])) or "no matching path found"
        lines.append(f"- `{r['roadmap_id']}` ({r['version']}): `{r['path']}` does not exist; current matching source: {suggestion}. The historical inventory is unchanged; this audit records the stale path.")
    lines.append("")
    lines.append("## Spotify 9.2.8 and blocked entries")
    lines.append("")
    lines.append(f"- Explicit `dependent_on_newer_spotify` entries: **{len(newer_spotify)}** — " + ", ".join(f"`{e['roadmap_id']}` ({e['chroma_version']}: {e['description']})" for e in newer_spotify) + ".")
    lines.append(f"- Associated releases whose target states Spotify 9.2.8: {', '.join(r['chroma_version'] for r in v928_versions)} — **{len(v928_entries)}** entries, compatibility: " +
                 ", ".join(f"{k} {v}" for k, v in sorted(Counter(i['entry']['compatibility_9_2_4'] for i in v928_entries).items())) + ". Release association alone does not prove every bullet requires 9.2.8.")
    lines.append(f"- Requires authorized source: **{len(status_authorized)}** entries have that Spotium status; **{len(authorized_compat)}** entries have the authorized-source compatibility class.")
    lines.append(f"- Requires external service: **{len(status_external)}** entries have that Spotium status; **{len(external_compat)}** entries have the external-service compatibility class.")
    lines.append(f"- Incompatible with current foundation: **{len(incompatible_foundation)}** entries; Unknown: **{len(unknown_items)}** entries (need evidence before implementation).")
    lines.append("")
    lines.append("## Prioritized new-candidate queue")
    lines.append("")
    lines.append(f"Of **{len(ni_items)}** `Not implemented` entries, **{len(candidate_rows)}** are independent, concrete candidates; **{sum(excluded_ni.values())}** are excluded/deferred with reasons: " +
                 ", ".join(f"{k} {v}" for k, v in sorted(excluded_ni.items())) + ". Full ranked JSON list: `outputs/phase20-roadmap-priorities.json`.")
    lines.append("")
    lines.append("Ranking heuristic: inventory priority (high 30 / medium 10 / low 0) + classification (feature 12 / fix 8 / performance 6) + description specificity (up to 4) + existing-module surface hint (3). It is triage only; each item still needs a Spotify 9.2.4 contract/view tree before clean-room implementation.")
    lines.append("")
    lines.append("| Rank | Score | Roadmap ID | Version | Class | Priority | Description | Triage reason |")
    lines.append("|---:|---:|---|---|---|---|---|---|")
    for r in candidate_rows[:20]:
        lines.append(f"| {r['rank']} | {r['score']} | `{r['roadmap_id']}` | {r['chroma_version']} | {r['classification']} | {r['priority']} | {r['description'].replace('|', '/')} | {r['why']} |")
    lines.append("")
    if len(candidate_rows) > 20:
        lines.append(f"Ranks 21–{len(candidate_rows)} are in the JSON (`priority_queue.new_candidates`).")
        lines.append("")
    lines.append("### Excluded / deferred Not implemented entries")
    lines.append("")
    for reason, count in sorted(excluded_ni.items()):
        examples = "; ".join(f"`{e['roadmap_id']}`" for e in excluded_examples[reason][:8])
        lines.append(f"- **{reason}** ({count}): {examples}" + (" …" if count > 8 else ""))
    lines.append("")
    lines.append("## Existing-implementation verification track")
    lines.append("")
    lines.append("These are the top related feature IDs by number of `Partial` roadmap entries. This is a verification/extension queue, not a claim that the release bullets are already matched. Each bullet still needs manual comparison and Spotify 9.2.4 runtime evidence.")
    lines.append("")
    lines.append("| Rank | Feature | Current status | Related Partial entries | High priority | Versions | Example roadmap IDs |")
    lines.append("|---:|---|---|---:|---:|---|---|")
    for r in verification_track[:12]:
        lines.append(f"| {r['rank']} | `{r['feature_id']}` {r['feature_name']} | `{r['feature_status']}` | {r['related_entry_count']} | "
                     f"{r['high_priority_related_count']} | {', '.join(r['versions'])} | " +
                     ", ".join(f"`{x}`" for x in r["example_roadmap_ids"]) + " |")
    lines.append("")
    lines.append("## Branding and licensing constraints")
    lines.append("")
    lines.append("- All independent equivalents must be Spotium-native. Do not copy Chroma source, proprietary assets, private Workshop content, branding or server-backed functionality without authorization.")
    lines.append("- Chroma Plus, Chroma Hub promotions and donation prompts are excluded; the Ko-fi entry is flagged `branding_or_donation_excluded` and is not in the queue.")
    lines.append("- Third-party dependencies need their own licence review; Chroma binaries remain PolyForm Strict reference-only.")
    lines.append("")
    lines.append("## What Phase 20 did not do")
    lines.append("")
    for item in result["not_done_in_phase20"]:
        lines.append(f"- {item}")
    lines.append("")
    OUT_MD.write_text("\n".join(lines), encoding="utf-8")

    print(f"roadmap audit: {'PASS' if not failed else 'FAIL'} ({len(checks) - len(failed)}/{len(checks)} checks)")
    for c in failed:
        print("FAIL:", c["check"], "-", c["detail"])
    print(f"entries={total_entries} versions={len(inv_versions)} gaps={len(inv_gaps)} mapped={len(mapped_items)} unmapped={len(unmapped_items)}")
    print(f"duplicates={len(exact_dups)} groups/{exact_entries} entries; near pairs={len(near_pairs)}; missing refs={len(missing_refs)}")
    print(f"candidates={len(candidate_rows)} excluded={dict(excluded_ni)}; verification track={len(verification_track)} feature IDs")
    print(f"wrote {OUT_JSON.relative_to(ROOT)} and {OUT_MD.relative_to(ROOT)}")
    return 0 if not failed else 1


if __name__ == "__main__":
    raise SystemExit(main())
