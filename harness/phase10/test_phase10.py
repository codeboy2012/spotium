#!/usr/bin/env python3
"""Phase 10 tests: unified verifier, architecture preflight, pipeline wiring and targeted fixes.

All IPA fixtures are synthetic and live in a temporary directory. Reference IPAs are opened
read-only; no build, signing, installation or device operation is performed.
"""
import importlib.util
import json
import os
import plistlib
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
import warnings
import zipfile
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

ROOT = Path(__file__).resolve().parents[2]
SCRIPTS = ROOT / "scripts"
SOURCES = ROOT / "tweak" / "Sources"
VERIFY_IPA = SCRIPTS / "verify-ipa.py"
VERIFY_PREFLIGHT = SCRIPTS / "verify-preflight.py"
CLEAN_924 = Path(os.path.expanduser("~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa"))
TEST_IPA = ROOT / "outputs" / "Spotium-v4-test.ipa"

CPU_ARM64 = 0x0100000C
CPU_X86_64 = 0x01000007


def read(path):
    return Path(path).read_text(encoding="utf-8")


def run(args, timeout=120, env=None, cwd=ROOT):
    return subprocess.run([str(a) for a in args], capture_output=True, text=True, timeout=timeout,
                          env=env, cwd=str(cwd))


def load_module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _align(value, alignment=16):
    return (value + alignment - 1) & ~(alignment - 1)


def thin_macho(arch="arm64", filetype=2, load_libs=(), weak_libs=(), dylib_id=None,
               entitlements="absent"):
    """Build a minimal valid 64-bit Mach-O image. entitlements: absent/None, dict, 'empty', 'corrupt'."""
    cputype = CPU_ARM64 if arch == "arm64" else CPU_X86_64

    def dylib_command(cmd, name):
        raw = name.encode("utf-8") + b"\x00"
        size = _align(24 + len(raw), 8)
        return (struct.pack("<IIIIII", cmd, size, 24, 0, 0x10000, 0x10000) + raw
                + b"\x00" * (size - 24 - len(raw)))

    commands = [dylib_command(0x0C, name) for name in load_libs]
    commands += [dylib_command(0x18, name) for name in weak_libs]
    if dylib_id:
        commands.append(dylib_command(0x0D, dylib_id))

    sig = None
    if entitlements not in (None, "absent"):
        if entitlements == "empty":
            sig = struct.pack(">III", 0xFADE0CC0, 12, 0)
        else:
            if entitlements == "corrupt":
                xml = b"<not-a-plist"
            else:
                xml = plistlib.dumps(entitlements)
            blob = struct.pack(">II", 0xFADE7171, 8 + len(xml)) + xml
            sig = struct.pack(">III", 0xFADE0CC0, 20 + len(blob), 1)
            sig += struct.pack(">II", 5, 20) + blob
        total = 32 + sum(len(c) for c in commands) + 16
        dataoff = _align(total, 16)
        commands.append(struct.pack("<IIII", 0x1D, 16, dataoff, len(sig)))
    sizeofcmds = sum(len(c) for c in commands)
    header = struct.pack("<IIIIIIII", 0xFEEDFACF, cputype, 0, filetype, len(commands),
                         sizeofcmds, 0, 0)
    image = header + b"".join(commands)
    if sig is not None:
        image += b"\x00" * (dataoff - len(image)) + sig
    return image


def fat_macho(images):
    """images: list of (cpu, subtype, thin_bytes)."""
    count = len(images)
    offset = _align(8 + 20 * count, 0x1000)
    table = struct.pack(">II", 0xCAFEBABE, count)
    body = bytearray()
    cursor = offset
    for cpu, subtype, data in images:
        table += struct.pack(">IIIII", cpu, subtype, cursor, len(data), 12)
        pad = cursor - offset - len(body)
        body += b"\x00" * pad + data
        cursor = _align(cursor + len(data), 0x1000)
    return table + b"\x00" * (offset - len(table)) + bytes(body)


def _ar_header(name, size):
    header = ("%-16s%-12d%-6d%-6d%-8o%-10d`\n" % (name, 0, 0, 0, 0o100644, size)).encode("ascii")
    assert len(header) == 60
    return header


def ar_archive(members, extra_members=()):
    """BSD ar archive with #1/N extended names. members: list of (filename, bytes)."""
    out = bytearray(b"!<arch>\n")
    for name, payload in extra_members:
        out += _ar_header(name, len(payload)) + payload + (b"\n" if len(payload) % 2 else b"")
    for name, payload in members:
        raw = name.encode("utf-8")
        padded_name = raw + b"\x00" * ((-len(raw)) % 4)
        size = len(padded_name) + len(payload)
        header = _ar_header("#1/%d" % len(padded_name), size)
        body = padded_name + payload
        if len(body) % 2:
            body += b"\n"
        out += header + body
    return bytes(out)


MAIN_ENTITLEMENTS = {
    "application-identifier": "TEAMID.com.spotify.client",
    "com.apple.security.application-groups": [
        "group.com.spotify.client.notification",
        "group.com.spotify.client.widget",
        "group.com.spotify.client.localfiles",
    ],
    "com.apple.developer.associated-domains": ["applinks:spotify.com"],
    "com.apple.developer.networking.multicast": True,
    "com.apple.developer.networking.wifi-info": True,
    "com.apple.developer.siri": True,
    "aps-environment": "production",
    "keychain-access-groups": ["TEAMID.com.spotify.client"],
}
WIDGET_ENTITLEMENTS = {
    "application-identifier": "TEAMID.com.spotify.client.widgetnowplaying",
    "com.apple.security.application-groups": ["group.com.spotify.client.widget"],
}
STOCK_APPEX = {
    "IntentsExtension.appex": ("com.spotify.client.intents", "IntentsExtension", "com.apple.intents-service"),
    "NotificationContentExtension.appex": ("com.spotify.client.notificationcontent",
                                            "NotificationContentExtension",
                                            "com.apple.usernotifications.content-extension"),
    "NotificationServiceExtension.appex": ("com.spotify.client.notification",
                                            "NotificationServiceExtension",
                                            "com.apple.usernotifications.service"),
    "WidgetExtension.appex": ("com.spotify.client.widgetnowplaying", "WidgetExtension",
                              "com.apple.widgetkit-extension"),
}
HOST_INFO_BASE = {
    "UIFileSharingEnabled": True,
    "LSSupportsOpeningDocumentsInPlace": True,
    "UIRequiresFullScreen": False,
    "UIApplicationSupportsIndirectInputEvents": True,
    "UIDeviceFamily": [1, 2],
    "UISupportedInterfaceOrientations~ipad": [
        "UIInterfaceOrientationPortrait",
        "UIInterfaceOrientationPortraitUpsideDown",
        "UIInterfaceOrientationLandscapeLeft",
        "UIInterfaceOrientationLandscapeRight",
    ],
    "LSMinimumSystemVersion": "13.0",
}


def appex_plist(bundle_id, executable, point, version=None, build=None):
    value = {
        "CFBundleIdentifier": bundle_id,
        "CFBundleExecutable": executable,
        "NSExtension": {"NSExtensionPointIdentifier": point},
    }
    if version is not None:
        value["CFBundleShortVersionString"] = version
        value["CFBundleVersion"] = build
    return plistlib.dumps(value)


def build_ipa(path, version="9.2.4", build="920402656", bundle_id="com.spotify.client",
              main_arch="arm64", main_entitlements=None, sign_main="valid", widget_sign="valid",
              widget_entitlements=None, include_pixie=True, main_libs=None,
              compression=zipfile.ZIP_DEFLATED):
    """Create a complete synthetic Spotium v4 IPA fixture that should pass verify-ipa.py."""
    path = Path(path)
    if main_entitlements is None:
        main_entitlements = dict(MAIN_ENTITLEMENTS)
    if widget_entitlements is None:
        widget_entitlements = dict(WIDGET_ENTITLEMENTS)
    if main_libs is None:
        main_libs = ["@rpath/spotifyglass.dylib", "@rpath/SpotifyGlassAppGroups.dylib"]
        if include_pixie:
            main_libs.append("@rpath/SpotifyAudioProbe.dylib")

    def signed(value, mode):
        return value if mode == "valid" else mode

    main = thin_macho(arch=main_arch, load_libs=[x for x in main_libs if x != "@rpath/SpotifyGlassAppGroups.dylib"],
                      weak_libs=[x for x in main_libs if x == "@rpath/SpotifyGlassAppGroups.dylib"],
                      entitlements=signed(main_entitlements, sign_main))
    info = {
        "CFBundleIdentifier": bundle_id,
        "CFBundleShortVersionString": version,
        "CFBundleVersion": build,
        "CFBundleExecutable": "Spotify",
        **HOST_INFO_BASE,
    }
    files = {
        "Payload/Spotify.app/Info.plist": plistlib.dumps(info),
        "Payload/Spotify.app/Spotify": main,
        "Payload/Spotify.app/Frameworks/spotifyglass.dylib": thin_macho(
            filetype=6, dylib_id="@rpath/spotifyglass.dylib"),
        "Payload/Spotify.app/Frameworks/SpotifyGlassAppGroups.dylib": thin_macho(
            filetype=6, dylib_id="@rpath/SpotifyGlassAppGroups.dylib"),
        "Payload/Spotify.app/Metadata.appintents/extract.actionsdata": b"host-intents-metadata",
    }
    if include_pixie:
        files["Payload/Spotify.app/Frameworks/SpotifyAudioProbe.dylib"] = thin_macho(
            filetype=6, dylib_id="@rpath/SpotifyAudioProbe.dylib")
        files["Payload/Spotify.app/PixieExportLicenses/M4A-NOTICES.md"] = (
            b"# Pixie M4A export notices\n\nstb_vorbis Copyright (c) 2017 Sean Barrett\n"
            b"Permission is hereby granted, free of charge, to any person obtaining a copy.\n" * 3)
        files["Payload/Spotify.app/PixieExportLicenses/GPL-3.0.txt"] = (
            b"GNU GENERAL PUBLIC LICENSE\nVersion 3, 29 June 2007\n" * 3)
    for appex, (appex_bundle, executable, point) in STOCK_APPEX.items():
        prefix = "Payload/Spotify.app/PlugIns/" + appex + "/"
        files[prefix + "Info.plist"] = appex_plist(appex_bundle, executable, point)
        binary = thin_macho()
        if appex == "WidgetExtension.appex":
            binary = thin_macho(load_libs=["@rpath/SpotifyGlassAppGroups.dylib"],
                                entitlements=signed(widget_entitlements, widget_sign))
        files[prefix + executable] = binary
    live_prefix = "Payload/Spotify.app/PlugIns/SpotifyGlassLiveActivity.appex/"
    files[live_prefix + "Info.plist"] = appex_plist(
        bundle_id + ".liveactivity", "SpotifyGlassLiveActivity", "com.apple.widgetkit-extension",
        version, build)
    files[live_prefix + "SpotifyGlassLiveActivity"] = thin_macho()
    files[live_prefix + "Metadata.appintents/extract.actionsdata"] = b"live-intents-metadata"
    links_prefix = "Payload/Spotify.app/PlugIns/SpotifyGlassLinks.appex/"
    files[links_prefix + "Info.plist"] = appex_plist(
        bundle_id + ".links", "SpotifyGlassLinks", "com.apple.Safari.web-extension", version, build)
    files[links_prefix + "SpotifyGlassLinks"] = thin_macho()
    files[links_prefix + "manifest.json"] = b'{"manifest_version": 3}'
    files[links_prefix + "content.js"] = b"// fixture\n"
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", UserWarning)
        with zipfile.ZipFile(path, "w", compression) as archive:
            for name, data in files.items():
                archive.writestr(name, data)
    return path


def modify_ipa(src, dst, remove=(), replace=None):
    replace = replace or {}
    with zipfile.ZipFile(src) as source, zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED) as target:
        for entry in source.infolist():
            if entry.filename in remove:
                continue
            data = replace.get(entry.filename, source.read(entry.filename))
            target.writestr(entry.filename, data)
    return Path(dst)


def append_zip_entries(src, entries):
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", UserWarning)
        with zipfile.ZipFile(src, "a") as archive:
            for name, data in entries:
                archive.writestr(name, data)


def corrupt_stored_entry(path, target_name):
    data = bytearray(Path(path).read_bytes())
    pos = 0
    while data[pos:pos + 4] == b"PK\x03\x04":
        method = struct.unpack_from("<H", data, pos + 8)[0]
        compressed = struct.unpack_from("<I", data, pos + 18)[0]
        fnlen = struct.unpack_from("<H", data, pos + 26)[0]
        exlen = struct.unpack_from("<H", data, pos + 28)[0]
        name = bytes(data[pos + 30:pos + 30 + fnlen]).decode("utf-8")
        start = pos + 30 + fnlen + exlen
        if name == target_name:
            if method != zipfile.ZIP_STORED:
                raise AssertionError("entry is not stored")
            data[start] ^= 0xFF
            Path(path).write_bytes(data)
            return
        pos = start + compressed
    raise AssertionError("entry not found: " + target_name)


def mark_stored_entry_encrypted(path, target_name):
    """Set the encrypted flag on a stored entry in both the local and central headers."""
    data = bytearray(Path(path).read_bytes())
    found_local = found_central = False
    pos = 0
    while data[pos:pos + 4] == b"PK\x03\x04":
        method = struct.unpack_from("<H", data, pos + 8)[0]
        compressed = struct.unpack_from("<I", data, pos + 18)[0]
        fnlen = struct.unpack_from("<H", data, pos + 26)[0]
        exlen = struct.unpack_from("<H", data, pos + 28)[0]
        name = bytes(data[pos + 30:pos + 30 + fnlen]).decode("utf-8")
        start = pos + 30 + fnlen + exlen
        if name == target_name:
            if method != zipfile.ZIP_STORED:
                raise AssertionError("entry is not stored")
            flags = struct.unpack_from("<H", data, pos + 6)[0] | 1
            struct.pack_into("<H", data, pos + 6, flags)
            found_local = True
        pos = start + compressed
    pos = data.find(b"PK\x01\x02")
    while pos != -1:
        fnlen = struct.unpack_from("<H", data, pos + 28)[0]
        exlen = struct.unpack_from("<H", data, pos + 30)[0]
        cmlen = struct.unpack_from("<H", data, pos + 32)[0]
        name = bytes(data[pos + 46:pos + 46 + fnlen]).decode("utf-8")
        if name == target_name:
            flags = struct.unpack_from("<H", data, pos + 8)[0] | 1
            struct.pack_into("<H", data, pos + 8, flags)
            found_central = True
        pos = data.find(b"PK\x01\x02", pos + 46 + fnlen + exlen + cmlen)
    if not (found_local and found_central):
        raise AssertionError("entry headers not found: " + target_name)
    Path(path).write_bytes(data)


class VerifyCommonTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.common = load_module("sg_verify_common_test", SCRIPTS / "sg_verify_common.py")

    def test_status_model_and_severity(self):
        common = self.common
        report = common.Report("unit")
        report.add("a", common.PASS, "fine")
        report.add("b", common.NOT_APPLICABLE, "diagnostic mode")
        self.assertEqual(report.overall(), common.PASS)
        self.assertEqual(report.exit_code(), 0)
        report.add("c", common.NOT_VERIFIABLE, "unsigned")
        self.assertEqual(report.overall(), common.NOT_VERIFIABLE)
        self.assertEqual(report.exit_code(), 4)
        report.add("d", common.BLOCKED, "gate")
        self.assertEqual(report.overall(), common.BLOCKED)
        self.assertEqual(report.exit_code(), 3)
        report.add("e", common.FAIL, "broken")
        self.assertEqual(report.overall(), common.FAIL)
        self.assertEqual(report.exit_code(), 1)
        counts = report.counts()
        self.assertEqual(counts[common.PASS], 1)
        self.assertEqual(counts[common.FAIL], 1)
        self.assertEqual(counts[common.BLOCKED], 1)
        self.assertEqual(counts[common.NOT_VERIFIABLE], 1)
        self.assertEqual(counts[common.NOT_APPLICABLE], 1)
        rendered = report.render_text()
        self.assertIn("OVERALL: FAIL (exit 1)", rendered)
        payload = report.to_dict()
        self.assertEqual(payload["overall"], common.FAIL)
        self.assertEqual(payload["exit_code"], 1)
        with self.assertRaises(ValueError):
            report.add("bad", "OK")

    def test_thin_fat_macho_parsing_and_entitlements(self):
        common = self.common
        ent = {"application-identifier": "TEAMID.com.spotify.client"}
        image = thin_macho(load_libs=["/usr/lib/libSystem.B.dylib"], weak_libs=["@rpath/weak.dylib"],
                           dylib_id="@rpath/test.dylib", entitlements=ent)
        info = common.macho_info(image)
        self.assertEqual(info["format"], "thin")
        self.assertEqual(info["archs"], ["arm64"])
        slice_info = info["slices"][0]
        self.assertEqual(slice_info["id_dylib"], "@rpath/test.dylib")
        self.assertIn("/usr/lib/libSystem.B.dylib", slice_info["load_dylibs"])
        self.assertIn("@rpath/weak.dylib", slice_info["load_dylibs"])
        self.assertEqual(slice_info["entitlements"], ent)
        self.assertIsNone(slice_info["entitlements_error"])

        x86 = thin_macho(arch="x86_64")
        self.assertEqual(common.macho_info(x86)["archs"], ["x86_64"])
        fat = fat_macho([(CPU_ARM64, 0, image), (CPU_X86_64, 0, x86)])
        fat_info = common.macho_info(fat)
        self.assertEqual(fat_info["format"], "fat")
        self.assertEqual(fat_info["archs"], ["arm64", "x86_64"])
        self.assertEqual(fat_info["slices"][0]["entitlements"], ent)

        empty = common.macho_info(thin_macho(entitlements="empty"))["slices"][0]
        self.assertIsNone(empty["entitlements"])
        self.assertEqual(empty["entitlements_error"], "code signature has no entitlements blob")
        unsigned = common.macho_info(thin_macho(entitlements=None))["slices"][0]
        self.assertIsNone(unsigned["entitlements"])
        self.assertIsNone(unsigned["entitlements_error"])
        corrupt = common.macho_info(thin_macho(entitlements="corrupt"))["slices"][0]
        self.assertIsNone(corrupt["entitlements"])
        self.assertIn("cannot parse entitlements plist", corrupt["entitlements_error"])
        for bad in (b"", b"not a mach-o", image[:20], x86[:20], b"\x00" * 32):
            with self.assertRaises(common.MachOError):
                common.macho_info(bad)

    def test_archive_parser_bsd_names_and_architectures(self):
        common = self.common
        with tempfile.TemporaryDirectory(prefix="phase10-ar-") as temp:
            temp = Path(temp)
            good = temp / "libgood.a"
            good.write_bytes(ar_archive(
                [("a_very_long_member_name_one.o", thin_macho()),
                 ("a_very_long_member_name_two.o", thin_macho(arch="x86_64"))],
                extra_members=[("__.SYMDEF", b"symbol-index-placeholder")]))
            archs, members = common.archive_archs(good)
            self.assertEqual(members, 2)
            self.assertEqual(sorted(archs), ["arm64", "x86_64"])

            single = temp / "libsingle.a"
            single.write_bytes(ar_archive([("member.o", thin_macho())]))
            self.assertEqual(common.archive_archs(single), (["arm64"], 1))

            bad = temp / "libbad.a"
            bad.write_bytes(b"not an archive")
            with self.assertRaises(common.MachOError):
                common.archive_archs(bad)
            truncated = temp / "libtrunc.a"
            truncated.write_bytes(b"!<arch>\n" + b"0" * 20)
            with self.assertRaises(common.MachOError):
                common.archive_archs(truncated)
            empty = temp / "libempty.a"
            empty.write_bytes(ar_archive([], extra_members=[("__.SYMDEF", b"index")]))
            with self.assertRaises(common.MachOError):
                common.archive_archs(empty)

        for library in (ROOT / "vendor" / "audio" / "build" / "ios" / "libsgaudio.a",
                        ROOT / "vendor" / "cloudflare-tunnel" / "build" / "ios"
                        / "libspotium_cloudflare_tunnel.a"):
            if library.is_file():
                archs, members = common.archive_archs(library)
                self.assertIn("arm64", archs, f"{library} lacks arm64")
                self.assertGreater(members, 0)


class IPAVerifierTests(unittest.TestCase):
    def setUp(self):
        self._temp = tempfile.TemporaryDirectory(prefix="phase10-ipa-")
        self.temp = Path(self._temp.name)
        self.overlay = self.temp / "overlay.plist"
        self.overlay.write_bytes(plistlib.dumps(HOST_INFO_BASE))
        self.good = build_ipa(self.temp / "good.ipa")

    def tearDown(self):
        self._temp.cleanup()

    def verify(self, ipa, *extra):
        result = run([sys.executable, VERIFY_IPA, ipa, "--overlay-plist", self.overlay, "--json",
                      *extra], timeout=120)
        try:
            payload = json.loads(result.stdout)
        except json.JSONDecodeError:
            self.fail(f"verifier did not print JSON (rc {result.returncode}):\n{result.stdout}\n{result.stderr}")
        return result, payload

    @staticmethod
    def checks(payload):
        return {check["id"]: check for check in payload["checks"]}

    def test_valid_fixture_passes_every_check(self):
        report_path = self.temp / "report.json"
        result, payload = self.verify(self.good, "--report", report_path)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(payload["overall"], "PASS")
        self.assertEqual(payload["exit_code"], 0)
        self.assertEqual(payload["counts"]["FAIL"], 0)
        self.assertEqual(payload["counts"]["NOT_VERIFIABLE"], 0)
        self.assertEqual(payload["counts"]["BLOCKED"], 0)
        self.assertEqual(payload["counts"]["NOT_APPLICABLE"], 0)
        checks = self.checks(payload)
        for check_id in (
            "archive.readable", "archive.integrity", "archive.paths", "archive.structure", "plist.info",
            "app.bundle_id", "app.version", "app.build", "plist.overlay", "plist.mac_compat", "main.executable",
            "main.architectures", "main.load.spotifyglass", "main.load.appgroups", "tweak.spotifyglass",
            "tweak.appgroups", "extension.IntentsExtension", "extension.NotificationContentExtension",
            "extension.NotificationServiceExtension", "extension.WidgetExtension",
            "widget.load.appgroups", "extension.SpotifyGlassLiveActivity", "extension.SpotifyGlassLinks",
            "extension.SpotifyGlassLinks.resources", "metadata.appintents", "entitlements.main",
            "entitlements.widget", "pixie.engine", "pixie.injection", "pixie.notices",
        ):
            self.assertIn(check_id, checks, f"missing verifier check {check_id}")
            self.assertEqual(checks[check_id]["status"], "PASS", f"{check_id}: {checks[check_id]}")
        import hashlib
        digest = hashlib.sha256(self.good.read_bytes()).hexdigest()
        self.assertEqual(payload["summary"]["sha256"], digest)
        self.assertEqual(payload["summary"]["size_bytes"], self.good.stat().st_size)
        self.assertEqual(payload["summary"]["bundle_id"], "com.spotify.client")
        self.assertEqual(payload["summary"]["spotify_version"], "9.2.4")
        saved = json.loads(report_path.read_text(encoding="utf-8"))
        self.assertEqual(saved["overall"], "PASS")
        self.assertEqual(saved["summary"]["sha256"], digest)

    def test_mac_compat_policy_failures(self):
        base = {
            "CFBundleIdentifier": "com.spotify.client",
            "CFBundleShortVersionString": "9.2.4",
            "CFBundleVersion": "920402656",
            "CFBundleExecutable": "Spotify",
            **HOST_INFO_BASE,
        }
        variants = {
            "fullscreen": {**base, "UIRequiresFullScreen": True},
            "no_indirect_input": {**base, "UIApplicationSupportsIndirectInputEvents": False},
            "iphone_only": {**base, "UIDeviceFamily": [1]},
            "portrait_ipad_only": {**base, "UISupportedInterfaceOrientations~ipad": ["UIInterfaceOrientationPortrait"]},
            "old_macos": {**base, "LSMinimumSystemVersion": "10.15"},
            "missing_macos_minimum": {k: v for k, v in base.items() if k != "LSMinimumSystemVersion"},
        }
        for name, info in variants.items():
            with self.subTest(case=name):
                bad = self.temp / f"mac-{name}.ipa"
                modify_ipa(self.good, bad, replace={"Payload/Spotify.app/Info.plist": plistlib.dumps(info)})
                result, payload = self.verify(bad)
                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                check = self.checks(payload)["plist.mac_compat"]
                self.assertEqual(check["status"], "FAIL", check)

    def test_no_pixie_is_explicitly_diagnostic(self):
        no_pixie = build_ipa(self.temp / "nopixie.ipa", include_pixie=False)
        result, payload = self.verify(no_pixie, "--no-pixie")
        self.assertEqual(result.returncode, 0, result.stdout)
        checks = self.checks(payload)
        for check_id in ("pixie.engine", "pixie.injection", "pixie.notices"):
            self.assertEqual(checks[check_id]["status"], "NOT_APPLICABLE")
        self.assertEqual(payload["overall"], "PASS")

        result, payload = self.verify(no_pixie)
        self.assertEqual(result.returncode, 1, "normal builds must require Pixie")
        checks = self.checks(payload)
        for check_id in ("pixie.engine", "pixie.injection", "pixie.notices"):
            self.assertEqual(checks[check_id]["status"], "FAIL")

    def test_missing_components_fail(self):
        replaced = self.temp / "missing-load.ipa"
        modify_ipa(self.good, replaced, replace={
            "Payload/Spotify.app/Spotify": thin_macho(
                load_libs=["@rpath/spotifyglass.dylib"],
                entitlements=MAIN_ENTITLEMENTS),
        })
        result, payload = self.verify(replaced)
        self.assertEqual(result.returncode, 1)
        checks = self.checks(payload)
        self.assertEqual(checks["main.load.appgroups"]["status"], "FAIL")
        self.assertEqual(checks["main.load.spotifyglass"]["status"], "PASS")

        trimmed = self.temp / "trimmed.ipa"
        modify_ipa(self.good, trimmed, remove=(
            "Payload/Spotify.app/PlugIns/IntentsExtension.appex/Info.plist",
            "Payload/Spotify.app/PlugIns/SpotifyGlassLinks.appex/content.js",
            "Payload/Spotify.app/Metadata.appintents/extract.actionsdata",
        ))
        result, payload = self.verify(trimmed)
        self.assertEqual(result.returncode, 1)
        checks = self.checks(payload)
        self.assertEqual(checks["extension.IntentsExtension"]["status"], "FAIL")
        self.assertEqual(checks["extension.SpotifyGlassLinks.resources"]["status"], "FAIL")
        self.assertEqual(checks["metadata.appintents"]["status"], "FAIL")
        self.assertEqual(checks["extension.NotificationServiceExtension"]["status"], "PASS")

        no_main = self.temp / "no-main.ipa"
        modify_ipa(self.good, no_main, remove=("Payload/Spotify.app/Spotify",))
        result, payload = self.verify(no_main)
        self.assertEqual(result.returncode, 1)
        checks = self.checks(payload)
        self.assertEqual(checks["main.executable"]["status"], "FAIL")
        self.assertEqual(checks["main.architectures"]["status"], "FAIL")
        self.assertEqual(checks["entitlements.main"]["status"], "NOT_VERIFIABLE")
        for check_id in ("main.load.spotifyglass", "main.load.appgroups", "pixie.injection"):
            self.assertEqual(checks[check_id]["status"], "NOT_VERIFIABLE", check_id)

    def test_entitlement_statuses(self):
        unsigned = build_ipa(self.temp / "unsigned-main.ipa", sign_main=None)
        result, payload = self.verify(unsigned)
        self.assertEqual(result.returncode, 4)
        self.assertEqual(payload["overall"], "NOT_VERIFIABLE")
        self.assertEqual(self.checks(payload)["entitlements.main"]["status"], "NOT_VERIFIABLE")
        self.assertIn("signed build", self.checks(payload)["entitlements.main"]["detail"])

        empty_blob = build_ipa(self.temp / "empty-blob.ipa", sign_main="empty")
        result, payload = self.verify(empty_blob)
        self.assertEqual(result.returncode, 4)
        self.assertEqual(self.checks(payload)["entitlements.main"]["status"], "NOT_VERIFIABLE")

        corrupt = build_ipa(self.temp / "corrupt-ents.ipa", sign_main="corrupt")
        result, payload = self.verify(corrupt)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(payload["overall"], "FAIL")
        self.assertEqual(self.checks(payload)["entitlements.main"]["status"], "FAIL")

        wrong_groups = dict(MAIN_ENTITLEMENTS)
        wrong_groups["com.apple.security.application-groups"] = [
            "group.com.spotify.client.notification"]
        missing_group = build_ipa(self.temp / "missing-group.ipa", main_entitlements=wrong_groups)
        result, payload = self.verify(missing_group)
        self.assertEqual(result.returncode, 1)
        check = self.checks(payload)["entitlements.main"]
        self.assertEqual(check["status"], "FAIL")
        self.assertIn("widget", check["detail"])

        widget_unsigned = build_ipa(self.temp / "widget-unsigned.ipa", widget_sign=None)
        result, payload = self.verify(widget_unsigned)
        self.assertEqual(result.returncode, 4)
        checks = self.checks(payload)
        self.assertEqual(checks["entitlements.main"]["status"], "PASS")
        self.assertEqual(checks["entitlements.widget"]["status"], "NOT_VERIFIABLE")

        bad_widget = dict(WIDGET_ENTITLEMENTS)
        bad_widget["com.apple.security.application-groups"] = []
        widget_bad = build_ipa(self.temp / "widget-bad.ipa", widget_entitlements=bad_widget)
        result, payload = self.verify(widget_bad)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.checks(payload)["entitlements.widget"]["status"], "FAIL")

    def test_924_entitlements_do_not_require_928_localfiles_group(self):
        # Clean 9.2.4 and Chroma 1.2.0 carry only notification + widget; localfiles is a
        # 9.2.8 stock group tied to LocalFilesShareExtension.
        groups_924 = dict(MAIN_ENTITLEMENTS)
        groups_924["com.apple.security.application-groups"] = [
            "group.com.spotify.client.notification",
            "group.com.spotify.client.widget",
        ]
        ipa = build_ipa(self.temp / "924-groups.ipa", main_entitlements=groups_924)
        result, payload = self.verify(ipa)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.checks(payload)["entitlements.main"]["status"], "PASS")
        self.assertEqual(payload["overall"], "PASS")

    def test_version_bundle_and_architecture(self):
        unsupported = build_ipa(self.temp / "v928.ipa", version="9.2.8", build="920802985")
        result, payload = self.verify(unsupported)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.checks(payload)["app.version"]["status"], "FAIL")

        legacy = build_ipa(self.temp / "v9190.ipa", version="9.1.90", build="919001234")
        result, payload = self.verify(legacy)
        self.assertEqual(result.returncode, 4)
        self.assertEqual(payload["overall"], "NOT_VERIFIABLE")
        self.assertEqual(self.checks(payload)["app.version"]["status"], "NOT_VERIFIABLE")

        wrong_bundle = build_ipa(self.temp / "wrong-bundle.ipa", bundle_id="com.other.client")
        result, payload = self.verify(wrong_bundle)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.checks(payload)["app.bundle_id"]["status"], "FAIL")

        wrong_arch = build_ipa(self.temp / "x86.ipa", main_arch="x86_64")
        result, payload = self.verify(wrong_arch)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.checks(payload)["main.architectures"]["status"], "FAIL")

    def test_archive_errors_duplicates_and_unsafe_paths(self):
        missing_result, missing_payload = self.verify(self.temp / "does-not-exist.ipa")
        self.assertEqual(missing_result.returncode, 1)
        self.assertEqual(self.checks(missing_payload)["archive.readable"]["status"], "FAIL")

        empty = self.temp / "empty.ipa"
        empty.write_bytes(b"")
        result, payload = self.verify(empty)
        self.assertEqual(result.returncode, 1)
        self.assertIn("empty", self.checks(payload)["archive.readable"]["detail"])

        garbage = self.temp / "garbage.ipa"
        garbage.write_bytes(b"not a zip at all")
        result, payload = self.verify(garbage)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.checks(payload)["archive.readable"]["status"], "FAIL")

        no_host = self.temp / "no-host.ipa"
        with zipfile.ZipFile(no_host, "w") as archive:
            archive.writestr("hello.txt", "x")
        result, payload = self.verify(no_host)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.checks(payload)["archive.structure"]["status"], "FAIL")

        stored = build_ipa(self.temp / "stored.ipa", compression=zipfile.ZIP_STORED)
        corrupt_stored_entry(stored, "Payload/Spotify.app/PlugIns/SpotifyGlassLinks.appex/content.js")
        result, payload = self.verify(stored)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.checks(payload)["archive.integrity"]["status"], "FAIL")
        self.assertIn("CRC failure", self.checks(payload)["archive.integrity"]["detail"])

        corrupt_plist = build_ipa(self.temp / "corrupt-plist.ipa", compression=zipfile.ZIP_STORED)
        corrupt_stored_entry(corrupt_plist, "Payload/Spotify.app/Info.plist")
        result, payload = self.verify(corrupt_plist)
        self.assertEqual(result.returncode, 1)
        self.assertNotIn("Traceback", result.stderr)
        checks = self.checks(payload)
        self.assertEqual(checks["archive.integrity"]["status"], "FAIL")
        self.assertEqual(checks["plist.info"]["status"], "FAIL")
        self.assertIn("cannot read", checks["plist.info"]["detail"].lower())

        encrypted = build_ipa(self.temp / "encrypted-plist.ipa", compression=zipfile.ZIP_STORED)
        mark_stored_entry_encrypted(encrypted, "Payload/Spotify.app/Info.plist")
        result, payload = self.verify(encrypted)
        self.assertEqual(result.returncode, 1)
        self.assertNotIn("Traceback", result.stderr)
        checks = self.checks(payload)
        self.assertEqual(checks["archive.integrity"]["status"], "FAIL")
        self.assertEqual(checks["plist.info"]["status"], "FAIL")

        duplicate = self.temp / "duplicate.ipa"
        shutil.copy2(self.good, duplicate)
        append_zip_entries(duplicate, [("Payload/Spotify.app/Info.plist",
                                        plistlib.dumps({"CFBundleIdentifier": "com.spotify.client"}))])
        result, payload = self.verify(duplicate)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.checks(payload)["archive.integrity"]["status"], "FAIL")
        self.assertIn("duplicate entries", self.checks(payload)["archive.integrity"]["detail"])

        unsafe = self.temp / "unsafe.ipa"
        shutil.copy2(self.good, unsafe)
        append_zip_entries(unsafe, [("../escape.txt", b"x")])
        result, payload = self.verify(unsafe)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.checks(payload)["archive.paths"]["status"], "FAIL")


class PreflightTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.pf = load_module("verify_preflight_test", VERIFY_PREFLIGHT)
        cls.common = load_module("sg_verify_common_pf_test", SCRIPTS / "sg_verify_common.py")

    def setUp(self):
        self._temp = tempfile.TemporaryDirectory(prefix="phase10-preflight-")
        self.temp = Path(self._temp.name)
        self.good = build_ipa(self.temp / "good.ipa")

    def tearDown(self):
        self._temp.cleanup()

    def report(self):
        return self.common.Report("preflight", artifact="fixture")

    def by_id(self, report):
        return {check["id"]: check for check in report.checks}

    def test_target_parsing_statuses(self):
        report = self.report()
        target = self.pf.parse_target_ipa(str(self.good), "com.spotify.client", "arm64", report)
        self.assertIsNotNone(target)
        self.assertEqual(report.overall(), "PASS")
        self.assertEqual(target["version"], "9.2.4")

        bad_version = build_ipa(self.temp / "v928.ipa", version="9.2.8", build="920802985")
        report = self.report()
        self.pf.parse_target_ipa(str(bad_version), "com.spotify.client", "arm64", report)
        self.assertEqual(self.by_id(report)["target.spotify_version"]["status"], "FAIL")
        self.assertEqual(report.overall(), "FAIL")

        legacy = build_ipa(self.temp / "v9190.ipa", version="9.1.90", build="919001234")
        report = self.report()
        self.pf.parse_target_ipa(str(legacy), "com.spotify.client", "arm64", report)
        self.assertEqual(self.by_id(report)["target.spotify_version"]["status"], "NOT_VERIFIABLE")
        self.assertEqual(report.overall(), "NOT_VERIFIABLE")

        wrong_bundle = build_ipa(self.temp / "wrong.ipa", bundle_id="com.other.client")
        report = self.report()
        self.pf.parse_target_ipa(str(wrong_bundle), "com.spotify.client", "arm64", report)
        self.assertEqual(self.by_id(report)["target.bundle_id"]["status"], "FAIL")

        wrong_arch = build_ipa(self.temp / "x86.ipa", main_arch="x86_64")
        report = self.report()
        self.pf.parse_target_ipa(str(wrong_arch), "com.spotify.client", "arm64", report)
        self.assertEqual(self.by_id(report)["target.architecture"]["status"], "FAIL")

        report = self.report()
        self.assertIsNone(self.pf.parse_target_ipa(str(self.temp / "missing.ipa"),
                                                   "com.spotify.client", "arm64", report))
        self.assertEqual(self.by_id(report)["target.ipa.readable"]["status"], "FAIL")
        garbage = self.temp / "garbage.ipa"
        garbage.write_bytes(b"not a zip")
        report = self.report()
        self.pf.parse_target_ipa(str(garbage), "com.spotify.client", "arm64", report)
        self.assertEqual(self.by_id(report)["target.ipa.readable"]["status"], "FAIL")

    def test_dependency_archives_and_pixie_modes(self):
        good_lib = self.temp / "libarm64.a"
        good_lib.write_bytes(ar_archive([("one.o", thin_macho()), ("two.o", thin_macho())]))
        wrong_lib = self.temp / "libx86.a"
        wrong_lib.write_bytes(ar_archive([("one.o", thin_macho(arch="x86_64"))]))
        garbage_lib = self.temp / "not-an-archive.a"
        garbage_lib.write_bytes(b"garbage")

        report = self.report()
        target = {"version": "9.2.4"}
        self.pf.check_dependencies(report, "arm64", str(good_lib), str(good_lib),
                                   str(ROOT / "vendor" / "vitrine-pixie"), False, target, str(self.good))
        checks = self.by_id(report)
        self.assertEqual(checks["dependency.audio_lib"]["status"], "PASS")
        self.assertIn("2 members", checks["dependency.audio_lib"]["detail"])
        self.assertIn("arm64", checks["dependency.audio_lib"]["detail"])
        self.assertEqual(checks["dependency.tunnel_lib"]["status"], "PASS")
        self.assertEqual(checks["dependency.project"]["status"], "PASS")
        self.assertEqual(checks["pixie.prerequisites"]["status"], "NOT_APPLICABLE")
        self.assertEqual(checks["pixie.target_profile"]["status"], "NOT_APPLICABLE")
        self.assertEqual(report.overall(), "PASS")

        report = self.report()
        self.pf.check_dependencies(report, "arm64", str(wrong_lib), str(garbage_lib),
                                   str(ROOT / "vendor" / "vitrine-pixie"), False, target, str(self.good))
        checks = self.by_id(report)
        self.assertEqual(checks["dependency.audio_lib"]["status"], "FAIL")
        self.assertIn("do not include arm64", checks["dependency.audio_lib"]["detail"])
        self.assertEqual(checks["dependency.tunnel_lib"]["status"], "FAIL")
        self.assertIn("not a readable Mach-O archive", checks["dependency.tunnel_lib"]["detail"])

        report = self.report()
        with mock.patch.object(self.pf, "library_build_prerequisites", return_value=[]):
            self.pf.check_dependencies(report, "arm64", str(self.temp / "missing.a"), str(self.temp / "missing2.a"),
                                       str(ROOT / "vendor" / "vitrine-pixie"), False, target, str(self.good))
        checks = self.by_id(report)
        self.assertEqual(checks["dependency.audio_lib"]["status"], "NOT_APPLICABLE")
        self.assertIn("prerequisites are present", checks["dependency.audio_lib"]["detail"])
        self.assertEqual(checks["dependency.tunnel_lib"]["status"], "NOT_APPLICABLE")

        report = self.report()
        self.pf.check_dependencies(report, "arm64", str(good_lib), str(good_lib),
                                   str(self.temp / "no-pixie-dir"), True, target, str(self.good))
        checks = self.by_id(report)
        self.assertEqual(checks["pixie.prerequisites"]["status"], "FAIL")
        self.assertEqual(checks["pixie.target_profile"]["status"], "NOT_APPLICABLE")

    def test_missing_library_build_prerequisites(self):
        target = {"version": "9.2.4"}
        report = self.report()
        with mock.patch.object(self.pf, "library_build_prerequisites", return_value=["cargo (Rust 1.86+) not found"]):
            self.pf.check_dependencies(report, "arm64", str(self.temp / "missing.a"),
                                       str(self.temp / "missing2.a"),
                                       str(ROOT / "vendor" / "vitrine-pixie"), False, target, str(self.good))
        checks = self.by_id(report)
        self.assertEqual(checks["dependency.audio_lib"]["status"], "FAIL")
        self.assertIn("cannot be built", checks["dependency.audio_lib"]["detail"])
        self.assertEqual(checks["dependency.tunnel_lib"]["status"], "FAIL")
        self.assertEqual(report.overall(), "FAIL")

    def test_pixie_profile_selection_statuses(self):
        good_lib = self.temp / "libarm64.a"
        good_lib.write_bytes(ar_archive([("one.o", thin_macho())]))
        captured = {}
        good_profile = {
            "id": "discovered-spotify-9.2.4-d7a6a3ae1b3a3f7c9f9029d39340d28e",
            "spotify_version": "9.2.4",
            "spotify_build": "920402656",
            "uuid": "d7a6a3ae1b3a3f7c9f9029d39340d28e",
            "pixie_version": "1.5",
            "native": {"setter": "0x1"},
            "groups": {"transport": ["Spotify/Transport.m"]},
        }

        def fake_run(args, timeout=30, env=None):
            captured["args"] = [str(a) for a in args]
            profile = Path(args[args.index("--profile-out") + 1])
            profile.write_text(json.dumps(good_profile), encoding="utf-8")
            return SimpleNamespace(returncode=0, stdout="", stderr="")

        with mock.patch.object(self.pf, "run_command", side_effect=fake_run):
            report = self.report()
            self.pf.check_dependencies(report, "arm64", good_lib, good_lib,
                                       str(ROOT / "vendor" / "vitrine-pixie"), True,
                                       {"version": "9.2.4"}, str(self.good))
        checks = self.by_id(report)
        self.assertEqual(checks["pixie.prerequisites"]["status"], "PASS")
        self.assertEqual(checks["pixie.target_profile"]["status"], "PASS")
        self.assertIn("select_target.py", " ".join(captured["args"]))
        self.assertIn("--profile-out", captured["args"])
        self.assertEqual(report.overall(), "PASS")

        for bad_profile in ({}, dict(good_profile, spotify_version="9.2.8")):
            def fake_bad_run(args, timeout=30, env=None, value=bad_profile):
                profile = Path(args[args.index("--profile-out") + 1])
                profile.write_text(json.dumps(value), encoding="utf-8")
                return SimpleNamespace(returncode=0, stdout="", stderr="")
            with mock.patch.object(self.pf, "run_command", side_effect=fake_bad_run):
                report = self.report()
                self.pf.check_dependencies(report, "arm64", good_lib, good_lib,
                                           str(ROOT / "vendor" / "vitrine-pixie"), True,
                                           {"version": "9.2.4"}, str(self.good))
            self.assertEqual(self.by_id(report)["pixie.target_profile"]["status"], "FAIL")
            self.assertEqual(report.overall(), "FAIL")

        with mock.patch.object(self.pf, "run_command",
                               return_value=SimpleNamespace(returncode=3, stdout="", stderr="no profile")):
            report = self.report()
            self.pf.check_dependencies(report, "arm64", good_lib, good_lib,
                                       str(ROOT / "vendor" / "vitrine-pixie"), True,
                                       {"version": "9.2.4"}, str(self.good))
        self.assertEqual(self.by_id(report)["pixie.target_profile"]["status"], "BLOCKED")
        self.assertEqual(report.overall(), "BLOCKED")
        self.assertEqual(report.exit_code(), 3)

        with mock.patch.object(self.pf, "run_command",
                               return_value=SimpleNamespace(returncode=1, stdout="", stderr="bad profile")):
            report = self.report()
            self.pf.check_dependencies(report, "arm64", good_lib, good_lib,
                                       str(ROOT / "vendor" / "vitrine-pixie"), True,
                                       {"version": "9.2.4"}, str(self.good))
        self.assertEqual(self.by_id(report)["pixie.target_profile"]["status"], "FAIL")
        self.assertEqual(report.overall(), "FAIL")

    def test_host_checks_are_ready(self):
        report = self.report()
        self.pf.check_host_and_tools(report)
        checks = self.by_id(report)
        self.assertEqual(checks["host.system"]["status"], "PASS")
        self.assertEqual(checks["host.architecture"]["status"], "PASS")
        for tool in ("python3", "gmake", "ldid", "dpkg-deb", "cyan", "unzip", "plutil", "xcrun", "codesign"):
            self.assertEqual(checks["tool." + tool]["status"], "PASS", f"{tool}: {checks['tool.' + tool]}")
        self.assertEqual(checks["tool.swiftc"]["status"], "PASS", checks["tool.swiftc"]["detail"])

    def test_missing_swiftc_fails_and_theos_sdk_fallback(self):
        with mock.patch.object(self.pf, "xcrun_value", return_value=(None, "no Swift compiler")):
            report = self.report()
            self.pf.check_host_and_tools(report)
        self.assertEqual(self.by_id(report)["tool.swiftc"]["status"], "FAIL")
        self.assertIn("Live Activity", self.by_id(report)["tool.swiftc"]["detail"])

        theos = self.temp / "theos-fallback"
        sdk = theos / "sdks" / "iPhoneOS26.4.sdk"
        sdk.mkdir(parents=True)
        (sdk / "SDKSettings.plist").write_bytes(plistlib.dumps({"Version": "26.4"}))
        old_sdk = self.temp / "iPhoneOS18.0.sdk"
        old_sdk.mkdir()
        captured = {}

        def fake_xcrun(*args):
            if args == ("--sdk", "iphoneos", "--show-sdk-path"):
                return str(old_sdk), ""
            if args == ("--sdk", "iphoneos", "--show-sdk-version"):
                return "18.0", ""
            if args == ("--sdk", "iphoneos", "--find", "clang"):
                return "/usr/bin/clang", ""
            return None, "unexpected xcrun call"

        def fake_run(args, timeout=30, env=None):
            captured["args"] = [str(a) for a in args]
            output = Path(args[args.index("-o") + 1])
            output.write_bytes(thin_macho(arch="arm64", filetype=6))
            return SimpleNamespace(returncode=0, stdout="", stderr="")

        with mock.patch.object(self.pf, "xcrun_value", side_effect=fake_xcrun), \
                mock.patch.object(self.pf, "run_command", side_effect=fake_run):
            report = self.report()
            self.pf.check_sdk_and_compiler(report, "arm64", str(theos))
        checks = self.by_id(report)
        self.assertEqual(checks["sdk.iphoneos"]["status"], "PASS")
        self.assertIn("26.4", checks["sdk.iphoneos"]["detail"])
        self.assertIn("Theos", checks["sdk.iphoneos"]["detail"])
        self.assertIn(str(sdk), checks["sdk.iphoneos"]["detail"])
        self.assertEqual(checks["toolchain.compiler_linker"]["status"], "PASS")
        self.assertIn("-isysroot", captured["args"])
        self.assertEqual(captured["args"][captured["args"].index("-isysroot") + 1], str(sdk))

    def test_cli_synthetic_no_pixie(self):
        good_lib = self.temp / "cli-libarm64.a"
        good_lib.write_bytes(ar_archive([("one.o", thin_macho())]))
        result = run([sys.executable, VERIFY_PREFLIGHT, self.good, "--no-pixie",
                      "--audio-lib", good_lib, "--tunnel-lib", good_lib, "--json"], timeout=180)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        payload = json.loads(result.stdout)
        checks = {check["id"]: check for check in payload["checks"]}
        self.assertEqual(payload["overall"], "PASS")
        for check_id in ("target.ipa.readable", "target.bundle_id", "target.spotify_version",
                         "target.architecture", "sdk.iphoneos", "toolchain.compiler_linker",
                         "dependency.project", "dependency.audio_lib", "dependency.tunnel_lib"):
            self.assertEqual(checks[check_id]["status"], "PASS", f"{check_id}: {checks[check_id]}")
        for check_id in ("pixie.prerequisites", "pixie.target_profile"):
            self.assertEqual(checks[check_id]["status"], "NOT_APPLICABLE")

    def test_reference_preflight_and_pipeline_check(self):
        if not CLEAN_924.is_file():
            self.skipTest("clean Spotify 9.2.4 reference IPA is not present")
        result = run([sys.executable, VERIFY_PREFLIGHT, CLEAN_924, "--require-pixie", "--json"], timeout=300)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        payload = json.loads(result.stdout)
        checks = {check["id"]: check for check in payload["checks"]}
        self.assertEqual(payload["overall"], "PASS")
        self.assertEqual(checks["target.spotify_version"]["status"], "PASS")
        self.assertEqual(checks["toolchain.compiler_linker"]["status"], "PASS")
        self.assertEqual(checks["pixie.prerequisites"]["status"], "PASS")
        self.assertEqual(checks["pixie.target_profile"]["status"], "PASS")

        before = set(os.listdir(ROOT / "out")) if (ROOT / "out").is_dir() else None
        env = dict(os.environ, THEOS=os.environ.get("THEOS", str(Path.home() / "theos")))
        result = run(["sh", "scripts/pipeline.sh", CLEAN_924, "--no-flex", "--check"], timeout=300, env=env)
        self.assertEqual(result.returncode, 3, result.stdout + "\n" + result.stderr)
        self.assertIn("foundation: BLOCKED (status 3)", result.stdout)
        self.assertIn("preflight: BLOCKED (status 3)", result.stderr)
        self.assertIn("OVERALL: PASS (exit 0)", result.stdout)
        self.assertIn("toolchain.compiler_linker", result.stdout)
        self.assertIn("pixie.target_profile", result.stdout)
        after = set(os.listdir(ROOT / "out")) if (ROOT / "out").is_dir() else None
        if before is not None:
            self.assertEqual(before, after, "pipeline --check must not write an IPA")


class PipelineAndCompatibilityTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.common = load_module("sg_verify_common_pipeline_test", SCRIPTS / "sg_verify_common.py")

    def test_pipeline_script_order_and_syntax(self):
        pipeline = read(SCRIPTS / "pipeline.sh")
        flat = " ".join(pipeline.split())
        self.assertLess(pipeline.index('echo "==> checking foundation'), pipeline.index("verify-foundation.py"))
        self.assertLess(pipeline.index("verify-preflight.py"), pipeline.index("need gmake"))
        self.assertLess(pipeline.index("verify-ipa.py"), pipeline.index("check-publishable.sh"))
        self.assertLess(pipeline.index("check-publishable.sh"), pipeline.index('mv -f "$WORK_OUT" "$OUT"'))
        self.assertIn('VERIFY_ARGS=(--expected-bundle-id "${BUNDLE_ID:-com.spotify.client}" '
                      '--report "$STAGE/verify-ipa-report.json")', flat)
        self.assertIn("if [ \"$WITH_PIXIE\" = 1 ]; then VERIFY_ARGS+=(--require-pixie) "
                      "else VERIFY_ARGS+=(--no-pixie) fi", flat)
        self.assertIn("if [ \"$WITH_PIXIE\" = 1 ]; then PREFLIGHT_ARGS+=(--require-pixie) "
                      "else PREFLIGHT_ARGS+=(--no-pixie) fi", flat)
        self.assertIn("final IPA verification failed (status $VERIFY_STATUS); no IPA was written to $OUT",
                      flat)
        check_section = pipeline.split('if [ "$CHECK" = 1 ]', 1)[1].split("\nfi\n", 1)[0]
        self.assertIn("verify-preflight.py", check_section)
        self.assertNotIn("checking foundation", check_section, "check output still reports the gate first")
        self.assertGreater(pipeline.index("checking foundation"), 0)
        syntax = run(["bash", "-n", SCRIPTS / "pipeline.sh"])
        self.assertEqual(syntax.returncode, 0, syntax.stderr)
        syntax = run(["bash", "-n", SCRIPTS / "check-publishable.sh"])
        self.assertEqual(syntax.returncode, 0, syntax.stderr)
        compile_result = run([sys.executable, "-m", "py_compile", SCRIPTS / "sg_verify_common.py",
                              VERIFY_IPA, VERIFY_PREFLIGHT])
        self.assertEqual(compile_result.returncode, 0, compile_result.stderr)

    def test_pipeline_final_verifier_failure_blocks_publish(self):
        with tempfile.TemporaryDirectory(prefix="phase10-pipeline-") as temp_dir:
            temp = Path(temp_dir)
            (temp / "scripts").mkdir()
            shutil.copy2(ROOT / "scripts" / "pipeline.sh", temp / "scripts" / "pipeline.sh")
            (temp / "version.txt").write_text("3.6.2\n", encoding="utf-8")
            (temp / "out").mkdir()
            existing = temp / "out" / "Spotium-3.6.2.ipa"
            existing.write_bytes(b"previous-final-ipa")
            (temp / "tweak" / "Sources" / "Shared" / "Flags").mkdir(parents=True)
            (temp / "tweak" / "Sources" / "Shared" / "Flags" / "SGFlagList.m").write_text("// fixture\n")
            (temp / "theos" / "sdks" / "iPhoneOS26.0.sdk").mkdir(parents=True)
            bin_dir = temp / "bin"
            bin_dir.mkdir()
            marker = temp / "publish-ran"
            for name in ("ldid", "dpkg-deb"):
                path = bin_dir / name
                path.write_text("#!/bin/sh\nexit 0\n")
                path.chmod(0o755)
            gmake = bin_dir / "gmake"
            gmake.write_text("#!/bin/sh\nmkdir -p '%s/tweak/packages'\nprintf 'fake-deb\\n' > '%s/tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb'\n"
                             % (temp, temp))
            gmake.chmod(0o755)
            cyan = bin_dir / "cyan"
            cyan.write_text("#!/usr/bin/env python3\nimport shutil, sys\na=sys.argv\n"
                            "shutil.copyfile(a[a.index('-i')+1], a[a.index('-o')+1])\n")
            cyan.chmod(0o755)
            xcrun = bin_dir / "xcrun"
            xcrun.write_text("#!/usr/bin/env python3\nimport sys\na=sys.argv[1:]\n"
                             "if '--find' in a:\n    print('/usr/bin/fake-tool')\n"
                             "elif '-o' in a:\n    open(a[a.index('-o')+1], 'wb').write(b'fake')\n"
                             "else:\n    print('/tmp/fake-sdk')\n")
            xcrun.chmod(0o755)
            readlink = bin_dir / "readlink"
            readlink.write_text("#!/usr/bin/env python3\nimport os, sys\nif len(sys.argv)>2 and sys.argv[1]=='-f': print(os.path.realpath(sys.argv[2]))\nelse: print(sys.argv[-1])\n")
            readlink.chmod(0o755)
            (temp / "scripts" / "verify-foundation.py").write_text("#!/usr/bin/env python3\nimport sys\nsys.exit(0)\n")
            (temp / "scripts" / "verify-preflight.py").write_text("#!/usr/bin/env python3\nimport sys\nsys.exit(0)\n")
            (temp / "scripts" / "verify-ipa.py").write_text(
                "#!/usr/bin/env python3\nimport sys\nprint('simulated final verifier failure', file=sys.stderr)\nsys.exit(1)\n")
            (temp / "scripts" / "check-publishable.sh").write_text(
                "#!/bin/sh\ntouch '%s'\nexit 0\n" % marker)
            (temp / "scripts" / "build-extension.sh").write_text(
                "#!/bin/sh\nmkdir -p \"$2/SpotifyGlassLiveActivity.appex\" \"$2/app/Metadata.appintents\"\n"
                "printf x > \"$2/SpotifyGlassLiveActivity.appex/Info.plist\"\n"
                "printf x > \"$2/app/Metadata.appintents/extract.actionsdata\"\n")
            (temp / "scripts" / "build-safari-extension.sh").write_text(
                "#!/bin/sh\nmkdir -p \"$2/SpotifyGlassLinks.appex\"\n")
            (temp / "scripts" / "insert-dylib.py").write_text("#!/usr/bin/env python3\nimport sys\nsys.exit(0)\n")
            (temp / "scripts" / "merge-appintents.py").write_text("#!/usr/bin/env python3\nimport sys\nsys.exit(0)\n")
            for script in ("build-extension.sh", "build-safari-extension.sh", "insert-dylib.py",
                           "merge-appintents.py"):
                (temp / "scripts" / script).chmod(0o755)
            ipa = temp / "input.ipa"
            with zipfile.ZipFile(ipa, "w") as archive:
                archive.writestr("Payload/Spotify.app/Info.plist", plistlib.dumps({
                    "CFBundleShortVersionString": "9.2.4", "CFBundleVersion": "920402656",
                    "CFBundleIdentifier": "com.spotify.client"}))
            env = dict(os.environ, THEOS=str(temp / "theos"), PATH=f"{bin_dir}:{os.environ['PATH']}")
            result = run(["bash", str(temp / "scripts" / "pipeline.sh"), str(ipa), "--no-icon", "--no-pixie"],
                         env=env, timeout=120)
            self.assertNotEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("final IPA verification failed (status 1); no IPA was written", result.stderr)
            self.assertIn("simulated final verifier failure", result.stderr)
            self.assertFalse(marker.exists(), "check-publishable.sh must not run after verifier failure")
            self.assertEqual(existing.read_bytes(), b"previous-final-ipa", "existing final IPA was modified")
            self.assertEqual(list((temp / "out").glob(".spotium-stage.*")), [], "stage directory not cleaned")

    def test_logos_hooks_for_absent_classes_are_guarded(self):
        logos = Path(os.environ.get("THEOS", str(Path.home() / "theos"))) / "bin" / "logos.pl"
        if not logos.exists():
            self.skipTest("Theos logos.pl is not present")
        allowed_unguarded = {"SPTEsperantoPlayer", "MPNowPlayingInfoCenter"}
        files = [SOURCES / "Shared/Gestures/Gestures.x",
                 SOURCES / "Shared/ArtistBlock/ArtistSkip.x",
                 SOURCES / "Shared/HeadGestures/HeadGestures.x"]
        for source in files:
            text = read(source)
            result = run([logos, source], timeout=60)
            self.assertEqual(result.returncode, 0, f"logos failed for {source}: {result.stderr}")
            hook_count = text.count("\n%hook ") + (1 if text.startswith("%hook ") else 0)
            generated = result.stdout
            self.assertEqual(generated.count("MSHookMessageEx("), hook_count,
                             f"{source}: generated hook count differs")
            for line in generated.splitlines():
                if "MSHookMessageEx(" not in line:
                    continue
                if "NSClassFromString(" in line:
                    continue
                # Ungrouped hooks share a line; only system/present classes may be unguarded.
                self.assertTrue(any(cls in line for cls in allowed_unguarded),
                                f"{source}: unguarded hook line: {line[:200]}")
                for cls in re.findall(r'_logos_class\$[^$\s]+\$([A-Za-z0-9_]+)', line):
                    self.assertIn(cls, allowed_unguarded,
                                  f"{source}: unguarded hook for absent class {cls}")
            for cls in ("SPTNowPlayingPlaybackControllerImplementation", "SPTCollectionPlatformImplementation",
                        "_TtC23Collection_PlatformImpl27CollectionPlatformMigration"):
                if cls in text:
                    guarded = f'if (NSClassFromString(@"{cls}")) %init('
                    self.assertIn(guarded, text, f"{source}: {cls} is not conditionally initialised")

    def test_9_2_4_static_compatibility_evidence(self):
        if not CLEAN_924.is_file():
            self.skipTest("clean Spotify 9.2.4 reference IPA is not present")
        with zipfile.ZipFile(CLEAN_924) as archive:
            blob = archive.read("Payload/Spotify.app/Spotify")
        present = [
            b"SPTEsperantoPlayer",
            b"_TtC23Collection_PlatformImpl22CollectionPlatformImpl",
            b"_TtC26AlignedCuration_CommonImpl21ACUCollectionPlatform",
            b"stateProvider",
            b"skipToNextTrack",
            b"addURL:showUIConfirmation:completion:",
        ]
        absent = [
            b"SPTNowPlayingPlaybackControllerImplementation",
            b"SPTCollectionPlatformImplementation",
            b"_TtC23Collection_PlatformImpl27CollectionPlatformMigration",
            b"initWithPlayer:testManager:inStreamClient:",
            b"skipToNextWhileDragging:",
        ]
        for symbol in present:
            self.assertIn(symbol, blob, f"9.2.4 reference lacks {symbol!r}")
        for symbol in absent:
            self.assertNotIn(symbol, blob, f"9.2.4 reference unexpectedly has {symbol!r}")

        # The absent classes are exactly the hooks kept in conditional Logos groups.
        gestures = read(SOURCES / "Shared/Gestures/Gestures.x")
        artist = read(SOURCES / "Shared/ArtistBlock/ArtistSkip.x")
        head = read(SOURCES / "Shared/HeadGestures/HeadGestures.x")
        self.assertIn("%group SGGesturesPlayback", gestures)
        self.assertIn("%group SGArtistSkipPlayback", artist)
        for group in ("SGHeadCollectionSPT", "SGHeadCollectionImpl", "SGHeadCollectionMigration",
                      "SGHeadCollectionACU"):
            self.assertIn("%group " + group, head)
        self.assertIn("skipToNextTrack", artist)

    def test_existing_test_ipa_verification_results(self):
        if not TEST_IPA.is_file():
            self.skipTest("outputs/Spotium-v4-test.ipa is not present")
        before = self.common.sha256_file(TEST_IPA)
        result = run([sys.executable, VERIFY_IPA, TEST_IPA, "--json"], timeout=180)
        self.assertEqual(result.returncode, 1, "the preserved test IPA is not a complete v4 build")
        payload = json.loads(result.stdout)
        self.assertEqual(payload["overall"], "FAIL")
        checks = {check["id"]: check for check in payload["checks"]}
        expected_fail = {"plist.overlay", "pixie.engine", "pixie.injection", "pixie.notices"}
        failed = {check_id for check_id, check in checks.items() if check["status"] == "FAIL"}
        self.assertEqual(failed, expected_fail)
        self.assertEqual(checks["archive.integrity"]["status"], "PASS")
        self.assertEqual(checks["archive.paths"]["status"], "PASS")
        self.assertEqual(checks["app.version"]["status"], "PASS")
        self.assertEqual(checks["main.architectures"]["status"], "PASS")
        for extension in ("IntentsExtension", "NotificationContentExtension", "NotificationServiceExtension",
                          "WidgetExtension", "SpotifyGlassLiveActivity", "SpotifyGlassLinks"):
            self.assertEqual(checks["extension." + extension]["status"], "PASS")
        self.assertEqual(checks["widget.load.appgroups"]["status"], "PASS")
        self.assertEqual(checks["entitlements.widget"]["status"], "PASS")
        self.assertEqual(checks["entitlements.main"]["status"], "PASS")
        self.assertIn("MusicHapticsSupported", checks["plist.overlay"]["detail"])

        diagnostic = run([sys.executable, VERIFY_IPA, TEST_IPA, "--no-pixie", "--json"], timeout=180)
        self.assertEqual(diagnostic.returncode, 1, "other failures remain in a --no-pixie check")
        diag_checks = {check["id"]: check for check in json.loads(diagnostic.stdout)["checks"]}
        for check_id in ("pixie.engine", "pixie.injection", "pixie.notices"):
            self.assertEqual(diag_checks[check_id]["status"], "NOT_APPLICABLE")
        self.assertEqual(diag_checks["plist.overlay"]["status"], "FAIL")
        self.assertEqual(self.common.sha256_file(TEST_IPA), before, "verifier must not alter the IPA")

    def test_clean_reference_is_not_a_v4_output(self):
        if not CLEAN_924.is_file():
            self.skipTest("clean Spotify 9.2.4 reference IPA is not present")
        result = run([sys.executable, VERIFY_IPA, CLEAN_924, "--json"], timeout=180)
        self.assertEqual(result.returncode, 1)
        payload = json.loads(result.stdout)
        checks = {check["id"]: check for check in payload["checks"]}
        self.assertEqual(payload["overall"], "FAIL")
        self.assertEqual(checks["app.version"]["status"], "PASS")
        self.assertEqual(checks["main.executable"]["status"], "PASS")
        self.assertEqual(checks["main.architectures"]["status"], "PASS")
        self.assertEqual(checks["tweak.spotifyglass"]["status"], "FAIL")
        self.assertEqual(checks["pixie.engine"]["status"], "FAIL")
        self.assertEqual(checks["extension.SpotifyGlassLiveActivity"]["status"], "FAIL")


class RegressionFixTests(unittest.TestCase):
    def clang(self):
        return shutil.which("clang") or "/usr/bin/clang"

    def test_listening_stats_strict_timestamp_edges(self):
        compiler = self.clang()
        if not os.access(compiler, os.X_OK):
            self.skipTest("host clang is not available")
        with tempfile.TemporaryDirectory(prefix="phase10-stats-") as temp:
            temp = Path(temp)
            binary = temp / "stats_edges"
            result = run([compiler, "-fobjc-arc", "-fmodules", "-framework", "Foundation",
                          "-I", SOURCES, SOURCES / "Shared/ListeningStats/SGPlayLog.m",
                          ROOT / "harness/phase8/stats_edges_main.m", "-o", binary], timeout=180)
            self.assertEqual(result.returncode, 0, result.stderr)
            env = dict(os.environ, TZ="America/New_York")
            result = run([binary], timeout=60, env=env)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertNotIn("FAIL", result.stdout)
            self.assertIn("a fractional second with one digit parses", result.stdout)
            self.assertIn('extended row rejected for malformed ts "2026-01-01T10:00:00.Z"', result.stdout)
            self.assertIn('basic row rejected for prefixed timestamp " 2026-01-15 10:20"', result.stdout)
            self.assertIn('basic row rejected for prefixed timestamp "+2026-01-15 10:20"', result.stdout)
            self.assertIn("all passed", result.stdout)

    def test_offline_lyrics_observers_install_with_lyrics_off(self):
        text = read(SOURCES / "Shared/Pixie/OfflineLyrics.x")
        ctor = text.split("%ctor {", 1)[1]
        self.assertNotIn("if (!SGLyricsEnabled()) return;", ctor)
        self.assertLess(ctor.index("setup();"), ctor.index('addObserverForName:@"SAPOfflineLyricsRequested"'))
        requested = ctor.split('addObserverForName:@"SAPOfflineLyricsRequested"', 1)[1]
        requested = requested.split('addObserverForName:@"SAPOfflineLyricsRemoved"', 1)[0]
        self.assertIn("if (!patched() || !savingOn() || !SGLyricsEnabled()) return;", requested)
        removed = ctor.split('addObserverForName:@"SAPOfflineLyricsRemoved"', 1)[1]
        removed = removed.split("// Pixie's dylib loads", 1)[0]
        self.assertNotIn("SGLyricsEnabled", removed,
                         "removal must still clean saved lyrics while lyrics sources are off")
        startup = ctor.split("// Pixie's dylib loads", 1)[1]
        self.assertIn("if (!patched()) return;", startup)
        self.assertIn("if (SGLyricsEnabled()) {", startup)
        self.assertIn("if (!savingOn() || !SGLyricsEnabled()) return;", startup)


if __name__ == "__main__":
    unittest.main(verbosity=2)
