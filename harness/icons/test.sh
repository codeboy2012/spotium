#!/bin/sh
# Tests scripts/app-icons.py against a fake IPA: the real icons/ library (counts, plist, sizes,
# alpha, previews, idempotency) and a synthetic folder for every skip rule.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

make_ipa() {
    dir="$1"; ipa="$2"
    mkdir -p "$dir/Payload/Spotify.app"
    cat > "$dir/Payload/Spotify.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.spotify.client</string>
<key>CFBundleShortVersionString</key><string>9.2.4</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleIcons</key><dict><key>CFBundlePrimaryIcon</key><dict><key>CFBundleIconFiles</key><array><string>AppIcon60x60</string></array></dict></dict>
</dict></plist>
PLIST
    (cd "$dir" && zip -q -r "$ipa" Payload)
}

BEFORE=$(cd "$REPO" && find icons -name '*.png' -exec shasum -a 256 {} \; | LC_ALL=C sort | shasum -a 256)
mkdir -p "$WORK/real"
make_ipa "$WORK/real/payload" "$WORK/real/app.ipa"
python3 "$REPO/scripts/app-icons.py" "$WORK/real/app.ipa" --icons "$REPO/icons" | tee "$WORK/real.log"
python3 "$REPO/scripts/app-icons.py" "$WORK/real/app.ipa" --icons "$REPO/icons" > "$WORK/real2.log"

mkdir -p "$WORK/syn/icons"
python3 - "$REPO" "$WORK/syn/icons" <<'PY'
import sys, shutil, os
from PIL import Image
repo, out = sys.argv[1], sys.argv[2]
shutil.copy(os.path.join(repo, "icons", "Arcs.png"), os.path.join(out, "Valid.png"))
shutil.copy(os.path.join(repo, "icons", "Arcs.png"), os.path.join(out, "Copy.png"))
shutil.copy(os.path.join(repo, "icons", "Chroma Glass.png"), os.path.join(out, "Chroma Thing.png"))
shutil.copy(os.path.join(repo, "icons", "EeveeCustom.png"), os.path.join(out, "EeveeCustom.png"))
shutil.copy(os.path.join(repo, "icons", "Sunset.png"), os.path.join(out, "Night (picker).png"))
shutil.copy(os.path.join(repo, "icons", "Arcs.png"), os.path.join(out, "zxcvbn.png"))
Image.new("RGBA", (256, 256), (0, 0, 0, 0)).save(os.path.join(out, "Blank.png"))
PY
mkdir -p "$WORK/syn/payload"
make_ipa "$WORK/syn/payload" "$WORK/syn/app.ipa"
python3 "$REPO/scripts/app-icons.py" "$WORK/syn/app.ipa" --icons "$WORK/syn/icons" | tee "$WORK/syn.log"

BEFORE2=$(cd "$REPO" && find icons -name '*.png' -exec shasum -a 256 {} \; | LC_ALL=C sort | shasum -a 256)
[ "$BEFORE" = "$BEFORE2" ] || { echo "icons/ originals changed" >&2; exit 1; }

python3 - "$WORK" <<'PY'
import io, json, os, plistlib, re, sys, zipfile
from PIL import Image
work = sys.argv[1]
log = open(os.path.join(work, "real.log")).read()
m = re.search(r"discovered=(\d+) added=(\d+) skipped=(\d+) \(blank=(\d+), picker=(\d+), chroma=(\d+), unrelated=(\d+), duplicate=(\d+)\) verified=(\d+)", log)
assert m, log
assert tuple(int(x) for x in m.groups()) == (82, 73, 9, 4, 0, 5, 0, 0, 73), m.groups()

with zipfile.ZipFile(os.path.join(work, "real/app.ipa")) as z:
    names = z.namelist()
    info = plistlib.loads(z.read("Payload/Spotify.app/Info.plist"))
    catalog = json.loads(z.read("Payload/Spotify.app/SGAppIconCatalog.json"))
    phone = info["CFBundleIcons"]["CFBundleAlternateIcons"]
    tablet = info["CFBundleIcons~ipad"]["CFBundleAlternateIcons"]
    assert info["CFBundleIcons"]["CFBundlePrimaryIcon"]["CFBundleIconFiles"] == ["AppIcon60x60"]
    assert len(phone) == 73 and len(tablet) == 73, (len(phone), len(tablet))
    assert catalog["categories"] == ["Icons"] and len(catalog["icons"]) == 73, len(catalog["icons"])
    assert len([n for n in names if n.startswith("Payload/Spotify.app/SGAppIconPreviews/") and n.endswith(".png")]) == 73
    assert len([n for n in names if n.startswith("Payload/Spotify.app/SGAppIconCatalog.json")]) == 1
    titles = {entry["title"] for entry in catalog["icons"]}
    assert {"Sleeping Fox", "Anime Fox", "Sand"} <= titles, titles
    by_alternate = {entry["alternate"]: entry for entry in catalog["icons"]}
    for stem, title in (("EeveeCustom", "Sleeping Fox"), ("EeveeSpotifyAnime", "Anime Fox"), ("Eevify", "Sand")):
        assert by_alternate["SGAppIcon_" + stem]["title"] == title
    for entry in catalog["icons"]:
        assert entry["alternate"] in phone and entry["alternate"] in tablet
        for legacy in ("chroma", "picker", "eevee", "eevify"):
            assert legacy not in entry["title"].lower(), (entry["title"], legacy)
        assert "zxc" not in entry["file"].lower()
        base = entry["alternate"]
        sizes = {"60x60@2x.png": 120, "60x60@3x.png": 180, "76x76@2x~ipad.png": 152, "83.5x83.5@2x~ipad.png": 167}
        for suffix, px in sizes.items():
            data = z.read(f"Payload/Spotify.app/{base}{suffix}")
            im = Image.open(io.BytesIO(data))
            assert im.mode == "RGBA" and im.size == (px, px), (base, suffix, im.mode, im.size)
            assert im.getchannel("A").getextrema()[1] > 0, (base, suffix)
        preview = Image.open(io.BytesIO(z.read("Payload/Spotify.app/" + entry["preview"])))
        assert preview.mode == "RGBA" and preview.size == (120, 120) and preview.getchannel("A").getextrema()[1] > 0

log2 = open(os.path.join(work, "syn.log")).read()
m2 = re.search(r"discovered=(\d+) added=(\d+) skipped=(\d+) \(blank=(\d+), picker=(\d+), chroma=(\d+), unrelated=(\d+), duplicate=(\d+)\) verified=(\d+)", log2)
assert m2, log2
assert tuple(int(x) for x in m2.groups()) == (7, 2, 5, 1, 1, 1, 1, 1, 2), m2.groups()
with zipfile.ZipFile(os.path.join(work, "syn/app.ipa")) as z:
    info = plistlib.loads(z.read("Payload/Spotify.app/Info.plist"))
    alternates = info["CFBundleIcons"]["CFBundleAlternateIcons"]
    assert len(alternates) == 2, alternates
    assert "SGAppIcon_EeveeCustom" in alternates
    catalog = json.loads(z.read("Payload/Spotify.app/SGAppIconCatalog.json"))
    assert {e["alternate"]: e["title"] for e in catalog["icons"]}["SGAppIcon_EeveeCustom"] == "Sleeping Fox"
print("Icon script tests: 0 failures")
PY
