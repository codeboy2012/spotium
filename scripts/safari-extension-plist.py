#!/usr/bin/env python3
"""Write the Safari web extension's Info.plist from the host app's identity and version.

Usage: safari-extension-plist.py <host Info.plist> <output Info.plist> [bundle-id override]
"""
import plistlib
import sys
from pathlib import Path


def extension_plist(host, override=""):
    base = override or host.get("CFBundleIdentifier") or "com.spotify.client"
    short_version = str(host.get("CFBundleShortVersionString") or "1.0")
    version = str(host.get("CFBundleVersion") or short_version)
    return {
        "CFBundleDevelopmentRegion": "en",
        "CFBundleDisplayName": "Open in Spotify",
        "CFBundleExecutable": "SpotifyGlassLinks",
        "CFBundleIdentifier": base + ".links",
        "CFBundleInfoDictionaryVersion": "6.0",
        "CFBundleName": "SpotifyGlassLinks",
        "CFBundlePackageType": "XPC!",
        "CFBundleShortVersionString": short_version,
        "CFBundleVersion": version,
        "CFBundleSupportedPlatforms": ["iPhoneOS"],
        "MinimumOSVersion": "16.0",
        "UIDeviceFamily": [1, 2],
        "NSExtension": {
            "NSExtensionPointIdentifier": "com.apple.Safari.web-extension",
            "NSExtensionPrincipalClass": "SGLinksHandler",
        },
    }


def main():
    if len(sys.argv) < 3:
        raise SystemExit("usage: safari-extension-plist.py <host Info.plist> <output Info.plist> [bundle-id override]")
    with Path(sys.argv[1]).open("rb") as source:
        host = plistlib.load(source)
    override = sys.argv[3] if len(sys.argv) > 3 else ""
    with Path(sys.argv[2]).open("wb") as target:
        plistlib.dump(extension_plist(host, override), target)


if __name__ == "__main__":
    main()
