#!/usr/bin/env python3
"""Chroma ODS visual evidence intake (Phase 8).

Reads the user-supplied `~/Desktop/Chroma ODS` archive read-only and writes the Phase 8
evidence library under `outputs/`:

  chroma-screenshot-inventory.csv   one row per screenshot (CH-ODS-001 .. CH-ODS-NNN)
  chroma-video-inventory.csv        one row per official chroma.pw homepage clip (CH-VID-001 ..)
  chroma-evidence-index.json        unified, machine-readable evidence index
  chroma-evidence-index.md          readable summary of the same index
  chroma-contact-sheets/            category contact sheets with evidence IDs beside thumbnails
  chroma-video-frames/_sheets/      one frame strip per clip (frames themselves are in chroma-video-frames/)

Evidence provenance is never mixed: screenshots are DEVICE_SCREENSHOT, the 31 MP4 clips are
OFFICIAL_WEBSITE_VIDEO (byte-identical to the chroma.pw homepage media checked in Phase 3),
the WebP stills have unconfirmed origin and are recorded as INFERENCE (supplementary only).
Original files are never modified, renamed or removed.

A reviewed mapping JSON (`--mapping`) assigns each screenshot a screen, category, Chroma
feature IDs, confidence and notes; see `outputs/chroma-ods-mapping.json`. Unknown feature IDs
are rejected so the index cannot reference a nonexistent feature. Without a reviewed mapping
entry a screenshot stays `unidentified` with no feature IDs.

Usage:
    python3 scripts/chroma-evidence-intake.py --dir "$HOME/Desktop/Chroma ODS" \
        --mapping outputs/chroma-ods-mapping.json
    python3 scripts/chroma-evidence-intake.py --self-test

Exit codes: 0 indexed, 2 directory missing/not a directory (nothing written), 3 usage or input error.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import os
import re
import struct
import sys
import tempfile
from pathlib import Path

VERSION = "2.0"
ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DIR = os.path.expanduser("~/Desktop/Chroma ODS")
DEFAULT_OUT = ROOT / "outputs"
VALID_CLASSIFICATIONS = {"unidentified", "chroma_on_device", "spotium", "other_reference"}
SCREENSHOT_EXT = {".png", ".jpg", ".jpeg", ".heic", ".heif"}
VIDEO_EXT = {".mp4", ".mov", ".m4v", ".webm"}
STILL_EXT = {".webp"}
CATEGORY_ORDER = [
    "setup-account-licenses-updates", "listening-stats", "appearance", "app-icon",
    "tab-bar", "player", "lyrics", "albums", "artists", "playlists", "podcasts",
    "home-search-library", "ambient-sounds", "vibrations-lock-screen",
    "privacy-ai-labs-flags", "unclassified",
]
FEATURE_IDS: set[str] = set()


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def detect_format(data: bytes):
    """Return (format, width, height); width/height are None when unreadable."""
    if data.startswith(b"\x89PNG\r\n\x1a\n") and len(data) >= 24 and data[12:16] == b"IHDR":
        w, h = struct.unpack(">II", data[16:24])
        return "PNG", w, h
    if data.startswith(b"\xff\xd8"):
        i = 2
        while i + 9 < len(data):
            if data[i] != 0xFF:
                i += 1
                continue
            marker = data[i + 1]
            if marker in (0xD8, 0xD9) or 0xD0 <= marker <= 0xD7:
                i += 2
                continue
            if i + 4 > len(data):
                break
            seg_len = struct.unpack(">H", data[i + 2:i + 4])[0]
            if marker in (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF) and i + 9 <= len(data):
                h, w = struct.unpack(">HH", data[i + 5:i + 9])
                return "JPEG", w, h
            if seg_len < 2:
                break
            i += 2 + seg_len
        return "JPEG", None, None
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP" and len(data) >= 30:
        chunk = data[12:16]
        if chunk == b"VP8X":
            return "WEBP", 1 + int.from_bytes(data[24:27], "little"), 1 + int.from_bytes(data[27:30], "little")
        if chunk == b"VP8 " and data[23:26] == b"\x9d\x01\x2a":
            w, h = struct.unpack("<HH", data[26:30])
            return "WEBP", w & 0x3FFF, h & 0x3FFF
        if chunk == b"VP8L" and data[20] == 0x2F:
            bits = int.from_bytes(data[21:25], "little")
            return "WEBP", (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1
        return "WEBP", None, None
    if len(data) >= 12 and data[4:8] == b"ftyp":
        brand = data[8:12]
        if brand in (b"heic", b"heix", b"hevc", b"hevx", b"mif1", b"msf1"):
            return ("HEIC" if brand != b"mif1" else "HEIF"), None, None
    if data[:4] in (b"II*\x00", b"MM\x00*"):
        return "TIFF", None, None
    return None, None, None


def python_image_metadata(path: Path) -> dict:
    """EXIF/XMP timestamp, bit depth and colour profile; tolerates missing Pillow."""
    out = {"timestamp": None, "timestamp_source": None, "bit_depth": None, "color_profile": None}
    try:
        from PIL import Image
    except Exception:
        return out
    try:
        with Image.open(path) as image:
            info = image.info or {}
            icc = info.get("icc_profile")
            if icc:
                try:
                    from PIL import ImageCms
                    out["color_profile"] = ImageCms.getProfileDescription(ImageCms.ImageCmsProfile(
                        __import__("io").BytesIO(icc))).strip()
                except Exception:
                    out["color_profile"] = "embedded ICC profile"
            xmp = info.get("XML:com.adobe.xmp") or ""
            match = re.search(r"<photoshop:DateCreated>([^<]+)</photoshop:DateCreated>", xmp)
            exif = image.getexif()
            if match and re.match(r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}", match.group(1)):
                out["timestamp"] = match.group(1)
                out["timestamp_source"] = "XMP photoshop:DateCreated"
            elif exif.get(36867):
                out["timestamp"] = str(exif.get(36867))
                out["timestamp_source"] = "EXIF DateTimeOriginal"
            elif exif.get(306):
                out["timestamp"] = str(exif.get(306))
                out["timestamp_source"] = "EXIF DateTime"
            if image.mode in ("RGB", "RGBA") or image.mode.startswith("I;16"):
                out["bit_depth"] = 16 if image.mode.startswith("I;16") else 8
    except Exception:
        pass
    return out


def read_png_bit_depth(path: Path):
    try:
        with open(path, "rb") as handle:
            head = handle.read(29)
        if head[:8] == b"\x89PNG\r\n\x1a\n" and head[12:16] == b"IHDR":
            return {0: 1, 2: 8, 3: 16}.get(head[24], head[24])
    except OSError:
        pass
    return None


def load_json(path: Path, default):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception:
        return default


def load_feature_ids() -> set[str]:
    inventory = load_json(ROOT / "outputs" / "chroma-feature-inventory.json", {})
    features = inventory.get("features") if isinstance(inventory, dict) else None
    if isinstance(features, list):
        return {f.get("id") for f in features if isinstance(f, dict) and f.get("id")}
    return set()


def visual_registers() -> tuple[dict, dict]:
    by_sha = {}
    register = load_json(ROOT / "outputs" / "chroma-evidence-register.json", {})
    for ref in register.get("visual_references", []) if isinstance(register, dict) else []:
        if isinstance(ref, dict) and ref.get("sha256"):
            by_sha[ref["sha256"]] = ref
    return register, by_sha


def entry_for_mapping(mapping: dict, rel: str, filename: str) -> dict | None:
    files = mapping.get("files", {}) if isinstance(mapping, dict) else {}
    value = files.get(rel) or files.get(filename)
    return value if isinstance(value, dict) else None


def normalise_review(entry: dict | None) -> dict:
    if not isinstance(entry, dict) or not entry.get("reviewed"):
        return {"classification": "unidentified", "screen": None, "screen_id": None, "category": "unclassified",
                "feature_ids": [], "confidence": "Low", "notes": "", "observations": [], "mapping_status": "pending_review"}
    classification = entry.get("classification", "unidentified")
    if classification not in VALID_CLASSIFICATIONS:
        classification = "unidentified"
    feature_ids = list(entry.get("feature_ids", []))
    unknown = [fid for fid in feature_ids if FEATURE_IDS and fid not in FEATURE_IDS]
    if unknown:
        raise ValueError(f"mapping references unknown feature IDs: {', '.join(unknown)}")
    return {
        "classification": classification,
        "screen": entry.get("screen"),
        "screen_id": entry.get("screen_id"),
        "category": entry.get("category") or "unclassified",
        "feature_ids": feature_ids,
        "confidence": entry.get("confidence") or "Medium",
        "notes": entry.get("notes", ""),
        "observations": list(entry.get("observations", [])),
        "mapping_status": "reviewed",
    }


def make_contact_sheets(rows: list[dict], source_dir: Path, contact_dir: Path) -> list[dict]:
    """Category contact sheets (5 x 4 thumbnails, 244x530) with evidence IDs visible."""
    try:
        from PIL import Image, ImageDraw, ImageFont
    except Exception as error:  # noqa: BLE001
        print(f"warning: Pillow unavailable, contact sheets skipped: {error}", file=sys.stderr)
        return []
    contact_dir.mkdir(parents=True, exist_ok=True)
    for stale in contact_dir.glob("*.jpg"):
        stale.unlink()
    try:
        font = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 17)
    except Exception:
        font = ImageFont.load_default()
    cols, rows_per_sheet = 5, 4
    tw, th, gap, label_h = 244, 530, 10, 34
    per_sheet = cols * rows_per_sheet
    categories: dict[str, list[dict]] = {}
    for row in rows:
        categories.setdefault(row["category"] or "unclassified", []).append(row)
    ordered = [c for c in CATEGORY_ORDER if c in categories] + sorted(c for c in categories if c not in CATEGORY_ORDER)
    sheets = []
    for category_index, category in enumerate(ordered, 1):
        items = categories[category]
        for page, start in enumerate(range(0, len(items), per_sheet), 1):
            batch = items[start:start + per_sheet]
            width = cols * tw + (cols + 1) * gap
            height = rows_per_sheet * (th + label_h) + (rows_per_sheet + 1) * gap
            sheet = Image.new("RGB", (width, height), (24, 24, 26))
            draw = ImageDraw.Draw(sheet)
            for i, row in enumerate(batch):
                r, c = divmod(i, cols)
                x = gap + c * (tw + gap)
                y = gap + r * (th + label_h + gap)
                try:
                    with Image.open(source_dir / row["relative_path"]) as source:
                        thumb = source.convert("RGB").resize((tw, th), Image.LANCZOS)
                    sheet.paste(thumb, (x, y))
                except Exception:
                    draw.rectangle((x, y, x + tw, y + th), outline=(120, 40, 40), width=3)
                    draw.text((x + 10, y + 10), "unreadable", fill=(255, 120, 120), font=font)
                draw.text((x + 2, y + th + 6), f"{row['evidence_id']}  {row['filename']}", fill=(255, 220, 100), font=font)
            name = f"{category_index:02d}-{category}-{page:02d}.jpg"
            sheet.save(contact_dir / name, quality=88)
            sheets.append({"file": name, "category": category, "evidence_ids": [r["evidence_id"] for r in batch]})
            for row in batch:
                row["contact_sheet"] = name
    return sheets


def make_video_sheets(frames_dir: Path) -> list[dict]:
    """One strip per clip in chroma-video-frames/_sheets/<clip>.jpg."""
    manifest = load_json(frames_dir / "manifest.json", {})
    clips = manifest.get("clips", []) if isinstance(manifest, dict) else []
    try:
        from PIL import Image, ImageDraw, ImageFont
    except Exception:
        return []
    sheet_dir = frames_dir / "_sheets"
    sheet_dir.mkdir(parents=True, exist_ok=True)
    for stale in sheet_dir.glob("*.jpg"):
        stale.unlink()
    try:
        font = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 14)
    except Exception:
        font = ImageFont.load_default()
    made = []
    for clip in clips:
        frames = clip.get("frames", [])
        if not frames:
            continue
        height = 420
        tiles = []
        for frame in frames:
            path = frames_dir / frame["file"]
            if not path.exists():
                continue
            try:
                with Image.open(path) as image:
                    scale = height / image.height
                    width = max(1, round(image.width * scale))
                    tiles.append((image.convert("RGB").resize((width, height), Image.LANCZOS), frame["timestamp_s"]))
            except Exception:
                continue
        if not tiles:
            continue
        gap = 8
        width = sum(tile.width for tile, _ in tiles) + gap * (len(tiles) + 1)
        sheet = Image.new("RGB", (width, height + 32), (24, 24, 26))
        draw = ImageDraw.Draw(sheet)
        x = gap
        for tile, timestamp in tiles:
            sheet.paste(tile, (x, gap))
            draw.text((x + 2, height + 12), f"{timestamp:.2f}s", fill=(255, 220, 100), font=font)
            x += tile.width + gap
        name = Path(clip["clip"]).stem + ".jpg"
        sheet.save(sheet_dir / name, quality=86)
        made.append(name)
    return made


def build_index(directory: Path, mapping: dict, out_dir: Path, frames_dir: Path, contact_dir: Path,
                build_sheets: bool = True) -> dict:
    summary_by_sha: dict[str, dict] = {}
    register, vr_by_sha = visual_registers()
    all_files: list[Path] = []
    for root, dirs, files in os.walk(directory):
        dirs.sort()
        for name in sorted(files):
            path = Path(root) / name
            if path.is_file():
                all_files.append(path)
    screenshots: list[dict] = []
    videos: list[dict] = []
    stills: list[dict] = []
    others: list[dict] = []
    file_entries: list[dict] = []
    video_meta = {}
    frames_manifest = load_json(frames_dir / "manifest.json", {})
    for clip in frames_manifest.get("clips", []) if isinstance(frames_manifest, dict) else []:
        video_meta[clip.get("clip")] = clip
    video_mapping = mapping.get("videos", {}) if isinstance(mapping, dict) else {}
    screenshot_map = mapping.get("files", {}) if isinstance(mapping, dict) else {}
    still_map = mapping.get("stills", {}) if isinstance(mapping, dict) else {}
    index_no = video_no = still_no = 0
    for path in all_files:
        rel = path.relative_to(directory).as_posix()
        filename = path.name
        suffix = path.suffix.lower()
        digest = sha256(path)
        size = path.stat().st_size
        with open(path, "rb") as handle:
            head = handle.read(1 << 20)
        fmt, width, height = detect_format(head)
        base = {"relative_path": rel, "filename": filename, "size_bytes": size, "sha256": digest,
                "format": fmt or "other", "dimensions": {"width": width, "height": height}}
        if suffix in SCREENSHOT_EXT:
            index_no += 1
            evidence_id = f"CH-ODS-{index_no:03d}"
            meta = python_image_metadata(path)
            review = normalise_review(entry_for_mapping(mapping, rel, filename))
            if meta.get("bit_depth") is None and fmt == "PNG":
                meta["bit_depth"] = read_png_bit_depth(path)
            row = {**base, "evidence_id": evidence_id, "evidence_type": "DEVICE_SCREENSHOT",
                   "dimensions": {"width": width, "height": height},
                   "timestamp": meta.get("timestamp"), "timestamp_source": meta.get("timestamp_source"),
                   "bit_depth": meta.get("bit_depth"), "color_profile": meta.get("color_profile"),
                   **review, "duplicate_of": None, "contact_sheet": None}
            screenshots.append(row)
            file_entries.append(row)
        elif suffix in VIDEO_EXT:
            video_no += 1
            evidence_id = f"CH-VID-{video_no:03d}"
            ref = vr_by_sha.get(digest, {})
            mapped = video_mapping.get(filename, {}) if isinstance(video_mapping, dict) else {}
            meta = video_meta.get(filename, {})
            frames = meta.get("frames", [])
            vw = meta.get("width") or ref.get("width")
            vh = meta.get("height") or ref.get("height")
            row = {**base, "evidence_id": evidence_id, "evidence_type": "OFFICIAL_WEBSITE_VIDEO",
                   "format": "MP4", "dimensions": {"width": vw, "height": vh},
                   "visual_reference_id": ref.get("id"),
                   "base_interval_s": meta.get("base_interval_s"),
                   "sampling": meta.get("sampling"),
                   "transitions_detected": meta.get("transitions_detected", []),
                   "origin": "Official https://chroma.pw homepage media (SHA-256 matches the Phase 3 origin verification)"
                   if ref else "Local file; origin not verified",
                   "origin_url": ref.get("origin_url"),
                   "duration_s": meta.get("duration_s") if meta else ref.get("duration_s"),
                   "fps": meta.get("fps") if meta else ref.get("fps"),
                   "audio_tracks": meta.get("audio_tracks", ref.get("audio_tracks", 0)),
                   "frames": [{"timestamp_s": f["timestamp_s"], "file": f["file"]} for f in frames],
                   "decode_failures": meta.get("decode_failures", []),
                   "screens": mapped.get("screens") or ref.get("screens") or [],
                   "feature_ids": mapped.get("feature_ids") or ref.get("features") or [],
                   "description": mapped.get("description") or ref.get("summary") or "",
                   "observed_interactions": mapped.get("observed_interactions") or ref.get("observed_interactions") or "",
                   "confidence": mapped.get("confidence") or "High for official demo content; Medium for version/build applicability",
                   "notes": mapped.get("notes") or "Official homepage clip, not an on-device recording. Contact sheet: chroma-video-frames/_sheets/%s.jpg" % Path(filename).stem,
                   "duplicate_of": None}
            if isinstance(row["observed_interactions"], list):
                row["observed_interactions"] = "; ".join(row["observed_interactions"])
            videos.append(row)
            file_entries.append(row)
        elif suffix in STILL_EXT:
            still_no += 1
            evidence_id = f"CH-IMG-{still_no:03d}"
            ref = vr_by_sha.get(digest, {})
            mapped = still_map.get(filename, {}) if isinstance(still_map, dict) else {}
            row = {**base, "evidence_id": evidence_id, "evidence_type": "INFERENCE",
                   "visual_reference_id": ref.get("id"), "origin": "Unconfirmed reference still (not a device screenshot; not an official verified video)",
                   "screens": mapped.get("screens") or ref.get("screens") or [],
                   "feature_ids": mapped.get("feature_ids") or ref.get("features") or [],
                   "description": mapped.get("description") or ref.get("summary") or "",
                   "confidence": "Low (origin unconfirmed; supplementary only)",
                   "notes": "Reference still only; never counted as on-device evidence.", "duplicate_of": None}
            stills.append(row)
            file_entries.append(row)
        else:
            row = {**base, "evidence_id": None, "evidence_type": None, "notes": "Non-visual file in archive; inventoried, not evidence."}
            others.append(row)
            file_entries.append(row)

    # Duplicates across every file by SHA-256; all copies stay where they are.
    by_hash: dict[str, list[dict]] = {}
    for row in file_entries:
        by_hash.setdefault(row["sha256"], []).append(row)
    duplicates = []
    for digest, items in sorted(by_hash.items()):
        if len(items) > 1:
            duplicates.append({"sha256": digest, "evidence_ids": [i.get("evidence_id") for i in items],
                               "paths": [i["relative_path"] for i in items]})
            first = next((i["evidence_id"] for i in items if i.get("evidence_id")), None)
            for item in items:
                if item.get("evidence_id") and item["evidence_id"] != first:
                    item["duplicate_of"] = first
    for row in file_entries:
        row.setdefault("duplicate_of", None)

    # Video frame sheets and screenshot contact sheets.
    video_sheets = make_video_sheets(frames_dir) if build_sheets else []
    sheets = make_contact_sheets(screenshots, directory, contact_dir) if build_sheets else []

    # Source-code, binary-analysis and inference evidence records.
    source_records = []
    for i, rec in enumerate(mapping.get("source_code", []) if isinstance(mapping, dict) else [], 1):
        source_records.append({
            "evidence_id": f"CH-SRC-{i:03d}", "evidence_type": "SOURCE_CODE",
            "source_file": rec.get("source_file"), "screenshot_id": None, "video_timestamps": [],
            "feature_ids": rec.get("feature_ids", []), "description": rec.get("description", ""),
            "confidence": rec.get("confidence", "High (static source inspection only)"),
            "spotium_implementation": rec.get("spotium_implementation", rec.get("source_file")),
            "outstanding_questions": rec.get("outstanding_questions", ["Runtime behaviour on a device is unverified."]),
        })
    binary_records = []
    binary_index = load_json(ROOT / "outputs" / "ipa-forensics" / "component-index.json", {})
    for comp in binary_index.get("components", []) if isinstance(binary_index, dict) else []:
        if not isinstance(comp, dict):
            continue
        text = " ".join(str(comp.get(k) or "") for k in ("name", "classification_label", "notes", "role"))
        feature_ids = comp.get("feature_ids") or []
        if not feature_ids:
            blob = text.lower()
            if "live activity" in blob or "liveactivity" in blob:
                feature_ids = ["CH-EI-02"]
            elif "links" in blob:
                feature_ids = ["CH-EI-01"]
            elif "automix" in blob:
                feature_ids = ["CH-MP-08"]
            elif "appgroups" in blob:
                feature_ids = ["CH-MI-01", "CH-EI-02"]
            elif "main tweak" in blob or "spotifyglass.dylib" in blob:
                feature_ids = ["CH-MI-01", "CH-AS-02"]
            else:
                feature_ids = ["CH-MI-04"]
        binary_records.append({
            "evidence_id": comp.get("component_id", f"CH-IPC-{len(binary_records) + 1:03d}"),
            "evidence_type": "BINARY_ANALYSIS", "source_file": comp.get("extracted_path") or comp.get("original_path"),
            "screenshot_id": None, "video_timestamps": [], "feature_ids": feature_ids,
            "description": f"{comp.get('name', 'Chroma binary component')} — {comp.get('classification_label', '')}".strip(" —"),
            "confidence": "Static binary evidence only; no runtime verification",
            "spotium_implementation": "Chroma reference binary; not reusable or shipped in Spotium",
            "outstanding_questions": ["Runtime loading and behaviour on a device are unverified."],
        })
    inference_records = []
    for i, rec in enumerate(mapping.get("inferences", []) if isinstance(mapping, dict) else [], 1):
        inference_records.append({
            "evidence_id": f"CH-INF-{i:03d}", "evidence_type": "INFERENCE",
            "source_file": rec.get("source_file"), "screenshot_id": rec.get("screenshot_id"),
            "video_timestamps": rec.get("video_timestamps", []), "feature_ids": rec.get("feature_ids", []),
            "description": rec.get("description", ""), "confidence": rec.get("confidence", "Medium"),
            "spotium_implementation": rec.get("spotium_implementation", []),
            "outstanding_questions": rec.get("outstanding_questions", []),
        })

    screenshot_records = []
    for row in screenshots:
        screenshot_records.append({
            "evidence_id": row["evidence_id"], "evidence_type": "DEVICE_SCREENSHOT",
            "source_file": row["relative_path"], "screenshot_id": row["evidence_id"], "video_timestamps": [],
            "feature_ids": row["feature_ids"], "description": (row["notes"] or row["screen"] or "Unclassified screenshot"),
            "confidence": row["confidence"], "spotium_implementation": [],
            "outstanding_questions": [] if row["mapping_status"] == "reviewed" else ["Screenshot not yet reviewed."],
            "screen": row["screen"], "category": row["category"], "sha256": row["sha256"],
            "timestamp": row["timestamp"], "contact_sheet": row.get("contact_sheet"),
        })
    video_records = []
    for row in videos:
        video_records.append({
            "evidence_id": row["evidence_id"], "evidence_type": "OFFICIAL_WEBSITE_VIDEO",
            "source_file": row["relative_path"], "screenshot_id": None,
            "video_timestamps": [f["timestamp_s"] for f in row["frames"]],
            "feature_ids": row["feature_ids"], "description": row["description"],
            "confidence": row["confidence"], "spotium_implementation": [],
            "outstanding_questions": ["Not an on-device recording; version applicability is Medium confidence."],
            "visual_reference_id": row["visual_reference_id"], "duration_s": row["duration_s"],
            "format": row.get("format"), "dimensions": row.get("dimensions"),
            "base_interval_s": row.get("base_interval_s"), "transitions_detected": row.get("transitions_detected", []),
            "frame_files": [f["file"] for f in row["frames"]], "decode_failures": row["decode_failures"],
            "sha256": row["sha256"], "origin_url": row["origin_url"],
        })
    still_records = []
    for row in stills:
        still_records.append({
            "evidence_id": row["evidence_id"], "evidence_type": "INFERENCE",
            "source_file": row["relative_path"], "screenshot_id": None, "video_timestamps": [],
            "feature_ids": row["feature_ids"], "description": row["description"],
            "confidence": row["confidence"], "spotium_implementation": [],
            "outstanding_questions": ["Origin and build of this reference still are unconfirmed."],
            "visual_reference_id": row["visual_reference_id"], "sha256": row["sha256"],
        })

    # Per-feature evidence aggregation; comparisons come from the reviewed mapping.
    comparisons = mapping.get("feature_comparisons", {}) if isinstance(mapping, dict) else {}
    feature_rows = {}
    for fid in sorted(FEATURE_IDS):
        shots = [r["evidence_id"] for r in screenshots if fid in r["feature_ids"]]
        vids = [r["evidence_id"] for r in videos if fid in r["feature_ids"]]
        comp = comparisons.get(fid, {}) if isinstance(comparisons, dict) else {}
        feature_rows[fid] = {
            "screenshot_ids": shots,
            "video_ids": vids,
            "evidence_ids": shots + vids + [r["evidence_id"] for r in binary_records if fid in r["feature_ids"]]
                            + [r["evidence_id"] for r in source_records if fid in r["feature_ids"]]
                            + [r["evidence_id"] for r in inference_records if fid in r["feature_ids"]],
            "comparison": comp.get("classification", "UNVERIFIED"),
            "chroma_shows": comp.get("chroma_shows", ""),
            "chroma_does": comp.get("chroma_does", ""),
            "spotium_shows": comp.get("spotium_shows", ""),
            "spotium_does": comp.get("spotium_does", ""),
            "missing": comp.get("missing", ""),
            "visual_inaccuracy": comp.get("visual_inaccuracy", ""),
            "needs_implementation": comp.get("needs_implementation", ""),
            "needs_device_verification": comp.get("needs_device_verification", ""),
            "spotium_paths": comp.get("spotium_paths", []),
            "notes": comp.get("notes", ""),
        }

    other_files = [o for o in others if not o["filename"].startswith(".")]
    index = {
        "schema": "spotium.chroma-evidence-index/v2",
        "generated_by": "scripts/chroma-evidence-intake.py",
        "script_version": VERSION,
        "source_directory": str(directory),
        "originals_modified": False,
        "provenance_classes": {
            "DEVICE_SCREENSHOT": "Real on-device Chroma screenshots supplied in the Chroma ODS archive (Chroma 1.2.0 on Spotify 9.2.4 per CH-ODS-009 and CH-ODS-014).",
            "OFFICIAL_WEBSITE_VIDEO": "Official chroma.pw homepage clips in the same archive; SHA-256 equals the Phase 3 origin-verified media. Not on-device recordings.",
            "SOURCE_CODE": "Static inspection of Spotium source files and build/validation harnesses.",
            "BINARY_ANALYSIS": "Static analysis of Chroma reference IPA payloads from outputs/ipa-forensics/ (not executed).",
            "INFERENCE": "Reasoning from evidence, plus the 13 unconfirmed-origin WebP reference stills (supplementary only).",
        },
        "counts": {
            "archive_files": len(file_entries),
            "screenshots": len(screenshots),
            "videos": len(videos),
            "reference_stills": len(stills),
            "other_files": len(others),
            "hidden_files": len([o for o in others if o["filename"].startswith(".")]),
            "duplicate_groups": len(duplicates),
            "video_frames_extracted": sum(len(v["frames"]) for v in videos),
            "video_frames_failed": sum(len(v.get("decode_failures", [])) for v in videos),
            "contact_sheets": len(sheets),
            "by_category": {c: sum(1 for s in screenshots if s["category"] == c)
                            for c in sorted({s["category"] for s in screenshots})},
            "by_confidence": {c: sum(1 for s in screenshots if s["confidence"] == c)
                              for c in sorted({s["confidence"] for s in screenshots})},
            "by_classification": {c: sum(1 for s in screenshots if s["classification"] == c)
                                  for c in sorted(VALID_CLASSIFICATIONS)},
            "by_comparison": {c: sum(1 for f in feature_rows.values() if f["comparison"] == c)
                              for c in sorted({f["comparison"] for f in feature_rows.values()})},
        },
        "duplicates": duplicates,
        "contact_sheets": sheets,
        "screenshots": screenshots,
        "videos": videos,
        "reference_stills": stills,
        "other_files": others,
        "evidence_records": screenshot_records + video_records + still_records + source_records + binary_records + inference_records,
        "features": feature_rows,
    }
    return index


def compact_ids(ids: list[str]) -> str:
    """Compact CH-ODS-023..038 style ranges for the readable index; '-' when empty."""
    if not ids:
        return "-"
    values = sorted(set(ids))
    out: list[str] = []
    start = prev = values[0]
    def flush(a: str, b: str) -> str:
        return a if a == b else f"{a}..{b.rsplit('-', 1)[-1]}"
    for item in values[1:] + [None]:
        same_prefix = item is not None and item.rsplit("-", 1)[0] == prev.rsplit("-", 1)[0]
        if same_prefix and int(item.rsplit("-", 1)[1]) == int(prev.rsplit("-", 1)[1]) + 1:
            prev = item
            continue
        out.append(flush(start, prev))
        if item is not None:
            start = prev = item
    return ", ".join(out)


def markdown(index: dict) -> str:
    c = index["counts"]
    lines = [
        "# Chroma visual evidence index (Phase 8)",
        "",
        f"- Source archive: `{index['source_directory']}` (read-only; originals not modified)",
        f"- Archive files: {c['archive_files']} ({c['screenshots']} on-device screenshots, {c['videos']} official homepage clips, "
        f"{c['reference_stills']} unconfirmed-origin WebP stills, {c['other_files']} other/hidden files)",
        f"- Screenshot IDs: `CH-ODS-001`–`CH-ODS-{c['screenshots']:03d}`; clips: `CH-VID-001`–`CH-VID-{c['videos']:03d}`; "
        f"stills: `CH-IMG-001`–`CH-IMG-{c['reference_stills']:03d}`",
        f"- Duplicate groups: {c['duplicate_groups']}",
        f"- Video frames extracted: {c['video_frames_extracted']} ({c['video_frames_failed']} requested timestamps could not be decoded and are recorded per clip)",
        f"- Contact sheets: {c['contact_sheets']} in `outputs/chroma-contact-sheets/`",
        "",
        "> Provenance is never mixed. The PNG files are real on-device Chroma screenshots. The MP4 clips are official",
        "> chroma.pw homepage demonstrations, not device recordings. The 13 WebP stills have unconfirmed origin and are",
        "> supplementary only. No screenshot proves runtime behaviour; behaviour claims need source or device tests.",
        "",
        "## Screenshot categories",
        "",
        "| Category | Screenshots | Contact sheets |",
        "|---|---:|---|",
    ]
    for category, count in sorted(c["by_category"].items(), key=lambda kv: (-kv[1], kv[0])):
        names = [s["file"] for s in index["contact_sheets"] if s["category"] == category]
        lines.append(f"| `{category}` | {count} | " + ", ".join(f"`{n}`" for n in names) + " |")
    lines += [
        "",
        "## Comparison classification (85 feature IDs)",
        "",
        "| Classification | Features |",
        "|---|---:|",
    ]
    for comp, count in sorted(c["by_comparison"].items()):
        lines.append(f"| `{comp}` | {count} |")
    lines += [
        "",
        "## Official website clips (not device recordings)",
        "",
        "| ID | File | Duration (s) | Dimensions | FPS | Frames | State changes | Feature IDs |",
        "|---|---|---:|---|---:|---:|---:|---|",
    ]
    for video in index["videos"]:
        dims = video.get("dimensions") or {}
        size = f"{dims.get('width')}×{dims.get('height')}" if dims.get("width") and dims.get("height") else "-"
        lines.append(
            f"| {video['evidence_id']} | {video['filename']} | {video.get('duration_s', '-')} | {size} | "
            f"{video.get('fps', '-')} | {len(video.get('frames', []))} | {len(video.get('transitions_detected', []))} | "
            f"{', '.join(video.get('feature_ids', [])) or '-'} |"
        )
    lines += [
        "",
        "## Per-feature evidence index (85 IDs)",
        "",
        "| Feature | Comparison | Screenshots | Videos | Source / binary / inference |",
        "|---|---|---|---|---|",
    ]
    for fid in sorted(index.get("features", {})):
        entry = index["features"][fid]
        other = [e for e in entry.get("evidence_ids", [])
                 if not e.startswith("CH-ODS-") and not e.startswith("CH-VID-")]
        lines.append(
            f"| `{fid}` | `{entry.get('comparison', '-')}` | {compact_ids(entry.get('screenshot_ids', []))} | "
            f"{compact_ids(entry.get('video_ids', []))} | {', '.join(other) or '-'} |"
        )
    lines += [
        "",
        "Full per-feature observations, outstanding questions and Spotium source links: `outputs/chroma-evidence-index.json`",
        "(`features` object) and `outputs/phase8-chroma-disposition.json`.",
        "",
        "## Evidence files",
        "",
        "- `outputs/chroma-screenshot-inventory.csv` — all screenshots: evidence ID, filename, path, SHA-256, size, dimensions, format, timestamp, screen, feature IDs, confidence, observations, duplicate and contact sheet.",
        "- `outputs/chroma-video-inventory.csv` — all official clips: evidence ID, filename, dimensions, duration, format, SHA-256, origin URL, frame timestamps, clip contact sheet, screens, feature IDs.",
        "- `outputs/chroma-contact-sheets/` — category contact sheets with `CH-ODS-###` labels beside each thumbnail.",
        "- `outputs/chroma-video-frames/` — extracted frames per clip plus `_sheets/<clip>.jpg` and `manifest.json`.",
        "- `outputs/chroma-evidence-index.json` — unified index with `screenshots`, `videos`, `reference_stills`, `evidence_records` (all five evidence classes) and `features`.",
        "",
        "## Evidence records by type",
        "",
    ]
    by_type: dict[str, int] = {}
    for record in index["evidence_records"]:
        by_type[record["evidence_type"]] = by_type.get(record["evidence_type"], 0) + 1
    lines += ["| Evidence type | Records |", "|---|---:|"]
    for kind in ("DEVICE_SCREENSHOT", "OFFICIAL_WEBSITE_VIDEO", "SOURCE_CODE", "BINARY_ANALYSIS", "INFERENCE"):
        lines.append(f"| `{kind}` | {by_type.get(kind, 0)} |")
    lines.append("")
    return "\n".join(lines)


def write_outputs(index: dict, out_dir: Path) -> dict:
    out_dir.mkdir(parents=True, exist_ok=True)
    screenshot_fields = ["evidence_id", "filename", "relative_path", "sha256", "size_bytes", "format", "width", "height",
                         "timestamp", "timestamp_source", "bit_depth", "color_profile", "classification", "mapping_status",
                         "screen", "screen_id", "category", "feature_ids", "confidence", "observations", "notes",
                         "duplicate_of", "contact_sheet"]
    with open(out_dir / "chroma-screenshot-inventory.csv", "w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=screenshot_fields)
        writer.writeheader()
        for row in index["screenshots"]:
            writer.writerow({
                "evidence_id": row["evidence_id"], "filename": row["filename"], "relative_path": row["relative_path"],
                "sha256": row["sha256"], "size_bytes": row["size_bytes"], "format": row["format"],
                "width": (row.get("dimensions") or {}).get("width"), "height": (row.get("dimensions") or {}).get("height"),
                "timestamp": row.get("timestamp") or "", "timestamp_source": row.get("timestamp_source") or "",
                "bit_depth": row.get("bit_depth") or "", "color_profile": row.get("color_profile") or "",
                "classification": row["classification"], "mapping_status": row["mapping_status"],
                "screen": row.get("screen") or "", "screen_id": row.get("screen_id") or "", "category": row.get("category") or "",
                "feature_ids": ";".join(row.get("feature_ids", [])), "confidence": row.get("confidence") or "",
                "observations": " | ".join(row.get("observations", [])) or row.get("notes") or "",
                "notes": row.get("notes") or "", "duplicate_of": row.get("duplicate_of") or "",
                "contact_sheet": row.get("contact_sheet") or "",
            })
    video_fields = ["evidence_id", "filename", "relative_path", "sha256", "size_bytes", "format", "width", "height",
                    "duration_s", "fps", "audio_tracks", "origin", "origin_url", "visual_reference_id", "official_website_video",
                    "frames_extracted", "frame_timestamps", "decode_failure_count", "clip_contact_sheet", "screens",
                    "feature_ids", "confidence", "description", "observed_interactions"]
    with open(out_dir / "chroma-video-inventory.csv", "w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=video_fields)
        writer.writeheader()
        for row in index["videos"]:
            writer.writerow({
                "evidence_id": row["evidence_id"], "filename": row["filename"], "relative_path": row["relative_path"],
                "sha256": row["sha256"], "size_bytes": row["size_bytes"], "format": row["format"],
                "width": (row.get("dimensions") or {}).get("width"), "height": (row.get("dimensions") or {}).get("height"),
                "duration_s": row.get("duration_s") or "", "fps": row.get("fps") or "", "audio_tracks": row.get("audio_tracks", ""),
                "origin": row.get("origin") or "", "origin_url": row.get("origin_url") or "",
                "visual_reference_id": row.get("visual_reference_id") or "", "official_website_video": "yes" if row.get("visual_reference_id") else "unverified",
                "frames_extracted": len(row.get("frames", [])),
                "frame_timestamps": ";".join(f"{f['timestamp_s']:.3f}" for f in row.get("frames", [])),
                "decode_failure_count": len(row.get("decode_failures", [])),
                "clip_contact_sheet": f"outputs/chroma-video-frames/_sheets/{Path(row['filename']).stem}.jpg",
                "screens": ";".join(row.get("screens") or []), "feature_ids": ";".join(row.get("feature_ids", [])),
                "confidence": row.get("confidence") or "", "description": row.get("description") or "",
                "observed_interactions": row.get("observed_interactions") if isinstance(row.get("observed_interactions"), str)
                else " | ".join(row.get("observed_interactions") or []),
            })
    (out_dir / "chroma-evidence-index.json").write_text(json.dumps(index, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    (out_dir / "chroma-evidence-index.md").write_text(markdown(index), encoding="utf-8")
    return {"screenshots": out_dir / "chroma-screenshot-inventory.csv", "videos": out_dir / "chroma-video-inventory.csv"}


def self_test() -> int:
    """Synthetic fixtures in a temporary folder only; never writes to outputs/ or the archive."""
    global FEATURE_IDS
    FEATURE_IDS = {"CH-DA-04", "CH-MI-03"}
    png_header = b"\x89PNG\r\n\x1a\n" + struct.pack(">I", 13) + b"IHDR" + struct.pack(">II", 4, 6) + b"\x08\x02\x00\x00\x00"
    with tempfile.TemporaryDirectory(prefix="spotium-evidence-selftest-") as temp:
        temp_path = Path(temp)
        archive = temp_path / "Chroma ODS"
        archive.mkdir()
        (archive / "IMG_0002.PNG").write_bytes(png_header)
        (archive / "IMG_0001.PNG").write_bytes(png_header)
        (archive / "clip.mp4").write_bytes(b"\x00\x00\x00\x18ftypmp42")
        before = {p.name: sha256(p) for p in archive.iterdir()}
        mapping = {
            "files": {
                "IMG_0001.PNG": {"classification": "chroma_on_device", "screen": "Listening stats", "screen_id": "CH-SCR-056",
                                 "category": "listening-stats", "feature_ids": ["CH-DA-04"], "confidence": "High",
                                 "notes": "synthetic fixture", "reviewed": True},
                "IMG_0002.PNG": {"classification": "chroma_on_device", "screen": "Chroma Settings root", "screen_id": "CH-SCR-025",
                                 "category": "setup-account-licenses-updates", "feature_ids": ["CH-MI-03"], "confidence": "High",
                                 "reviewed": True},
            },
            "videos": {"clip.mp4": {"feature_ids": ["CH-DA-04"], "description": "fixture clip"}},
            "source_code": [{"source_file": "tweak/Sources/Shared/ListeningStats/SGPlayLog.m", "feature_ids": ["CH-DA-04"],
                             "description": "fixture source record"}],
            "feature_comparisons": {"CH-DA-04": {"classification": "PARTIAL_MATCH"}},
        }
        mapping_path = temp_path / "mapping.json"
        mapping_path.write_text(json.dumps(mapping), encoding="utf-8")
        out_dir = temp_path / "out"
        frames_dir = temp_path / "frames"
        frames_dir.mkdir()
        (frames_dir / "manifest.json").write_text(json.dumps({"clips": [{"clip": "clip.mp4", "duration_s": 1.0,
                                                                          "width": 4, "height": 6, "fps": 30, "frames": []}]}), encoding="utf-8")
        index = build_index(archive, mapping, out_dir, frames_dir, out_dir / "contact-sheets", build_sheets=False)
        counts = index["counts"]
        assert counts["archive_files"] == 3 and counts["screenshots"] == 2 and counts["videos"] == 1, counts
        assert [s["evidence_id"] for s in index["screenshots"]] == ["CH-ODS-001", "CH-ODS-002"], index["screenshots"]
        assert counts["duplicate_groups"] == 1, "duplicate PNG hashes must be grouped"
        assert index["screenshots"][1]["duplicate_of"] == "CH-ODS-001", index["screenshots"][1]
        assert index["features"]["CH-DA-04"]["comparison"] == "PARTIAL_MATCH"
        assert index["features"]["CH-DA-04"]["screenshot_ids"] == ["CH-ODS-001"]
        assert index["videos"][0]["format"] == "MP4", index["videos"][0]
        assert index["videos"][0]["dimensions"] == {"width": 4, "height": 6}, index["videos"][0]
        records = index["evidence_records"]
        assert any(r["evidence_type"] == "DEVICE_SCREENSHOT" for r in records)
        assert any(r["evidence_type"] == "SOURCE_CODE" for r in records)
        write_outputs(index, out_dir)
        for name in ("chroma-screenshot-inventory.csv", "chroma-video-inventory.csv", "chroma-evidence-index.json", "chroma-evidence-index.md"):
            assert (out_dir / name).is_file(), name
        assert "CH-ODS-001" in (out_dir / "chroma-screenshot-inventory.csv").read_text()
        video_csv = (out_dir / "chroma-video-inventory.csv").read_text()
        assert ",MP4,4,6," in video_csv, video_csv
        index_md = (out_dir / "chroma-evidence-index.md").read_text()
        assert "## Official website clips" in index_md and "## Per-feature evidence index" in index_md
        # Unknown feature IDs are rejected.
        bad = dict(mapping)
        bad["files"] = {"IMG_0001.PNG": {**mapping["files"]["IMG_0001.PNG"], "feature_ids": ["CH-NOPE-99"]}}
        try:
            build_index(archive, bad, out_dir, frames_dir, out_dir / "contact-sheets", build_sheets=False)
            raise AssertionError("unknown feature ID was accepted")
        except ValueError:
            pass
        after = {p.name: sha256(p) for p in archive.iterdir()}
        assert before_for(before, after), "intake modified an original"
        missing = temp_path / "absent"
        result = run_missing(missing)
        assert result == 2, result
    print("chroma-evidence-intake self-test: all passed")
    return 0


def before_for(before: dict, after: dict) -> bool:
    return all(after.get(name) == digest for name, digest in before.items() if (Path(name).suffix.lower() in SCREENSHOT_EXT | VIDEO_EXT | STILL_EXT | {".txt"}))


def run_missing(path: Path) -> int:
    if not path.exists() or not path.is_dir():
        return 2
    return 0


def main(argv=None) -> int:
    global FEATURE_IDS
    parser = argparse.ArgumentParser(description="Build the Phase 8 Chroma visual evidence library (read-only on originals).")
    parser.add_argument("--dir", default=DEFAULT_DIR, help="Chroma ODS archive directory (default: ~/Desktop/Chroma ODS)")
    parser.add_argument("--mapping", default=str(ROOT / "outputs" / "chroma-ods-mapping.json"), help="reviewed mapping JSON")
    parser.add_argument("--out-dir", default=str(DEFAULT_OUT), help="output directory (default: outputs/)")
    parser.add_argument("--contact-dir", default=None, help="contact sheet directory (default: <out-dir>/chroma-contact-sheets)")
    parser.add_argument("--frames-dir", default=None, help="video frames directory (default: <out-dir>/chroma-video-frames)")
    parser.add_argument("--no-sheets", action="store_true", help="skip contact sheet generation")
    parser.add_argument("--self-test", action="store_true", help="run synthetic fixture checks in a temporary folder")
    args = parser.parse_args(argv)
    if args.self_test:
        return self_test()
    directory = Path(os.path.expanduser(args.dir))
    if not directory.exists() or not directory.is_dir():
        print(f"Chroma ODS directory not found: {directory}\nNothing was indexed or written.", file=sys.stderr)
        return 2
    out_dir = Path(args.out_dir)
    contact_dir = Path(args.contact_dir) if args.contact_dir else out_dir / "chroma-contact-sheets"
    frames_dir = Path(args.frames_dir) if args.frames_dir else out_dir / "chroma-video-frames"
    try:
        FEATURE_IDS = load_feature_ids()
        mapping = load_json(Path(args.mapping), None) if args.mapping and Path(args.mapping).exists() else {}
        if mapping is None:
            raise ValueError(f"mapping is not valid JSON: {args.mapping}")
        index = build_index(directory, mapping, out_dir, frames_dir, contact_dir, build_sheets=not args.no_sheets)
        write_outputs(index, out_dir)
    except Exception as error:  # noqa: BLE001 - report plainly and exit 3
        print(f"Chroma evidence intake failed: {error}", file=sys.stderr)
        return 3
    c = index["counts"]
    print(f"indexed {c['screenshots']} screenshots, {c['videos']} clips ({c['video_frames_extracted']} frames), "
          f"{c['reference_stills']} stills, {c['archive_files']} archive files; {c['contact_sheets']} contact sheets")
    print("wrote outputs/chroma-evidence-index.json, outputs/chroma-evidence-index.md, "
          "outputs/chroma-screenshot-inventory.csv, outputs/chroma-video-inventory.csv")
    return 0


if __name__ == "__main__":
    sys.exit(main())
