#!/usr/bin/env python3
"""Verify that a Spotium IPA carries the Pixie Download Manager engine and its notices.

Checks are static and independent of the builder's report (the optional --report adds checks on
the build identity, Spotify UUID, version and which patches were applied). A passing check does
not prove runtime behavior on a device; it proves the IPA has the companion dylib, its exports,
the link from Spotify's executable, the arm64 slice and the M4A/Ogg notices.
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
from pathlib import Path
from zipfile import ZipFile

DYLIB_NAME = "SpotifyAudioProbe.dylib"
EXPECTED_PIXIE_VERSION = "1.5"
# Symbols Spotium's host integration looks up with dlsym. Both leading-underscore and plain
# spellings are accepted because nm and dyld_info print Mach-O symbols differently.
REQUIRED_EXPORTS = (
    "SAPCreateDownloadsSettings",
    "SAPDownloadTrackReporting",
    "SAPShowBanner",
    "SAPShowArtistDownloads",
    "SAPReadTrackOfflineState",
    "SAPOfflineBackupPatched",
    "SAPOfflineLyricsPatched",
    "SAPRewriteOfflineAccountAttributes",
    "SAPFetchOfflineLyricsMetadata",
)
PROFILE_REQUIRED_PATCHES = ("key_request_mode", "native_limits", "offline_lyrics", "offline_backup")


class VerifierError(Exception):
    pass


def fail(message):
    raise VerifierError(message)


def run_tool(args):
    try:
        return subprocess.run(args, capture_output=True, text=True, check=False)
    except OSError as error:
        fail(f"could not run {args[0]}: {error}")


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def symbols_of(path):
    names = set()
    for tool in (["nm", "-gU", str(path)], ["xcrun", "dyld_info", "-exports", str(path)]):
        result = run_tool(tool)
        if result.returncode != 0:
            continue
        for line in result.stdout.splitlines():
            token = line.strip().split()[-1] if line.strip() else ""
            token = token.lstrip("_")
            if token.startswith("SAP"):
                names.add(token)
    return names


def linked_to_probe(executable):
    otool = run_tool(["xcrun", "otool", "-L", str(executable)])
    if otool.returncode == 0 and DYLIB_NAME in otool.stdout:
        return True, "LC_LOAD_DYLIB"
    # Profiled builds redirect AudioToolbox imports to the companion dylib's ordinal, so the
    # dependency may be visible only through the import table.
    imports = run_tool(["xcrun", "dyld_info", "-imports", str(executable)])
    if imports.returncode == 0 and DYLIB_NAME in imports.stdout:
        return True, "redirected imports"
    return False, "Spotify's executable does not load or import from SpotifyAudioProbe.dylib"


def normalized_uuid(value):
    return str(value or "").replace("-", "").lower()


def executable_uuid(executable):
    result = run_tool(["xcrun", "dwarfdump", "--uuid", str(executable)])
    if result.returncode != 0:
        return None
    match = re.search(r"UUID:\s*([0-9A-Fa-f-]{36})\s*\((arm64|arm64e)\)", result.stdout)
    if match:
        return match.group(1).upper()
    match = re.search(r"UUID:\s*([0-9A-Fa-f-]{36})", result.stdout)
    return match.group(1).upper() if match else None


def validate_report(report, expected_version, ipa_sha256):
    """Validate every report field before opening the IPA; returns profile patch flags (or {})."""
    if not isinstance(report, dict):
        fail("Pixie build report is not a JSON object")
    for field in ("sha256", "pixie_version", "spotify_version", "spotify_uuid"):
        if field in report and report[field] is not None and not isinstance(report[field], str):
            fail(f"Pixie build report field {field!r} is not a string")
    if not isinstance(report.get("generic"), bool):
        fail("Pixie build report is missing a boolean 'generic' field")
    if report.get("sha256") and report["sha256"].lower() != ipa_sha256:
        fail("Pixie build report sha256 does not match the IPA (it was modified after the engine was applied)")
    if report.get("pixie_version") != expected_version:
        fail(f"Pixie build report version {report.get('pixie_version')!r} is not {expected_version!r}")
    if report["generic"]:
        dependency = report.get("companion_dependency", {})
        audio = report.get("audio_imports", {})
        if not isinstance(dependency, dict):
            fail("Pixie build report field 'companion_dependency' is not an object")
        if not isinstance(dependency.get("added", False), bool):
            fail("Pixie build report field 'companion_dependency.added' is not a boolean")
        if isinstance(audio, dict):
            audio_applied = audio.get("applied") is True
        elif isinstance(audio, list):
            audio_applied = bool(audio)
        else:
            fail("Pixie build report field 'audio_imports' is not an object or list")
        if not dependency.get("added") and not audio_applied:
            fail("generic Pixie build report shows neither a companion dependency nor redirected audio imports")
        return {}
    skipped = []
    applied_values = {}
    for key in PROFILE_REQUIRED_PATCHES:
        value = report.get(key)
        if isinstance(value, dict) and isinstance(value.get("applied"), bool):
            applied = value["applied"]
        elif isinstance(value, bool):
            applied = value
        else:
            fail(f"Pixie build report has no valid {key!r} patch entry")
        applied_values[key] = applied
        if not applied:
            skipped.append(key)
    if skipped:
        fail("profile Pixie build did not apply required patches: " + ", ".join(skipped))
    return applied_values


def verify(ipa, report_path=None, expected_version=EXPECTED_PIXIE_VERSION, quiet=False):
    ipa = Path(ipa)
    if not ipa.is_file():
        fail(f"no such IPA: {ipa}")
    summary = {"ipa": str(ipa), "sha256": sha256_file(ipa), "checks": []}
    report = None
    applied_values = {}
    if report_path:
        try:
            report = json.loads(Path(report_path).read_text())
        except (OSError, ValueError) as error:
            fail(f"could not read Pixie build report {report_path}: {error}")
        applied_values = validate_report(report, expected_version, summary["sha256"])
    with ZipFile(ipa) as archive:
        bad = archive.testzip()
        if bad:
            fail(f"IPA ZIP integrity check failed at {bad}")
        names = archive.namelist()
        apps = sorted({parts[1] for name in names for parts in [name.split("/")]
                       if len(parts) > 2 and parts[0] == "Payload" and parts[1].endswith(".app")})
        if len(apps) != 1:
            fail(f"expected exactly one Payload/*.app, found {apps}")
        app_dir = f"Payload/{apps[0]}/"
        info_name = app_dir + "Info.plist"
        if info_name not in names:
            fail(f"missing {info_name}")
        info = plistlib.loads(archive.read(info_name))
        summary.update(spotify_version=info.get("CFBundleShortVersionString", ""), spotify_build=str(info.get("CFBundleVersion", "")),
                       bundle_id=info.get("CFBundleIdentifier", ""))
        if report:
            if report.get("spotify_version") and report["spotify_version"] != summary["spotify_version"]:
                fail(f"report Spotify version {report['spotify_version']} does not match Info.plist {summary['spotify_version']}")

        probe_entries = [name for name in names if not name.endswith("/") and Path(name).name == DYLIB_NAME]
        expected_probe = app_dir + "Frameworks/" + DYLIB_NAME
        if probe_entries != [expected_probe]:
            fail(f"expected exactly one {expected_probe}, found {probe_entries}")
        probe_size = archive.getinfo(expected_probe).file_size
        if probe_size < 100_000:
            fail(f"{expected_probe} is only {probe_size} bytes; the Pixie companion dylib should be about 2 MB")
        summary["probe_size"] = probe_size

        notice_entries = sorted(name for name in names if "PixieExportLicenses" in name and not name.endswith("/"))
        notice_name = app_dir + "PixieExportLicenses/M4A-NOTICES.md"
        gpl_name = app_dir + "PixieExportLicenses/GPL-3.0.txt"
        if notice_entries != sorted([notice_name, gpl_name]):
            fail(f"expected exactly two license notices at {notice_name} and {gpl_name}, found {notice_entries}")
        notice = archive.read(notice_name).decode("utf-8", "replace")
        if len(notice) < 200 or "stb_vorbis" not in notice or "Copyright" not in notice:
            fail("PixieExportLicenses/M4A-NOTICES.md is empty or missing the stb_vorbis notice")
        gpl = archive.read(gpl_name).decode("utf-8", "replace")
        if (len(gpl) < 30000 or "GNU GENERAL PUBLIC LICENSE" not in gpl or "Version 3, 29 June 2007" not in gpl
                or "TERMS AND CONDITIONS" not in gpl):
            fail("PixieExportLicenses/GPL-3.0.txt is empty or is not the GNU GPL version 3 text")
        summary["notices"] = [notice_name, gpl_name]

        exe_name = next((name for name in names if name.startswith(app_dir) and name.count("/") == 2 and name.rsplit("/", 1)[1] == "Spotify"), None)
        if not exe_name:
            fail(f"missing Spotify executable under {app_dir}")
        summary["executable"] = exe_name
        with tempfile.TemporaryDirectory(prefix="verify-pixie-") as temp:
            temp = Path(temp)
            dylib_path = temp / DYLIB_NAME
            exe_path = temp / "Spotify"
            dylib_path.write_bytes(archive.read(expected_probe))
            exe_path.write_bytes(archive.read(exe_name))
            os.chmod(dylib_path, 0o755)
            os.chmod(exe_path, 0o755)

            archs = run_tool(["xcrun", "lipo", "-archs", str(dylib_path)])
            if archs.returncode != 0 or "arm64" not in archs.stdout.split():
                fail(f"{DYLIB_NAME} is not an arm64 Mach-O dylib: {archs.stdout.strip() or archs.stderr.strip()}")
            summary["probe_archs"] = archs.stdout.strip()

            exports = symbols_of(dylib_path)
            missing = sorted(name for name in REQUIRED_EXPORTS if name not in exports)
            if missing:
                fail("Pixie companion is missing exported symbols: " + ", ".join(missing))
            summary["exports_checked"] = len(REQUIRED_EXPORTS)

            linked, how = linked_to_probe(exe_path)
            if not linked:
                fail(how)
            summary["linked"] = how

            uuid = executable_uuid(exe_path)
            summary["spotify_uuid"] = uuid
            if report and report.get("spotify_uuid") and uuid and normalized_uuid(uuid) != normalized_uuid(report["spotify_uuid"]):
                fail(f"Spotify executable UUID {uuid} does not match the build report {report['spotify_uuid']}")

    if report:
        summary["pixie_version"] = report.get("pixie_version")
        summary["generic"] = report["generic"]
        if report.get("input_sha256"):
            summary["input_sha256"] = report["input_sha256"]
        if not report["generic"]:
            summary["offline_backup_applied"] = applied_values["offline_backup"]
            summary["offline_lyrics_applied"] = applied_values["offline_lyrics"]
    if not quiet:
        print(f"Pixie verified: {ipa.name} on Spotify {summary['spotify_version']} ({summary['spotify_build']})")
        print(f"  sha256 {summary['sha256']}")
        print(f"  {DYLIB_NAME}: {summary['probe_size']} bytes, {summary.get('probe_archs', 'arm64')}, {summary['exports_checked']} exports")
        print(f"  linked to Spotify executable: {summary['linked']}; UUID {summary.get('spotify_uuid') or 'unknown'}")
        if report:
            print(f"  Pixie {summary.get('pixie_version')} ({'code-shape generic' if summary.get('generic') else 'target profile'})")
    return summary


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("ipa", type=Path)
    parser.add_argument("--report", type=Path, help="JSON report printed by build_vitrine_9190.py")
    parser.add_argument("--expected-version", default=EXPECTED_PIXIE_VERSION)
    parser.add_argument("--json", action="store_true", help="print a JSON summary instead of prose")
    parser.add_argument("--quiet", action="store_true")
    args = parser.parse_args(argv)
    try:
        summary = verify(args.ipa, args.report, args.expected_version, args.quiet or args.json)
    except VerifierError as error:
        if args.json:
            print(json.dumps({"ok": False, "error": str(error)}, indent=2))
        else:
            print(f"Pixie verification FAILED: {error}", file=sys.stderr)
        return 1
    if args.json:
        print(json.dumps({"ok": True, **summary}, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
