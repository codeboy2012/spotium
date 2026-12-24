#!/usr/bin/env python3
"""Negative and positive fixture tests for scripts/verify-reconstruction.py.

All fixture IPAs and Mach-O stubs live in a temporary directory. No real IPA is
built or modified. The real workspace is only inspected in readiness mode.
"""

import copy
import hashlib
import json
import os
import plistlib
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GATE = os.path.join(ROOT, "scripts", "verify-reconstruction.py")
INVENTORY = os.path.join(ROOT, "outputs", "chroma-1.3.0-component-inventory.json")
KIT_MANIFEST = os.path.join(ROOT, "outputs", "chroma-kit-manifest.json")
STATUS = os.path.join(ROOT, "outputs", "reconstruction-status.json")

APP = "Payload/Spotify.app/"
MAIN_DYLIB = APP + "Frameworks/spotifyglass.dylib"
APP_GROUPS = APP + "Frameworks/SpotifyGlassAppGroups.dylib"
AUTOMIX = APP + "Frameworks/SpotifyGlassAutoMix.dylib"
AUTOMIX26 = APP + "Frameworks/SpotifyGlassAutoMix26.dylib"
LIVE_DIR = APP + "PlugIns/SpotifyGlassLiveActivity.appex/"
LINKS_DIR = APP + "PlugIns/SpotifyGlassLinks.appex/"
WIDGET_DIR = APP + "PlugIns/WidgetExtension.appex/"

FAILURES = []
CHECKS = 0

CANONICAL_FEATURES = [
    "base-redesigned-native-ui", "chroma-hub", "looks-themes", "logo-effects",
    "custom-fonts", "metal-shaders", "visualizer", "sing-stage-stems", "automix",
    "word-timing-model", "lyrics-sync-share", "rhyme-highlighting", "shazam-recognition",
    "ambient-sounds", "recaps", "playlist-games", "chroma-plus-account-cloud",
    "chroma-live-web-player", "local-files-share-tags", "open-in-chroma-links-extension",
    "alternate-icons-look-system", "live-activity-intents", "chroma-settings-integrations",
]
CANONICAL_ADDITIONS = [
    "local-files-browser-import", "audio-effects-presets", "autoeq-headphones",
    "dsp-balance", "head-gestures", "sleep-timer-fade", "shortcuts-action-button",
    "landscape-player", "privacy-adblock", "safari-open-in-spotify",
    "lan-web-player-tunnel", "lyrics-cloud-translation", "romanization-lyric-delay",
    "spotium-branding-icon-picker",
]
STOCK_APPEX = [
    ("IntentsExtension.appex", "com.spotify.client.intents", "IntentsExtension", "com.apple.intents-service"),
    ("LocalFilesShareExtension.appex", "com.spotify.client.localfilesshare", "LocalFilesShareExtension", "com.apple.share-services"),
    ("NotificationContentExtension.appex", "com.spotify.client.notificationcontent", "NotificationContentExtension", "com.apple.usernotifications.content-extension"),
    ("NotificationServiceExtension.appex", "com.spotify.client.notification", "NotificationServiceExtension", "com.apple.usernotifications.service"),
]


def check(cond, label):
    global CHECKS
    CHECKS += 1
    if not cond:
        FAILURES.append(label)


def run_gate(args):
    p = subprocess.run([sys.executable, GATE] + args, capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr


def hashlib_bytes(data):
    return hashlib.sha256(data).hexdigest()


def build_stub_binaries(td):
    """Build tiny arm64-compatible Mach-O stubs with the two LC_LOAD_DYLIB names."""
    dummy = os.path.join(td, "dummy.c")
    main = os.path.join(td, "main.c")
    widget = os.path.join(td, "widget.c")
    with open(dummy, "w") as f:
        f.write("void spotium_stub(void) {}\n")
    with open(main, "w") as f:
        f.write("int main(void) { return 0; }\n")
    with open(widget, "w") as f:
        f.write("int spotium_widget(void) { return 0; }\n")

    def compile_cmd(args):
        p = subprocess.run(args, cwd=td, capture_output=True, text=True)
        if p.returncode != 0:
            raise RuntimeError("stub compile failed: %s\n%s" % (" ".join(args), p.stderr))

    compile_cmd(["clang", "-dynamiclib", "-install_name", "@rpath/spotifyglass.dylib",
                 "-o", "libsg.dylib", "dummy.c"])
    compile_cmd(["clang", "-dynamiclib", "-install_name", "@rpath/SpotifyGlassAppGroups.dylib",
                 "-o", "libag.dylib", "dummy.c"])
    compile_cmd(["clang", "main.c", "./libsg.dylib", "./libag.dylib",
                 "-Wl,-rpath,@executable_path/Frameworks", "-o", "Spotify"])
    compile_cmd(["clang", "main.c", "./libsg.dylib",
                 "-Wl,-rpath,@executable_path/Frameworks", "-o", "Spotify-noappgroups"])
    compile_cmd(["clang", "-bundle", "widget.c", "./libag.dylib",
                 "-Wl,-rpath,@executable_path/Frameworks", "-o", "WidgetExtension"])

    ent = {
        "application-identifier": "TESTTEAM.com.spotify.client",
        "aps-environment": "production",
        "com.apple.developer.associated-domains": ["applinks:spotify.com"],
        "com.apple.developer.networking.multicast": True,
        "com.apple.developer.networking.wifi-info": True,
        "com.apple.developer.siri": True,
        "com.apple.security.application-groups": [
            "group.com.spotify.client.notification",
            "group.com.spotify.client.widget",
            "group.com.spotify.client.localfiles",
        ],
        "keychain-access-groups": ["TESTTEAM.com.spotify.client.extension-credentials"],
    }
    ent_path = os.path.join(td, "ent.plist")
    with open(ent_path, "wb") as f:
        plistlib.dump(ent, f)
    p = subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements", ent_path,
                        os.path.join(td, "Spotify")], capture_output=True, text=True)
    if p.returncode != 0:
        raise RuntimeError("codesign failed: %s" % p.stderr)

    def read(name):
        with open(os.path.join(td, name), "rb") as f:
            return f.read()

    # Strip signature to make an unsigned main binary for entitlement tests.
    unsigned = read("Spotify")
    unsigned_path = os.path.join(td, "Spotify-unsigned")
    with open(unsigned_path, "wb") as f:
        f.write(unsigned)
    subprocess.run(["codesign", "--remove-signature", unsigned_path],
                   capture_output=True, text=True)

    return {
        "Spotify": read("Spotify"),
        "Spotify-noappgroups": read("Spotify-noappgroups"),
        "Spotify-unsigned": read("Spotify-unsigned"),
        "WidgetExtension": read("WidgetExtension"),
    }


def build_fixture(td):
    stubs = build_stub_binaries(td)
    icon_names = ["SGAppIconTest%02d" % i for i in range(41)]

    info = {
        "CFBundleIdentifier": "com.spotify.client",
        "CFBundleShortVersionString": "9.2.8",
        "CFBundleVersion": "920802985",
        "CFBundleName": "Spotify",
        "SGPrimaryIconLook": "DiscoChroma",
        "UIDesignRequiresCompatibility": False,
        "NSSupportsLiveActivities": True,
        "NSSupportsLiveActivitiesFrequentUpdates": True,
        "MusicHapticsSupported": True,
        "NSBonjourServices": ["_spotify-ln-check._tcp", "_spotify-connect._tcp", "_googlecast._tcp"],
        "CFBundleIcons": {
            "CFBundlePrimaryIcon": {"CFBundleIconName": "SGPrimaryIcon"},
            "CFBundleAlternateIcons": {n: {"CFBundleIconFiles": [n + "60x60"]} for n in icon_names},
        },
        "CFBundleIcons~ipad": {
            "CFBundlePrimaryIcon": {"CFBundleIconName": "SGPrimaryIcon"},
            "CFBundleAlternateIcons": {n: {"CFBundleIconFiles": [n + "60x60"]} for n in icon_names},
        },
    }
    links_info = {
        "CFBundleIdentifier": "com.spotify.client.links",
        "CFBundleDisplayName": "Open in Spotium",
        "CFBundleExecutable": "SpotifyGlassLinks",
        "CFBundleName": "SpotifyGlassLinks",
        "CFBundlePackageType": "XPC!",
        "NSExtension": {
            "NSExtensionPointIdentifier": "com.apple.Safari.web-extension",
            "NSExtensionPrincipalClass": "SGLinksHandler",
        },
    }
    la_info = {
        "CFBundleIdentifier": "com.spotify.client.liveactivity",
        "CFBundleDisplayName": "Spotify",
        "CFBundleExecutable": "SpotifyGlassLiveActivity",
        "CFBundleName": "SpotifyGlassLiveActivity",
        "CFBundlePackageType": "XPC!",
        "CFBundleShortVersionString": "9.2.8",
        "CFBundleVersion": "920802985",
        "MinimumOSVersion": "17.0",
        "NSExtension": {"NSExtensionPointIdentifier": "com.apple.widgetkit-extension"},
    }
    host_actions = [
        "SGLikeSongIntent", "SGLiveActivityActionIntent", "SGNextTrackIntent",
        "SGPlayPauseIntent", "SGPlayQueuedTrackIntent", "SGPreviousTrackIntent",
        "SGRecognizeSongIntent", "SGSingIntent", "SGSleepTimerIntent",
    ]
    la_actions = host_actions + ["SGSleepTimerControlConfiguration"]

    def plist_bytes(d):
        return plistlib.dumps(d)

    dylib = b"FEATURE_BASE_OK\0FEATURE_REPLACED_OK\0ADDITION_LOCALFILES_OK\0" + b"X" * 32
    app_groups = b"APP_GROUPS_HELPER_STUB"
    files = {
        APP + "Info.plist": plist_bytes(info),
        APP + "Spotify": stubs["Spotify"],
        APP + "Assets.car": b"ASSETS_STUB",
        APP + "Metadata.appintents/extract.actionsdata": json.dumps({"actions": {a: {} for a in host_actions}}).encode(),
        APP + "Frameworks/spotifyglass.dylib": dylib,
        APP_GROUPS: app_groups,
        AUTOMIX: b"AUTOMIX_HELPER_STUB",
        AUTOMIX26: b"AUTOMIX26_HELPER_STUB",
        APP + "SGAppIconTest00.png": b"ICON_TEST_00",
        WIDGET_DIR + "Info.plist": plist_bytes({
            "CFBundleIdentifier": "com.spotify.client.widgetnowplaying",
            "CFBundleExecutable": "WidgetExtension",
            "CFBundlePackageType": "XPC!",
            "NSExtension": {"NSExtensionPointIdentifier": "com.apple.widgetkit-extension"},
        }),
        WIDGET_DIR + "WidgetExtension": stubs["WidgetExtension"],
        LINKS_DIR + "Info.plist": plist_bytes(links_info),
        LINKS_DIR + "SpotifyGlassLinks": b"SGLinksHandler-stub",
        LINKS_DIR + "manifest.json": json.dumps({
            "manifest_version": 3,
            "name": "Open in Spotium",
            "content_scripts": [{"matches": ["https://open.spotify.com/*"], "js": ["content.js"]}],
        }).encode(),
        LINKS_DIR + "content.js": b"// links stub\n",
        LIVE_DIR + "Info.plist": plist_bytes(la_info),
        LIVE_DIR + "SpotifyGlassLiveActivity": b"SGLiveActivityActionIntent-stub",
        LIVE_DIR + "Metadata.appintents/version.json": b'{"version":"3.0"}',
        LIVE_DIR + "Metadata.appintents/extract.actionsdata": json.dumps({"actions": {a: {} for a in la_actions}}).encode(),
    }
    for appex, bundle_id, executable, extension_point in STOCK_APPEX:
        files[APP + "PlugIns/" + appex + "/Info.plist"] = plist_bytes({
            "CFBundleIdentifier": bundle_id,
            "CFBundleExecutable": executable,
            "CFBundlePackageType": "XPC!",
            "NSExtension": {"NSExtensionPointIdentifier": extension_point},
        })
        files[APP + "PlugIns/" + appex + "/" + executable] = b"stock-extension-stub"

    old_main_sha = hashlib_bytes(b"OLD_CHROMA_MAIN_DYLIB_1_3_0")
    old_retired_sha = hashlib_bytes(b"OLD_RETIRED_ICON")
    components = [
        {"path": MAIN_DYLIB, "change": "added", "category": "main-tweak-dylib",
         "size_bytes": 19059088, "sha256": old_main_sha, "chroma_component_required": True},
        {"path": APP_GROUPS, "change": "added", "category": "helper-dylib-appgroups",
         "size_bytes": len(app_groups), "sha256": hashlib_bytes(app_groups), "chroma_component_required": True},
        {"path": APP + "SGAppIconTest00.png", "change": "added", "category": "alternate-icon-asset",
         "size_bytes": 12, "sha256": hashlib_bytes(b"ICON_TEST_00"), "chroma_component_required": True},
        {"path": APP + "SGAppIconRetired.png", "change": "added", "category": "alternate-icon-asset",
         "size_bytes": 17, "sha256": old_retired_sha, "chroma_component_required": True},
        {"path": APP + "Watch/WatchApp", "change": "removed", "category": "watch-app-removed",
         "size_bytes": 1, "sha256": hashlib_bytes(b"W"), "chroma_component_required": False,
         "expected_absent_in_candidate": True},
    ]
    inventory = {
        "summary": {"alternate_icon_names": icon_names},
        "components": components,
    }
    status = {
        "schema": 1,
        "replacements": [{
            "original_path": MAIN_DYLIB,
            "original_sha256": old_main_sha,
            "reason": "Rebuilt Chroma 1.3.0 source foundation with Spotium branding.",
            "replacement_path": MAIN_DYLIB,
            "replacement_sha256": hashlib_bytes(dylib),
            "compatibility_evidence": ["All Chroma feature markers retained in fixture"],
            "tests_performed": ["fixture gate self-test"],
        }],
        "removals": [{
            "original_path": APP + "SGAppIconRetired.png",
            "original_sha256": old_retired_sha,
            "justification": "Fixture: replaced icon look asset with equivalent fixture asset.",
        }],
        "features": [
            {"id": fid, "name": fid,
             "status": "replaced_verified" if fid == "chroma-hub" else "preserved",
             "markers": [{"target": "dylib",
                          "value": "FEATURE_REPLACED_OK" if fid == "chroma-hub" else "FEATURE_BASE_OK"}]}
            for fid in CANONICAL_FEATURES
        ] + [
            {"id": "retired-extra", "name": "Retired extra", "status": "intentionally_removed",
             "justification": "Fixture justified removal."},
        ],
        "pweevee_additions": [
            {"id": fid, "name": fid, "expected": True,
             "status": "replaced_verified" if fid == "safari-open-in-spotify" else "preserved",
             "markers": ([{"target": "links_resource", "value": "Open in Spotium"}]
                         if fid == "safari-open-in-spotify"
                         else [{"target": "dylib", "value": "ADDITION_LOCALFILES_OK"}])}
            for fid in CANONICAL_ADDITIONS
        ],
    }
    return files, inventory, status, stubs, info, links_info, old_main_sha, icon_names


def write_zip(path, files):
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as zf:
        for name, data in files.items():
            zf.writestr(name, data)


def run_case(td, name, files, inventory, status):
    cpath = os.path.join(td, name + ".ipa")
    ipath = os.path.join(td, name + "-inventory.json")
    spath = os.path.join(td, name + "-status.json")
    write_zip(cpath, files)
    with open(ipath, "w") as f:
        json.dump(inventory, f)
    with open(spath, "w") as f:
        json.dump(status, f)
    return run_gate(["--candidate", cpath, "--inventory", ipath, "--status", spath])


def main():
    # 1. Real workspace readiness and generated manifests.
    rc, out, err = run_gate([])
    check(rc == 5, "real readiness exits 5 (got %s)" % rc)
    check("missing-chroma-1.3.0-kit" in out and "supplied-kit-wrong-version" in out,
          "readiness reports missing/wrong Chroma 1.3.0 kit")
    check("kit-icon-payload-integrity-unverifiable" in out,
          "readiness reports unverifiable kit icon hashes")
    check("missing-chroma-1.3.0-source" in out, "readiness reports missing Chroma source")

    with open(KIT_MANIFEST) as f:
        manifest = json.load(f)
    summary = manifest["summary"]
    check(summary["file_count"] == 54 and len(manifest["files"]) == 54, "kit manifest has 54 files")
    check(summary["kit_json_version"] == "1.2.0" and summary["kit_json_spotify"] == "9.2.4",
          "kit manifest identifies 1.2.0 / 9.2.4")
    check(summary["icon_declared_checks"]["mismatch_count"] == 42, "42 icon payload hash mismatches")
    check(summary["integrity_declared_checks"]["all_match"] is True, "11 non-icon integrity entries match")
    check(len(summary["members_matching_chroma_1_3_0"]) == 5, "5 kit members match C13")
    required_cols = {"relative_path", "file_type", "size_bytes", "sha256", "category",
                     "dependencies", "artifact_kind", "required_for_final_ipa"}
    with open(os.path.join(ROOT, "outputs", "chroma-kit-manifest.csv")) as f:
        header = f.readline().strip().split(",")
    check(required_cols <= set(header), "kit manifest CSV has required columns")

    with open(INVENTORY) as f:
        cinv = json.load(f)
    csum = cinv["summary"]
    check(csum["added_count"] == 225 and csum["changed_count"] == 5 and csum["removed_count"] == 48,
          "C13 inventory counts 225/5/48")
    check(csum["alternate_icon_count"] == 41 and csum["preview_count"] == 42,
          "C13 inventory 41 icons / 42 previews")
    check(len(csum["variant_differences_vs_chroma_1_3_0"]) == 1,
          "variant differs from C13 only in spotifyglass.dylib")

    with open(STATUS) as f:
        real_status = json.load(f)
    check(real_status["reconstructed"] is False and real_status["candidate"] is None,
          "real status is blocked with no candidate")
    check(len(real_status["features"]) >= 20 and len(real_status["pweevee_additions"]) >= 10,
          "status covers Chroma features and PwEevee additions")

    with tempfile.TemporaryDirectory(prefix="reconstruction-gate-test-") as td:
        files, inventory, status, stubs, info, links_info, old_main_sha, icon_names = build_fixture(td)

        # 2. Positive fixture: preserved + replaced + justified removal + absent stock removal.
        rc, out, err = run_case(td, "base", files, inventory, status)
        check(rc == 0, "positive fixture passes (got %s)\n%s\n%s" % (rc, out, err))
        check("PASS" in out, "positive fixture prints PASS")
        check("2 preserved" in out and "1 replaced-verified" in out, "positive fixture component counts")
        if rc != 0:
            print(out)
            print(err)

        # 3. Missing helper dylib must fail.
        f = dict(files); f.pop(AUTOMIX)
        rc, out, err = run_case(td, "missing-helper", f, inventory, status)
        check(rc == 6 and "required core Chroma/Spotify file missing" in out and "SpotifyGlassAutoMix.dylib" in out,
              "missing helper fixture fails and names the file")

        # 4. Missing expected Chroma resource must fail.
        f = dict(files); f.pop(APP + "SGAppIconTest00.png")
        rc, out, err = run_case(td, "missing-resource", f, inventory, status)
        check(rc == 6 and "expected Chroma component missing" in out and "SGAppIconTest00.png" in out,
              "missing expected Chroma resource fails")

        # 5. Extension misregistration must fail.
        f = dict(files)
        bad_links = copy.deepcopy(links_info)
        bad_links["NSExtension"]["NSExtensionPointIdentifier"] = "com.apple.wrong"
        f[LINKS_DIR + "Info.plist"] = plistlib.dumps(bad_links)
        rc, out, err = run_case(td, "bad-links-registration", f, inventory, status)
        check(rc == 6 and "SpotifyGlassLinks extension point" in out, "misregistered Links extension fails")

        # 6. Missing extension Info.plist must fail.
        f = dict(files); f.pop(LINKS_DIR + "Info.plist")
        rc, out, err = run_case(td, "missing-links-plist", f, inventory, status)
        check(rc == 6 and "required extension Info.plist missing: SpotifyGlassLinks.appex" in out,
              "missing extension Info.plist fails")

        # 7. Missing required Info.plist configuration entry must fail.
        f = dict(files)
        bad_info = copy.deepcopy(info); bad_info.pop("SGPrimaryIconLook")
        f[APP + "Info.plist"] = plistlib.dumps(bad_info)
        rc, out, err = run_case(td, "missing-config", f, inventory, status)
        check(rc == 6 and "SGPrimaryIconLook is None, expected DiscoChroma" in out, "missing configuration entry fails")

        # 8. Wrong target Spotify version must fail.
        f = dict(files)
        bad_info = copy.deepcopy(info); bad_info["CFBundleShortVersionString"] = "9.2.4"
        f[APP + "Info.plist"] = plistlib.dumps(bad_info)
        rc, out, err = run_case(td, "wrong-version", f, inventory, status)
        check(rc == 6 and "expected 9.2.8" in out, "wrong Spotify version fails")

        # 9. Missing entitlement must fail.
        f = dict(files); f[APP + "Spotify"] = stubs["Spotify-unsigned"]
        rc, out, err = run_case(td, "missing-entitlements", f, inventory, status)
        check(rc == 6 and "entitlements unavailable" in out, "missing entitlements fails")

        # 10. Missing main-binary load command must fail.
        f = dict(files); f[APP + "Spotify"] = stubs["Spotify-noappgroups"]
        # Re-sign with the full entitlements so the load command is the only defect.
        tmp = os.path.join(td, "Spotify-noappgroups-signed")
        with open(tmp, "wb") as fp:
            fp.write(f[APP + "Spotify"])
        ent_path = os.path.join(td, "ent.plist")
        subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements", ent_path, tmp],
                       capture_output=True, text=True)
        f[APP + "Spotify"] = open(tmp, "rb").read()
        rc, out, err = run_case(td, "missing-load-command", f, inventory, status)
        check(rc == 6 and "missing LC_LOAD_DYLIB @rpath/SpotifyGlassAppGroups.dylib" in out,
              "missing injected load command fails")

        # 11. Unverified Chroma feature must fail.
        s = copy.deepcopy(status); s["features"][0]["status"] = "unverified"
        rc, out, err = run_case(td, "unverified-feature", files, inventory, s)
        check(rc == 6 and "unresolved status" in out, "unverified Chroma feature fails")

        # 12. Missing feature marker with updated replacement hash must fail.
        f = dict(files)
        new_dylib = b"FEATURE_REPLACED_OK\0ADDITION_LOCALFILES_OK\0" + b"X" * 32
        f[MAIN_DYLIB] = new_dylib
        s = copy.deepcopy(status)
        s["replacements"][0]["replacement_sha256"] = hashlib_bytes(new_dylib)
        rc, out, err = run_case(td, "missing-feature-marker", f, inventory, s)
        check(rc == 6 and "missing evidence marker" in out and "FEATURE_BASE_OK" in out,
              "missing Chroma feature marker fails")

        # 13. Omitted expected PwEevee addition must fail.
        s = copy.deepcopy(status)
        s["pweevee_additions"][0]["status"] = "intentionally_removed"
        s["pweevee_additions"][0]["justification"] = "not wanted"
        rc, out, err = run_case(td, "omitted-addition", files, inventory, s)
        check(rc == 6 and "expected PwEevee addition omitted" in out, "omitted PwEevee addition fails")

        # 14. Incomplete replacement manifest must fail.
        s = copy.deepcopy(status)
        s["replacements"][0].pop("tests_performed")
        rc, out, err = run_case(td, "incomplete-replacement", files, inventory, s)
        check(rc == 6 and "missing tests_performed" in out, "replacement without tests fails")

        # 14b. Required status lists cannot be emptied, and an omitted addition/feature fails.
        s = copy.deepcopy(status); s["features"] = []; s["pweevee_additions"] = []
        rc, out, err = run_case(td, "empty-status-lists", files, inventory, s)
        check(rc == 6 and "required Chroma feature omitted" in out and "expected PwEevee addition omitted" in out,
              "empty required feature/addition status lists fail")

        s = copy.deepcopy(status); s["pweevee_additions"].pop(0)
        rc, out, err = run_case(td, "dropped-addition", files, inventory, s)
        check(rc == 6 and "expected PwEevee addition omitted" in out and CANONICAL_ADDITIONS[0] in out,
              "dropped expected PwEevee addition fails")

        s = copy.deepcopy(status); s["features"].pop(0)
        rc, out, err = run_case(td, "dropped-feature", files, inventory, s)
        check(rc == 6 and "required Chroma feature omitted" in out and CANONICAL_FEATURES[0] in out,
              "dropped required Chroma feature fails")

        # 14c. A protected Chroma feature cannot be intentionally removed with a token justification.
        s = copy.deepcopy(status)
        for entry in s["features"]:
            if entry["id"] == "chroma-plus-account-cloud":
                entry["status"] = "intentionally_removed"
                entry["justification"] = "Fixture justification long enough."
        rc, out, err = run_case(td, "remove-core-feature", files, inventory, s)
        check(rc == 6 and "protected Chroma feature cannot be intentionally removed" in out,
              "intentional removal of protected Chroma feature fails")

        # 14d. Non-core feature removal requires a substantive justification, not a token.
        s = copy.deepcopy(status)
        for entry in s["features"]:
            if entry["id"] == "retired-extra":
                entry["justification"] = "x"
        rc, out, err = run_case(td, "token-justification", files, inventory, s)
        check(rc == 6 and "lacks a substantive explicit justification" in out,
              "token justification for intentional removal fails")

        # 14e. Wrong SGPrimaryIconLook and wrong stock-extension registration must fail.
        f = dict(files)
        bad_info = copy.deepcopy(info); bad_info["SGPrimaryIconLook"] = "TestLook"
        f[APP + "Info.plist"] = plistlib.dumps(bad_info)
        rc, out, err = run_case(td, "wrong-look", f, inventory, status)
        check(rc == 6 and "expected DiscoChroma" in out, "wrong SGPrimaryIconLook fails")

        f = dict(files)
        bad_stock = {
            "CFBundleIdentifier": "com.spotify.client.stub",
            "CFBundleExecutable": "LocalFilesShareExtension",
            "CFBundlePackageType": "XPC!",
            "NSExtension": {"NSExtensionPointIdentifier": "com.apple.share-services"},
        }
        f[APP + "PlugIns/LocalFilesShareExtension.appex/Info.plist"] = plistlib.dumps(bad_stock)
        rc, out, err = run_case(td, "wrong-stock-bundle-id", f, inventory, status)
        check(rc == 6 and "LocalFilesShareExtension.appex CFBundleIdentifier" in out,
              "wrong stock extension bundle ID fails")

        # 14f. An unreviewed extra Framework dylib must fail.
        f = dict(files); f[APP + "Frameworks/ExtraUnreviewed.dylib"] = b"extra-stub"
        rc, out, err = run_case(td, "extra-framework", f, inventory, status)
        check(rc == 6 and "unreviewed extra Framework file" in out and "ExtraUnreviewed.dylib" in out,
              "unreviewed extra Framework dylib fails")

        # 15. Replacement hash mismatch must fail.
        s = copy.deepcopy(status)
        s["replacements"][0]["replacement_sha256"] = "0" * 64
        rc, out, err = run_case(td, "replacement-hash", files, inventory, s)
        check(rc == 6 and "does not match replacement_sha256" in out, "replacement hash mismatch fails")

        # 16. Modified Chroma component without a replacement manifest entry must fail.
        s = copy.deepcopy(status); s["replacements"] = []
        rc, out, err = run_case(td, "no-replacement-record", files, inventory, s)
        check(rc == 6 and "modified without replacement manifest entry" in out,
              "modified Chroma component without replacement record fails")

        # 17. Intentional removal without justification must fail.
        s = copy.deepcopy(status); s["removals"][0]["justification"] = ""
        rc, out, err = run_case(td, "removal-no-justification", files, inventory, s)
        check(rc == 6 and "missing explicit justification" in out,
              "intentional removal without justification fails")

        # 18. Protected core removal must still fail even with a justification.
        inv2 = copy.deepcopy(inventory)
        inv2["components"].append({
            "path": AUTOMIX, "change": "added", "category": "helper-dylib-automix",
            "size_bytes": len(files[AUTOMIX]), "sha256": hashlib_bytes(files[AUTOMIX]),
            "chroma_component_required": True,
        })
        f = dict(files); f.pop(AUTOMIX)
        s = copy.deepcopy(status)
        s["removals"].append({
            "original_path": AUTOMIX, "original_sha256": hashlib_bytes(files[AUTOMIX]),
            "justification": "try to remove helper",
        })
        rc, out, err = run_case(td, "protected-removal", f, inv2, s)
        check(rc == 6 and "protected core Chroma component cannot be intentionally removed" in out,
              "protected core component removal fails")

        # 19. Restored stock-removed file must fail.
        f = dict(files); f[APP + "Watch/WatchApp"] = b"W"
        rc, out, err = run_case(td, "restored-watch", f, inventory, status)
        check(rc == 6 and "Chroma stock removal not preserved" in out,
              "restored Chroma-removed stock file fails")

        # 20. Missing App Intents action must fail.
        f = dict(files)
        acts = json.loads(f[APP + "Metadata.appintents/extract.actionsdata"])
        acts["actions"].pop("SGRecognizeSongIntent")
        f[APP + "Metadata.appintents/extract.actionsdata"] = json.dumps(acts).encode()
        rc, out, err = run_case(td, "missing-intent", f, inventory, status)
        check(rc == 6 and "missing Chroma actions" in out and "SGRecognizeSongIntent" in out,
              "missing Chroma App Intent action fails")

    if FAILURES:
        for failure in FAILURES:
            print("FAIL:", failure, file=sys.stderr)
        print("Reconstruction harness checks: %d, %d failures" % (CHECKS, len(FAILURES)))
        return 1
    print("Reconstruction harness checks: %d, 0 failures" % CHECKS)
    return 0


if __name__ == "__main__":
    sys.exit(main())
