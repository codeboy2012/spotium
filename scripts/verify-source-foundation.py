#!/usr/bin/env python3
"""Readiness contract for a source-maintained Spotium foundation on Spotify 9.2.4.

This checker is NOT wired into scripts/pipeline.sh. The production pipeline keeps the
existing v4 foundation gate (scripts/verify-foundation.py) unchanged. This script makes
the proposed source-maintained foundation contract explicit and testable so a future
gate change can be judged on evidence instead of being used as a bypass.

What it checks:
  * provenance inputs: root GPL-3.0 licence, Pixie licence, NOTICE successor wording,
    third-party notice files, and no PolyForm header or Chroma reference binary in the
    source inputs;
  * required source components (tweak, extensions, Pixie source and host bridges,
    supporting libraries, resources and build scripts);
  * the Spotify 9.2.4 (build 920402656) target profile and support header;
  * every Chroma 1.2 feature in the authoritative disposition has a complete
    source-level implementation status (implemented_unverified_in_spotium);
  * an optional candidate IPA built from this source passes scripts/verify-ipa.py
    with Pixie required.

Exit codes: 0 PASS, 1 FAIL, 3 BLOCKED, 4 NOT_VERIFIABLE. No files are written and no
build, signing, installation or device operation is performed.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import plistlib
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sg_verify_common import (  # noqa: E402
    BLOCKED, FAIL, NOT_VERIFIABLE, PASS, Report,
)

SCRIPT_ROOT = Path(__file__).resolve().parents[1]
SUPPORTED_VERSION = "9.2.4"
SUPPORTED_BUILD = "920402656"
ALLOWED_FEATURE_STATUS = "implemented_unverified_in_spotium"
GPL3_SHA256 = "3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986"

SUCCESSOR_PHRASES = (
    "**Spotium is an authorized successor project to PwEevee.**",
    "grants Spotium additional permission to use, copy, modify, adapt, and distribute eligible PwEevee code",
    "Third-party contributions, dependencies, and components remain subject to their respective licences and obligations.",
    "Existing rights granted to PwEevee users under the GNU GPL-3.0 remain unchanged.",
)

NOTICE_FILES = (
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

SOURCE_REQUIRED_FILES = (
    "tweak/Makefile",
    "tweak/Sources/Core/SGSpotifySupport.h",
    "vendor/vitrine-pixie/NativeDownloads/tools/build_vitrine_9190.py",
    "vendor/vitrine-pixie/NativeDownloads/tools/select_target.py",
    "vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md",
    "vendor/vitrine-pixie/LICENSE",
    "extension/AppGroups/AppGroups.m",
    "extension/LiveActivity/Info.plist",
    "extension/LiveActivity/LiveActivityWidget.swift",
    "extension/OpenSpotify/SGLinksHandler.m",
    "extension/OpenSpotify/Resources/manifest.json",
    "extension/OpenSpotify/Resources/content.js",
    "scripts/build-extension.sh",
    "scripts/build-safari-extension.sh",
    "scripts/merge-appintents.py",
    "scripts/insert-dylib.py",
    "scripts/extract-flags.py",
    "scripts/verify-ipa.py",
    "scripts/verify-preflight.py",
    "plist/liquid-glass.plist",
    "assets/branding/spotium-icon-1024.png",
    "vendor/audio/Makefile",
    "vendor/audio/libbs2b/COPYING",
    "vendor/audio/wdl/LICENSE",
    "vendor/cloudflare-tunnel/upstream/LICENSE-APACHE",
    "vendor/cloudflare-tunnel/upstream/LICENSE-MIT",
)

SOURCE_REQUIRED_DIRS = (
    "tweak/Sources/Core",
    "tweak/Sources/Settings",
    "tweak/Sources/Shared",
    "tweak/Sources/Native",
    "tweak/Sources/Redesigned",
    "tweak/Sources/App",
    "tweak/Sources/Diagnostics",
    "vendor/vitrine-pixie/NativeDownloads/src",
    "vendor/vitrine-pixie/NativeDownloads/targets",
    "vendor/audio/wdl/eel2",
    "vendor/cloudflare-tunnel/include",
    "vendor/cloudflare-tunnel/src",
    "icons",
)

PIXIE_REQUIRED_FILES = (
    "vendor/vitrine-pixie/LICENSE",
    "vendor/vitrine-pixie/NativeDownloads/tools/build_vitrine_9190.py",
    "vendor/vitrine-pixie/NativeDownloads/tools/select_target.py",
    "vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md",
    "tweak/Sources/Shared/Pixie/PixieCore.h",
    "tweak/Sources/Shared/Pixie/PixieCore.m",
    "tweak/Sources/Shared/Pixie/PixieDownloads.h",
    "tweak/Sources/Shared/Pixie/PixieDownloads.m",
    "tweak/Sources/Shared/Pixie/PixieNetwork.h",
    "tweak/Sources/Shared/Pixie/PixieNetwork.m",
    "tweak/Sources/Shared/Pixie/PixieSettings.m",
    "tweak/Sources/Shared/Pixie/PlayerDownload.x",
    "tweak/Sources/Shared/Pixie/PixieArtistMenu.x",
    "tweak/Sources/Shared/Pixie/OfflineLyrics.x",
    "tweak/Sources/Shared/Pixie/OfflineLyricsStore.swift",
    "tweak/Sources/Shared/Pixie/OfflineLyricsDatabase.swift",
)

PIXIE_REQUIRED_DIRS = (
    "vendor/vitrine-pixie/NativeDownloads/src",
    "vendor/vitrine-pixie/NativeDownloads/targets",
)

CHROMA_REFERENCE_DYLIB_SHA256 = frozenset({
    "73dfc87e3660b0194096456c0666ded34db9271ff6cd07b37756e117b1974d9c",  # Chroma 1.2.0 main
    "597068a7cbf3268eb876d011884947c972cd0c61cc4b425631f10c54e6d63198",  # Chroma 1.3.0 reference
    "728020664c80b505774388f35d6ec764165dccae215e96a5f30aeb83f727c0f5",  # Chroma 1.3.0 variant
    "b49bcab6652380f7d76fb8dafb595583088c58d2f303101b346218df7384c69a",  # AutoMix helper
    "46fc3b5917682cdfc216f2a27430f8c25b452dd418abacd5e93027503c1bcb58",  # AutoMix26 helper
    "b6ae743750aee940a0e919bb6f91b06c8efd40c41500af7a79354f2864623ea2",  # AppGroups helper
})


def parse_args(argv):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-root", default=str(SCRIPT_ROOT),
                        help="source tree to inspect (default: repository root)")
    parser.add_argument("--disposition", default=None,
                        help="Chroma disposition JSON (default: <source-root>/outputs/phase8-chroma-disposition.json)")
    parser.add_argument("--ipa", default=None,
                        help="optional candidate IPA built from this source tree")
    parser.add_argument("--overlay-plist", default=None,
                        help="overlay plist for verify-ipa.py (default: <source-root>/plist/liquid-glass.plist)")
    parser.add_argument("--json", action="store_true", help="print JSON instead of text")
    return parser.parse_args(argv)


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def check_provenance(root, report):
    license_path = root / "LICENSE"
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

    pixie_license = root / "vendor" / "vitrine-pixie" / "LICENSE"
    try:
        pixie_digest = sha256_file(pixie_license)
    except OSError as error:
        report.add("provenance.pixie_license", FAIL, "cannot read Pixie LICENSE: %s" % error)
    else:
        if pixie_digest == GPL3_SHA256:
            report.add("provenance.pixie_license", PASS, "Pixie GPL-3.0 licence matches the root licence")
        else:
            report.add("provenance.pixie_license", FAIL,
                       "Pixie LICENSE SHA-256 %s != root GPL-3.0 %s" % (pixie_digest, GPL3_SHA256))

    notice_path = root / "NOTICE.md"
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

    missing_notices = [rel for rel in NOTICE_FILES
                       if not (root / rel).is_file() or (root / rel).stat().st_size == 0]
    if missing_notices:
        report.add("provenance.notice_files", FAIL,
                   "missing or empty required notice files: " + ", ".join(missing_notices))
    else:
        report.add("provenance.notice_files", PASS,
                   "%d required notice/licence files present" % len(NOTICE_FILES))

    bad_headers = []
    bad_binaries = []
    for folder in ("tweak/Sources", "extension"):
        base = root / folder
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*")):
            if not path.is_file() or path.name == ".DS_Store":
                continue
            rel = str(path.relative_to(root))
            if path.suffix.lower() in (".dylib", ".ipa", ".deb", ".framework"):
                bad_binaries.append(rel)
                continue
            try:
                data = path.read_bytes()
            except OSError:
                continue
            if hashlib.sha256(data).hexdigest() in CHROMA_REFERENCE_DYLIB_SHA256:
                bad_binaries.append(rel)
                continue
            if path.suffix.lower() in (".m", ".mm", ".h", ".x", ".swift", ".c", ".cpp"):
                if b"polyform" in data.lower():
                    bad_headers.append(rel)
    if bad_headers:
        report.add("provenance.no_conflicting_header", FAIL,
                   "PolyForm header found in source inputs: " + ", ".join(bad_headers[:10]))
    else:
        report.add("provenance.no_conflicting_header", PASS,
                   "no PolyForm header in tweak/Sources or extension source inputs")
    if bad_binaries:
        report.add("provenance.no_chroma_binary", FAIL,
                   "compiled Chroma reference or binary found in source inputs: " + ", ".join(bad_binaries[:10]))
    else:
        report.add("provenance.no_chroma_binary", PASS,
                   "no Chroma reference dylib or compiled binary in tweak/Sources or extension")


def check_required_paths(root, files, dirs, report, check_id, label):
    missing = []
    for rel in files:
        path = root / rel
        if not path.is_file() or path.stat().st_size == 0:
            missing.append(rel)
    for rel in dirs:
        path = root / rel
        if not path.is_dir():
            missing.append(rel + "/")
        elif not any(item.is_file() for item in path.rglob("*")):
            missing.append(rel + "/ (empty)")
    if missing:
        report.add(check_id, FAIL, "missing or empty %s: %s" % (label, ", ".join(missing)))
    else:
        report.add(check_id, PASS, "%d files and %d directories present for %s" % (
            len(files), len(dirs), label))


def check_target(root, report):
    patterns = root / "vendor" / "vitrine-pixie" / "NativeDownloads" / "targets" / "patterns-9.2.4.json"
    try:
        value = json.loads(patterns.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        report.add("target.spotify_924", FAIL, "cannot read 9.2.4 target profile: %s" % error)
        return
    if not isinstance(value, dict):
        report.add("target.spotify_924", FAIL, "9.2.4 target profile is not a JSON object")
        return
    version = value.get("reference_version")
    build = value.get("reference_build")
    support_path = root / "tweak" / "Sources" / "Core" / "SGSpotifySupport.h"
    try:
        support = support_path.read_text(encoding="utf-8")
    except OSError as error:
        report.add("target.spotify_924", FAIL, "cannot read SGSpotifySupport.h: %s" % error)
        return
    errors = []
    if version != SUPPORTED_VERSION:
        errors.append("profile reference_version %r != %r" % (version, SUPPORTED_VERSION))
    if build != SUPPORTED_BUILD:
        errors.append("profile reference_build %r != %r" % (build, SUPPORTED_BUILD))
    if '@"9.2.4"' not in support:
        errors.append("SGSpotifySupport.h does not list 9.2.4 as a supported version")
    if errors:
        report.add("target.spotify_924", FAIL, "; ".join(errors))
    else:
        report.add("target.spotify_924", PASS,
                   "target Spotify %s (%s) with matching support header and Pixie profile" % (version, build))


def check_features(disposition_path, report):
    try:
        data = json.loads(Path(disposition_path).read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        report.add("features.chroma_1_2", BLOCKED,
                   "cannot read disposition %s: %s" % (disposition_path, error))
        return
    features = data.get("features") if isinstance(data, dict) else None
    if not isinstance(features, list) or not features:
        report.add("features.chroma_1_2", FAIL, "disposition has no features list")
        return
    required = []
    for feature in features:
        if not isinstance(feature, dict):
            continue
        origin = feature.get("phase7_origin") if isinstance(feature.get("phase7_origin"), dict) else {}
        if origin.get("exists_in_chroma_1_2") is True:
            required.append(feature)
    if not required:
        report.add("features.chroma_1_2", FAIL,
                   "disposition has no features marked exists_in_chroma_1_2")
        return
    counts = {}
    unmet = []
    for feature in required:
        status = str(feature.get("phase7_status") or "missing")
        if status != ALLOWED_FEATURE_STATUS:
            counts[status] = counts.get(status, 0) + 1
            unmet.append("%s:%s" % (feature.get("id", "?"), status))
    complete = len(required) - len(unmet)
    if unmet:
        report.add("features.chroma_1_2", BLOCKED,
                   "%d/%d Chroma 1.2 features have complete source-level status (%s); %d remain: %s" % (
                       complete, len(required), ALLOWED_FEATURE_STATUS, len(unmet),
                       ", ".join("%s=%d" % item for item in sorted(counts.items()))))
        report.extra["chroma_1_2_feature_counts"] = counts
        report.extra["chroma_1_2_unmet_examples"] = unmet[:10]
    else:
        report.add("features.chroma_1_2", PASS,
                   "%d/%d Chroma 1.2 features have complete source-level status (%s; host/static only, device unverified)" % (
                       complete, len(required), ALLOWED_FEATURE_STATUS))


def check_candidate(ipa, overlay_plist, report):
    if not ipa:
        report.add("candidate.ipa", BLOCKED,
                   "no candidate IPA supplied; a source foundation requires an arm64 output IPA with Pixie 1.5")
        return
    path = Path(ipa)
    if not path.is_file():
        report.add("candidate.ipa", FAIL, "candidate IPA not found: %s" % path)
        return
    try:
        digest = sha256_file(path)
    except OSError as error:
        report.add("candidate.ipa", FAIL, "cannot read candidate IPA: %s" % error)
        return
    overlay = Path(overlay_plist) if overlay_plist else SCRIPT_ROOT / "plist" / "liquid-glass.plist"
    command = [
        sys.executable, str(SCRIPT_ROOT / "scripts" / "verify-ipa.py"), str(path),
        "--overlay-plist", str(overlay), "--require-pixie", "--json",
    ]
    try:
        result = subprocess.run(command, capture_output=True, text=True, timeout=300, check=False)
    except (OSError, subprocess.TimeoutExpired) as error:
        report.add("candidate.ipa", FAIL, "could not run verify-ipa.py: %s" % error)
        return
    try:
        payload = json.loads(result.stdout)
    except ValueError:
        report.add("candidate.ipa", FAIL,
                   "verify-ipa.py produced no JSON (exit %s): %s" % (
                       result.returncode, (result.stderr or result.stdout).strip()[-300:]))
        return
    counts = payload.get("counts") or {}
    failed_ids = [check.get("id") for check in payload.get("checks", [])
                  if check.get("status") in ("FAIL", "BLOCKED", "NOT_VERIFIABLE")]
    if result.returncode == 0 and payload.get("overall") == "PASS":
        report.add("candidate.ipa", PASS,
                   "candidate IPA passes verify-ipa.py (all checks PASS; %d bytes; sha256 %s)" % (
                       path.stat().st_size, digest))
        report.extra["candidate_sha256"] = digest
    else:
        report.add("candidate.ipa", FAIL,
                   "candidate IPA fails verify-ipa.py (exit %s, overall %s): %s%s" % (
                       result.returncode, payload.get("overall"), ", ".join(str(x) for x in failed_ids[:12]),
                       (" (+%d more)" % (len(failed_ids) - 12)) if len(failed_ids) > 12 else "",
                   ) + ("; " + json.dumps(counts) if counts else ""))


def main(argv=None):
    args = parse_args(argv)
    root = Path(args.source_root).resolve()
    disposition = args.disposition or str(root / "outputs" / "phase8-chroma-disposition.json")
    overlay = args.overlay_plist or str(root / "plist" / "liquid-glass.plist")
    report = Report("source-foundation", artifact=str(root))

    check_provenance(root, report)
    check_required_paths(root, SOURCE_REQUIRED_FILES, SOURCE_REQUIRED_DIRS, report,
                         "source.components", "source components")
    check_required_paths(root, PIXIE_REQUIRED_FILES, PIXIE_REQUIRED_DIRS, report,
                         "source.pixie_integration", "Pixie 1.5 engine and host integration")
    check_target(root, report)
    check_features(disposition, report)
    check_candidate(args.ipa, overlay, report)

    if args.json:
        print(json.dumps(report.to_dict(), indent=2, sort_keys=True))
    else:
        print(report.render_text())
    return report.exit_code()


if __name__ == "__main__":
    sys.exit(main())
