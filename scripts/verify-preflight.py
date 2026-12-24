#!/usr/bin/env python3
"""Pre-build architecture, toolchain, dependency and Pixie prerequisite validation.

Usage: verify-preflight.py <ipa> [--expected-arch arm64] [--expected-bundle-id com.spotify.client]
                            [--require-pixie|--no-pixie] [--theos DIR] [--pixie-dir DIR]
                            [--audio-lib PATH] [--tunnel-lib PATH] [--json]

Exit codes: 0 PASS, 1 FAIL, 3 BLOCKED, 4 NOT_VERIFIABLE. This check does not compile the tweak or
modify the IPA; its compiler probe builds a throwaway arm64 dynamic library in the system temp dir.
"""
import argparse
import glob
import json
import os
import platform
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sg_verify_common import (  # noqa: E402
    BLOCKED, FAIL, NOT_APPLICABLE, NOT_VERIFIABLE, PASS, MachOError, Report, archive_archs,
    macho_info, sha256_file,
)

ROOT = Path(__file__).resolve().parents[1]
SUPPORTED_VERSION = "9.2.4"
LEGACY_VERSION = "9.1.90"
REQUIRED_TOOLS = ("python3", "gmake", "ldid", "dpkg-deb", "cyan", "unzip", "plutil", "xcrun", "codesign")
READ_ERRORS = (zipfile.BadZipFile, RuntimeError, OSError)
GPL3_SHA256 = "3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986"
SUCCESSOR_PHRASES = (
    "**Spotium is an authorized successor project to PwEevee.**",
    "eligible PwEevee code",
    "Third-party contributions, dependencies, and components remain subject to their respective licences and obligations.",
    "Existing rights granted to PwEevee users under the GNU GPL-3.0 remain unchanged.",
)
PROVENANCE_NOTICE_FILES = (
    "LICENSE",
    "NOTICE.md",
    "COMMERCIAL-USE.md",
    "vendor/vitrine-pixie/LICENSE",
    "vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md",
    "vendor/audio/libbs2b/COPYING",
    "vendor/audio/wdl/LICENSE",
    "vendor/cloudflare-tunnel/upstream/LICENSE-APACHE",
    "vendor/cloudflare-tunnel/upstream/LICENSE-MIT",
)


def parse_args(argv):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa")
    parser.add_argument("--expected-arch", default="arm64")
    parser.add_argument("--expected-bundle-id", default="com.spotify.client")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--require-pixie", dest="pixie", action="store_true", default=True)
    group.add_argument("--no-pixie", dest="pixie", action="store_false")
    parser.add_argument("--theos", default=os.environ.get("THEOS", str(Path.home() / "theos")))
    parser.add_argument("--pixie-dir", default=str(ROOT / "vendor" / "vitrine-pixie"))
    parser.add_argument("--audio-lib", default=str(ROOT / "vendor" / "audio" / "build" / "ios" / "libsgaudio.a"))
    parser.add_argument("--tunnel-lib", default=str(ROOT / "vendor" / "cloudflare-tunnel" / "build" / "ios" / "libspotium_cloudflare_tunnel.a"))
    parser.add_argument("--json", action="store_true")
    return parser.parse_args(argv)


def run_command(args, timeout=30, env=None):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=timeout,
                              check=False, env=env)
    except FileNotFoundError:
        return None
    except subprocess.TimeoutExpired as error:
        return type("Result", (), {"returncode": 124, "stdout": error.stdout or "",
                                   "stderr": "timed out after %ss" % timeout})()
    except OSError as error:
        return type("Result", (), {"returncode": 127, "stdout": "", "stderr": str(error)})()


def xcrun_value(*args):
    result = run_command(["xcrun"] + list(args), timeout=30)
    if result is None or result.returncode != 0:
        return None, (result.stderr.strip() if result else "xcrun not found")
    value = result.stdout.strip().splitlines()
    return (value[-1] if value else ""), ""


def parse_target_ipa(ipa, expected_bundle_id, expected_arch, report):
    path = Path(ipa)
    if not path.is_file():
        report.add("target.ipa.readable", FAIL, "no such file: %s" % path)
        return None
    try:
        archive = zipfile.ZipFile(path)
    except (zipfile.BadZipFile, OSError) as error:
        report.add("target.ipa.readable", FAIL, "not a readable zip archive: %s" % error)
        return None
    with archive:
        names = archive.namelist()
        hosts = [name for name in names if name.startswith("Payload/") and name.count("/") == 2
                 and name.endswith(".app/Info.plist")]
        if len(hosts) != 1:
            report.add("target.ipa.readable", FAIL,
                       "expected exactly one Payload/*.app/Info.plist, found %d" % len(hosts))
            return None
        base = hosts[0][: -len("Info.plist")]
        try:
            info = plistlib.loads(archive.read(hosts[0]))
        except Exception as error:
            report.add("target.ipa.readable", FAIL, "invalid Info.plist: %s" % error)
            return None
        if not isinstance(info, dict):
            report.add("target.ipa.readable", FAIL, "Info.plist is not a dictionary")
            return None
        version = info.get("CFBundleShortVersionString")
        bundle_id = info.get("CFBundleIdentifier")
        executable = info.get("CFBundleExecutable") or "Spotify"
        report.add("target.ipa.readable", PASS, "%s, Spotify %s (%s)" % (
            path.name, version, info.get("CFBundleVersion")))
        if bundle_id != expected_bundle_id:
            report.add("target.bundle_id", FAIL, "%r != expected %r" % (bundle_id, expected_bundle_id))
        else:
            report.add("target.bundle_id", PASS, bundle_id)
        if version == SUPPORTED_VERSION:
            report.add("target.spotify_version", PASS, "Spotify %s (validated v4 target)" % version)
        elif version == LEGACY_VERSION:
            report.add("target.spotify_version", NOT_VERIFIABLE,
                       "Spotify %s is a likely legacy target, not the validated v4 target" % version)
        else:
            report.add("target.spotify_version", FAIL,
                       "unsupported Spotify %r (supported: %s)" % (version, SUPPORTED_VERSION))
        main_name = base + executable
        if main_name not in set(names):
            report.add("target.architecture", FAIL, "missing main executable " + main_name)
        else:
            try:
                main_blob = archive.read(main_name)
            except READ_ERRORS as error:
                report.add("target.architecture", FAIL,
                           "cannot read main executable %s: %s" % (main_name, error))
            else:
                try:
                    main_info = macho_info(main_blob)
                    if expected_arch in main_info["archs"]:
                        report.add("target.architecture", PASS, "%s Mach-O with %s" % (
                            main_info["format"], ",".join(main_info["archs"])))
                    else:
                        report.add("target.architecture", FAIL,
                                   "main executable architectures %s do not include %s" % (
                                       ",".join(main_info["archs"]), expected_arch))
                except MachOError as error:
                    report.add("target.architecture", FAIL,
                               "main executable is not a valid Mach-O: %s" % error)
        return {"path": path, "base": base, "info": info, "version": version,
                "executable": executable}


def check_provenance(report, root=None):
    """Check build-time provenance inputs without performing a legal review."""
    base = Path(root) if root is not None else ROOT
    license_path = base / "LICENSE"
    try:
        digest = sha256_file(license_path)
    except OSError as error:
        report.add("provenance.root_license", FAIL, "cannot read root LICENSE: %s" % error)
    else:
        if digest == GPL3_SHA256:
            report.add("provenance.root_license", PASS, "root LICENSE is the verified GPL-3.0 text")
        else:
            report.add("provenance.root_license", FAIL,
                       "root LICENSE SHA-256 %s != verified GPL-3.0 %s" % (digest, GPL3_SHA256))
    pixie_path = base / "vendor" / "vitrine-pixie" / "LICENSE"
    try:
        pixie_digest = sha256_file(pixie_path)
    except OSError as error:
        report.add("provenance.pixie_license", FAIL, "cannot read Pixie LICENSE: %s" % error)
    else:
        if pixie_digest == GPL3_SHA256:
            report.add("provenance.pixie_license", PASS, "Pixie GPL-3.0 licence matches the root licence")
        else:
            report.add("provenance.pixie_license", FAIL,
                       "Pixie LICENSE SHA-256 %s != root GPL-3.0 %s" % (pixie_digest, GPL3_SHA256))
    notice_path = base / "NOTICE.md"
    try:
        notice = notice_path.read_text(encoding="utf-8")
    except OSError as error:
        report.add("provenance.notice", FAIL, "cannot read NOTICE.md: %s" % error)
    else:
        missing = [phrase for phrase in SUCCESSOR_PHRASES if phrase not in notice]
        if missing:
            report.add("provenance.notice", FAIL,
                       "NOTICE.md lacks authorized-successor scope wording: %s" % "; ".join(missing))
        else:
            report.add("provenance.notice", PASS,
                       "NOTICE.md keeps the authorized-successor declaration and scope limits")
    missing_notices = [rel for rel in PROVENANCE_NOTICE_FILES
                       if not (base / rel).is_file() or (base / rel).stat().st_size == 0]
    if missing_notices:
        report.add("provenance.notice_files", FAIL,
                   "missing or empty required notice files: " + ", ".join(missing_notices))
    else:
        report.add("provenance.notice_files", PASS,
                   "%d required notice/licence files present" % len(PROVENANCE_NOTICE_FILES))


def check_host_and_tools(report):
    system = platform.system()
    machine = platform.machine()
    if system == "Darwin":
        report.add("host.system", PASS, "%s %s" % (system, platform.release()))
    else:
        report.add("host.system", FAIL, "Spotium pipeline requires macOS/Darwin, found %s" % system)
    if machine in ("arm64", "x86_64"):
        report.add("host.architecture", PASS, machine)
    else:
        report.add("host.architecture", FAIL, "unsupported host architecture %s" % machine)
    for tool in REQUIRED_TOOLS:
        found = shutil.which(tool)
        if found:
            report.add("tool." + tool, PASS, found)
        else:
            hint = {
                "gmake": "brew install make",
                "ldid": "brew install ldid",
                "dpkg-deb": "brew install dpkg",
                "cyan": "uv tool install 'cyan @ git+https://github.com/asdfzxcvbn/pyzule-rw'",
            }.get(tool, "install it or add it to PATH")
            report.add("tool." + tool, FAIL, "missing (%s)" % hint)
    swiftc, err = xcrun_value("--sdk", "iphoneos", "--find", "swiftc")
    if swiftc:
        report.add("tool.swiftc", PASS, swiftc)
    else:
        report.add("tool.swiftc", FAIL,
                   "no iPhoneOS Swift compiler (%s); the Live Activity extension is required" % (err or "not found"))


def sdk_version_key(text):
    match = re.match(r"\s*(\d+)(?:\.(\d+))?", str(text or ""))
    if not match:
        return None
    return (int(match.group(1)), int(match.group(2) or 0))


def theos_sdk_candidates(theos):
    base = os.path.join(os.path.expanduser(theos), "sdks")
    candidates = []
    for path in glob.glob(os.path.join(base, "iPhoneOS*.sdk")):
        if not os.path.isdir(path):
            continue
        version = None
        settings = Path(path) / "SDKSettings.plist"
        if settings.is_file():
            try:
                value = plistlib.loads(settings.read_bytes())
                if isinstance(value, dict):
                    version = value.get("Version") or value.get("CanonicalName")
            except Exception:
                version = None
        if not version:
            match = re.search(r"iPhoneOS(\d+(?:\.\d+)?)", os.path.basename(path))
            version = match.group(1) if match else None
        key = sdk_version_key(version)
        if key and key[0] >= 26:
            candidates.append((key, str(version), path))
    candidates.sort(key=lambda item: item[0])
    return candidates


def resolve_iphoneos_sdk(theos):
    """Return (version, path, source, error). Prefer Xcode 26+, else newest Theos 26+ SDK."""
    sdk_path, path_error = xcrun_value("--sdk", "iphoneos", "--show-sdk-path")
    sdk_version, version_error = xcrun_value("--sdk", "iphoneos", "--show-sdk-version")
    xcode_key = sdk_version_key(sdk_version)
    if sdk_path and os.path.isdir(sdk_path) and xcode_key and xcode_key[0] >= 26:
        return sdk_version, sdk_path, "Xcode", ""
    candidates = theos_sdk_candidates(theos)
    if candidates:
        _key, version, path = candidates[-1]
        return version, path, "Theos", ""
    if sdk_path and sdk_version and os.path.isdir(sdk_path):
        xcode_detail = "selected iPhoneOS SDK %s is older than 26 (%s)" % (sdk_version, sdk_path)
    else:
        xcode_detail = path_error or version_error or "xcrun did not report an iPhoneOS SDK"
    return None, None, None, "no iPhoneOS 26+ SDK (xcrun: %s; THEOS %s has none)" % (xcode_detail, theos)


def check_sdk_and_compiler(report, expected_arch, theos):
    sdk_version, sdk_path, sdk_source, sdk_error = resolve_iphoneos_sdk(theos)
    sdk_ok = False
    if sdk_version and sdk_path:
        report.add("sdk.iphoneos", PASS, "iPhoneOS %s at %s (%s)" % (sdk_version, sdk_path, sdk_source))
        sdk_ok = True
    else:
        report.add("sdk.iphoneos", FAIL, sdk_error)
    clang, clang_error = xcrun_value("--sdk", "iphoneos", "--find", "clang")
    if not clang:
        clang = shutil.which("clang")
        if not clang:
            report.add("toolchain.compiler_linker", FAIL,
                       "iPhoneOS clang is unavailable: %s" % (clang_error or "xcrun failed"))
            return
    if not sdk_ok or not sdk_path:
        report.add("toolchain.compiler_linker", FAIL,
                   "cannot link a probe without an iPhoneOS 26+ SDK path")
        return
    target = "%s-apple-ios16.0" % expected_arch
    with tempfile.TemporaryDirectory(prefix="spotium-preflight-") as temp:
        source = Path(temp) / "probe.m"
        output = Path(temp) / "probe.dylib"
        source.write_text("#import <Foundation/Foundation.h>\nint sg_preflight_probe(void) { return 0; }\n",
                          encoding="utf-8")
        command = [clang, "-target", target, "-miphoneos-version-min=16.0", "-dynamiclib", "-fobjc-arc",
                   "-isysroot", sdk_path, "-framework", "Foundation", str(source), "-o", str(output)]
        result = run_command(command, timeout=90)
        if result is None or result.returncode != 0 or not output.is_file():
            detail = (result.stderr.strip().splitlines()[-1] if result and result.stderr.strip() else "compile failed")
            report.add("toolchain.compiler_linker", FAIL,
                       "cannot compile+link a %s probe for iOS: %s" % (expected_arch, detail))
            return
        try:
            probe = macho_info(output.read_bytes())
        except (OSError, MachOError) as error:
            report.add("toolchain.compiler_linker", FAIL, "probe output is unusable: %s" % error)
            return
        if expected_arch not in probe["archs"]:
            report.add("toolchain.compiler_linker", FAIL,
                       "probe linked %s, expected %s" % (",".join(probe["archs"]), expected_arch))
            return
        report.add("toolchain.compiler_linker", PASS,
                   "clang compiled and linked %s dynamic library against iPhoneOS %s" % (
                       expected_arch, sdk_version))


def library_build_prerequisites(kind):
    """Check that a missing static library can be built by the tweak build."""
    problems = []
    if kind == "audio":
        for tool in ("clang", "libtool"):
            found, _error = xcrun_value("--sdk", "iphoneos", "--find", tool)
            if not found:
                problems.append("xcrun --sdk iphoneos --find %s is unavailable" % tool)
    elif kind == "cloudflare-tunnel":
        cargo = shutil.which("cargo")
        if not cargo:
            problems.append("cargo (Rust 1.86+) not found; install Rust and run rustup target add aarch64-apple-ios")
        else:
            result = run_command([cargo, "--version"], timeout=30)
            if result is None or result.returncode != 0:
                problems.append("cargo --version failed")
            rustup = shutil.which("rustup")
            if rustup:
                result = run_command([rustup, "target", "list", "--installed"], timeout=30)
                installed = result.stdout.split() if result else []
                if result is None or result.returncode != 0 or "aarch64-apple-ios" not in installed:
                    problems.append("Rust target aarch64-apple-ios is not installed (run rustup target add aarch64-apple-ios)")
            else:
                rustc = shutil.which("rustc")
                if not rustc:
                    problems.append("rustc not found")
                else:
                    result = run_command([rustc, "--print", "target-libdir", "--target", "aarch64-apple-ios"], timeout=30)
                    libdir = result.stdout.strip() if result else ""
                    if result is None or result.returncode != 0 or not libdir or not os.path.isdir(libdir):
                        problems.append("Rust target aarch64-apple-ios standard library is unavailable")
    return problems


def validate_pixie_profile(value):
    if not isinstance(value, dict):
        return ["profile is not a JSON object"]
    if not value:
        return ["profile is an empty JSON object"]
    problems = []
    for key in ("id", "spotify_version", "spotify_build", "uuid", "pixie_version"):
        if not isinstance(value.get(key), str) or not value.get(key, "").strip():
            problems.append("missing or invalid %s" % key)
    if isinstance(value.get("uuid"), str) and value.get("uuid") and not re.fullmatch(r"[0-9a-f]{32}", value["uuid"]):
        problems.append("uuid is not 32 lowercase hex characters")
    for key in ("native", "groups"):
        if not isinstance(value.get(key), dict) or not value[key]:
            problems.append("%s must be a non-empty object" % key)
    return problems


def check_dependencies(report, expected_arch, audio_lib, tunnel_lib, pixie_dir, require_pixie, target, ipa):
    audio_sources = [ROOT / "vendor" / "audio" / "Makefile",
                     ROOT / "vendor" / "audio" / "libbs2b",
                     ROOT / "vendor" / "audio" / "wdl" / "eel2"]
    missing_sources = [str(path.relative_to(ROOT)) for path in audio_sources if not path.exists()]
    project_files = [ROOT / "tweak" / "Makefile", ROOT / "plist" / "liquid-glass.plist",
                     ROOT / "extension" / "OpenSpotify", ROOT / "extension" / "LiveActivity"]
    missing_project = [str(path.relative_to(ROOT)) for path in project_files if not path.exists()]
    if missing_sources or missing_project:
        report.add("dependency.project", FAIL,
                   "missing required inputs: " + ", ".join(missing_sources + missing_project))
    else:
        report.add("dependency.project", PASS, "tweak Makefile, overlay plist and extension sources present")

    for check_id, label, library in (("dependency.audio_lib", "audio", audio_lib),
                                     ("dependency.tunnel_lib", "cloudflare-tunnel", tunnel_lib)):
        path = Path(library)
        if not path.exists():
            problems = library_build_prerequisites(label)
            if problems:
                report.add(check_id, FAIL,
                           "%s static library is absent and cannot be built: %s" % (
                               label, "; ".join(problems)))
            else:
                report.add(check_id, NOT_APPLICABLE,
                           "%s static library is not built yet; build prerequisites are present and the "
                           "tweak build creates it for %s" % (label, expected_arch))
            continue
        try:
            archs, members = archive_archs(path)
        except MachOError as error:
            report.add(check_id, FAIL, "%s is not a readable Mach-O archive: %s" % (path, error))
            continue
        if expected_arch in archs:
            report.add(check_id, PASS, "%s (%d members, architectures %s)" % (
                path.relative_to(ROOT) if str(path).startswith(str(ROOT)) else path,
                members, ",".join(archs)))
        else:
            report.add(check_id, FAIL,
                       "%s architectures %s do not include %s" % (path, ",".join(archs), expected_arch))

    if not require_pixie:
        report.add("pixie.prerequisites", NOT_APPLICABLE,
                   "--no-pixie diagnostic build; Pixie is not built")
        report.add("pixie.target_profile", NOT_APPLICABLE, "--no-pixie diagnostic build")
        return
    pixie_root = Path(pixie_dir)
    required = [
        pixie_root / "LICENSE",
        pixie_root / "NativeDownloads" / "tools" / "select_target.py",
        pixie_root / "NativeDownloads" / "tools" / "build_vitrine_9190.py",
        pixie_root / "NativeDownloads" / "src",
        pixie_root / "NativeDownloads" / "targets",
        ROOT / "scripts" / "pixie-report.py",
        ROOT / "scripts" / "verify-pixie.py",
    ]
    missing = [str(path) for path in required if not path.exists()]
    if missing:
        report.add("pixie.prerequisites", FAIL, "missing: " + ", ".join(missing))
        report.add("pixie.target_profile", NOT_APPLICABLE, "Pixie prerequisites are missing")
        return
    report.add("pixie.prerequisites", PASS, "Pixie 1.5 sources, target profiles, tools and host verifiers present")
    if target is None:
        report.add("pixie.target_profile", NOT_APPLICABLE, "target IPA could not be inspected")
        return
    select_tool = pixie_root / "NativeDownloads" / "tools" / "select_target.py"
    with tempfile.TemporaryDirectory(prefix="spotium-preflight-pixie-") as temp:
        profile = Path(temp) / "profile.json"
        result = run_command([sys.executable, str(select_tool), str(ipa), "--profile-out", str(profile)],
                             timeout=180)
        if result is None or result.returncode != 0:
            code = result.returncode if result else 127
            detail = (result.stderr.strip().splitlines()[-1] if result and result.stderr.strip()
                      else "select_target.py failed")
            if code == 3:
                report.add("pixie.target_profile", BLOCKED, detail)
            else:
                # A synthetic or non-Mach-O fixture cannot select a real profile; that is a FAIL, not PASS.
                report.add("pixie.target_profile", FAIL, detail)
            return
        try:
            value = json.loads(profile.read_text(encoding="utf-8"))
        except Exception as error:
            report.add("pixie.target_profile", FAIL, "Pixie profile is unreadable: %s" % error)
            return
        problems = validate_pixie_profile(value)
        if not problems and value["spotify_version"] != target["version"]:
            problems.append("profile spotify_version %r != target %r" % (
                value["spotify_version"], target["version"]))
        target_build = (target.get("info") or {}).get("CFBundleVersion")
        if not problems and target_build and value["spotify_build"] != str(target_build):
            problems.append("profile spotify_build %r != target %r" % (
                value["spotify_build"], target_build))
        if problems:
            report.add("pixie.target_profile", FAIL, "invalid Pixie profile: " + "; ".join(problems))
            return
        report.add("pixie.target_profile", PASS,
                   "Pixie %s profile %s selected for Spotify %s (%s)" % (
                       value["pixie_version"], value["id"], value["spotify_version"],
                       value["spotify_build"]))


def main(argv=None):
    args = parse_args(argv)
    report = Report("preflight", artifact=args.ipa)
    check_host_and_tools(report)
    check_provenance(report)
    target = parse_target_ipa(args.ipa, args.expected_bundle_id, args.expected_arch, report)
    check_sdk_and_compiler(report, args.expected_arch, args.theos)
    check_dependencies(report, args.expected_arch, args.audio_lib, args.tunnel_lib,
                      args.pixie_dir, args.pixie, target, args.ipa)
    if args.json:
        print(json.dumps(report.to_dict(), indent=2))
    else:
        print(report.render_text())
    return report.exit_code()


if __name__ == "__main__":
    raise SystemExit(main())
