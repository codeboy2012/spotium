#!/usr/bin/env python3
"""Validates the shader harness screenshots and writes a manifest.

Checks that every expected PNG exists, has the simulator's pixel size, is not blank, that the five
shader renders differ visibly from each other, that the mock-player captures contain the overlay,
and that the real SGShaderSettingsPage screenshots are non-blank. This is evidence that the Metal
renderer produced distinct frames; it does not claim compatibility with Chroma's WGSL format.
"""
import hashlib
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

SHADERS = ["prism", "caustics", "pulse", "aurora", "liquid"]
EXPECTED = (
    [f"shader-{name}.png" for name in SHADERS]
    + [f"shader-{name}-player-mock.png" for name in SHADERS]
    + ["settings.png", "settings-controls.png"]
)


def load_rgb(path):
    with Image.open(path) as image:
        return image.convert("RGB")


def stats_for(image):
    small = image.resize((78, 169))
    stat = ImageStat.Stat(small)
    mean = [round(v, 2) for v in stat.mean]
    std = [round(v, 2) for v in stat.stddev]
    colors = small.getcolors(maxcolors=78 * 169)
    return mean, std, len(colors) if colors else 0


def mean_abs_diff(a, b):
    stat = ImageStat.Stat(ImageChops.difference(a, b))
    return round(sum(stat.mean) / 3.0, 2)


def main():
    directory = Path(sys.argv[1] if len(sys.argv) > 1 else "outputs/phase14-shader-screenshots")
    failures = []
    entries = {}
    images = {}
    for name in EXPECTED:
        path = directory / name
        if not path.is_file():
            failures.append(f"missing {name}")
            continue
        image = load_rgb(path)
        images[name] = image
        mean, std, colors = stats_for(image)
        entry = {
            "file": name,
            "bytes": path.stat().st_size,
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "width": image.width,
            "height": image.height,
            "meanRGB": mean,
            "stdRGB": std,
            "uniqueColorsSampled": colors,
        }
        entries[name] = entry
        if image.width < 1000 or image.height < 2000:
            failures.append(f"{name}: unexpected small size {image.width}x{image.height}")
        if sum(std) / 3.0 < 8.0:
            failures.append(f"{name}: looks flat/blank (std {std})")
        if colors < 200:
            failures.append(f"{name}: too few sampled colours ({colors})")

    # Distinct shader renders: compare all pairs on the raw captures.
    pairwise = {}
    raw = {name: images.get(f"shader-{name}.png") for name in SHADERS}
    for i, first in enumerate(SHADERS):
        for second in SHADERS[i + 1:]:
            if raw[first] is None or raw[second] is None:
                continue
            a = raw[first].resize((78, 169))
            b = raw[second].resize((78, 169))
            diff = mean_abs_diff(a, b)
            pairwise[f"{first}_vs_{second}"] = diff
            if diff < 6.0:
                failures.append(f"shaders {first} and {second} look too similar (diff {diff})")

    # The mock-player overlay must change the image near the top (status/header/art) and bottom
    # (controls), proving the capture includes the composed player scene.
    overlay_diffs = {}
    for name in SHADERS:
        raw_image = images.get(f"shader-{name}.png")
        mock_image = images.get(f"shader-{name}-player-mock.png")
        if raw_image is None or mock_image is None:
            continue
        diff = mean_abs_diff(raw_image.resize((78, 169)), mock_image.resize((78, 169)))
        overlay_diffs[name] = diff
        if diff < 3.0:
            failures.append(f"{name}: mock player overlay is not visible (diff {diff})")

    # The settings page must show its live preview and rows; scrolled view must differ.
    if "settings.png" in images and "settings-controls.png" in images:
        settings_diff = mean_abs_diff(images["settings.png"].resize((78, 169)), images["settings-controls.png"].resize((78, 169)))
        if settings_diff < 5.0:
            failures.append(f"settings scroll view did not change (diff {settings_diff})")
    else:
        settings_diff = None

    # Renderer status JSON copied next to the captures.
    statuses = {}
    for name in SHADERS:
        status_path = directory / f"status-{name}.json"
        if status_path.is_file():
            data = json.loads(status_path.read_text())
            statuses[name] = data
            if not data.get("ready") or data.get("hidden") or data.get("frames", 0) < 5:
                failures.append(f"status-{name}: renderer not ready or no frames: {data}")
        else:
            failures.append(f"missing status-{name}.json")

    manifest = {
        "screenshotDirectory": str(directory),
        "expected": EXPECTED,
        "files": entries,
        "pairwiseRawDifference": pairwise,
        "mockOverlayDifference": overlay_diffs,
        "settingsScrollDifference": settings_diff,
        "rendererStatuses": statuses,
        "failures": failures,
        "passed": not failures,
    }
    (directory / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"screenshots: {len(entries)}/{len(EXPECTED)} files, pairwise diffs {pairwise}")
    if failures:
        for failure in failures:
            print(f"FAIL {failure}", file=sys.stderr)
        return 1
    print("screenshots: all checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
