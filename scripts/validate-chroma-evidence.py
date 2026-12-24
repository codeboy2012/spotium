#!/usr/bin/env python3
"""Validate the Phase 8 Chroma evidence library.

Checks, without writing anything:
  * IDs are unique and sequential (CH-ODS-001..N), every screenshot record has a valid evidence type;
  * every screenshot is mapped to reviewed Chroma feature IDs (all present in the 85-feature inventory);
  * the unified index aggregates only valid evidence IDs and every evidence record uses a valid feature ID;
  * every video has MP4 format, real dimensions, sequential frame timestamps and existing frame files;
  * the Phase 8 disposition agrees with the index (evidence lists, summary counts) and every evidence ID
    cited in its Phase 8 narrative is in that feature's evidence list;
  * the CSV inventories agree with the JSON index;
  * when the archive is present, every original file is indexed with its current SHA-256 and size,
    no original is missing or added, and every referenced contact sheet / frame file exists.
Exit code 0 when all checks pass, 1 otherwise.
"""
from __future__ import annotations

import csv
import hashlib
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "outputs"
ARCHIVE = Path(os.path.expanduser("~/Desktop/Chroma ODS"))
TYPES = {"DEVICE_SCREENSHOT", "OFFICIAL_WEBSITE_VIDEO", "SOURCE_CODE", "BINARY_ANALYSIS", "INFERENCE"}
COMPARISONS = {"MATCH", "VISUAL_DIFFERENCE", "FUNCTIONAL_DIFFERENCE", "PARTIAL_MATCH", "MISSING", "UNVERIFIED", "INSUFFICIENT_EVIDENCE"}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> int:
    errors: list[str] = []
    index = json.loads((OUT / "chroma-evidence-index.json").read_text(encoding="utf-8"))
    inventory = json.loads((OUT / "chroma-feature-inventory.json").read_text(encoding="utf-8"))
    feature_ids = {f["id"] for f in inventory["features"]}
    screenshots = index["screenshots"]
    videos = index["videos"]
    records = index["evidence_records"]

    # Screenshot IDs sequential and unique.
    ids = [s["evidence_id"] for s in screenshots]
    expected = [f"CH-ODS-{i:03d}" for i in range(1, len(screenshots) + 1)]
    if ids != expected:
        errors.append("screenshot IDs are not sequential CH-ODS-001..N")
    if len(set(ids)) != len(ids):
        errors.append("duplicate screenshot IDs")
    if len(screenshots) != index["counts"]["screenshots"]:
        errors.append("screenshot count does not match counts.screenshots")
    for row in screenshots:
        if row.get("evidence_type") != "DEVICE_SCREENSHOT":
            errors.append(f"{row.get('evidence_id')}: wrong evidence type {row.get('evidence_type')}")
        if row.get("mapping_status") != "reviewed":
            errors.append(f"{row.get('evidence_id')}: mapping is not reviewed")
        if row.get("classification") == "unidentified":
            errors.append(f"{row.get('evidence_id')}: still unidentified")
        for fid in row.get("feature_ids", []):
            if fid not in feature_ids:
                errors.append(f"{row.get('evidence_id')}: unknown feature ID {fid}")
        if not row.get("sha256") or len(row["sha256"]) != 64:
            errors.append(f"{row.get('evidence_id')}: missing SHA-256")
        if not row.get("timestamp"):
            errors.append(f"{row.get('evidence_id')}: missing timestamp")
        if row.get("contact_sheet") and not (OUT / "chroma-contact-sheets" / row["contact_sheet"]).is_file():
            errors.append(f"{row.get('evidence_id')}: contact sheet missing on disk")

    # Videos: official homepage clips, typed correctly, frame files present.
    if len(videos) != index["counts"]["videos"]:
        errors.append("video count does not match counts.videos")
    video_ids = [v["evidence_id"] for v in videos]
    if video_ids != [f"CH-VID-{i:03d}" for i in range(1, len(videos) + 1)]:
        errors.append("video IDs are not sequential CH-VID-001..N")
    for row in videos:
        if row.get("evidence_type") != "OFFICIAL_WEBSITE_VIDEO":
            errors.append(f"{row.get('evidence_id')}: wrong evidence type")
        if not row.get("visual_reference_id", "").startswith("CH-VR-"):
            errors.append(f"{row.get('evidence_id')}: no verified Phase 3 visual reference")
        if "not an on-device recording" not in (row.get("notes", "") + row.get("origin", "")).lower():
            errors.append(f"{row.get('evidence_id')}: missing non-device-recording provenance note")
        dims = row.get("dimensions") or {}
        if row.get("format") != "MP4":
            errors.append(f"{row.get('evidence_id')}: video format is {row.get('format')!r}, expected MP4")
        if not (isinstance(dims.get("width"), int) and isinstance(dims.get("height"), int)
                and dims["width"] > 0 and dims["height"] > 0):
            errors.append(f"{row.get('evidence_id')}: video dimensions missing or invalid: {dims}")
        if not row.get("frames"):
            errors.append(f"{row.get('evidence_id')}: no extracted frames")
        stamps = [f.get("timestamp_s") for f in row.get("frames", [])]
        if any(not isinstance(s, (int, float)) for s in stamps) or stamps != sorted(stamps) or len(set(stamps)) != len(stamps):
            errors.append(f"{row.get('evidence_id')}: frame timestamps are not sorted and unique")
        if isinstance(row.get("duration_s"), (int, float)) and stamps:
            if max(stamps) > row["duration_s"] + 0.05:
                errors.append(f"{row.get('evidence_id')}: frame timestamp exceeds clip duration")
        failures = row.get("decode_failures", [])
        if not isinstance(failures, list) or any(not isinstance(x, (int, float)) for x in failures):
            errors.append(f"{row.get('evidence_id')}: invalid decode_failures list")
        interactions = row.get("observed_interactions")
        if not isinstance(interactions, str) or not interactions.strip():
            errors.append(f"{row.get('evidence_id')}: observed_interactions missing or not a string")
        elif interactions.count(" | ") > 8:
            errors.append(f"{row.get('evidence_id')}: observed_interactions looks character-spaced")
        for frame in row.get("frames", []):
            if not (OUT / "chroma-video-frames" / frame["file"]).is_file():
                errors.append(f"{row.get('evidence_id')}: frame file missing {frame['file']}")
        for fid in row.get("feature_ids", []):
            if fid not in feature_ids:
                errors.append(f"{row.get('evidence_id')}: unknown feature ID {fid}")
    if index["counts"].get("video_frames_extracted") != sum(len(v.get("frames", [])) for v in videos):
        errors.append("counts.video_frames_extracted does not match the video frame lists")
    if index["counts"].get("video_frames_failed") != sum(len(v.get("decode_failures", [])) for v in videos):
        errors.append("counts.video_frames_failed does not match the decode_failures lists")

    # Evidence records and aggregation.
    record_ids = set()
    for record in records:
        rid = record.get("evidence_id")
        if not rid or rid in record_ids:
            errors.append(f"evidence record has missing or duplicate ID: {rid}")
        record_ids.add(rid)
        if record.get("evidence_type") not in TYPES:
            errors.append(f"{rid}: invalid evidence type {record.get('evidence_type')}")
        for fid in record.get("feature_ids", []):
            if fid not in feature_ids:
                errors.append(f"{rid}: unknown feature ID {fid}")
        if record.get("evidence_type") == "DEVICE_SCREENSHOT" and not str(record.get("screenshot_id", "")).startswith("CH-ODS-"):
            errors.append(f"{rid}: device screenshot record has no CH-ODS screenshot ID")
        if record.get("evidence_type") == "OFFICIAL_WEBSITE_VIDEO" and "not an on-device recording" not in record.get("outstanding_questions", [""])[0].lower() and "not an on-device recording" not in record.get("description", "").lower():
            # The video description must state the official homepage origin; the record itself is typed separately.
            if "official" not in record.get("description", "").lower():
                errors.append(f"{rid}: video record does not state official origin")
    if set(index.get("features", {})) != feature_ids:
        errors.append("feature index does not cover exactly the 85 feature IDs")
    for fid, entry in index.get("features", {}).items():
        if entry.get("comparison") not in COMPARISONS:
            errors.append(f"{fid}: invalid comparison class {entry.get('comparison')}")
        for eid in entry.get("evidence_ids", []):
            if eid not in record_ids:
                errors.append(f"{fid}: evidence ID {eid} not in evidence_records")
        for sid in entry.get("screenshot_ids", []):
            if sid not in ids:
                errors.append(f"{fid}: screenshot ID {sid} not in screenshots")
        for vid in entry.get("video_ids", []):
            if vid not in video_ids:
                errors.append(f"{fid}: video ID {vid} not in videos")

    # CSV agreement.
    with open(OUT / "chroma-screenshot-inventory.csv", newline="", encoding="utf-8") as handle:
        shot_rows = list(csv.DictReader(handle))
    if [r["evidence_id"] for r in shot_rows] != ids:
        errors.append("screenshot CSV IDs do not match the JSON index")
    for csv_row, json_row in zip(shot_rows, screenshots):
        if csv_row["sha256"] != json_row["sha256"] or int(csv_row["size_bytes"]) != json_row["size_bytes"]:
            errors.append(f"{csv_row['evidence_id']}: CSV hash/size differs from JSON")
    with open(OUT / "chroma-video-inventory.csv", newline="", encoding="utf-8") as handle:
        video_rows = list(csv.DictReader(handle))
    if [r["evidence_id"] for r in video_rows] != video_ids:
        errors.append("video CSV IDs do not match the JSON index")
    for csv_row, json_row in zip(video_rows, videos):
        dims = json_row.get("dimensions") or {}
        if (csv_row.get("format") != json_row.get("format") or csv_row.get("width") != str(dims.get("width"))
                or csv_row.get("height") != str(dims.get("height"))):
            errors.append(f"{csv_row['evidence_id']}: CSV format/dimensions differ from JSON")
        if csv_row.get("observed_interactions") != (json_row.get("observed_interactions") or ""):
            errors.append(f"{csv_row['evidence_id']}: CSV observed_interactions differs from JSON")

    # Phase 8 disposition cross-check: evidence lists, counts and every cited evidence ID.
    disposition_path = OUT / "phase8-chroma-disposition.json"
    if disposition_path.is_file():
        disposition = json.loads(disposition_path.read_text(encoding="utf-8"))
        features = disposition.get("features", [])
        if {f.get("id") for f in features} != feature_ids or len(features) != 85:
            errors.append("disposition does not contain exactly the 85 feature IDs")
        summary = disposition.get("summary", {})
        with_shots = sum(1 for f in features if f.get("phase8_evidence", {}).get("screenshot_ids"))
        with_videos = sum(1 for f in features if f.get("phase8_evidence", {}).get("video_ids"))
        no_visual = sum(1 for f in features if not f.get("phase8_evidence", {}).get("screenshot_ids")
                        and not f.get("phase8_evidence", {}).get("video_ids"))
        if summary.get("features_with_screenshot_evidence") != with_shots:
            errors.append(f"disposition summary screenshot coverage {summary.get('features_with_screenshot_evidence')} != {with_shots}")
        if summary.get("features_with_video_evidence") != with_videos:
            errors.append(f"disposition summary video coverage {summary.get('features_with_video_evidence')} != {with_videos}")
        if summary.get("features_with_no_visual_evidence") != no_visual:
            errors.append(f"disposition summary no-visual coverage {summary.get('features_with_no_visual_evidence')} != {no_visual}")
        def cited(text: str, prefix: str) -> set[str]:
            found: set[str] = set()
            pattern = re.compile(rf"{prefix}-(\d{{3}}(?:\.\.\d{{3}})?)((?:,\s*\d{{3}}(?:\.\.\d{{3}})?)*)")
            for match in pattern.finditer(text):
                tokens = [match.group(1)] + [t.strip() for t in match.group(2).split(",") if t.strip()]
                for token in tokens:
                    if ".." in token:
                        a, b = token.split("..", 1)
                        found.update(f"{prefix}-{n:03d}" for n in range(int(a), int(b) + 1))
                    else:
                        found.add(f"{prefix}-{int(token):03d}")
            return found
        for feature in features:
            fid = feature.get("id")
            ev = feature.get("phase8_evidence", {})
            agg = index.get("features", {}).get(fid, {})
            if ev.get("screenshot_ids") != agg.get("screenshot_ids"):
                errors.append(f"{fid}: disposition screenshot evidence differs from the index")
            if ev.get("video_ids") != agg.get("video_ids"):
                errors.append(f"{fid}: disposition video evidence differs from the index")
            if ev.get("evidence_ids") != agg.get("evidence_ids"):
                errors.append(f"{fid}: disposition evidence_ids differ from the index")
            text = " ".join(str(v) for k, v in feature.items()
                             if k.startswith("phase8") and k != "phase8_evidence")
            missing_shots = sorted(cited(text, "CH-ODS") - set(ev.get("screenshot_ids", [])))
            missing_videos = sorted(cited(text, "CH-VID") - set(ev.get("video_ids", [])))
            if missing_shots:
                errors.append(f"{fid}: text cites screenshots outside its evidence list: {missing_shots[:6]}")
            if missing_videos:
                errors.append(f"{fid}: text cites videos outside its evidence list: {missing_videos[:6]}")

    # Archive cross-check (original files, current hashes, exact coverage).
    if ARCHIVE.is_dir():
        on_disk = {}
        for root, dirs, files in os.walk(ARCHIVE):
            for name in files:
                path = Path(root) / name
                on_disk[path.relative_to(ARCHIVE).as_posix()] = path
        indexed = {}
        for row in screenshots + videos + index.get("reference_stills", []) + [o for o in index.get("other_files", []) if o.get("relative_path")]:
            indexed[row["relative_path"]] = row
        if set(on_disk) != set(indexed):
            missing = sorted(set(on_disk) - set(indexed))
            extra = sorted(set(indexed) - set(on_disk))
            if missing:
                errors.append(f"archive files not indexed: {missing[:5]}")
            if extra:
                errors.append(f"indexed files not in archive: {extra[:5]}")
        for rel in sorted(set(on_disk) & set(indexed)):
            row = indexed[rel]
            if on_disk[rel].stat().st_size != row["size_bytes"]:
                errors.append(f"{rel}: size differs from the index")
            if sha256(on_disk[rel]) != row["sha256"]:
                errors.append(f"{rel}: SHA-256 differs from the index (original changed?)")
        if len(screenshots) != len([p for p in on_disk if p.lower().endswith(".png")]):
            errors.append("screenshot count differs from the PNG count in the archive")
    else:
        print(f"note: archive not present at {ARCHIVE}; archive hash cross-check skipped")

    if errors:
        print(f"Chroma evidence validation FAILED ({len(errors)} problems):")
        for error in errors[:40]:
            print("  -", error)
        return 1
    print(f"Chroma evidence validation: OK ({len(screenshots)} screenshots, {len(videos)} clips, "
          f"{len(records)} evidence records, {len(feature_ids)} feature IDs)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
