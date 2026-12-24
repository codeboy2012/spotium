#!/usr/bin/env python3
"""Fail-closed reconstruction gate for Spotium v4 (Chroma 1.3.0 foundation).

Modes:
  readiness (default when no --candidate is given)
      Independently checks whether the workspace contains a Chroma 1.3.0 kit/source
      foundation, checks the inventory/status evidence, and exits 5 (BLOCKED) when
      the foundation is missing. It never builds an IPA.
  candidate (--candidate PATH)
      Compares a reconstructed IPA against the Chroma 1.3.0 component inventory,
      validates extension registration, Info.plist configuration, injected load
      commands, entitlements, Chroma feature markers, and PwEevee additions.
      Exits 0 only when every required component/feature/addition classifies as
      preserved, replaced with verified equivalent, or (non-core, justified)
      intentionally removed.

Exit codes:
  0  candidate passed all gates (or readiness is unblocked)
  2  unreadable/invalid inputs or schema errors
  5  readiness blocked (no candidate / missing Chroma 1.3.0 foundation)
  6  candidate failed the reconstruction completeness gate

Status manifest (outputs/reconstruction-status.json) schema:
  replacements: [{original_path, original_sha256, reason, replacement_path,
                  replacement_sha256, compatibility_evidence, tests_performed}]
  removals:     [{original_path, original_sha256, justification}]
  features / pweevee_additions:
      {id, name, status, markers?, justification?}
      status: preserved | replaced_verified | replaced | intentionally_removed |
              missing | unverified
      markers: [{target: dylib|links_binary|liveactivity_binary|
                         links_resource|liveactivity_resource|member, value: "..."}]
"""

import argparse
import glob
import hashlib
import json
import os
import plistlib
import re
import subprocess
import sys
import tempfile
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_INVENTORY = os.path.join(ROOT, "outputs", "chroma-1.3.0-component-inventory.json")
DEFAULT_STATUS = os.path.join(ROOT, "outputs", "reconstruction-status.json")
DEFAULT_KIT_MANIFEST = os.path.join(ROOT, "outputs", "chroma-kit-manifest.json")

REQUIRED_SPOTIFY_VERSION = "9.2.8"
REQUIRED_SPOTIFY_BUILD = "920802985"
REQUIRED_BUNDLE_ID = "com.spotify.client"
REQUIRED_APP_PREFIX = "Payload/Spotify.app/"

REQUIRED_STOCK_APPEX = [
    "IntentsExtension.appex",
    "LocalFilesShareExtension.appex",
    "NotificationContentExtension.appex",
    "NotificationServiceExtension.appex",
    "WidgetExtension.appex",
]
REQUIRED_CHROMA_APPEX = [
    "SpotifyGlassLinks.appex",
    "SpotifyGlassLiveActivity.appex",
]
REQUIRED_APPEX = REQUIRED_STOCK_APPEX + REQUIRED_CHROMA_APPEX

REQUIRED_HOST_ACTIONS = {
    "SGLikeSongIntent",
    "SGLiveActivityActionIntent",
    "SGNextTrackIntent",
    "SGPlayPauseIntent",
    "SGPlayQueuedTrackIntent",
    "SGPreviousTrackIntent",
    "SGRecognizeSongIntent",
    "SGSingIntent",
    "SGSleepTimerIntent",
}
REQUIRED_LIVE_ACTIVITY_ACTIONS = REQUIRED_HOST_ACTIONS | {
    "SGSleepTimerControlConfiguration",
}

# Canonical, immutable acceptance list. It is intentionally embedded in the gate (not
# read only from the mutable status JSON) so deleting entries from status cannot
# shrink the acceptance criteria. All core Chroma features must be preserved or
# replaced with verified equivalence; optional extras may be intentionally removed
# only with a substantive justification.
EXPECTED_FEATURE_IDS = (
    "base-redesigned-native-ui",
    "chroma-hub",
    "looks-themes",
    "logo-effects",
    "custom-fonts",
    "metal-shaders",
    "visualizer",
    "sing-stage-stems",
    "automix",
    "word-timing-model",
    "lyrics-sync-share",
    "rhyme-highlighting",
    "shazam-recognition",
    "ambient-sounds",
    "recaps",
    "playlist-games",
    "chroma-plus-account-cloud",
    "chroma-live-web-player",
    "local-files-share-tags",
    "open-in-chroma-links-extension",
    "alternate-icons-look-system",
    "live-activity-intents",
    "chroma-settings-integrations",
)
EXPECTED_ADDITION_IDS = (
    "local-files-browser-import",
    "audio-effects-presets",
    "autoeq-headphones",
    "dsp-balance",
    "head-gestures",
    "sleep-timer-fade",
    "shortcuts-action-button",
    "landscape-player",
    "privacy-adblock",
    "safari-open-in-spotify",
    "lan-web-player-tunnel",
    "lyrics-cloud-translation",
    "romanization-lyric-delay",
    "spotium-branding-icon-picker",
)
PROTECTED_FEATURE_IDS = frozenset(EXPECTED_FEATURE_IDS)

STOCK_APPEX_SPECS = {
    "IntentsExtension.appex": {
        "bundle_id": "com.spotify.client.intents",
        "executable": "IntentsExtension",
        "extension_point": "com.apple.intents-service",
    },
    "LocalFilesShareExtension.appex": {
        "bundle_id": "com.spotify.client.localfilesshare",
        "executable": "LocalFilesShareExtension",
        "extension_point": "com.apple.share-services",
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

ALLOWED_CHROMA_FRAMEWORK_DYLIBS = {
    REQUIRED_APP_PREFIX + "Frameworks/spotifyglass.dylib",
    REQUIRED_APP_PREFIX + "Frameworks/SpotifyGlassAutoMix.dylib",
    REQUIRED_APP_PREFIX + "Frameworks/SpotifyGlassAutoMix26.dylib",
    REQUIRED_APP_PREFIX + "Frameworks/SpotifyGlassAppGroups.dylib",
}
STOCK_FRAMEWORK_PREFIXES = (
    REQUIRED_APP_PREFIX + "Frameworks/MetaSmartGlassesKit.framework/",
    REQUIRED_APP_PREFIX + "Frameworks/RiveRuntime.framework/",
    REQUIRED_APP_PREFIX + "Frameworks/SpotifyShared.framework/",
)

C13_ONLY_SOURCE_MARKERS = [
    "SGHubPageController",
    "SGHubMaker",
    "SGRShaderStore",
    "SGRBarShaderStore",
    "SGRLyricsShaderStore",
    "SGSingController",
    "SGStemSeparator",
    "SGAMX",
    "SGAlign",
    "SGAWord",
    "SGAmbient",
    "SGRecap",
    "SGCoverGame",
    "SGLockStyle",
    "SGRTheme",
]

CORE_REQUIRED_EXACT = {
    "Payload/Spotify.app/Spotify",
    "Payload/Spotify.app/Info.plist",
    "Payload/Spotify.app/Assets.car",
    "Payload/Spotify.app/Metadata.appintents/extract.actionsdata",
    "Payload/Spotify.app/PlugIns/WidgetExtension.appex/WidgetExtension",
    "Payload/Spotify.app/Frameworks/spotifyglass.dylib",
    "Payload/Spotify.app/Frameworks/SpotifyGlassAutoMix.dylib",
    "Payload/Spotify.app/Frameworks/SpotifyGlassAutoMix26.dylib",
    "Payload/Spotify.app/Frameworks/SpotifyGlassAppGroups.dylib",
    "Payload/Spotify.app/PlugIns/SpotifyGlassLiveActivity.appex/Info.plist",
    "Payload/Spotify.app/PlugIns/SpotifyGlassLiveActivity.appex/SpotifyGlassLiveActivity",
    "Payload/Spotify.app/PlugIns/SpotifyGlassLiveActivity.appex/Metadata.appintents/extract.actionsdata",
    "Payload/Spotify.app/PlugIns/SpotifyGlassLiveActivity.appex/Metadata.appintents/version.json",
    "Payload/Spotify.app/PlugIns/SpotifyGlassLinks.appex/Info.plist",
    "Payload/Spotify.app/PlugIns/SpotifyGlassLinks.appex/SpotifyGlassLinks",
    "Payload/Spotify.app/PlugIns/SpotifyGlassLinks.appex/manifest.json",
    "Payload/Spotify.app/PlugIns/SpotifyGlassLinks.appex/content.js",
}

REQUIRED_ENTITLEMENTS = {
    "com.apple.developer.associated-domains": "nonempty-list",
    "com.apple.developer.networking.multicast": True,
    "com.apple.developer.networking.wifi-info": True,
    "com.apple.developer.siri": True,
    "aps-environment": "nonempty",
    "keychain-access-groups": "nonempty-list",
}
REQUIRED_APP_GROUPS = {
    "group.com.spotify.client.notification",
    "group.com.spotify.client.widget",
    "group.com.spotify.client.localfiles",
}


def is_protected_core(path):
    """Components that may be replaced but never intentionally removed."""
    if path in CORE_REQUIRED_EXACT:
        return True
    if path.startswith("Payload/Spotify.app/Frameworks/") and path.endswith(".dylib"):
        return True
    for appex in REQUIRED_CHROMA_APPEX:
        prefix = "Payload/Spotify.app/PlugIns/" + appex + "/"
        if path.startswith(prefix) and "/_CodeSignature/" not in path:
            return True
    return False


def sha256_zip_member(zf, name):
    h = hashlib.sha256()
    with zf.open(name) as fp:
        for chunk in iter(lambda: fp.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as fp:
        for chunk in iter(lambda: fp.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def is_nonempty(value):
    if isinstance(value, str):
        return bool(value.strip())
    if isinstance(value, (list, tuple, dict)):
        return bool(value)
    return value is not None


def extract_member(zf, name, dest):
    with zf.open(name) as src, open(dest, "wb") as dst:
        while True:
            chunk = src.read(1024 * 1024)
            if not chunk:
                break
            dst.write(chunk)
    return dest


def load_command_names(path):
    try:
        proc = subprocess.run(["otool", "-l", path], capture_output=True, text=True)
    except OSError:
        return None, "otool not available"
    if proc.returncode != 0:
        return None, proc.stderr.strip() or "otool -l failed"
    names = set(re.findall(r"^\s*name (.+?) \(offset \d+\)", proc.stdout, re.MULTILINE))
    return names, None


def code_sign_entitlements(path):
    try:
        proc = subprocess.run(
            ["codesign", "-d", "--entitlements", ":-", path],
            capture_output=True,
        )
    except OSError as exc:
        return None, "codesign not available: %s" % exc
    if proc.returncode != 0 or not proc.stdout.strip():
        return None, (proc.stderr.decode("utf-8", "replace").strip() or "no entitlements")
    try:
        return plistlib.loads(proc.stdout), None
    except Exception as exc:
        return None, "cannot parse entitlements: %s" % exc


def load_json(path, label, failures):
    try:
        with open(path, "r", encoding="utf-8") as fp:
            return json.load(fp)
    except Exception as exc:
        failures.append("cannot read %s %s: %s" % (label, path, exc))
        return None


def scan_kits():
    kits = []
    for path in sorted(glob.glob(os.path.join(ROOT, "out", "*.zip"))):
        try:
            with zipfile.ZipFile(path) as zf:
                if "kit.json" not in zf.namelist():
                    continue
                data = json.loads(zf.read("kit.json"))
                kits.append({
                    "path": os.path.relpath(path, ROOT),
                    "version": data.get("version"),
                    "spotify": data.get("spotify"),
                    "spotifyVersions": data.get("spotifyVersions"),
                    "size_bytes": os.path.getsize(path),
                })
        except Exception:
            continue
    return kits


def scan_c13_source_markers():
    hits = {}
    sources = os.path.join(ROOT, "tweak", "Sources")
    if not os.path.isdir(sources):
        return hits
    needles = [m.encode() for m in C13_ONLY_SOURCE_MARKERS]
    for dirpath, _, filenames in os.walk(sources):
        for filename in filenames:
            if not filename.endswith((".m", ".h", ".x", ".swift")):
                continue
            path = os.path.join(dirpath, filename)
            try:
                data = open(path, "rb").read()
            except OSError:
                continue
            for marker, needle in zip(C13_ONLY_SOURCE_MARKERS, needles):
                if needle in data:
                    hits.setdefault(marker, []).append(os.path.relpath(path, ROOT))
    return hits


def readiness(args):
    failures = []
    blockers = []

    kits = scan_kits()
    has_c13_kit = any(
        str(k.get("version", "")).startswith("1.3")
        and ("9.2.8" == str(k.get("spotify")) or "9.2.8" in (k.get("spotifyVersions") or []))
        for k in kits
    )
    if not has_c13_kit:
        blockers.append({
            "id": "missing-chroma-1.3.0-kit",
            "detail": "No Chroma 1.3.0 kit for Spotify 9.2.8 exists in out/; found kits: %s"
                      % (", ".join("%s (version %s, Spotify %s)" % (k["path"], k["version"], k["spotify"]) for k in kits) or "none"),
        })
    non_c13 = [k for k in kits if not (str(k.get("version", "")).startswith("1.3")
                                       and "9.2.8" in ([str(k.get("spotify"))] + list(k.get("spotifyVersions") or [])))]
    if non_c13:
        blockers.append({
            "id": "supplied-kit-wrong-version",
            "detail": "Supplied kit(s) are not Chroma 1.3.0 for Spotify 9.2.8: %s"
                      % ", ".join("%s=%s/%s" % (k["path"], k["version"], k["spotify"]) for k in non_c13),
        })

    kit_manifest = load_json(DEFAULT_KIT_MANIFEST, "kit manifest", failures)
    if kit_manifest:
        summary = kit_manifest.get("summary", {})
        if summary.get("kit_json_version") != "1.3.0" or summary.get("kit_json_spotify") != "9.2.8":
            blockers.append({
                "id": "manifest-kit-not-1.3.0",
                "detail": "Kit manifest records version %s for Spotify %s (needed 1.3.0 / 9.2.8)."
                          % (summary.get("kit_json_version"), summary.get("kit_json_spotify")),
            })
        icon_check = summary.get("icon_declared_checks", {})
        if icon_check and not icon_check.get("all_match", False):
            blockers.append({
                "id": "kit-icon-payload-integrity-unverifiable",
                "detail": "%d/%d icon payloads do not match kit.json declared SHA-256; protection profile %s has no decoder in the kit."
                          % (icon_check.get("mismatch_count", 0), icon_check.get("count", 0),
                             summary.get("kit_json_protection", {}).get("profile")),
            })
        integrity = summary.get("integrity_declared_checks", {})
        if integrity and not integrity.get("all_match", True):
            blockers.append({
                "id": "kit-integrity-mismatch",
                "detail": "kit.json integrity mismatches: %s" % integrity.get("mismatches"),
            })

    source_hits = scan_c13_source_markers()
    missing_source_markers = [m for m in C13_ONLY_SOURCE_MARKERS if m not in source_hits]
    if missing_source_markers:
        blockers.append({
            "id": "missing-chroma-1.3.0-source",
            "detail": "No source files in tweak/Sources contain %d/%d C13-only class markers (%s)."
                      % (len(missing_source_markers), len(C13_ONLY_SOURCE_MARKERS), ", ".join(missing_source_markers[:8])),
        })

    status = load_json(DEFAULT_STATUS, "reconstruction status", failures)
    status_blocker_ids = []
    if status:
        status_blocker_ids = [b.get("id") for b in status.get("blockers", []) if isinstance(b, dict)]
        features = status.get("features") or []
        additions = status.get("pweevee_additions") or []
        unresolved_features = [f.get("id") for f in features
                               if f.get("status") not in ("preserved", "replaced", "replaced_verified", "intentionally_removed")]
        unresolved_additions = [f.get("id") for f in additions
                                if f.get("expected", True) and f.get("status") not in ("preserved", "replaced", "replaced_verified")]
        if unresolved_features:
            blockers.append({
                "id": "unverified-chroma-features",
                "detail": "%d Chroma features lack preserved/replaced/justified-removed status: %s"
                          % (len(unresolved_features), ", ".join(str(x) for x in unresolved_features[:10])),
            })
        if unresolved_additions:
            blockers.append({
                "id": "unverified-pweevee-additions",
                "detail": "%d expected PwEevee additions lack preserved/replaced status: %s"
                          % (len(unresolved_additions), ", ".join(str(x) for x in unresolved_additions[:10])),
            })
        if status.get("reconstructed") is True and not status.get("candidate"):
            blockers.append({
                "id": "reconstructed-without-candidate",
                "detail": "Status claims reconstructed=true but no candidate IPA is recorded.",
            })
        # Record the documented blockers that cannot be recomputed statically (licensing, device).
        computed_ids = {b["id"] for b in blockers}
        for b in status.get("blockers", []):
            if isinstance(b, dict) and b.get("id") in ("licensing-not-established", "device-signing-unavailable",
                                                         "pwEevee-9.2.8-incompatibility",
                                                         "compiled-only-kit-and-ipas") and b["id"] not in computed_ids:
                blockers.append({"id": b["id"], "detail": b.get("summary", "")})

    result = {
        "mode": "readiness",
        "passed": not blockers and not failures,
        "candidate": None,
        "blockers": blockers,
        "failures": failures,
        "kits_scanned": kits,
        "source_markers_found": {k: v for k, v in source_hits.items()},
        "status_documented_blockers": status_blocker_ids,
    }
    if failures:
        code = 2
    elif blockers:
        code = 5
    else:
        code = 0

    if args.json:
        print(json.dumps(result, indent=2, sort_keys=False))
    if code == 5:
        print("Reconstruction gate: BLOCKED — no Chroma 1.3.0 foundation for Spotium v4.")
        for b in blockers:
            print("  [%s] %s" % (b["id"], b["detail"]))
        print("No IPA was built. See outputs/chroma-1.3.0-preservation-report.md.")
    elif code == 2:
        print("Reconstruction gate: INPUT ERROR")
        for f in failures:
            print("  FAIL:", f)
    else:
        print("Reconstruction gate: READINESS PASSED — candidate IPA still requires candidate validation.")
    return code


class CandidateContext:
    def __init__(self, zf, names):
        self.zf = zf
        self.names = set(names)
        self._hash_cache = {}
        self._bytes_cache = {}

    def has(self, name):
        return name in self.names

    def sha(self, name):
        if name not in self._hash_cache:
            self._hash_cache[name] = sha256_zip_member(self.zf, name)
        return self._hash_cache[name]

    def read(self, name):
        if name not in self._bytes_cache:
            self._bytes_cache[name] = self.zf.read(name)
        return self._bytes_cache[name]

    def members_under(self, prefix):
        return [n for n in self.names if n.startswith(prefix)]

    def any_bytes_contains(self, prefix, needle):
        for name in self.members_under(prefix):
            if needle in self._bytes_cache.get(name, self.zf.read(name)):
                return True
        return False


def marker_present(ctx, marker, failures, owner):
    if not isinstance(marker, dict) or "target" not in marker or "value" not in marker:
        failures.append("%s: invalid marker %r" % (owner, marker))
        return False
    target = marker["target"]
    value = marker["value"]
    if not isinstance(value, str):
        failures.append("%s: marker value must be a string" % owner)
        return False
    if target == "member":
        return ctx.has(value)
    if target == "dylib":
        name = REQUIRED_APP_PREFIX + "Frameworks/spotifyglass.dylib"
        return ctx.has(name) and ctx.read(name).find(value.encode("utf-8")) >= 0
    if target == "links_binary":
        name = REQUIRED_APP_PREFIX + "PlugIns/SpotifyGlassLinks.appex/SpotifyGlassLinks"
        return ctx.has(name) and ctx.read(name).find(value.encode("utf-8")) >= 0
    if target == "liveactivity_binary":
        name = REQUIRED_APP_PREFIX + "PlugIns/SpotifyGlassLiveActivity.appex/SpotifyGlassLiveActivity"
        return ctx.has(name) and ctx.read(name).find(value.encode("utf-8")) >= 0
    if target == "links_resource":
        return ctx.any_bytes_contains(REQUIRED_APP_PREFIX + "PlugIns/SpotifyGlassLinks.appex/", value.encode("utf-8"))
    if target == "liveactivity_resource":
        return ctx.any_bytes_contains(REQUIRED_APP_PREFIX + "PlugIns/SpotifyGlassLiveActivity.appex/", value.encode("utf-8"))
    failures.append("%s: unknown marker target %r" % (owner, target))
    return False


def validate_replacement_entries(status, expected_components, ctx, failures, warnings):
    replacements = status.get("replacements") or []
    removals = status.get("removals") or []
    rep_by_path = {}
    rem_by_path = {}

    for i, entry in enumerate(replacements):
        owner = "replacements[%d]" % i
        if not isinstance(entry, dict):
            failures.append("%s: not an object" % owner)
            continue
        path = entry.get("original_path")
        if path in rep_by_path:
            failures.append("%s: duplicate replacement entry for %s" % (owner, path))
            continue
        rep_by_path[path] = entry
        expected = expected_components.get(path)
        if expected is None:
            failures.append("%s: original_path %r is not a Chroma-added/changed component" % (owner, path))
            continue
        if entry.get("original_sha256") != expected["sha256"]:
            failures.append("%s: original_sha256 does not match reference for %s" % (owner, path))
        if not is_nonempty(entry.get("reason")):
            failures.append("%s: missing reason for %s" % (owner, path))
        if not is_nonempty(entry.get("compatibility_evidence")):
            failures.append("%s: missing compatibility_evidence for %s" % (owner, path))
        if not is_nonempty(entry.get("tests_performed")):
            failures.append("%s: missing tests_performed for %s" % (owner, path))
        repl_path = entry.get("replacement_path")
        repl_sha = entry.get("replacement_sha256")
        if not is_nonempty(repl_path) or not isinstance(repl_sha, str) or not re.fullmatch(r"[0-9a-f]{64}", repl_sha):
            failures.append("%s: missing/invalid replacement_path or replacement_sha256 for %s" % (owner, path))
            continue
        if not ctx.has(repl_path):
            failures.append("%s: replacement_path %s is absent from candidate" % (owner, repl_path))
            continue
        actual_sha = ctx.sha(repl_path)
        if actual_sha != repl_sha:
            failures.append("%s: candidate member %s hash %s does not match replacement_sha256 %s"
                            % (owner, repl_path, actual_sha, repl_sha))
        if is_protected_core(path):
            warnings.append("core component replaced with documented evidence: %s -> %s" % (path, repl_path))

    for i, entry in enumerate(removals):
        owner = "removals[%d]" % i
        if not isinstance(entry, dict):
            failures.append("%s: not an object" % owner)
            continue
        path = entry.get("original_path")
        if path in rem_by_path:
            failures.append("%s: duplicate removal entry for %s" % (owner, path))
            continue
        rem_by_path[path] = entry
        expected = expected_components.get(path)
        if expected is None:
            failures.append("%s: original_path %r is not a Chroma-added/changed component" % (owner, path))
            continue
        if entry.get("original_sha256") != expected["sha256"]:
            failures.append("%s: original_sha256 does not match reference for %s" % (owner, path))
        if not is_nonempty(entry.get("justification")):
            failures.append("%s: missing explicit justification for %s" % (owner, path))
        if is_protected_core(path):
            failures.append("%s: protected core Chroma component cannot be intentionally removed: %s" % (owner, path))
        if ctx.has(path):
            failures.append("%s: path marked intentionally removed is still present in candidate: %s" % (owner, path))

    return rep_by_path, rem_by_path


def validate_extensions_and_config(ctx, info, inventory_summary, failures):
    # Main Info.plist configuration.
    if info.get("CFBundleIdentifier") != REQUIRED_BUNDLE_ID:
        failures.append("Info.plist CFBundleIdentifier is %r, expected %s"
                        % (info.get("CFBundleIdentifier"), REQUIRED_BUNDLE_ID))
    if str(info.get("CFBundleShortVersionString")) != REQUIRED_SPOTIFY_VERSION:
        failures.append("Info.plist CFBundleShortVersionString is %r, expected %s"
                        % (info.get("CFBundleShortVersionString"), REQUIRED_SPOTIFY_VERSION))
    if str(info.get("CFBundleVersion")) != REQUIRED_SPOTIFY_BUILD:
        failures.append("Info.plist CFBundleVersion is %r, expected %s"
                        % (info.get("CFBundleVersion"), REQUIRED_SPOTIFY_BUILD))
    if info.get("SGPrimaryIconLook") != "DiscoChroma":
        failures.append("Info.plist SGPrimaryIconLook is %r, expected DiscoChroma"
                        % info.get("SGPrimaryIconLook"))
    if info.get("UIDesignRequiresCompatibility") is not False:
        failures.append("Info.plist UIDesignRequiresCompatibility must be false")
    for key in ("NSSupportsLiveActivities", "NSSupportsLiveActivitiesFrequentUpdates", "MusicHapticsSupported"):
        if info.get(key) is not True:
            failures.append("Info.plist %s must be true" % key)
    bonjour = info.get("NSBonjourServices") or []
    for service in ("_spotify-connect._tcp", "_googlecast._tcp"):
        if service not in bonjour:
            failures.append("Info.plist NSBonjourServices is missing %s" % service)

    icons = info.get("CFBundleIcons") or {}
    primary = (icons.get("CFBundlePrimaryIcon") or {}).get("CFBundleIconName")
    if primary != "SGPrimaryIcon":
        failures.append("Info.plist primary icon is %r, expected SGPrimaryIcon" % primary)
    alt = icons.get("CFBundleAlternateIcons") or {}
    ipad_alt = ((info.get("CFBundleIcons~ipad") or {}).get("CFBundleAlternateIcons") or {})
    expected_names = inventory_summary.get("alternate_icon_names") or []
    if expected_names:
        missing_phone = [n for n in expected_names if n not in alt]
        if missing_phone:
            failures.append("Info.plist alternate icon registration missing %d Chroma icon names (e.g. %s)"
                            % (len(missing_phone), ", ".join(missing_phone[:5])))
        missing_ipad = [n for n in expected_names if n not in ipad_alt]
        if missing_ipad:
            failures.append("Info.plist iPad alternate icon registration missing %d Chroma icon names (e.g. %s)"
                            % (len(missing_ipad), ", ".join(missing_ipad[:5])))
    else:
        if len(alt) < 41:
            failures.append("Info.plist has %d alternate icons, expected at least 41" % len(alt))
        if len(ipad_alt) < 41:
            failures.append("Info.plist iPad alternate icons has %d entries, expected at least 41" % len(ipad_alt))

    # Required app extensions exist (registered by directory + Info.plist in bundle).
    for appex in REQUIRED_APPEX:
        prefix = REQUIRED_APP_PREFIX + "PlugIns/" + appex + "/"
        if not ctx.members_under(prefix):
            failures.append("required extension missing: %s" % appex)
        if not ctx.has(prefix + "Info.plist"):
            failures.append("required extension Info.plist missing: %s" % appex)

    # Stock extensions must keep their Spotify bundle IDs, executables and extension points.
    for appex, spec in STOCK_APPEX_SPECS.items():
        prefix = REQUIRED_APP_PREFIX + "PlugIns/" + appex + "/"
        if not ctx.has(prefix + "Info.plist"):
            continue
        try:
            pl = plistlib.loads(ctx.read(prefix + "Info.plist"))
        except Exception as exc:
            failures.append("%s Info.plist is not parseable: %s" % (appex, exc))
            continue
        if pl.get("CFBundleIdentifier") != spec["bundle_id"]:
            failures.append("%s CFBundleIdentifier is %r, expected %s"
                            % (appex, pl.get("CFBundleIdentifier"), spec["bundle_id"]))
        exe = pl.get("CFBundleExecutable")
        if exe != spec["executable"] or not ctx.has(prefix + str(exe)):
            failures.append("%s executable missing or misnamed: %r (expected %s)"
                            % (appex, exe, spec["executable"]))
        ext = pl.get("NSExtension") or {}
        if ext.get("NSExtensionPointIdentifier") != spec["extension_point"]:
            failures.append("%s extension point is %r, expected %s"
                            % (appex, ext.get("NSExtensionPointIdentifier"), spec["extension_point"]))
    # Links extension registration and resources.
    links_prefix = REQUIRED_APP_PREFIX + "PlugIns/SpotifyGlassLinks.appex/"
    links_info = None
    if ctx.has(links_prefix + "Info.plist"):
        try:
            links_info = plistlib.loads(ctx.read(links_prefix + "Info.plist"))
        except Exception as exc:
            failures.append("SpotifyGlassLinks.appex Info.plist is not parseable: %s" % exc)
    if links_info is not None:
        if links_info.get("CFBundleIdentifier") != "com.spotify.client.links":
            failures.append("SpotifyGlassLinks CFBundleIdentifier is %r, expected com.spotify.client.links"
                            % links_info.get("CFBundleIdentifier"))
        exe = links_info.get("CFBundleExecutable")
        if exe != "SpotifyGlassLinks" or not ctx.has(links_prefix + str(exe)):
            failures.append("SpotifyGlassLinks executable missing or misnamed: %r" % exe)
        ext = links_info.get("NSExtension") or {}
        if ext.get("NSExtensionPointIdentifier") != "com.apple.Safari.web-extension":
            failures.append("SpotifyGlassLinks extension point is %r, expected com.apple.Safari.web-extension"
                            % ext.get("NSExtensionPointIdentifier"))
        if ext.get("NSExtensionPrincipalClass") != "SGLinksHandler":
            failures.append("SpotifyGlassLinks principal class is %r, expected SGLinksHandler"
                            % ext.get("NSExtensionPrincipalClass"))
    for res in ("manifest.json", "content.js"):
        if not ctx.has(links_prefix + res):
            failures.append("SpotifyGlassLinks resource missing: %s" % res)
    if ctx.has(links_prefix + "manifest.json"):
        try:
            manifest = json.loads(ctx.read(links_prefix + "manifest.json"))
            if manifest.get("manifest_version") != 3:
                failures.append("SpotifyGlassLinks manifest_version is not 3")
            if not manifest.get("content_scripts"):
                failures.append("SpotifyGlassLinks manifest has no content_scripts")
        except Exception as exc:
            failures.append("SpotifyGlassLinks manifest.json is not parseable: %s" % exc)

    # Live Activity extension registration and metadata.
    la_prefix = REQUIRED_APP_PREFIX + "PlugIns/SpotifyGlassLiveActivity.appex/"
    la_info = None
    if ctx.has(la_prefix + "Info.plist"):
        try:
            la_info = plistlib.loads(ctx.read(la_prefix + "Info.plist"))
        except Exception as exc:
            failures.append("SpotifyGlassLiveActivity.appex Info.plist is not parseable: %s" % exc)
    if la_info is not None:
        if la_info.get("CFBundleIdentifier") != "com.spotify.client.liveactivity":
            failures.append("SpotifyGlassLiveActivity CFBundleIdentifier is %r, expected com.spotify.client.liveactivity"
                            % la_info.get("CFBundleIdentifier"))
        exe = la_info.get("CFBundleExecutable")
        if exe != "SpotifyGlassLiveActivity" or not ctx.has(la_prefix + str(exe)):
            failures.append("SpotifyGlassLiveActivity executable missing or misnamed: %r" % exe)
        ext = la_info.get("NSExtension") or {}
        if ext.get("NSExtensionPointIdentifier") != "com.apple.widgetkit-extension":
            failures.append("SpotifyGlassLiveActivity extension point is %r, expected com.apple.widgetkit-extension"
                            % ext.get("NSExtensionPointIdentifier"))
        if str(la_info.get("MinimumOSVersion")) != "17.0":
            failures.append("SpotifyGlassLiveActivity MinimumOSVersion is %r, expected 17.0"
                            % la_info.get("MinimumOSVersion"))

    # App Intents action metadata.
    host_actions_path = REQUIRED_APP_PREFIX + "Metadata.appintents/extract.actionsdata"
    if ctx.has(host_actions_path):
        try:
            actions = set(json.loads(ctx.read(host_actions_path)).get("actions", {}))
            missing = sorted(REQUIRED_HOST_ACTIONS - actions)
            if missing:
                failures.append("host App Intents metadata missing Chroma actions: %s" % ", ".join(missing))
        except Exception as exc:
            failures.append("host App Intents metadata is not parseable: %s" % exc)
    la_actions_path = la_prefix + "Metadata.appintents/extract.actionsdata"
    if ctx.has(la_actions_path):
        try:
            actions = set(json.loads(ctx.read(la_actions_path)).get("actions", {}))
            missing = sorted(REQUIRED_LIVE_ACTIVITY_ACTIONS - actions)
            if missing:
                failures.append("Live Activity App Intents metadata missing actions: %s" % ", ".join(missing))
        except Exception as exc:
            failures.append("Live Activity App Intents metadata is not parseable: %s" % exc)

    # Mach-O load commands and entitlements requiring extracted main binary.
    with tempfile.TemporaryDirectory(prefix="reconstruction-gate-") as td:
        main_name = REQUIRED_APP_PREFIX + "Spotify"
        widget_name = REQUIRED_APP_PREFIX + "PlugIns/WidgetExtension.appex/WidgetExtension"
        launcher_path = None
        if ctx.has(main_name):
            launcher_path = extract_member(ctx.zf, main_name, os.path.join(td, "Spotify"))
            names, err = load_command_names(launcher_path)
            if err:
                failures.append("cannot read main binary load commands: %s" % err)
            else:
                for needed in ("@rpath/spotifyglass.dylib", "@rpath/SpotifyGlassAppGroups.dylib"):
                    if needed not in names:
                        failures.append("main binary is missing LC_LOAD_DYLIB %s" % needed)
            ents, err = code_sign_entitlements(launcher_path)
            if err:
                failures.append("main binary entitlements unavailable: %s" % err)
            else:
                validate_entitlements(ents, failures)
        if ctx.has(widget_name):
            widget_path = extract_member(ctx.zf, widget_name, os.path.join(td, "WidgetExtension"))
            names, err = load_command_names(widget_path)
            if err:
                failures.append("cannot read WidgetExtension load commands: %s" % err)
            elif "@rpath/SpotifyGlassAppGroups.dylib" not in names:
                failures.append("WidgetExtension is missing LC_LOAD_DYLIB @rpath/SpotifyGlassAppGroups.dylib")


def validate_entitlements(ents, failures):
    if not isinstance(ents, dict):
        failures.append("main binary entitlements are not a dictionary")
        return
    app_id = str(ents.get("application-identifier") or "")
    if not app_id.endswith("." + REQUIRED_BUNDLE_ID):
        failures.append("entitlement application-identifier %r does not end with .%s"
                        % (app_id, REQUIRED_BUNDLE_ID))
    for key, want in REQUIRED_ENTITLEMENTS.items():
        value = ents.get(key)
        if want == "nonempty-list":
            if not isinstance(value, list) or not value:
                failures.append("required entitlement %s is absent or empty" % key)
        elif want == "nonempty":
            if not is_nonempty(value):
                failures.append("required entitlement %s is absent or empty" % key)
        elif value is not want:
            failures.append("required entitlement %s is %r, expected %r" % (key, value, want))
    groups = ents.get("com.apple.security.application-groups")
    if not isinstance(groups, list):
        failures.append("required entitlement com.apple.security.application-groups is absent")
    else:
        missing = sorted(REQUIRED_APP_GROUPS - set(groups))
        if missing:
            failures.append("application-groups entitlement missing: %s" % ", ".join(missing))


def validate_feature_entries(entries, label, ctx, failures, expected_ids, protected_ids=frozenset(),
                             require_presence=False):
    counts = {}
    seen = set()
    for entry in entries:
        if not isinstance(entry, dict) or not entry.get("id"):
            failures.append("%s: malformed feature entry %r" % (label, entry))
            continue
        fid = entry["id"]
        if fid in seen:
            failures.append("%s:%s: duplicate feature entry" % (label, fid))
            continue
        seen.add(fid)
        raw_status = entry.get("status")
        status = "replaced_verified" if raw_status == "replaced" else raw_status
        counts[status] = counts.get(status, 0) + 1
        owner = "%s:%s" % (label, fid)
        if status in ("preserved", "replaced_verified"):
            markers = entry.get("markers") or []
            if not markers:
                failures.append("%s: status %s has no evidence markers" % (owner, status))
                continue
            for marker in markers:
                if not marker_present(ctx, marker, failures, owner):
                    failures.append("%s: missing evidence marker %r" % (owner, marker))
        elif status == "intentionally_removed":
            if require_presence:
                failures.append("%s: expected PwEevee addition omitted (intentional removal not allowed)" % owner)
            elif fid in protected_ids:
                failures.append("%s: protected Chroma feature cannot be intentionally removed" % owner)
            else:
                justification = entry.get("justification")
                if not is_nonempty(justification) or len(justification.strip()) < 10:
                    failures.append("%s: intentional removal lacks a substantive explicit justification" % owner)
        else:
            failures.append("%s: unresolved status %r (must be preserved, replaced_verified, or justified removal)"
                            % (owner, raw_status))

    missing = sorted(set(expected_ids) - seen)
    if missing:
        counts["missing_from_status"] = len(missing)
    for fid in missing:
        if require_presence:
            failures.append("%s: expected PwEevee addition omitted (missing from status): %s" % (label, fid))
        else:
            failures.append("%s: required Chroma feature omitted (missing from status): %s" % (label, fid))
    return counts


def validate_candidate_scope(ctx, inventory_components, rep_by_path, failures):
    """Reject unreviewed extra Chroma-namespace files and extensions."""
    declared_replacement_paths = {
        e.get("replacement_path") for e in rep_by_path.values() if is_nonempty(e.get("replacement_path"))
    }
    expected_paths = {c.get("path") for c in inventory_components}

    plugins_prefix = REQUIRED_APP_PREFIX + "PlugIns/"
    found_appex = set()
    for name in ctx.names:
        if name.startswith(plugins_prefix):
            rest = name[len(plugins_prefix):]
            if "/" in rest and rest.split("/", 1)[0].endswith(".appex"):
                found_appex.add(rest.split("/", 1)[0])
    extra_appex = sorted(found_appex - set(REQUIRED_APPEX))
    for appex in extra_appex:
        failures.append("unreviewed extra extension in candidate: %s" % appex)
    for appex in sorted(set(REQUIRED_APPEX) - found_appex):
        failures.append("required extension missing: %s" % appex)

    frameworks_prefix = REQUIRED_APP_PREFIX + "Frameworks/"
    for name in sorted(ctx.names):
        if name.startswith(frameworks_prefix):
            if name in ALLOWED_CHROMA_FRAMEWORK_DYLIBS or name in declared_replacement_paths:
                continue
            if any(name.startswith(p) for p in STOCK_FRAMEWORK_PREFIXES):
                continue
            failures.append("unreviewed extra Framework file in candidate: %s" % name)
        elif name.endswith(".dylib") and name not in declared_replacement_paths and name not in expected_paths:
            failures.append("unreviewed extra dylib outside Frameworks in candidate: %s" % name)

def candidate(args):
    failures = []
    warnings = []
    inventory = load_json(args.inventory, "component inventory", failures)
    status = load_json(args.status, "reconstruction status", failures)
    if failures:
        print("Reconstruction gate: INPUT ERROR")
        for f in failures:
            print("  FAIL:", f)
        return 2

    components = inventory.get("components") or []
    inventory_summary = inventory.get("summary") or {}
    expected_components = {
        c["path"]: c for c in components
        if c.get("change") in ("added", "changed") and c.get("chroma_component_required", True)
    }
    removed_from_stock = [c for c in components if c.get("change") == "removed"]

    # Reference integrity check (skipped for synthetic fixtures whose inventory has no reference hash).
    ref = inventory_summary.get("reference") or {}
    if ref.get("present") and ref.get("sha256"):
        ref_abs = ref.get("path") if os.path.isabs(ref.get("path", "")) else os.path.join(ROOT, ref.get("path", ""))
        if not os.path.exists(ref_abs):
            failures.append("reference IPA for inventory is missing: %s" % ref.get("path"))
        elif sha256_file(ref_abs) != ref.get("sha256"):
            failures.append("reference IPA hash does not match inventory: %s" % ref.get("path"))

    try:
        zf = zipfile.ZipFile(args.candidate)
    except (zipfile.BadZipFile, OSError) as exc:
        failures.append("cannot open candidate IPA %s: %s" % (args.candidate, exc))
        print("Reconstruction gate: FAILED")
        for f in failures:
            print("  FAIL:", f)
        return 6

    with zf:
        names = [i.filename for i in zf.infolist() if not i.is_dir()]
        ctx = CandidateContext(zf, names)
        roots = {
            "/".join(n.split("/")[:2]) + "/"
            for n in names if n.startswith("Payload/") and len(n.split("/")) >= 3 and n.split("/")[1].endswith(".app")
        }
        if roots != {REQUIRED_APP_PREFIX}:
            failures.append("candidate must contain exactly Payload/Spotify.app/ (found %s)" % sorted(roots))
        info_name = REQUIRED_APP_PREFIX + "Info.plist"
        info = None
        if ctx.has(info_name):
            try:
                info = plistlib.loads(ctx.read(info_name))
            except Exception as exc:
                failures.append("cannot parse Info.plist: %s" % exc)
        else:
            failures.append("candidate is missing Payload/Spotify.app/Info.plist")

        rep_by_path, rem_by_path = validate_replacement_entries(
            status, expected_components, ctx, failures, warnings
        )

        preserved = []
        replaced = []
        intentional_removed = []
        missing_or_unverified = []

        for path, comp in sorted(expected_components.items()):
            ref_sha = comp["sha256"]
            rep = rep_by_path.get(path)
            rem = rem_by_path.get(path)
            if ctx.has(path):
                actual = ctx.sha(path)
                if actual == ref_sha:
                    preserved.append(path)
                elif rep is not None:
                    repl_path = rep.get("replacement_path")
                    repl_sha = rep.get("replacement_sha256")
                    if is_nonempty(repl_path) and ctx.has(repl_path) and ctx.sha(repl_path) == repl_sha \
                            and is_nonempty(rep.get("reason")) and is_nonempty(rep.get("compatibility_evidence")) \
                            and is_nonempty(rep.get("tests_performed")) \
                            and rep.get("original_sha256") == ref_sha:
                        replaced.append(path)
                    else:
                        missing_or_unverified.append(path)
                        failures.append("component changed without a complete verified replacement record: %s" % path)
                else:
                    missing_or_unverified.append(path)
                    failures.append("component modified without replacement manifest entry: %s" % path)
            else:
                if rem is not None and is_nonempty(rem.get("justification")) and not is_protected_core(path):
                    intentional_removed.append(path)
                else:
                    missing_or_unverified.append(path)
                    if rem is not None and is_protected_core(path):
                        failures.append("protected core component missing: %s" % path)
                    elif rem is None:
                        failures.append("expected Chroma component missing: %s" % path)

        # Chroma components absent by reference design (Watch app, META-INF) must stay absent.
        preserved_absent = []
        for comp in removed_from_stock:
            path = comp["path"]
            if ctx.has(path):
                failures.append("Chroma stock removal not preserved (unexpected file present): %s" % path)
            else:
                preserved_absent.append(path)

        # Core required files must exist irrespective of inventory filtering.
        for path in sorted(CORE_REQUIRED_EXACT):
            if not ctx.has(path):
                msg = "required core Chroma/Spotify file missing: %s" % path
                if msg not in failures:
                    failures.append(msg)

        # Configuration/extension checks.
        if info is not None:
            validate_extensions_and_config(ctx, info, inventory_summary, failures)
        else:
            validate_extensions_and_config(ctx, {}, inventory_summary, failures)

        # Candidate scope: no unreviewed Framework/dylib/extension additions.
        validate_candidate_scope(ctx, components, rep_by_path, failures)

        # Features and expected PwEevee additions (canonical required lists).
        feature_counts = validate_feature_entries(
            status.get("features") or [], "feature", ctx, failures,
            EXPECTED_FEATURE_IDS, PROTECTED_FEATURE_IDS, False
        )
        addition_counts = validate_feature_entries(
            status.get("pweevee_additions") or [], "pwevee", ctx, failures,
            EXPECTED_ADDITION_IDS, EXPECTED_ADDITION_IDS, True
        )

        # Status recomputation guard: if status says all preserved but no candidate markers fail,
        # the marker checks above are authoritative.

    passed = not failures
    result = {
        "mode": "candidate",
        "candidate": args.candidate,
        "passed": passed,
        "components": {
            "expected": len(expected_components),
            "preserved_unchanged": len(preserved),
            "replaced_with_verified_equivalent": len(replaced),
            "intentionally_removed_with_justification": len(intentional_removed),
            "missing_or_unverified": len(missing_or_unverified),
            "reference_removed_files_preserved_absent": len(preserved_absent),
            "reference_removed_total": len(removed_from_stock),
        },
        "features": feature_counts,
        "pweevee_additions": addition_counts,
        "failures": failures,
        "warnings": warnings,
    }
    code = 0 if passed else 6
    if args.json:
        print(json.dumps(result, indent=2, sort_keys=False))
    print("Reconstruction gate: %s" % ("PASS" if passed else "FAIL"))
    c = result["components"]
    print("  components: %d preserved, %d replaced-verified, %d justified removals, %d missing/unverified (%d Chroma-removed files kept absent)"
          % (c["preserved_unchanged"], c["replaced_with_verified_equivalent"],
             c["intentionally_removed_with_justification"], c["missing_or_unverified"],
             c["reference_removed_files_preserved_absent"]))
    print("  features:", feature_counts, " pweevee additions:", addition_counts)
    for w in warnings:
        print("  WARN:", w)
    for f in failures:
        print("  FAIL:", f)
    return code


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--candidate", help="reconstructed IPA to validate")
    parser.add_argument("--inventory", default=DEFAULT_INVENTORY)
    parser.add_argument("--status", default=DEFAULT_STATUS)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args(argv)
    if args.candidate:
        return candidate(args)
    return readiness(args)


if __name__ == "__main__":
    sys.exit(main())
