#!/usr/bin/env python3
"""Check that an IPA contains this project's Safari web extension with matching host identity,
version, registration and resources.

Usage: check-safari-ipa.py <ipa>
"""
import json
import plistlib
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RESOURCES = ROOT / "extension" / "OpenSpotify" / "Resources"
APPEX = "SpotifyGlassLinks.appex"
EXECUTABLE = "SpotifyGlassLinks"


def verify(path):
    with zipfile.ZipFile(path) as archive:
        names = archive.namelist()
        if len(names) != len(set(names)):
            raise ValueError("Duplicate entries in IPA")
        if archive.testzip() is not None:
            raise ValueError("IPA archive CRC check failed")
        hosts = [
            name for name in names
            if name.startswith("Payload/") and name.count("/") == 2 and name.endswith(".app/Info.plist")
        ]
        if len(hosts) != 1:
            raise ValueError("IPA must contain exactly one host app")
        base = hosts[0][: -len("Info.plist")]
        host = plistlib.loads(archive.read(hosts[0]))
        extension_base = base + "PlugIns/" + APPEX + "/"
        extension = plistlib.loads(archive.read(extension_base + "Info.plist"))
        expected = str(host["CFBundleIdentifier"]) + ".links"
        if extension.get("CFBundleIdentifier") != expected:
            raise ValueError("Safari bundle identifier does not match its host")
        for key in ("CFBundleVersion", "CFBundleShortVersionString"):
            if extension.get(key) != host.get(key):
                raise ValueError("Safari version does not match host: " + key)
        if extension.get("NSExtension") != {
            "NSExtensionPointIdentifier": "com.apple.Safari.web-extension",
            "NSExtensionPrincipalClass": "SGLinksHandler",
        }:
            raise ValueError("Unexpected Safari extension registration")
        executable = extension.get("CFBundleExecutable") or EXECUTABLE
        binary = archive.read(extension_base + executable)
        if binary[:4] not in (b"\xcf\xfa\xed\xfe", b"\xfe\xed\xfa\xcf"):
            raise ValueError("Safari executable is not a 64-bit Mach-O binary")
        for resource in RESOURCES.rglob("*"):
            if not resource.is_file():
                continue
            packaged = extension_base + resource.relative_to(RESOURCES).as_posix()
            if archived_bytes(archive, packaged) != resource.read_bytes():
                raise ValueError("Stale packaged Safari resource: " + resource.name)
        return {
            "artifact": Path(path).name,
            "spotify_version": host.get("CFBundleShortVersionString"),
            "safari_extension": expected,
            "verification": "passed",
        }


def archived_bytes(archive, name):
    try:
        return archive.read(name)
    except KeyError as error:
        raise ValueError("Missing packaged Safari resource: " + name) from error


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: check-safari-ipa.py <ipa>")
    try:
        print(json.dumps(verify(sys.argv[1]), indent=2))
    except (KeyError, ValueError, OSError, zipfile.BadZipFile) as error:
        raise SystemExit("Safari IPA verification failed: " + str(error))
