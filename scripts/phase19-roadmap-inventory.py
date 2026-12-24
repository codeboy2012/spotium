#!/usr/bin/env python3
"""Build the Phase 19 Chroma roadmap inventory (spoti.pw 0.18.0 through Chroma 1.4.0 beta 1).

Reads the public release-note snapshot in docs/detailed/research-and-evidence/chroma/changelog-through-1.4.0-beta.1.json
and the 85-ID disposition in outputs/phase8-chroma-disposition.json. It never invents missing
release notes or upgrades a feature's status without a source mapping. Outputs:
  outputs/phase19-roadmap-inventory.json
  outputs/phase19-roadmap-inventory.md
"""
from __future__ import annotations

import html
import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SNAPSHOT = ROOT / "docs/detailed/research-and-evidence/chroma/changelog-through-1.4.0-beta.1.json"
DISPOSITION = ROOT / "outputs/phase8-chroma-disposition.json"
OUT_JSON = ROOT / "outputs/phase19-roadmap-inventory.json"
OUT_MD = ROOT / "outputs/phase19-roadmap-inventory.md"

KIND_MAP = {
    "features": "feature",
    "fixes": "fix",
    "performance": "performance",
    "chores": "chore",
    "chore": "chore",
}
KIND_CODE = {"feature": "F", "fix": "X", "performance": "P", "chore": "C", "change": "G"}

# Confident related-feature mappings. Every mapped item is reported as Partial (related Spotium
# source exists; exact parity for this release bullet is not independently verified), never as a
# completed parity claim.
RULES = [
    (r"tab[- ]bar shader|shader.*tab bar", "CH-AC-15"),
    (r"visuali[sz]er|shader", "CH-AC-14"),
    (r"auto.?mix", "CH-MP-08"),
    (r"stem mixer|splits a song into vocals", "CH-MP-10"),
    (r"\bsing\b|sing'?s|vocal separation|voice model|vocals only", "CH-MP-09"),
    (r"music recognition|shazam", "CH-DA-01"),
    (r"playlist games|six games|pairs for everyone", "CH-DA-05"),
    (r"recaps|yearly recap", "CH-DA-03"),
    (r"ambient", "CH-DA-02"),
    (r"listening stats|stats are free", "CH-DA-04"),
    (r"podcast|audiobook|episode", "CH-DA-06"),
    (r"ai content|ai marker", "CH-DA-07"),
    (r"per[- ]song", "CH-MP-06"),
    (r"per[- ]output|each output|audio output", "CH-MP-06"),
    (r"headphones|autoeq", "CH-MP-04"),
    (r"audio preset|presets.*library|current effects save as a new preset", "CH-MP-03"),
    (r"audio effects|graphic eq|equalizer|bass boost|compander|convolver|limiter|left and right balance|output control|jamesdsp|spatial audio", "CH-MP-01"),
    (r"speed and pitch|pitch follows speed|reverb slider|speed, pitch and reverb", "CH-MP-05"),
    (r"local files|your files|local file", "CH-MP-12"),
    (r"sleep timer", "CH-MP-13"),
    (r"music haptics|vibration", "CH-MP-14"),
    (r"\bstage\b.*instruments|spatial voice", "CH-MP-11"),
    (r"lyrics sources|musixmatch|lrclib|spicy lyrics|kugou|qq music|netease|source picker|sources you put in order|lyrics from the sources|lyrics button.*lyrics source", "CH-LS-02"),
    (r"word[- ]by[- ]word|karaoke|word timing|sung word|word sweep|syllable", "CH-LS-01"),
    (r"translat", "CH-LS-03"),
    (r"rhym", "CH-LS-10"),
    (r"line meanings|meanings from genius|lyric meanings", "CH-LS-05"),
    (r"lock[- ]screen lyrics|lyrics.*lock screen|lyrics on the lock screen", "CH-LS-06"),
    (r"landscape", "CH-LS-07"),
    (r"import.*lyrics|imported lyrics", "CH-LS-08"),
    (r"pronunciation|romanis|right-to-left|rtl|furigana|hangul", "CH-LS-04"),
    (r"own lyrics|lyric timing.*share", "CH-LS-09"),
    (r"live activity", "CH-EI-02"),
    (r"siri|shortcuts|action button|control center", "CH-EI-03"),
    (r"web player|chroma live", "CH-EI-04"),
    (r"problem report|crash report|record the screen|screen recording", "CH-EI-05"),
    (r"updates itself|updates row|update check|what'?s new|update sheet|beta builds update|whats_new", "CH-EI-06"),
    (r"backup|export.*settings|import.*settings|settings backup", "CH-EI-07"),
    (r"keyboard shortcut", "CH-EI-09"),
    (r"airpods|nod and shake|shake of the head|head gesture", "CH-EI-10"),
    (r"eeveespotify|version the mod is made for|compatibility|spotify isn'?t the version", "CH-EI-11"),
    (r"privacy|telemetry|ad block", "CH-AS-05"),
    (r"animated (artwork|cover|album)|canvas|fluid artwork|apple music'?s animated", "CH-AC-08"),
    (r"your own cover|share your covers|share.*logos|own picture or clip|clip.*other edition", "CH-AC-09"),
    (r"logo|logo effect", "CH-AC-10"),
    (r"light theme|themes can follow|page colour themes", "CH-AC-01"),
    (r"liquid glass", "CH-AC-04"),
    (r"amoled|pure black|true black", "CH-AC-03"),
    (r"one font|whole app.*font|fonts", "CH-AC-05"),
    (r"app icon", "CH-AC-06"),
    (r"accent colour", "CH-AC-02"),
    (r"lyrics looks|lyrics card|lyrics text|lyrics preset", "CH-AC-13"),
    (r"looks\b.*community|community.*looks|twelve new effects", "CH-AC-11"),
    (r"lock screen styles", "CH-AC-12"),
    (r"chroma settings|settings regrouped|settings pages|settings.*style|searchable|what'?s new sheet", "CH-MI-03"),
    (r"redesign|redesigned|music app", "CH-MI-01"),
    (r"add a tab|tab icon|tabs take a name|tab bar|mini player|navbar|tab strip", "CH-MI-06"),
    (r"\bhome\b", "CH-MI-08"),
    (r"\bsearch\b", "CH-MI-09"),
    (r"library|liked songs", "CH-MI-10"),
    (r"playlist", "CH-MI-11"),
    (r"album", "CH-MI-12"),
    (r"artist", "CH-MI-13"),
    (r"queue|up next|devices button", "CH-MI-15"),
    (r"\bipad\b", "CH-MI-17"),
    (r"\bduo\b", "CH-MI-18"),
    (r"app language|languages", "CH-MI-19"),
    (r"welcome|tour", "CH-MI-20"),
    (r"transition|page polish", "CH-MI-21"),
    (r"account panel|sign in to your account|passkeys", "CH-AS-01"),
    (r"\bplus\b|membership", "CH-AS-02"),
    (r"chroma hub|workshop|community", "CH-MI-05"),
    (r"open.*safari|links from safari", "CH-EI-01"),
]

EXTERNAL_RE = re.compile(
    r"chroma\.pw|workshop|chroma hub|community|shared by you|other people shared|\bplus\b|"
    r"account|server|online|passkey|apple music|genius|musixmatch|spicetify|chroma\.pw", re.I)

AUTH_STATUSES = {"blocked_authorization", "blocked_missing_source"}
COMPAT_LABEL = {
    "independently_implementable": "1 — Independently implementable (screening only)",
    "dependent_on_newer_spotify": "2 — Dependent on a newer Spotify implementation (9.2.8)",
    "dependent_on_external_service": "3 — Dependent on an external service",
    "dependent_on_unavailable_authorized_source": "4 — Dependent on unavailable authorized source",
    "incompatible_with_current_foundation": "5 — Incompatible with current 9.2.4 foundation",
}
PROVENANCE = ("Clean-room Spotium source only; do not copy compiled Chroma dylibs, artwork or Workshop "
              "assets, do not reuse private server APIs, and keep Chroma binaries PolyForm Strict "
              "reference-only. Third-party dependencies need their own licence review.")


def plain(text: str) -> str:
    text = html.unescape(text)
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = text.replace("**", "").strip()
    return text


def strip_trailer(text: str) -> str:
    text = re.sub(r"\s*\(\[[0-9a-f]{6,}\]\([^)]*\)\)\s*$", "", text)
    text = re.sub(r"\s*\(\[#\d+\]\([^)]*\)\)\s*", " ", text)
    return text.strip()


def parse_body(body: str) -> list[dict]:
    changes = []
    kind = "Changes"
    open_item = None
    for raw in body.splitlines():
        line = raw.strip()
        if line.startswith("###"):
            heading = plain(line.lstrip("# ").strip())
            kind = heading
            open_item = None
        elif line.startswith("* ") or line.startswith("- "):
            text = strip_trailer(line[2:].strip())
            desc = plain(text)
            if not desc:
                open_item = None
                continue
            open_item = {"section": kind, "classification": KIND_MAP.get(kind.lower(), "change"),
                         "description": desc, "source_text": line, "source_truncated": desc.endswith("…")}
            changes.append(open_item)
        elif line and not line.startswith("#") and open_item and not line.startswith("##"):
            extra = plain(strip_trailer(line))
            if extra:
                open_item["description"] = open_item["description"] + " " + extra
                open_item["source_text"] += " " + line
        elif not line:
            open_item = None
    return changes


def spotify_target(version: str, body: str) -> str:
    if version == "0.51.0 beta 1":
        return "Spotify 9.1.90 supported beside 9.1.78 (stated in release notes)"
    if version == "0.51.0":
        return "Spotify 9.1.78 and 9.1.90 (9.1.90 support carried from 0.51.0 beta 1)"
    if version == "1.1.0":
        return "Spotify 9.1.98 (notes: Chroma 1.1 needs Spotify 9.1.98)"
    if version in ("1.2.0 beta 4", "1.2.0"):
        return "Spotify 9.2.4 (notes: Chroma 1.2 needs Spotify 9.2.4)"
    if version in ("1.3.0 beta 4", "1.3.0"):
        return "Spotify 9.2.8 (notes: Chroma 1.3 needs Spotify 9.2.8)"
    if version == "1.4.0 beta 1":
        return "Spotify 9.2.8 (associated target for Chroma 1.4.0 beta 1; not stated in its release body)"
    return "Not stated in the release notes"


def match_rule(desc: str):
    low = desc.lower()
    for pattern, fid in RULES:
        if re.search(pattern, low, re.I):
            return fid
    return None


def deps_for(desc: str) -> list[str]:
    low = desc.lower()
    deps = []
    for label, pattern in [
        ("chroma.pw / Workshop / Hub service", r"chroma\.pw|workshop|chroma hub|community|shared|hub"),
        ("Chroma Plus account / entitlement", r"\bplus\b|membership|account|passkey"),
        ("Apple Music artwork/logo endpoints", r"apple music"),
        ("Genius meanings API", r"genius|meanings"),
        ("Lyrics provider (Musixmatch/LRCLIB/KuGou/QQ/Spicy/NetEase)", r"musixmatch|lrclib|kugou|qq music|spicy|netease"),
        ("AutoEq headphone index", r"autoeq|headphones"),
        ("GitHub Releases API", r"github|updates|update check"),
    ]:
        if re.search(pattern, low, re.I):
            deps.append(label)
    return deps or ["None identified in release text"]


def compat_class(version: str, desc: str, fid: str | None, disposition: dict) -> str:
    if version.startswith(("1.3.0", "1.4.0")):
        if re.search(r"9\.2\.8|supports spotify", desc, re.I):
            return "dependent_on_newer_spotify"
        if fid and disposition.get(fid, {}).get("phase7_status") == "incompatible_with_current_target":
            return "incompatible_with_current_foundation"
        if re.search(r"9\.2\.8", str(disposition.get(fid, {}).get("phase8_missing", "")), re.I):
            return "dependent_on_newer_spotify"
        if fid and disposition.get(fid, {}).get("phase7_status") in AUTH_STATUSES:
            return "dependent_on_unavailable_authorized_source"
        if EXTERNAL_RE.search(desc):
            return "dependent_on_external_service"
        return "independently_implementable"
    if fid and disposition.get(fid, {}).get("phase7_status") == "incompatible_with_current_target":
        return "incompatible_with_current_foundation"
    if EXTERNAL_RE.search(desc):
        return "dependent_on_external_service"
    return "independently_implementable"


def status_for(fid: str | None, compat: str, disposition: dict) -> tuple[str, str]:
    if fid and fid in disposition:
        d = disposition[fid]
        st = d.get("phase7_status")
        if st in ("implemented_unverified_in_spotium", "implemented_in_vitrine_reusable", "implemented_incomplete_in_spotium"):
            return ("Partial", f"Related Spotium source exists ({fid}, {st}); exact parity for this release bullet is not independently verified.")
        if st in AUTH_STATUSES:
            return ("Requires authorized source", f"Related Chroma feature {fid} is blocked without authorized source ({st}).")
        if st == "incompatible_with_current_target":
            return ("Incompatible with current Spotify target", f"Related Chroma feature {fid} is recorded incompatible with the 9.2.4 foundation.")
        if st in ("missing_reconstructable", "unknown"):
            return ("Unknown", f"Related Chroma feature {fid} is {st}; no Spotium implementation evidence.")
    if compat == "dependent_on_newer_spotify":
        return ("Incompatible with current Spotify target", "Release text ties this to a newer Spotify target than 9.2.4; do not port blindly.")
    if compat == "dependent_on_external_service":
        return ("Requires external service", "Needs an external service/account/community backend; no authorized Spotium service is available.")
    if compat == "dependent_on_unavailable_authorized_source":
        return ("Requires authorized source", "Needs authorized implementation source or a clean-room contract not yet available.")
    if compat == "incompatible_with_current_foundation":
        return ("Incompatible with current Spotify target", "Recorded incompatible with the current 9.2.4 foundation.")
    return ("Not implemented", "No Spotium implementation mapped for this specific release item; triage before work.")


def slug(version: str) -> str:
    return version.replace(" ", "-").replace(".", "-")


def main() -> int:
    snapshot = json.loads(SNAPSHOT.read_text(encoding="utf-8"))
    disposition_doc = json.loads(DISPOSITION.read_text(encoding="utf-8"))
    disposition = {f["id"]: f for f in disposition_doc["features"]}
    versions_out = []
    all_changes = []
    for entry in snapshot["versions"]:
        version = entry["version"]
        parsed = parse_body(entry.get("body", "")) if entry["source_status"] == "available" else []
        target = spotify_target(version, entry.get("body", ""))
        slugv = slug(version)
        counts = Counter()
        out_changes = []
        counters = Counter()
        for item in parsed:
            cls = item["classification"]
            counters[cls] += 1
            fid = match_rule(item["description"])
            compat = compat_class(version, item["description"], fid, disposition)
            status, detail = status_for(fid, compat, disposition)
            deps = deps_for(item["description"])
            if deps != ["None identified in release text"] and compat == "independently_implementable":
                pass
            if cls == "fix":
                priority = "high" if re.search(r"crash|freeze|silent|loss|audio|lyrics|seek|stutter", item["description"], re.I) else "medium"
            elif cls == "performance":
                priority = "medium"
            elif cls == "chore":
                priority = "low"
            else:
                priority = "high" if re.search(r"lyrics|player|podcast|accounts|update|sleep|tab bar|home|search", item["description"], re.I) else "medium"
            blocker = detail if status in ("Requires authorized source", "Requires external service", "Incompatible with current Spotify target", "Unknown") else (
                "Spotify-runtime and physical-device verification not available." if status == "Partial" else
                "No authorized implementation mapped; clean-room triage needed before work.")
            evidence_ids = []
            if fid and fid in disposition:
                ev = disposition[fid].get("phase8_evidence") or {}
                evidence_ids = list(ev.get("evidence_ids") or [])
            refs = list(disposition.get(fid, {}).get("phase8_spotium_paths") or []) if fid else []
            change = {
                "roadmap_id": f"SG-RM-{slugv}-{KIND_CODE.get(cls, 'G')}-{counters[cls]:03d}",
                "chroma_version": version,
                "classification": cls,
                "source_section": item["section"],
                "description": item["description"],
                "source_text": item["source_text"],
                "source_url": entry.get("html_url") or entry.get("source_url"),
                "spotify_compatibility_target": target,
                "spotium_implementation_status": status,
                "spotium_status_detail": detail,
                "related_chroma_feature_id": fid,
                "existing_source_references": refs,
                "evidence_references": (["official release notes"] + ([fid] if fid else []) + evidence_ids)[:12],
                "licensing_provenance_constraints": PROVENANCE,
                "required_external_dependencies": deps,
                "compatibility_9_2_4": compat,
                "compatibility_9_2_4_label": COMPAT_LABEL[compat],
                "compatibility_notes": (
                    "Chroma 1.3.0/1.4.0 beta 1 are associated with Spotify 9.2.8; current foundation is 9.2.4. "
                    "Screening only; confirm contracts before implementation." if compat != "independently_implementable" else
                    "Screening: no explicit newer-Spotify dependency found in the release text; confirm against 9.2.4 before implementation."
                ),
                "test_requirements": "Static/source check, focused host test, simulator UI case where applicable, Spotify 9.2.4 runtime test, and physical-device verification before any verified claim.",
                "priority": priority,
                "blocker_explanation": blocker,
                "source_truncated_in_source": item.get("source_truncated", False),
            }
            out_changes.append(change)
            all_changes.append(change)
        vobj = {
            "chroma_version": version,
            "version_slug": slugv,
            "source_status": entry["source_status"],
            "source_kind": entry.get("source_kind"),
            "source_url": entry.get("html_url") or entry.get("source_url"),
            "published_at": entry.get("published_at"),
            "prerelease": entry.get("prerelease"),
            "spotify_compatibility_target": target,
            "change_counts": dict(counters),
            "changes": out_changes,
        }
        if entry["source_status"] != "available":
            vobj["source_gap_note"] = entry.get("note")
        versions_out.append(vobj)

    status_counts = Counter(c["spotium_implementation_status"] for c in all_changes)
    cls_counts = Counter(c["classification"] for c in all_changes)
    compat_counts = Counter(c["compatibility_9_2_4"] for c in all_changes)
    gap_versions = [v["chroma_version"] for v in versions_out if v["source_status"] != "available"]
    doc = {
        "schema": 1,
        "phase": 19,
        "generated": "2026-12-24",
        "title": "Spotium v4 Chroma roadmap inventory (spoti.pw 0.18.0 through Chroma 1.4.0 beta 1)",
        "source_snapshot": str(SNAPSHOT.relative_to(ROOT)),
        "source_strategy": snapshot["source_strategy"],
        "sources": snapshot["sources"],
        "requested_version_count": len(versions_out),
        "versions_with_public_release_notes": len(versions_out) - len(gap_versions),
        "source_gap_versions": gap_versions,
        "total_entries": len(all_changes),
        "counts_by_classification": dict(cls_counts),
        "counts_by_spotium_status": dict(status_counts),
        "counts_by_9_2_4_compatibility": dict(compat_counts),
        "status_definitions": {
            "Implemented, unverified": "Source exists and is isolated, but Spotify-runtime/device verification has not been done; no Phase 19 roadmap bullet is upgraded to this status by keyword alone.",
            "Partial": "A related Spotium feature/source exists; exact parity for the release bullet is not verified.",
            "Not implemented": "No Spotium implementation mapped for this specific item.",
            "Requires authorized source": "Needs authorized Chroma source or a clean-room contract not available.",
            "Requires external service": "Needs an external service/account not authorized or available.",
            "Incompatible with current Spotify target": "Tied to a newer Spotify target or recorded incompatible with 9.2.4.",
            "Unknown": "Evidence is insufficient to determine implementation.",
        },
        "disposition_policy": "Phase 19 does not upgrade any Chroma roadmap bullet to implemented from keyword similarity. CH-MP-06 is tracked separately in the 77-requirement disposition from real Phase 19 source.",
        "versions": versions_out,
    }
    OUT_JSON.write_text(json.dumps(doc, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    lines = []
    lines.append("# Phase 19 Chroma roadmap inventory")
    lines.append("")
    lines.append("Roadmap reference: spoti.pw **0.18.0–0.22.0** and Chroma **0.50.0–1.4.0 beta 1** (30 requested versions).")
    lines.append("")
    lines.append("> **Source note.** The full Chroma changelog through 1.4.0 beta 1 was described as supplied, but no such artifact was present in the workspace. This inventory reproduces the public official release records captured on 2026-12-24 in `docs/detailed/research-and-evidence/chroma/changelog-through-1.4.0-beta.1.json` and records versions without a retrievable public record as source gaps. No release note is fabricated.")
    lines.append("")
    lines.append(f"- Requested versions: **{len(versions_out)}**")
    lines.append(f"- Versions with public release notes: **{len(versions_out) - len(gap_versions)}**")
    lines.append(f"- Source-gap versions ({len(gap_versions)}): {', '.join(gap_versions)}")
    lines.append(f"- Total catalogued entries (features, fixes, performance, chores): **{len(all_changes)}**")
    lines.append("- Classification counts: " + ", ".join(f"{k}={v}" for k, v in sorted(cls_counts.items())))
    lines.append("- Spotium status counts: " + ", ".join(f"{k}={v}" for k, v in sorted(status_counts.items())))
    lines.append("- 9.2.4 compatibility screening counts: " + ", ".join(f"{k}={v}" for k, v in sorted(compat_counts.items())))
    lines.append("")
    lines.append("Statuses are conservative. A `Partial` entry only means a related Spotium feature exists; it does not claim parity for that release bullet. No item in this inventory is marked Spotify-runtime or physical-device verified.")
    lines.append("")
    lines.append("## Version summary")
    lines.append("")
    lines.append("| Version | Source | Features | Fixes | Performance | Chores | Total | Spotify target |")
    lines.append("|---|---|---:|---:|---:|---:|---:|---|")
    for v in versions_out:
        c = v["change_counts"]
        src = v["source_kind"] or "source gap"
        lines.append(f"| {v['chroma_version']} | {src} | {c.get('feature', 0)} | {c.get('fix', 0)} | {c.get('performance', 0)} | {c.get('chore', 0)} | {len(v['changes'])} | {v['spotify_compatibility_target']} |")
    lines.append("")
    lines.append("## Version compatibility rules")
    lines.append("")
    lines.append("- Current Spotium foundation: **Spotify 9.2.4** (verified target in `Core/SpotifySupport.h` and Pixie profile).")
    lines.append("- **Chroma 1.2.0** is the established 9.2.4 reference; **Chroma 1.3.0** and **1.4.0 beta 1** are associated with **Spotify 9.2.8**.")
    lines.append("- Later-version items are screened as independent, newer-Spotify-dependent, external-service-dependent, authorized-source-dependent or incompatible. Screening is not a compatibility guarantee; see `outputs/phase19-spotify-compatibility.md`.")
    lines.append("")
    lines.append("## All entries")
    lines.append("")
    for v in versions_out:
        lines.append(f"### {v['chroma_version']}")
        lines.append("")
        lines.append(f"Source: {v['source_url'] or 'not available'}" + (f" · published {v['published_at']}" if v.get('published_at') else ""))
        if v.get("source_gap_note"):
            lines.append("")
            lines.append(f"**Source gap:** {v['source_gap_note']}")
        if v["changes"]:
            lines.append("")
            for c in v["changes"]:
                flag = " ⚠︎ truncated in source" if c["source_truncated_in_source"] else ""
                related = f" · related {c['related_chroma_feature_id']}" if c["related_chroma_feature_id"] else ""
                lines.append(f"- **{c['roadmap_id']}** · {c['classification']} · **{c['spotium_implementation_status']}**{related}: {c['description']}{flag}")
        lines.append("")
    OUT_MD.write_text("\n".join(lines).rstrip() + "\n", encoding="utf-8")
    print(f"versions={len(versions_out)} available={len(versions_out)-len(gap_versions)} gap={len(gap_versions)} entries={len(all_changes)}")
    print("classes:", dict(cls_counts))
    print("statuses:", dict(status_counts))
    print("compat:", dict(compat_counts))
    return 0


if __name__ == "__main__":
    sys.exit(main())
