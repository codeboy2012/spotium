#!/usr/bin/env python3
"""Chroma ODS screenshot intake (Phase 7).

Inventories screenshots in a user-supplied directory (the expected folder is `~/Desktop/Chroma ODS/`),
records original names, formats, dimensions, sizes and SHA-256 hashes, groups duplicates without
deleting anything, and writes a JSON and Markdown evidence index. The originals are only read.

The screenshots are evidence only when the user delivers them. This script never invents, moves or
modifies files, and never marks an unclassified image as a verified Chroma screenshot. By default
every image is "unidentified" in classification terms until a person reviews it; filename hints are
recorded as hints only. An optional --mapping JSON file can assign screen/feature IDs by relative path:

    {
      "files": {
        "IMG_0001.PNG": {"classification": "chroma_on_device", "screen_id": "CH-SCR-...",
                         "feature_ids": ["CH-DA-07"], "reviewed": true, "notes": "..."}
      }
    }

Without a mapping entry, screen_id is null, feature_ids are [], classification is
"unidentified" (or a filename hint recorded separately), and mapping_status is "pending_review".

Usage:
    python3 scripts/chroma-ods-intake.py --dir "~/Desktop/Chroma ODS" \
        --out-json outputs/chroma-ods-evidence-index.json \
        --out-md outputs/chroma-ods-evidence-index.md
    python3 scripts/chroma-ods-intake.py --self-test

Exit codes: 0 indexed, 2 directory missing/not a directory (nothing written), 3 usage or read error.
"""
import argparse
import hashlib
import json
import os
import struct
import sys
import tempfile
from pathlib import Path

VERSION = "1.0"
IMAGE_FORMATS = {"PNG", "JPEG", "GIF", "WEBP", "HEIC", "HEIF", "BMP", "TIFF"}
VALID_CLASSIFICATIONS = {"unidentified", "chroma_on_device", "spotium", "other_reference"}


def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def detect_format(data):
    """Return (format, width, height); width/height are None when they cannot be read without new deps."""
    if data.startswith(b"\x89PNG\r\n\x1a\n") and len(data) >= 24 and data[12:16] == b"IHDR":
        w, h = struct.unpack(">II", data[16:24])
        return "PNG", w, h
    if data.startswith(b"\xff\xd8"):
        # Walk JPEG segments for a start-of-frame marker.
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
    if data[:6] in (b"GIF87a", b"GIF89a") and len(data) >= 10:
        w, h = struct.unpack("<HH", data[6:10])
        return "GIF", w, h
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP" and len(data) >= 30:
        chunk = data[12:16]
        if chunk == b"VP8X":
            w = 1 + int.from_bytes(data[24:27], "little")
            h = 1 + int.from_bytes(data[27:30], "little")
            return "WEBP", w, h
        if chunk == b"VP8 " and data[23:26] == b"\x9d\x01\x2a":
            w, h = struct.unpack("<HH", data[26:30])
            return "WEBP", w & 0x3FFF, h & 0x3FFF
        if chunk == b"VP8L" and data[20] == 0x2F:
            bits = int.from_bytes(data[21:25], "little")
            return "WEBP", (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1
        return "WEBP", None, None
    if data[:2] == b"BM" and len(data) >= 26:
        w, h = struct.unpack("<ii", data[18:26])
        return "BMP", abs(w), abs(h)
    if data[:4] in (b"II*\x00", b"MM\x00*"):
        return "TIFF", None, None
    if len(data) >= 12 and data[4:8] == b"ftyp":
        brand = data[8:12]
        if brand in (b"heic", b"heix", b"hevc", b"hevx", b"mif1", b"msf1"):
            return "HEIC" if brand != b"mif1" else "HEIF", None, None
    return None, None, None


def classify_by_name(name):
    """A hint only; the classification stays unidentified until a person reviews the image."""
    lower = name.lower()
    if "chroma" in lower or "ods" in lower:
        return "filename_suggests_chroma"
    if "spotium" in lower:
        return "filename_suggests_spotium"
    return "none"


def load_mapping(path):
    if not path:
        return {}
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    if not isinstance(data, dict) or not isinstance(data.get("files", {}), dict):
        raise ValueError("mapping must be a JSON object with a 'files' object")
    return data.get("files", {})


def build_index(directory, mapping=None):
    directory = Path(directory).expanduser()
    mapping = mapping or {}
    entries = []
    all_files = []
    for root, dirs, files in os.walk(directory):
        dirs.sort()
        for name in sorted(files):
            path = Path(root) / name
            if not path.is_file():
                continue
            rel = path.relative_to(directory).as_posix()
            with open(path, "rb") as f:
                head = f.read(1 << 20)
            fmt, width, height = detect_format(head)
            entry = {
                "path": rel,
                "filename": name,
                "size_bytes": path.stat().st_size,
                "sha256": sha256(path),
                "format": fmt or "other",
                "dimensions": {"width": width, "height": height} if fmt in IMAGE_FORMATS else None,
                "is_image": fmt in IMAGE_FORMATS,
                "filename_hint": classify_by_name(name),
            }
            review = mapping.get(rel) or mapping.get(name)
            if isinstance(review, dict):
                classification = review.get("classification", "unidentified") if review.get("reviewed") else "unidentified"
                if classification not in VALID_CLASSIFICATIONS:
                    classification = "unidentified"
                entry.update({
                    "classification": classification,
                    "screen_id": review.get("screen_id") if review.get("reviewed") else None,
                    "feature_ids": list(review.get("feature_ids", [])) if review.get("reviewed") else [],
                    "mapping_status": "reviewed" if review.get("reviewed") else "pending_review",
                    "notes": review.get("notes", ""),
                })
            else:
                entry.update({
                    "classification": "unidentified",
                    "screen_id": None,
                    "feature_ids": [],
                    "mapping_status": "pending_review",
                    "notes": "",
                })
            entries.append(entry)
            all_files.append((rel, path))

    # Duplicates by content hash; every file stays where it is.
    by_hash = {}
    for entry in entries:
        by_hash.setdefault(entry["sha256"], []).append(entry["path"])
    duplicates = []
    for digest, paths in sorted(by_hash.items()):
        if len(paths) > 1:
            duplicates.append({"sha256": digest, "paths": paths, "kept": paths})
            for entry in entries:
                if entry["sha256"] == digest:
                    entry["duplicate_of"] = next(p for p in paths if p != entry["path"])
    for entry in entries:
        entry.setdefault("duplicate_of", None)

    images = [e for e in entries if e["is_image"]]
    return {
        "schema": "spotium.chroma-ods-evidence-index/v1",
        "generated_by": "scripts/chroma-ods-intake.py",
        "script_version": VERSION,
        "source_directory": str(directory),
        "originals_modified": False,
        "status": "indexed_for_review",
        "note": "Screenshots are evidence only after a person reviews and maps them. Unreviewed images are "
                "classified unidentified and not treated as Chroma screenshots; filename hints are not evidence.",
        "counts": {
            "files": len(entries),
            "images": len(images),
            "other_files": len(entries) - len(images),
            "duplicate_groups": len(duplicates),
            "by_classification": {k: sum(1 for e in entries if e["classification"] == k)
                                  for k in sorted(VALID_CLASSIFICATIONS)},
            "by_format": {fmt: sum(1 for e in entries if e["format"] == fmt)
                          for fmt in sorted({e["format"] for e in entries})},
        },
        "duplicates": duplicates,
        "files": entries,
    }


def render_markdown(index):
    lines = [
        "# Chroma ODS Screenshot Evidence Index",
        "",
        f"- Source directory: `{index['source_directory']}`",
        f"- Files: {index['counts']['files']} ({index['counts']['images']} images, {index['counts']['other_files']} other)",
        f"- Duplicate groups: {index['counts']['duplicate_groups']}",
        f"- Originals modified: no",
        f"- Status: {index['status']}",
        "",
        "> " + index["note"],
        "",
        "## Files",
        "",
        "| Path | Format | Dimensions | Bytes | SHA-256 | Classification | Screen | Features | Mapping | Duplicate of |",
        "|---|---|---|---|---|---|---|---|---|---|",
    ]
    for e in index["files"]:
        dims = f"{e['dimensions']['width']}×{e['dimensions']['height']}" if e.get("dimensions") and e["dimensions"].get("width") else "—"
        lines.append(
            f"| `{e['path']}` | {e['format']} | {dims} | {e['size_bytes']} | `{e['sha256']}` | "
            f"{e['classification']} | {e['screen_id'] or '—'} | {', '.join(e['feature_ids']) or '—'} | "
            f"{e['mapping_status']} | {('`' + e['duplicate_of'] + '`') if e.get('duplicate_of') else '—'} |")
    if index["duplicates"]:
        lines += ["", "## Duplicate groups (all files kept)", ""]
        for group in index["duplicates"]:
            lines.append(f"- `{group['sha256']}`: " + ", ".join(f"`{p}`" for p in group["paths"]))
    lines.append("")
    return "\n".join(lines)


def self_test():
    """Synthetic fixtures in a temp directory; never written to outputs/ or treated as evidence."""
    import subprocess
    png = b"\x89PNG\r\n\x1a\n" + struct.pack(">I", 13) + b"IHDR" + struct.pack(">II", 3, 2) + b"\x08\x06\x00\x00\x00" + b"\x00" * 4
    jpg = b"\xff\xd8\xff\xc0" + struct.pack(">H", 11) + b"\x08" + struct.pack(">HH", 4, 5) + b"\x03" + b"\x00" * 20 + b"\xff\xd9"
    with tempfile.TemporaryDirectory(prefix="spotium-ods-selftest-") as temp:
        root = Path(temp) / "ODS fixture"
        (root / "nested").mkdir(parents=True)
        (root / "IMG_0001.PNG").write_bytes(png)
        (root / "copy_of_IMG_0001.PNG").write_bytes(png)
        (root / "nested" / "photo.JPG").write_bytes(jpg)
        (root / "notes.txt").write_text("not an image", encoding="utf-8")
        before = {p.relative_to(root).as_posix(): sha256(p) for p in root.rglob("*") if p.is_file()}
        out_json = Path(temp) / "index.json"
        out_md = Path(temp) / "index.md"
        result = subprocess.run([sys.executable, str(Path(__file__).resolve()), "--dir", str(root),
                                 "--out-json", str(out_json), "--out-md", str(out_md)],
                                text=True, capture_output=True)
        assert result.returncode == 0, result.stderr
        index = json.loads(out_json.read_text())
        assert index["counts"]["files"] == 4, index["counts"]
        assert index["counts"]["images"] == 3, index["counts"]
        assert index["counts"]["duplicate_groups"] == 1, index["counts"]
        by_name = {e["filename"]: e for e in index["files"]}
        assert by_name["IMG_0001.PNG"]["dimensions"] == {"width": 3, "height": 2}, by_name["IMG_0001.PNG"]
        assert by_name["photo.JPG"]["dimensions"] == {"width": 5, "height": 4}, by_name["photo.JPG"]
        assert by_name["IMG_0001.PNG"]["classification"] == "unidentified"
        assert by_name["copy_of_IMG_0001.PNG"]["duplicate_of"] == "IMG_0001.PNG"
        assert by_name["notes.txt"]["is_image"] is False
        assert out_md.read_text().startswith("# Chroma ODS Screenshot Evidence Index")
        after = {p.relative_to(root).as_posix(): sha256(p) for p in root.rglob("*") if p.is_file()}
        assert before == after, "intake modified an original"
        # A missing directory exits 2 and writes nothing.
        missing_json = Path(temp) / "missing.json"
        result = subprocess.run([sys.executable, str(Path(__file__).resolve()), "--dir", str(root / "absent"),
                                 "--out-json", str(missing_json)], text=True, capture_output=True)
        assert result.returncode == 2, (result.returncode, result.stderr)
        assert not missing_json.exists()
    print("chroma-ods-intake self-test: all passed")
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description="Inventory Chroma ODS screenshots without modifying them.")
    parser.add_argument("--dir", help="screenshot directory (default: ~/Desktop/Chroma ODS)")
    parser.add_argument("--out-json", default="outputs/chroma-ods-evidence-index.json")
    parser.add_argument("--out-md", default="outputs/chroma-ods-evidence-index.md")
    parser.add_argument("--mapping", help="optional JSON mapping reviewed files to classifications/screens/features")
    parser.add_argument("--self-test", action="store_true", help="run synthetic fixture checks in a temp folder")
    args = parser.parse_args(argv)
    if args.self_test:
        return self_test()
    directory = Path(args.dir or os.path.expanduser("~/Desktop/Chroma ODS")).expanduser()
    if not directory.exists() or not directory.is_dir():
        print(f"Chroma ODS directory not found: {directory}\n"
              "No screenshots were received or indexed. Nothing was written.", file=sys.stderr)
        return 2
    try:
        mapping = load_mapping(args.mapping)
        index = build_index(directory, mapping)
    except Exception as error:  # noqa: BLE001 - report the read/mapping failure plainly
        print(f"Chroma ODS intake failed: {error}", file=sys.stderr)
        return 3
    out_json = Path(args.out_json)
    out_md = Path(args.out_md)
    out_json.parent.mkdir(parents=True, exist_ok=True)
    out_md.parent.mkdir(parents=True, exist_ok=True)
    out_json.write_text(json.dumps(index, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    out_md.write_text(render_markdown(index), encoding="utf-8")
    print(f"indexed {index['counts']['files']} files ({index['counts']['images']} images, "
          f"{index['counts']['duplicate_groups']} duplicate groups): {out_json}, {out_md}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
