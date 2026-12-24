#!/bin/sh
# Validates the supplied Spotium icon/banner assets, generated app icon set, embedded banner art,
# repository icon URLs and source JSON.
set -e
REPO=$(cd "$(dirname "$0")/../.." && pwd)
cd "$REPO"
python3 - <<'PY'
import base64, hashlib, json, os, re
from PIL import Image, ImageChops

def rgba(path):
    im = Image.open(path)
    assert im.mode == "RGBA", (path, im.mode)
    return im

app = rgba("assets/branding/spotium-icon-1024.png")
assert app.size == (1024, 1024)
alpha = app.getchannel("A").getextrema()
assert alpha[0] == 0 and alpha[1] == 255, alpha

banner = rgba("assets/branding/spotium-banner-icon.png")
assert banner.size == (1200, 1200)
assert banner.getchannel("A").getextrema() == (0, 255)

assert open("docs/icon.png", "rb").read() == open("assets/branding/spotium-icon-1024.png", "rb").read(), "docs/icon.png differs"

contents = json.load(open("assets/branding/AppIcon.appiconset/Contents.json"))
assert len(contents["images"]) == 18, len(contents["images"])
for item in contents["images"]:
    size = float(item["size"].split("x")[0]) * int(item["scale"].rstrip("x"))
    px = int(round(size))
    path = os.path.join("assets/branding/AppIcon.appiconset", item["filename"])
    im = rgba(path)
    assert im.size == (px, px), (path, im.size, px)
    assert im.getchannel("A").getextrema() == (0, 255), (path, im.getchannel("A").getextrema())
    if px == 1024:
        assert ImageChops.difference(im, app).getbbox() is None, "1024 icon pixels differ from source"

src = open("tweak/Sources/App/Banner/SGBannerArt.m").read()
chunks = re.findall(r'@"([A-Za-z0-9+/=]+)"', src)
embedded = Image.open(__import__("io").BytesIO(base64.b64decode("".join(chunks))))
assert embedded.mode == "RGBA" and embedded.size == (120, 120)
assert embedded.getchannel("A").getextrema() == (0, 255)
expected = banner.resize((120, 120), Image.LANCZOS)
assert ImageChops.difference(embedded, expected).getbbox() is None, "embedded banner art differs from supplied source"

want = "https://raw.githubusercontent.com/codeboy2012/PwEevee/main/docs/icon.png"
for path in ("source-stable.json", "source-beta.json"):
    data = json.load(open(path))
    assert data["iconURL"] == want, (path, data["iconURL"])
    assert data["apps"][0]["iconURL"] == want, (path, data["apps"][0]["iconURL"])

assert "DEV_ICON ?= assets/branding/spotium-icon-1024.png" in open("Makefile").read()
pipeline = open("scripts/pipeline.sh").read()
assert 'ICON="$ROOT/assets/branding/spotium-icon-1024.png"' in pipeline
assert "--no-icon)" in pipeline and "scripts/app-icons.py" in pipeline
page = open("tweak/Sources/Shared/LyricsSources/LocalLyricsPage.m").read()
assert "spoti.pw" not in page and "SpotifyGlass" not in page and "PwEevee" not in page
PY
python3 scripts/branding-audit.py --self-test
python3 scripts/branding-audit.py --quiet
printf '%s\n' "Branding tests: 0 failures"
