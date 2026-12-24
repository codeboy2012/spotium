#!/usr/bin/env python3
"""Fail-closed foundation check for Spotium v4 IPA builds.

Spotium v4 must continue from Chroma. Chroma 1.2.0 and 1.3.0 ship as compiled
private-release binaries, while the open repository only contains the 0.22.0
era base. A stock Spotify IPA plus the current Spotium tweak is not a Chroma
foundation.

Modes:
  v4 (default)  Require a verified, safely integrable Chroma foundation. A
                clean Spotify IPA is rejected. A verified compiled-only Chroma
                IPA is reported as blocked because this pipeline cannot merge
                Spotium into it without overwriting or conflicting with Chroma.
  identify      Print the classification as JSON and exit 0 for any Spotify
                IPA (nonzero for an unreadable or non-Spotify input).

Exit codes:
  0  identify succeeded for a Spotify IPA (v4 does not currently accept any
     available base; the Chroma foundation is blocked)
  2  not a readable Spotify IPA
  3  clean Spotify IPA rejected for v4
  4  modified, already-built, or unrecognized IPA rejected
  5  verified compiled-only Chroma foundation: integration is blocked
"""

import argparse
import hashlib
import json
import plistlib
import re
import sys
import zipfile


# Reference fingerprints from the workspace artifacts and the clean bases in
# ~/Downloads/SpotifyIPAs. See outputs/chroma-foundation-audit.md.
STOCK_APPEX = {
    ("9.2.4", "920402656"): {
        "IntentsExtension.appex",
        "NotificationContentExtension.appex",
        "NotificationServiceExtension.appex",
        "WidgetExtension.appex",
    },
    ("9.2.8", "920802985"): {
        "IntentsExtension.appex",
        "LocalFilesShareExtension.appex",
        "NotificationContentExtension.appex",
        "NotificationServiceExtension.appex",
        "WidgetExtension.appex",
    },
}

READ_ERRORS = (zipfile.BadZipFile, RuntimeError, OSError)

CHROMA_HELPERS = {
    "SpotifyGlassAutoMix.dylib":
        "b49bcab6652380f7d76fb8dafb595583088c58d2f303101b346218df7384c69a",
    "SpotifyGlassAutoMix26.dylib":
        "46fc3b5917682cdfc216f2a27430f8c25b452dd418abacd5e93027503c1bcb58",
    "SpotifyGlassAppGroups.dylib":
        "b6ae743750aee940a0e919bb6f91b06c8efd40c41500af7a79354f2864623ea2",
}

CHROMA_SPECS = (
    {
        "kind": "chroma-1.3.0",
        "version": "9.2.8",
        "build": "920802985",
        "dylibs": {
            "597068a7cbf3268eb876d011884947c972cd0c61cc4b425631f10c54e6d63198":
                "Chroma 1.3.0 reference dylib",
            "728020664c80b505774388f35d6ec764165dccae215e96a5f30aeb83f727c0f5":
                "Chroma 1.3.0 variant dylib (chroma-1.3.0-pweevee.ipa)",
        },
        "appex": STOCK_APPEX[("9.2.8", "920802985")] | {
            "SpotifyGlassLinks.appex",
            "SpotifyGlassLiveActivity.appex",
        },
    },
    {
        "kind": "chroma-1.2.0",
        "version": "9.2.4",
        "build": "920402656",
        "dylibs": {
            "73dfc87e3660b0194096456c0666ded34db9271ff6cd07b37756e117b1974d9c":
                "Chroma 1.2.0 reference dylib (IPA and kit)",
        },
        "appex": STOCK_APPEX[("9.2.4", "920402656")] | {
            "SpotifyGlassLiveActivity.appex",
        },
    },
)
CHROMA_DYLIB_HASHES = {h for spec in CHROMA_SPECS for h in spec["dylibs"]}
CHROMA_DYLIB_NAMES = {"spotifyglass.dylib"} | set(CHROMA_HELPERS)
SPOTIUM_TEST_DYLIB_SHA256 = (
    "9bebbd46cd37e911893f3bb956c2cb00f55325ae7f9d19b5530fcd58230ae0a2"
)


def sha256_zip_member(zf, name):
    h = hashlib.sha256()
    with zf.open(name, "r") as fp:
        while True:
            chunk = fp.read(1024 * 1024)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def classify(path):
    try:
        zf = zipfile.ZipFile(path)
    except (zipfile.BadZipFile, OSError) as exc:
        return {"path": path, "kind": "not-readable", "error": str(exc)}

    with zf:
        names = set(zf.namelist())
        roots = {
            n.split("/")[1] for n in names
            if n.startswith("Payload/") and len(n.split("/")) >= 3
            and n.split("/")[1].endswith(".app")
        }
        if len(roots) != 1:
            return {
                "path": path,
                "kind": "not-spotify",
                "error": "expected one Payload/*.app, found %d" % len(roots),
            }
        root = "Payload/" + next(iter(roots)) + "/"
        info_name = root + "Info.plist"
        if info_name not in names:
            return {"path": path, "kind": "not-spotify", "error": "no app Info.plist"}
        try:
            raw_info = zf.read(info_name)
        except READ_ERRORS as exc:
            return {"path": path, "kind": "not-readable",
                    "error": "cannot read %s: %s" % (info_name, exc)}
        try:
            info = plistlib.loads(raw_info)
        except Exception as exc:
            return {"path": path, "kind": "not-spotify", "error": "bad Info.plist: %s" % exc}
        if not isinstance(info, dict):
            return {"path": path, "kind": "not-spotify",
                    "error": "Info.plist is not a dictionary (got %s)" % type(info).__name__}

        version = str(info.get("CFBundleShortVersionString") or "")
        build = str(info.get("CFBundleVersion") or "")
        bundle_id = str(info.get("CFBundleIdentifier") or "")
        main_binary = root + "Spotify"
        if bundle_id != "com.spotify.client" or main_binary not in names:
            return {
                "path": path,
                "kind": "not-spotify",
                "error": "expected com.spotify.client with a Spotify executable "
                         "(got bundle %r, main binary %s)" % (bundle_id, main_binary in names),
            }

        icons = info.get("CFBundleIcons")
        if icons is not None and not isinstance(icons, dict):
            return {"path": path, "kind": "not-spotify",
                    "error": "CFBundleIcons is not a dictionary (got %s)" % type(icons).__name__}
        icons = icons or {}
        primary_icon = icons.get("CFBundlePrimaryIcon")
        if primary_icon is not None and not isinstance(primary_icon, dict):
            return {"path": path, "kind": "not-spotify",
                    "error": "CFBundleIcons.CFBundlePrimaryIcon is not a dictionary (got %s)"
                             % type(primary_icon).__name__}
        primary_icon = primary_icon or {}
        primary = primary_icon.get("CFBundleIconName")
        alt_icons = info.get("CFBundleAlternateIcons")
        if alt_icons is None:
            alt_icons = icons.get("CFBundleAlternateIcons")
        if alt_icons is not None and not isinstance(alt_icons, dict):
            return {"path": path, "kind": "not-spotify",
                    "error": "CFBundleAlternateIcons is not a dictionary (got %s)"
                             % type(alt_icons).__name__}
        alt_icons = alt_icons or {}
        appex = sorted({
            n.split("/")[3] for n in names
            if n.startswith(root + "PlugIns/") and len(n.split("/")) > 4
            and n.split("/")[3].endswith(".appex")
        })
        dylibs = {}
        try:
            for member in sorted(names):
                if not member.startswith(root + "Frameworks/") or not member.endswith(".dylib"):
                    continue
                base = member.split("/")[-1]
                dylibs[base] = {
                    "path": member,
                    "size": zf.getinfo(member).file_size,
                    "sha256": sha256_zip_member(zf, member),
                }
        except READ_ERRORS as exc:
            return {"path": path, "kind": "not-readable",
                    "error": "cannot read archive member: %s" % exc}
        app_icon_markers = sorted(
            n[len(root):] for n in names
            if n.startswith(root) and "/" not in n[len(root):]
            and re.match(r"^(SGAppIcon|Chroma)", n[len(root):])
        )

        result = {
            "path": path,
            "kind": "modified-unknown",
            "verified": False,
            "spotify_version": version,
            "spotify_build": build,
            "bundle_id": bundle_id,
            "primary_icon": primary,
            "primary_icon_look": info.get("SGPrimaryIconLook"),
            "alternate_icon_count": len(alt_icons),
            "dylibs": dylibs,
            "appex": appex,
            "app_icon_markers": len(app_icon_markers),
            "integration": "rejected",
        }

        def matches_chroma(spec):
            if (version, build) != (spec["version"], spec["build"]):
                return False
            if set(dylibs) != CHROMA_DYLIB_NAMES:
                return False
            dylib_sha = dylibs.get("spotifyglass.dylib", {}).get("sha256")
            if dylib_sha not in spec["dylibs"]:
                return False
            if any(dylibs.get(n, {}).get("sha256") != h for n, h in CHROMA_HELPERS.items()):
                return False
            if set(appex) != spec["appex"]:
                return False
            return (
                primary == "SGPrimaryIcon"
                and bool(result["primary_icon_look"])
                and result["alternate_icon_count"] == 41
            )

        for spec in CHROMA_SPECS:
            if matches_chroma(spec):
                dylib_sha = dylibs["spotifyglass.dylib"]["sha256"]
                result.update(
                    kind=spec["kind"],
                    verified=True,
                    variant=spec["dylibs"][dylib_sha],
                    integration="blocked-compiled-only",
                )
                return result

        dylib_sha = dylibs.get("spotifyglass.dylib", {}).get("sha256")
        if dylib_sha == SPOTIUM_TEST_DYLIB_SHA256:
            result.update(kind="spotium-output", integration="already-built")
            return result
        if dylib_sha in CHROMA_DYLIB_HASHES:
            result.update(kind="chroma-unverified-variant")
            return result

        stock_appex = STOCK_APPEX.get((version, build))
        if stock_appex is not None and not dylibs and set(appex) == stock_appex \
                and not app_icon_markers:
            result.update(kind="clean-spotify", integration="not-a-chroma-foundation")
            return result

        # Everything else is modified or unsupported. Record why, for the error message.
        markers = []
        if dylibs:
            markers.append("dylibs: " + ", ".join(sorted(dylibs)))
        extra_appex = sorted(set(appex) - (stock_appex or set()))
        if extra_appex:
            markers.append("extensions: " + ", ".join(extra_appex))
        if app_icon_markers:
            markers.append("%d SGAppIcon/Chroma app files" % len(app_icon_markers))
        if stock_appex is None:
            markers.append("unsupported Spotify version %s (%s)" % (version or "?", build or "?"))
        result["markers"] = markers
        return result


def message(result):
    kind = result["kind"]
    path = result["path"]
    if kind == "not-readable":
        return "Foundation check FAILED: cannot read %s: %s\nNo IPA was built." % (path, result.get("error"))
    if kind == "not-spotify":
        return "Foundation check FAILED: %s is not a Spotify IPA: %s\nNo IPA was built." % (
            path, result.get("error")
        )
    if kind == "clean-spotify":
        return (
            "Foundation check FAILED: %s is clean Spotify %s (%s) with no Chroma foundation.\n"
            "Spotium v4 requires a verified Chroma foundation; a stock Spotify IPA with the "
            "current Spotium tweak is not acceptable.\n"
            "The base itself is clean and readable; the v4 gate refuses it by policy. To pass, "
            "supply an authorized, buildable Chroma foundation for Spotify 9.2.4 (source or a "
            "source-carrying kit), not a compiled-only IPA or kit.\n"
            "No IPA was built. See outputs/chroma-foundation-audit.md and "
            "outputs/phase9-build-pipeline-audit.md."
            % (path, result["spotify_version"], result["spotify_build"])
        )
    if kind == "chroma-1.3.0":
        reason = (
            "Chroma 1.3.0 exists only as compiled binaries; no Chroma 1.3.0 source or kit is "
            "available."
        )
    elif kind == "chroma-1.2.0":
        reason = (
            "Chroma 1.2.0 is compiled-only. The available 1.2.0 kit contains only compiled "
            "binaries, and no Chroma 1.2/1.3 source tree or Chroma 1.3 kit is available."
        )
    else:
        reason = None
    if reason is not None:
        dylib = result["dylibs"]["spotifyglass.dylib"]
        return (
            "Foundation check: verified Chroma %s on Spotify %s (%s; spotifyglass.dylib %d "
            "bytes, SHA-256 %s).\n"
            "Integration BLOCKED: %s The current Spotium tweak targets Spotify 9.2.4 with an "
            "overlapping spotifyglass.dylib; injecting it would overwrite or collide with "
            "Chroma's compiled dylib.\n"
            "No IPA was built. See outputs/chroma-foundation-audit.md."
            % (
                kind.split("-")[1],
                result["spotify_version"],
                result["spotify_build"],
                dylib["size"],
                dylib["sha256"],
                reason,
            )
        )
    if kind == "spotium-output":
        return (
            "Foundation check FAILED: %s is an already-built Spotium output, not a Chroma "
            "foundation (spotifyglass.dylib SHA-256 %s).\nNo IPA was built."
            % (path, result["dylibs"]["spotifyglass.dylib"]["sha256"])
        )
    if kind == "chroma-unverified-variant":
        return (
            "Foundation check FAILED: %s has a known Chroma dylib but its Spotify version, "
            "icons, extensions, or helper dylibs do not match the reference fingerprint.\n"
            "No IPA was built." % path
        )
    markers = "; ".join(result.get("markers") or [])
    return (
        "Foundation check FAILED: %s contains modifications, not an untouched Spotify base or "
        "verified Chroma foundation (%s).\nNo IPA was built."
        % (path, markers or "unrecognized modification")
    )


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Verify the Chroma foundation of a Spotium IPA input before packaging."
    )
    parser.add_argument("ipa", help="decrypted Spotify IPA to inspect")
    parser.add_argument(
        "--mode",
        choices=("v4", "identify"),
        default="v4",
        help="v4 (default): require a Chroma foundation; identify: print JSON only",
    )
    parser.add_argument("--json", action="store_true", help="also print the classification JSON")
    args = parser.parse_args(argv)

    result = classify(args.ipa)
    kind = result["kind"]
    if args.mode == "identify":
        print(json.dumps(result, indent=2, sort_keys=True))
        return 0 if kind not in ("not-readable", "not-spotify") else 2

    if args.json:
        print(json.dumps(result, indent=2, sort_keys=True))
    sys.stderr.write(message(result) + "\n")
    if kind in ("not-readable", "not-spotify"):
        return 2
    if kind == "clean-spotify":
        return 3
    if kind in ("chroma-1.3.0", "chroma-1.2.0"):
        return 5
    return 4


if __name__ == "__main__":
    sys.exit(main())
