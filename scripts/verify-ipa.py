#!/usr/bin/env python3
"""Unified, read-only post-build verifier for a Spotium v4 IPA.

Usage: verify-ipa.py <ipa> [--expected-arch arm64] [--expected-bundle-id com.spotify.client]
                       [--require-pixie|--no-pixie] [--overlay-plist PATH]
                       [--report PATH] [--json]

Exit codes: 0 PASS, 1 FAIL, 3 BLOCKED, 4 NOT_VERIFIABLE. A property that cannot be checked
(for example embedded signing entitlements absent from an unsigned file) is never reported as PASS.
"""
import argparse
import json
import plistlib
import sys
import zipfile
from pathlib import Path, PurePosixPath

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sg_verify_common import (  # noqa: E402
    FAIL, NOT_APPLICABLE, NOT_VERIFIABLE, PASS, MachOError, Report, macho_info, sha256_file,
)

ROOT = Path(__file__).resolve().parents[1]
SUPPORTED_VERSION = "9.2.4"
SUPPORTED_BUILD = "920402656"
LEGACY_VERSION = "9.1.90"
STOCK_APPEX = {
    "IntentsExtension.appex": {
        "bundle_id": "com.spotify.client.intents",
        "executable": "IntentsExtension",
        "extension_point": "com.apple.intents-service",
    },
    "NotificationContentExtension.appex": {
        "bundle_id": "com.spotify.client.notificationcontent",
        "executable": "NotificationContentExtension",
        "extension_point": "com.apple.usernotifications.content-extension",
    },
    "NotificationServiceExtension.appex": {
        "bundle_id": "com.spotify.client.notification",
        "executable": "NotificationServiceExtension",
        "extension_point": "com.apple.usernotifications.service",
    },
    "WidgetExtension.appex": {
        "bundle_id": "com.spotify.client.widgetnowplaying",
        "executable": "WidgetExtension",
        "extension_point": "com.apple.widgetkit-extension",
    },
}
SPOTIUM_APPEX = {
    "SpotifyGlassLiveActivity.appex": {
        "suffix": ".liveactivity",
        "executable": "SpotifyGlassLiveActivity",
        "extension_point": "com.apple.widgetkit-extension",
    },
    "SpotifyGlassLinks.appex": {
        "suffix": ".links",
        "executable": "SpotifyGlassLinks",
        "extension_point": "com.apple.Safari.web-extension",
    },
}
# Spotify 9.2.4 main entitlements carry the notification and widget App Groups. The localfiles
# group belongs to the stock 9.2.8 LocalFilesShareExtension, which is absent from the 9.2.4 base,
# so it is not part of the 9.2.4 Spotium contract.
APP_GROUPS_REQUIRED = {
    "group.com.spotify.client.notification",
    "group.com.spotify.client.widget",
}
MAIN_ENTITLEMENTS_REQUIRED = {
    "com.apple.developer.associated-domains": "list",
    "com.apple.developer.networking.multicast": True,
    "com.apple.developer.networking.wifi-info": True,
    "com.apple.developer.siri": True,
    "aps-environment": "text",
    "keychain-access-groups": "list",
}


def overlay_keys(path):
    try:
        with open(path, "rb") as handle:
            value = plistlib.load(handle)
    except Exception:
        return None
    return value if isinstance(value, dict) else None


def parse_args(argv):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa")
    parser.add_argument("--expected-arch", default="arm64")
    parser.add_argument("--expected-bundle-id", default="com.spotify.client")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--require-pixie", dest="pixie", action="store_true", default=True)
    group.add_argument("--no-pixie", dest="pixie", action="store_false")
    parser.add_argument("--overlay-plist", default=str(ROOT / "plist" / "liquid-glass.plist"))
    parser.add_argument("--report", help="write the full JSON report to this path")
    parser.add_argument("--json", action="store_true", help="print JSON instead of text")
    return parser.parse_args(argv)


READ_ERRORS = (zipfile.BadZipFile, RuntimeError, OSError)


def read_plist(archive, member, report, check_id):
    try:
        raw = archive.read(member)
    except KeyError:
        report.add(check_id, FAIL, "missing " + member)
        return None
    except READ_ERRORS as error:
        report.add(check_id, FAIL, "cannot read %s: %s" % (member, error))
        return None
    try:
        value = plistlib.loads(raw)
    except Exception as error:
        report.add(check_id, FAIL, "invalid plist %s: %s" % (member, error))
        return None
    if not isinstance(value, dict):
        report.add(check_id, FAIL, "%s is not a dictionary" % member)
        return None
    return value


def validate_appex(archive, names, base, appex, expected, report, check_id, host=None):
    prefix = base + "PlugIns/" + appex + "/"
    plist_name = prefix + "Info.plist"
    if plist_name not in names:
        report.add(check_id, FAIL, "missing " + plist_name)
        return None
    info = read_plist(archive, plist_name, report, check_id)
    if info is None:
        return None
    errors = []
    expected_id = expected["bundle_id"] if "bundle_id" in expected else None
    if expected_id is None and host is not None:
        expected_id = str(host.get("CFBundleIdentifier", "")) + expected["suffix"]
    if expected_id is not None and info.get("CFBundleIdentifier") != expected_id:
        errors.append("bundle id %r != %r" % (info.get("CFBundleIdentifier"), expected_id))
    executable = info.get("CFBundleExecutable") or expected["executable"]
    if executable != expected["executable"]:
        errors.append("CFBundleExecutable %r != %r" % (executable, expected["executable"]))
    extension = info.get("NSExtension")
    point = extension.get("NSExtensionPointIdentifier") if isinstance(extension, dict) else None
    if expected["extension_point"] and point != expected["extension_point"]:
        errors.append("extension point %r != %r" % (point, expected["extension_point"]))
    if "suffix" in expected and host is not None:
        for key in ("CFBundleShortVersionString", "CFBundleVersion"):
            if info.get(key) != host.get(key):
                errors.append("%s %r != host %r" % (key, info.get(key), host.get(key)))
        appex_metadata = prefix + "Metadata.appintents/extract.actionsdata"
        if appex == "SpotifyGlassLiveActivity.appex" and appex_metadata not in names:
            errors.append("missing " + appex_metadata)
    binary_name = prefix + executable
    if binary_name not in names:
        errors.append("missing executable " + binary_name)
    else:
        try:
            info_bin = macho_info(archive.read(binary_name))
            if expected["expected_arch"] not in info_bin["archs"]:
                errors.append("executable architectures %s lack %s" % (
                    ",".join(info_bin["archs"]), expected["expected_arch"]))
        except (MachOError, KeyError) + READ_ERRORS as error:
            errors.append("cannot inspect executable %s: %s" % (binary_name, error))
    if errors:
        report.add(check_id, FAIL, "; ".join(errors))
        return None
    report.add(check_id, PASS, "%s (%s), executable %s" % (expected_id, expected["executable"], executable))
    return info



MAC_IPAD_ORIENTATIONS = {
    "UIInterfaceOrientationPortrait",
    "UIInterfaceOrientationPortraitUpsideDown",
    "UIInterfaceOrientationLandscapeLeft",
    "UIInterfaceOrientationLandscapeRight",
}
MAC_MIN_SYSTEM_VERSION = (11, 0)


def validate_mac_compat(info, report):
    """Check the Apple-supported Designed for iPad settings carried by the one IPA."""
    errors = []
    if info.get("UIRequiresFullScreen") is not False:
        errors.append("UIRequiresFullScreen must be false for resizable iPad windows on Mac")
    if info.get("UIApplicationSupportsIndirectInputEvents") is not True:
        errors.append("UIApplicationSupportsIndirectInputEvents must be true for pointer and trackpad input")
    family = info.get("UIDeviceFamily")
    if not isinstance(family, list) or not {1, 2}.issubset(set(family)):
        errors.append("UIDeviceFamily must include iPhone (1) and iPad (2)")
    ipad = info.get("UISupportedInterfaceOrientations~ipad")
    if not isinstance(ipad, list) or not MAC_IPAD_ORIENTATIONS.issubset(set(ipad)):
        errors.append("UISupportedInterfaceOrientations~ipad must include all four iPad orientations")
    minimum = info.get("LSMinimumSystemVersion")
    parsed = None
    if isinstance(minimum, str):
        parts = minimum.split(".")
        try:
            parsed = tuple(int(part) for part in parts[:2])
        except ValueError:
            parsed = None
    if not parsed or parsed < MAC_MIN_SYSTEM_VERSION:
        errors.append("LSMinimumSystemVersion must be a version string at least 11.0")
    if errors:
        report.add("plist.mac_compat", FAIL, "; ".join(errors))
    else:
        report.add("plist.mac_compat", PASS,
                   "Designed for iPad settings: UIRequiresFullScreen=false, indirect input, "
                   "device family 1+2, four iPad orientations, LSMinimumSystemVersion %s" % minimum)


def validate_entitlements(slices, expected_arch, report, check_id, expected_bundle_id, widget):
    matching = [item for item in slices if item["arch"] == expected_arch] or slices
    if not matching:
        report.add(check_id, NOT_VERIFIABLE, "no %s slice to inspect" % expected_arch)
        return
    values = []
    for item in matching:
        if item["entitlements"] is not None:
            values.append(item["entitlements"])
        elif item["entitlements_error"] and "no entitlements blob" not in item["entitlements_error"]:
            # A missing signature or an absent entitlements slot is unverified (for example an
            # unsigned build); a malformed code signature or plist is a failure.
            report.add(check_id, FAIL, "cannot read embedded entitlements: %s" % item["entitlements_error"])
            return
    if not values:
        detail = matching[0]["entitlements_error"] or "no embedded code signature"
        report.add(check_id, NOT_VERIFIABLE,
                   "%s (signing entitlements are only verifiable after a signed build)" % detail)
        return
    errors = []
    for value in values:
        app_id = str(value.get("application-identifier") or "")
        suffix = "." + expected_bundle_id + (".widgetnowplaying" if widget else "")
        if not app_id.endswith(suffix):
            errors.append("application-identifier %r does not end with %s" % (app_id, suffix))
        groups = value.get("com.apple.security.application-groups")
        if not isinstance(groups, list):
            errors.append("com.apple.security.application-groups is absent")
        elif widget:
            if "group.com.spotify.client.widget" not in groups:
                errors.append("application-groups lacks group.com.spotify.client.widget")
        else:
            missing = sorted(APP_GROUPS_REQUIRED - set(groups))
            if missing:
                errors.append("application-groups lacks: " + ", ".join(missing))
            for key, want in MAIN_ENTITLEMENTS_REQUIRED.items():
                got = value.get(key)
                if want == "list":
                    if not isinstance(got, list) or not got:
                        errors.append("required entitlement %s is absent or empty" % key)
                elif want == "text":
                    if not isinstance(got, str) or not got.strip():
                        errors.append("required entitlement %s is absent or empty" % key)
                elif got is not want:
                    errors.append("required entitlement %s is %r, expected %r" % (key, got, want))
    if errors:
        report.add(check_id, FAIL, "; ".join(errors))
    else:
        report.add(check_id, PASS, "embedded entitlements and application groups match the pipeline contract")


def verify(ipa, expected_arch, expected_bundle_id, require_pixie, overlay_path):
    path = Path(ipa)
    report = Report("ipa-verification", artifact=str(path))
    if not path.is_file():
        report.add("archive.readable", FAIL, "no such file: %s" % path)
        return report
    size = path.stat().st_size
    if size == 0:
        report.add("archive.readable", FAIL, "file is empty")
        return report
    try:
        digest = sha256_file(path)
    except OSError as error:
        report.add("archive.readable", FAIL, "cannot read file: %s" % error)
        return report
    report.extra.update({"path": str(path), "size_bytes": size, "sha256": digest})
    try:
        archive = zipfile.ZipFile(path)
    except (zipfile.BadZipFile, OSError) as error:
        report.add("archive.readable", FAIL, "not a readable zip archive: %s" % error)
        return report
    with archive:
        report.add("archive.readable", PASS, "%s, %d bytes, sha256 %s" % (path.name, size, digest))
        names = archive.namelist()
        report.extra["entries"] = len(names)
        duplicates = sorted({name for name in names if names.count(name) > 1})
        unsafe = []
        for name in names:
            pure = PurePosixPath(name)
            if name.startswith("/") or ".." in pure.parts or "\\" in name:
                unsafe.append(name)
        bad_crc = None
        integrity_errors = []
        try:
            bad_crc = archive.testzip()
        except READ_ERRORS as error:
            integrity_errors.append("cannot read archive entries: %s" % error)
        if duplicates:
            integrity_errors.append("duplicate entries: " + ", ".join(duplicates[:5]))
        if bad_crc is not None:
            integrity_errors.append("CRC failure: " + bad_crc)
        if integrity_errors:
            report.add("archive.integrity", FAIL, "; ".join(integrity_errors))
        else:
            report.add("archive.integrity", PASS, "all %d entries pass CRC and are unique" % len(names))
        if unsafe:
            report.add("archive.paths", FAIL, "unsafe archive paths: " + ", ".join(unsafe[:5]))
        else:
            report.add("archive.paths", PASS, "no absolute, parent-relative or backslash paths")
        hosts = [
            name for name in names
            if name.startswith("Payload/") and name.count("/") == 2 and name.endswith(".app/Info.plist")
        ]
        if len(hosts) != 1:
            report.add("archive.structure", FAIL,
                       "expected exactly one Payload/*.app/Info.plist, found %d" % len(hosts))
            return report
        base = hosts[0][: -len("Info.plist")]
        report.add("archive.structure", PASS, "one host app at %s" % base)
        name_set = set(names)
        info = read_plist(archive, base + "Info.plist", report, "plist.info")
        if info is None:
            return report
        missing_keys = [key for key in ("CFBundleIdentifier", "CFBundleExecutable",
                                        "CFBundleShortVersionString", "CFBundleVersion")
                        if not isinstance(info.get(key), str) or not info.get(key, "").strip()]
        if missing_keys:
            report.add("plist.info", FAIL, "Info.plist lacks non-empty strings: " + ", ".join(missing_keys))
            return report
        report.add("plist.info", PASS, "valid Info.plist dictionary with identity and version fields")
        bundle_id = info["CFBundleIdentifier"]
        version = info["CFBundleShortVersionString"]
        executable = info["CFBundleExecutable"]
        report.extra.update({"bundle_id": bundle_id, "spotify_version": version,
                             "spotify_build": info.get("CFBundleVersion"), "app_base": base})
        if bundle_id != expected_bundle_id:
            report.add("app.bundle_id", FAIL, "%r != expected %r" % (bundle_id, expected_bundle_id))
        else:
            report.add("app.bundle_id", PASS, bundle_id)
        if version == SUPPORTED_VERSION:
            report.add("app.version", PASS, "Spotify %s (supported target)" % version)
        elif version == LEGACY_VERSION:
            report.add("app.version", NOT_VERIFIABLE,
                       "Spotify %s is only a likely legacy target, not a validated Spotium v4 target" % version)
        else:
            report.add("app.version", FAIL,
                       "unsupported Spotify %s (supported: %s)" % (version, SUPPORTED_VERSION))
        build = info.get("CFBundleVersion")
        build_text = build.strip() if isinstance(build, str) else ""
        if not build_text:
            report.add("app.build", FAIL, "CFBundleVersion is empty")
        elif version == SUPPORTED_VERSION and build_text != SUPPORTED_BUILD:
            report.add("app.build", FAIL,
                       "CFBundleVersion %r does not match supported Spotify %s build %s" % (
                           build_text, SUPPORTED_VERSION, SUPPORTED_BUILD))
        else:
            report.add("app.build", PASS, "CFBundleVersion %s" % build_text)
        overlay_expected = overlay_keys(overlay_path)
        if overlay_expected is None:
            report.add("plist.overlay", FAIL, "overlay plist unavailable or not a dictionary: %s" % overlay_path)
        else:
            mismatch = []
            for key, want in overlay_expected.items():
                if key not in info:
                    mismatch.append("%s missing" % key)
                elif info.get(key) != want:
                    mismatch.append("%s differs" % key)
            if mismatch:
                report.add("plist.overlay", FAIL, "; ".join(mismatch[:12]))
            else:
                report.add("plist.overlay", PASS,
                           "%d liquid-glass overlay keys match %s" % (len(overlay_expected), Path(overlay_path).name))
        validate_mac_compat(info, report)

        main_name = base + executable
        if main_name not in name_set:
            report.add("main.executable", FAIL, "missing executable " + main_name)
            report.add("main.architectures", FAIL, "main executable is absent")
            main_info = None
        else:
            try:
                main_info = macho_info(archive.read(main_name))
                report.add("main.executable", PASS,
                           "%s Mach-O with architectures %s" % (
                               main_info["format"], ",".join(main_info["archs"])))
                if expected_arch in main_info["archs"]:
                    report.add("main.architectures", PASS, "contains %s" % expected_arch)
                else:
                    report.add("main.architectures", FAIL,
                               "architectures %s do not include %s" % (
                                   ",".join(main_info["archs"]), expected_arch))
            except (MachOError, KeyError) + READ_ERRORS as error:
                main_info = None
                report.add("main.executable", FAIL, "cannot inspect main executable: %s" % error)
                report.add("main.architectures", FAIL, "cannot inspect architecture")

        target_slices = []
        if main_info:
            target_slices = [item for item in main_info["slices"] if item["arch"] == expected_arch]
            if not target_slices:
                target_slices = main_info["slices"]

        def linked(member):
            if not target_slices:
                # The main executable is absent or unreadable. Never report an unchecked load
                # command as PASS; the earlier main.executable check already fails the build.
                return None, []
            missing = []
            for item in target_slices:
                if member not in item["load_dylibs"]:
                    missing.append("%s:%s" % (item["arch"], member))
            return not missing, missing

        for check_id, member in (("main.load.spotifyglass", "@rpath/spotifyglass.dylib"),
                                 ("main.load.appgroups", "@rpath/SpotifyGlassAppGroups.dylib")):
            ok, missing = linked(member)
            if ok is None:
                report.add(check_id, NOT_VERIFIABLE,
                           "main executable unavailable; cannot inspect %s" % member)
            elif ok:
                report.add(check_id, PASS, "LC_LOAD_DYLIB %s" % member)
            else:
                report.add(check_id, FAIL, "missing LC_LOAD_DYLIB %s on %s" % (
                    member, ", ".join(missing)))

        def inspect_dylib(check_id, member, expected_id=None):
            member_name = base + member
            if member_name not in name_set:
                report.add(check_id, FAIL, "missing " + member_name)
                return None
            try:
                dylib = macho_info(archive.read(member_name))
            except (MachOError, KeyError) + READ_ERRORS as error:
                report.add(check_id, FAIL, "cannot inspect %s: %s" % (member, error))
                return None
            errors = []
            if expected_arch not in dylib["archs"]:
                errors.append("architectures %s lack %s" % (",".join(dylib["archs"]), expected_arch))
            if expected_id:
                ids = [item["id_dylib"] for item in dylib["slices"] if item["id_dylib"]]
                if expected_id not in ids:
                    errors.append("LC_ID_DYLIB %r != %r" % (ids, expected_id))
            if errors:
                report.add(check_id, FAIL, "; ".join(errors))
            else:
                report.add(check_id, PASS, "%s with %s" % (member, ",".join(dylib["archs"])))
            return dylib

        inspect_dylib("tweak.spotifyglass", "Frameworks/spotifyglass.dylib")
        inspect_dylib("tweak.appgroups", "Frameworks/SpotifyGlassAppGroups.dylib",
                      "@rpath/SpotifyGlassAppGroups.dylib")

        for appex, spec in STOCK_APPEX.items():
            spec = dict(spec)
            spec["expected_arch"] = expected_arch
            validate_appex(archive, name_set, base, appex, spec, report,
                           "extension." + appex[:-len(".appex")])
        widget_binary = base + "PlugIns/WidgetExtension.appex/WidgetExtension"
        if widget_binary in name_set:
            try:
                widget_macho = macho_info(archive.read(widget_binary))
                widget_slices = [item for item in widget_macho["slices"]
                                 if item["arch"] == expected_arch] or widget_macho["slices"]
                missing = [item["arch"] for item in widget_slices
                           if "@rpath/SpotifyGlassAppGroups.dylib" not in item["load_dylibs"]]
                if missing:
                    report.add("widget.load.appgroups", FAIL,
                               "WidgetExtension lacks LC_LOAD_DYLIB @rpath/SpotifyGlassAppGroups.dylib on "
                               + ",".join(missing))
                else:
                    report.add("widget.load.appgroups", PASS,
                               "WidgetExtension loads @rpath/SpotifyGlassAppGroups.dylib")
            except (MachOError,) + READ_ERRORS as error:
                report.add("widget.load.appgroups", FAIL, "cannot inspect WidgetExtension: %s" % error)
                widget_macho = None
        else:
            report.add("widget.load.appgroups", FAIL, "WidgetExtension executable is absent")
            widget_macho = None

        for appex, spec in SPOTIUM_APPEX.items():
            spec = dict(spec)
            spec["expected_arch"] = expected_arch
            validate_appex(archive, name_set, base, appex, spec, report,
                           "extension." + appex[:-len(".appex")], host=info)
        links_prefix = base + "PlugIns/SpotifyGlassLinks.appex/"
        missing_resources = [name for name in ("manifest.json", "content.js")
                             if links_prefix + name not in name_set]
        if missing_resources:
            report.add("extension.SpotifyGlassLinks.resources", FAIL,
                       "missing " + ", ".join(missing_resources))
        else:
            report.add("extension.SpotifyGlassLinks.resources", PASS, "manifest.json and content.js present")
        app_intents = base + "Metadata.appintents/extract.actionsdata"
        live_intents = base + "PlugIns/SpotifyGlassLiveActivity.appex/Metadata.appintents/extract.actionsdata"
        missing_metadata = [name for name in (app_intents, live_intents)
                            if name not in name_set or archive.getinfo(name).file_size <= 0]
        if missing_metadata:
            report.add("metadata.appintents", FAIL,
                       "missing or empty: " + ", ".join(missing_metadata))
        else:
            report.add("metadata.appintents", PASS, "App Intents metadata present for host and Live Activity")

        if main_info:
            validate_entitlements(main_info["slices"], expected_arch, report, "entitlements.main",
                                  expected_bundle_id, widget=False)
        else:
            report.add("entitlements.main", NOT_VERIFIABLE, "main executable unavailable")
        if widget_macho is not None:
            validate_entitlements(widget_macho["slices"], expected_arch, report, "entitlements.widget",
                                  expected_bundle_id, widget=True)
        else:
            report.add("entitlements.widget", NOT_VERIFIABLE, "WidgetExtension executable unavailable")

        if not require_pixie:
            for check_id in ("pixie.engine", "pixie.injection", "pixie.notices"):
                report.add(check_id, NOT_APPLICABLE,
                           "--no-pixie diagnostic build (not a complete Spotium v4 build)")
        else:
            probe = "Frameworks/SpotifyAudioProbe.dylib"
            probe_name = base + probe
            if probe_name not in name_set:
                report.add("pixie.engine", FAIL, "missing " + probe_name + " (Pixie is required in normal builds)")
            else:
                try:
                    probe_info = macho_info(archive.read(probe_name))
                    if expected_arch in probe_info["archs"]:
                        report.add("pixie.engine", PASS, "SpotifyAudioProbe.dylib with %s" % ",".join(probe_info["archs"]))
                    else:
                        report.add("pixie.engine", FAIL,
                                   "SpotifyAudioProbe.dylib architectures %s lack %s" % (
                                       ",".join(probe_info["archs"]), expected_arch))
                except (MachOError,) + READ_ERRORS as error:
                    report.add("pixie.engine", FAIL, "cannot inspect SpotifyAudioProbe.dylib: %s" % error)
            ok, missing = linked("@rpath/SpotifyAudioProbe.dylib")
            if ok is None:
                report.add("pixie.injection", NOT_VERIFIABLE,
                           "main executable unavailable; cannot inspect the Pixie load command")
            elif ok:
                report.add("pixie.injection", PASS, "main executable loads @rpath/SpotifyAudioProbe.dylib")
            else:
                report.add("pixie.injection", FAIL,
                           "main executable lacks LC_LOAD_DYLIB @rpath/SpotifyAudioProbe.dylib on "
                           + ", ".join(missing))
            notices = base + "PixieExportLicenses/"
            missing = [name for name in ("M4A-NOTICES.md", "GPL-3.0.txt")
                       if notices + name not in name_set]
            if missing:
                report.add("pixie.notices", FAIL, "missing " + ", ".join(missing))
            else:
                try:
                    m4a = archive.read(notices + "M4A-NOTICES.md").decode("utf-8", "replace")
                    gpl = archive.read(notices + "GPL-3.0.txt").decode("utf-8", "replace")
                    errors = []
                    if len(m4a) < 200 or "stb_vorbis" not in m4a or "Copyright" not in m4a:
                        errors.append("M4A-NOTICES.md lacks the stb_vorbis copyright notice")
                    if "GNU GENERAL PUBLIC LICENSE" not in gpl or "Version 3" not in gpl:
                        errors.append("GPL-3.0.txt is not the GPL version 3 text")
                    if errors:
                        report.add("pixie.notices", FAIL, "; ".join(errors))
                    else:
                        report.add("pixie.notices", PASS, "Pixie export notices present")
                except (KeyError,) + READ_ERRORS as error:
                    report.add("pixie.notices", FAIL, "cannot read notice: %s" % error)
    return report


def main(argv=None):
    args = parse_args(argv)
    report = verify(args.ipa, args.expected_arch, args.expected_bundle_id,
                    args.pixie, args.overlay_plist)
    if args.report:
        Path(args.report).write_text(json.dumps(report.to_dict(), indent=2) + "\n", encoding="utf-8")
    if args.json:
        print(json.dumps(report.to_dict(), indent=2))
    else:
        print(report.render_text())
    return report.exit_code()


if __name__ == "__main__":
    raise SystemExit(main())
