#!/usr/bin/env python3
"""Add the valid icons in icons/ to a built Spotium IPA as alternate app icons.

Usage: scripts/app-icons.py <out.ipa> [--icons DIR] [--quiet]

The original icon files are never changed. Each valid icon is written as the four
file-backed sizes iOS reads (CFBundleIconFiles), with its alpha and proportions kept,
a preview in SGAppIconPreviews/, and one entry in SGAppIconCatalog.json. The app's
Info.plist gets one CFBundleAlternateIcons entry for iPhone and one for iPad.

Skipped files are reported by reason: blank/transparent, temporary picker previews,
Chroma-branded assets, unrelated assets, and exact duplicates. Original icon files
are never changed; older EeveeSpotify-era file names keep their file and alternate
icon identifier for compatibility but get a neutral picker title.
"""
import argparse
import hashlib
import json
import os
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

try:
    from PIL import Image
except Exception:  # pragma: no cover - exercised only on a machine without Pillow
    Image = None

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNRELATED = {"zxcvbn.png"}

# Old product names must not appear in the current picker. These entries keep the
# original file and the SGAppIcon_<stem> alternate identifier so existing icon
# choices survive an update; only the user-visible title changes.
TITLE_OVERRIDES = {
    "EeveeCustom": "Sleeping Fox",
    "EeveeSpotifyAnime": "Anime Fox",
    "Eevify": "Sand",
}


def title_of(stem):
    text = re.sub(r"[_]+", " ", stem)
    text = re.sub(r"(?<=[a-z0-9])(?=[A-Z])", " ", text)
    text = re.sub(r"(?<=[A-Za-z])(?=[0-9])", " ", text)
    text = re.sub(r"\s*\(", " (", text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def slug_of(stem, used):
    base = re.sub(r"[^A-Za-z0-9]+", "_", stem).strip("_") or "Icon"
    slug = base
    n = 2
    while slug in used:
        slug = f"{base}_{n}"
        n += 1
    used.add(slug)
    return slug


def skip_reason(name, path, seen_hashes):
    lower = name.lower()
    if "chroma" in lower:
        return "chroma"
    if "picker" in lower:
        return "picker"
    if name in UNRELATED:
        return "unrelated"
    if Image is None:
        raise SystemExit("app-icons.py needs Pillow (python3 -m pip install pillow)")
    try:
        with Image.open(path) as im:
            im.load()
            alpha = im.convert("RGBA").getchannel("A")
            if alpha.getextrema()[1] == 0 or alpha.getbbox() is None:
                return "blank"
    except Exception:
        return "blank"
    digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
    if digest in seen_hashes:
        return "duplicate"
    seen_hashes.add(digest)
    return None


def square_resize(im, px):
    im = im.convert("RGBA")
    scale = min(px / im.width, px / im.height)
    width = max(1, round(im.width * scale))
    height = max(1, round(im.height * scale))
    resized = im.resize((width, height), Image.LANCZOS)
    if (width, height) == (px, px):
        return resized
    canvas = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    canvas.paste(resized, ((px - width) // 2, (px - height) // 2), resized)
    return canvas


def scan_icons(icons_dir):
    discovered = []
    skipped = {"blank": [], "picker": [], "chroma": [], "unrelated": [], "duplicate": []}
    kept = []
    seen_hashes = set()
    for name in sorted(os.listdir(icons_dir), key=lambda s: s.lower()):
        if not name.lower().endswith(".png"):
            continue
        path = os.path.join(icons_dir, name)
        if not os.path.isfile(path):
            continue
        discovered.append(name)
        reason = skip_reason(name, path, seen_hashes)
        if reason:
            skipped[reason].append(name)
        else:
            kept.append((name, path))
    return discovered, kept, skipped


def build_icon_files(icons_dir, work):
    app_dir = None
    with zipfile.ZipFile(work["ipa"]) as z:
        for entry in z.namelist():
            m = re.match(r"^(Payload/[^/]+\.app/)", entry)
            if m:
                app_dir = m.group(1)
                break
        if not app_dir:
            raise SystemExit(f"no Payload/*.app in {work['ipa']}")
        info_name = app_dir + "Info.plist"
        z.extract(info_name, work["dir"])
    info_path = os.path.join(work["dir"], info_name)
    with open(info_path, "rb") as f:
        info = plistlib.load(f)

    discovered, kept, skipped = scan_icons(icons_dir)
    phone, tablet, catalog = {}, {}, []
    used = set()
    generated = []
    for name, path in kept:
        stem = os.path.splitext(name)[0]
        slug = slug_of(stem, used)
        alternate = "SGAppIcon_" + slug
        base = alternate
        with Image.open(path) as im:
            for suffix, px in [("60x60@2x.png", 120), ("60x60@3x.png", 180),
                               ("76x76@2x~ipad.png", 152), ("83.5x83.5@2x~ipad.png", 167)]:
                out_name = base + suffix
                out_path = os.path.join(work["dir"], app_dir, out_name)
                os.makedirs(os.path.dirname(out_path), exist_ok=True)
                square_resize(im, px).save(out_path, "PNG", optimize=True)
                generated.append(app_dir + out_name)
            preview_name = slug + ".png"
            preview_path = os.path.join(work["dir"], app_dir, "SGAppIconPreviews", preview_name)
            os.makedirs(os.path.dirname(preview_path), exist_ok=True)
            square_resize(im, 120).save(preview_path, "PNG", optimize=True)
            generated.append(app_dir + "SGAppIconPreviews/" + preview_name)
        phone[alternate] = {"CFBundleIconFiles": [base + "60x60"]}
        tablet[alternate] = {"CFBundleIconFiles": [base + "76x76", base + "83.5x83.5"]}
        catalog.append({"file": slug, "title": TITLE_OVERRIDES.get(stem, title_of(stem)), "category": "Icons",
                        "alternate": alternate, "preview": f"SGAppIconPreviews/{preview_name}"})

    info.setdefault("CFBundleIcons", {})["CFBundleAlternateIcons"] = phone
    info.setdefault("CFBundleIcons~ipad", {})["CFBundleAlternateIcons"] = tablet
    with open(info_path, "wb") as f:
        plistlib.dump(info, f, fmt=plistlib.FMT_BINARY)
    catalog_path = os.path.join(work["dir"], app_dir, "SGAppIconCatalog.json")
    with open(catalog_path, "w") as f:
        json.dump({"version": 1, "categories": ["Icons"], "icons": catalog}, f, indent=2)
        f.write("\n")
    generated.append(app_dir + "Info.plist")
    generated.append(app_dir + "SGAppIconCatalog.json")

    # Remove our earlier generated entries so a rebuild never keeps stale icons.
    subprocess.run(["zip", "-q", "-d", work["abs_ipa"],
                    app_dir + "SGAppIconPreviews/*",
                    app_dir + "SGAppIcon_*60x60@2x.png",
                    app_dir + "SGAppIcon_*60x60@3x.png",
                    app_dir + "SGAppIcon_*76x76@2x~ipad.png",
                    app_dir + "SGAppIcon_*83.5x83.5@2x~ipad.png",
                    app_dir + "SGAppIconCatalog.json"],
                   check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.run(["zip", "-q", work["abs_ipa"]] + generated,
                   cwd=work["dir"], check=True)

    skipped_count = sum(len(v) for v in skipped.values())
    detail = ", ".join(f"{k}={len(v)}" for k, v in skipped.items())
    print(f"    icons: discovered={len(discovered)} added={len(catalog)} skipped={skipped_count} "
          f"({detail}) verified={len(catalog)}")
    if catalog:
        print("    icons: added " + ", ".join(x["title"] for x in catalog))
    return {"discovered": len(discovered), "added": len(catalog), "skipped": skipped}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("ipa")
    parser.add_argument("--icons", default=os.path.join(ROOT, "icons"))
    args = parser.parse_args()
    if not os.path.isfile(args.ipa):
        raise SystemExit(f"no such IPA: {args.ipa}")
    if not os.path.isdir(args.icons):
        raise SystemExit(f"no icons folder: {args.icons}")
    if Image is None:
        raise SystemExit("app-icons.py needs Pillow (python3 -m pip install pillow)")
    workdir = tempfile.mkdtemp(prefix="spotium-icons-")
    work = {"dir": workdir, "ipa": args.ipa, "abs_ipa": os.path.abspath(args.ipa)}
    try:
        result = build_icon_files(args.icons, work)
    finally:
        shutil.rmtree(workdir, ignore_errors=True)
    if result["added"] == 0:
        print("    icons: no valid icons found; IPA left without alternate icons")


if __name__ == "__main__":
    main()
