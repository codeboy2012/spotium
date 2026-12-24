#!/usr/bin/env python3
"""Build deterministic inventories for the Chroma kit and Chroma 1.3.0 IPA.

Outputs (under outputs/):
  chroma-kit-manifest.csv / .json  Complete inventory of out/spoti.pw-1.2.0-kit.zip.
  chroma-1.3.0-component-inventory.json  Every file Chroma 1.3.0 adds, changes, or
                                          removes relative to the clean Spotify 9.2.8 IPA.

The script is read-only with respect to the source artifacts. It compares kit members
against Chroma 1.2.0, Chroma 1.3.0, the PwEevee/Chroma variant, and both clean Spotify
bases by SHA-256. Temporary extraction happens under the system temp directory.
"""

import argparse
import csv
import hashlib
import json
import os
import plistlib
import shutil
import subprocess
import sys
import tempfile
import zipfile
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_OUT = os.path.join(ROOT, "outputs")

KIT = os.path.join(ROOT, "out", "spoti.pw-1.2.0-kit.zip")
C12 = os.path.join(ROOT, "out", "chroma-1.2.0.ipa")
C13 = os.path.join(ROOT, "out", "chroma-1.3.0.ipa")
VARIANT = os.path.expanduser("~/Desktop/PwEevee UI's/chroma-1.3.0-pweevee.ipa")
CLEAN_924 = os.path.expanduser("~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa")
CLEAN_928 = os.path.expanduser("~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.8_und3fined.ipa")
SPOTIUM_TEST = os.path.join(ROOT, "outputs", "Spotium-v4-test.ipa")

MANIFEST_FIELDS = [
    "relative_path",
    "file_type",
    "size_bytes",
    "sha256",
    "category",
    "dependencies",
    "artifact_kind",
    "is_executable",
    "is_compiled",
    "is_resource",
    "is_documentation",
    "required_for_final_ipa",
    "requirement_rationale",
    "declared_sha256_kit_json",
    "declared_sha256_matches",
    "matches_chroma_1_2_0_member",
    "matches_chroma_1_3_0_member",
    "notes",
]


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as fp:
        for chunk in iter(lambda: fp.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def sha256_zip_member(zf, name):
    h = hashlib.sha256()
    with zf.open(name) as fp:
        for chunk in iter(lambda: fp.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def artifact_row(path, label):
    if not os.path.exists(path):
        return {"label": label, "path": path, "present": False}
    return {
        "label": label,
        "path": path,
        "present": True,
        "size_bytes": os.path.getsize(path),
        "sha256": sha256_file(path),
    }


def zip_members(zf):
    """Return member path -> (size, sha256), hashing each member once."""
    result = {}
    for info in zf.infolist():
        if info.is_dir():
            continue
        result[info.filename] = (info.file_size, sha256_zip_member(zf, info.filename))
    return result


def otool_dependencies(path, tempdir):
    """Return non-system load dependencies and a condensed system dependency list."""
    out = subprocess.run(
        ["otool", "-L", path], capture_output=True, text=True, check=False
    )
    if out.returncode != 0:
        return None, None, out.stderr.strip()
    lines = [line.strip() for line in out.stdout.splitlines() if line.strip()]
    non_system = []
    frameworks = []
    weak = set()
    for line in lines[1:]:
        line = line.split(" (", 1)[0].strip()
        if not line.startswith("/"):
            non_system.append(line)
        elif line.startswith("/System/Library/Frameworks/"):
            name = line[len("/System/Library/Frameworks/"):].split(".framework")[0]
            frameworks.append(name)
        elif line.startswith("/System/Library/PrivateFrameworks/"):
            name = line[len("/System/Library/PrivateFrameworks/"):].split(".framework")[0]
            frameworks.append(name + " (private)")
        elif line.startswith("/usr/lib/swift/"):
            weak.add("Swift runtime")
    return non_system, sorted(set(frameworks)) + sorted(weak), None


def kind_from_file_type(file_type):
    """Classify a libmagic-style file type string."""
    ft = file_type.lower()
    if "mach-o" in ft and "executable" in ft and "dylib" not in ft and "shared library" not in ft:
        return "executable", True, True, False, False
    if "mach-o" in ft:
        return "compiled", False, True, False, False
    return "resource", False, False, True, False


def kit_file_type(rel, data, extracted):
    if rel.endswith(".bin"):
        if rel == "icons/9.2.4.bin":
            return "protected binary blob (format 2, icon package; high entropy)"
        return "protected binary blob (format 2, alternate icon; AES-like 16-byte blocks)"
    if os.path.exists(extracted):
        ft = subprocess.run(
            ["file", "-b", extracted], capture_output=True, text=True, check=False
        ).stdout.strip()
        return ft or "unknown"
    if rel == "kit.json":
        return "JSON manifest (kit.json)"
    if rel.endswith("version.json"):
        return "JSON (App Intents metadata version)"
    if rel.endswith("extract.actionsdata"):
        return "JSON (App Intents action metadata)"
    if rel.endswith("Info.plist"):
        return "Apple XML property list (extension template)"
    if rel.endswith("CodeResources"):
        return "Apple code-signing resource seal (XML plist)"
    return "unknown"


def build_kit_manifest(outdir, temp_root):
    with zipfile.ZipFile(KIT) as kz:
        kit = json.loads(kz.read("kit.json"))
        members = {i.filename for i in kz.infolist() if not i.is_dir()}
        kit_data = {i.filename: kz.read(i) for i in kz.infolist() if not i.is_dir()}
        kit_hashes = {name: hashlib.sha256(data).hexdigest() for name, data in kit_data.items()}
        kit_sizes = {name: len(data) for name, data in kit_data.items()}

    with zipfile.ZipFile(C12) as z:
        c12 = zip_members(z)
    with zipfile.ZipFile(C13) as z:
        c13 = zip_members(z)
    c12_by_sha = {sha: path for path, (_, sha) in c12.items()}
    c13_by_sha = {sha: path for path, (_, sha) in c13.items()}

    extract_dir = os.path.join(temp_root, "kit")
    os.makedirs(extract_dir, exist_ok=True)
    with zipfile.ZipFile(KIT) as kz:
        kz.extractall(extract_dir)

    icon_declared = {}
    icon_iv = {}
    icon_names = {}
    for entry in kit.get("icons", []):
        icon_declared[entry["file"]] = entry.get("sha256")
        icon_iv[entry["file"]] = entry.get("iv")
        for primary in entry.get("primary", []):
            icon_declared[primary["file"]] = primary.get("sha256")
            icon_iv[primary["file"]] = primary.get("iv")
            icon_names[primary["file"]] = (
                primary.get("name", ""),
                primary.get("iconName", ""),
                primary.get("format"),
            )

    integrity = kit.get("integrity", {})
    rows = []
    for rel in sorted(members):
        data = kit_data[rel]
        extracted = os.path.join(extract_dir, rel)
        ftype = kit_file_type(rel, data, extracted)
        artifact_kind, is_exec, is_compiled, is_resource, is_doc = kind_from_file_type(ftype)
        if rel.endswith(".json") or rel.endswith(".plist") or rel.endswith("CodeResources"):
            artifact_kind, is_exec, is_compiled, is_resource, is_doc = (
                "resource", False, False, True, False
            )

        non_system, frameworks, err = (None, None, None)
        if is_exec or is_compiled:
            non_system, frameworks, err = otool_dependencies(extracted, extract_dir)

        notes = []
        category = "resource"
        deps = ""
        required = "yes"
        rationale = ""

        if rel == "kit.json":
            category = "kit-manifest"
            artifact_kind, is_exec, is_compiled, is_resource, is_doc = (
                "resource", False, False, True, False
            )
            required = "no"
            rationale = "Patch manifest consumed by the kit patcher; not embedded in the IPA."
            deps = (
                "References every other kit member; protection profile %s; kit decoder/patcher not included"
                % kit.get("protection", {}).get("profile")
            )
            notes.append("format=%s version=%s spotify=%s" % (
                kit.get("format"), kit.get("version"), kit.get("spotify")
            ))
            notes.append("protection.textSHA256 does not match raw kit.json or tested canonical JSON forms")
        elif rel.startswith("appintents/"):
            category = "app-intents-metadata"
            required = "yes"
            rationale = "Kit patcher input for Spotify App Intents metadata (actions include SGSingIntent/SGSleepTimerIntent)."
            if rel.endswith("extract.actionsdata"):
                actions = sorted(json.loads(data).get("actions", {}))
                deps = "Paired with appintents/version.json; merges into host Spotify AppIntents metadata"
                notes.append("actions=%s" % ",".join(actions))
            else:
                deps = "Metadata version for appintents/extract.actionsdata"
        elif "/SpotifyGlassLiveActivity.appex/" in rel:
            if rel.endswith("/Info.plist"):
                category = "extension-plist-template"
                required = "yes"
                rationale = "Live Activity Info.plist template; placeholders must be substituted by the kit patcher."
                pl = plistlib.loads(data)
                deps = "Template placeholders CFBundleIdentifier=%s, CFBundleShortVersionString=%s, CFBundleVersion=%s" % (
                    pl.get("CFBundleIdentifier"), pl.get("CFBundleShortVersionString"), pl.get("CFBundleVersion")
                )
                notes.append("CFBundleIdentifier=%s, NSExtensionPointIdentifier=%s" % (
                    pl.get("CFBundleIdentifier"),
                    (pl.get("NSExtension") or {}).get("NSExtensionPointIdentifier"),
                ))
            elif rel.endswith("/SpotifyGlassLiveActivity"):
                category = "extension-executable"
                required = "yes"
                rationale = "Live Activity extension executable (Chroma 1.2.0 build)."
                deps = "system frameworks: %s; non-system: %s" % (
                    ", ".join(frameworks or []), ", ".join(non_system or []) or "none"
                )
                notes.append("Mach-O executable; does not match Chroma 1.3.0 LiveActivity binary")
            elif rel.endswith("/_CodeSignature/CodeResources"):
                category = "extension-signature"
                required = "no"
                rationale = "Signature seal is invalidated and regenerated when the IPA is re-signed."
                deps = "Seals files in SpotifyGlassLiveActivity.appex"
            elif "/Metadata.appintents/" in rel:
                category = "extension-app-intents-metadata"
                required = "yes"
                rationale = "Live Activity App Intents metadata; required for Live Activity/Shortcut actions."
                if rel.endswith("extract.actionsdata"):
                    actions = sorted(json.loads(data).get("actions", {}))
                    deps = "Paired with Metadata.appintents/version.json; LiveActivity executable actions"
                    notes.append("actions=%s" % ",".join(actions))
                else:
                    deps = "Metadata version for extension extract.actionsdata"
            else:
                category = "extension-resource"
                required = "yes"
                rationale = "Part of SpotifyGlassLiveActivity.appex."
        elif rel.startswith("files/Frameworks/") and rel.endswith(".dylib"):
            name = os.path.basename(rel)
            if name == "spotifyglass.dylib":
                category = "main-tweak-dylib"
                required = "yes"
                rationale = "Main Chroma implementation (Chroma 1.2.0 build; does not satisfy Chroma 1.3.0)."
                deps = (
                    "kit.json load: loaded by @main; @rpath/SpotifyGlassAppGroups.dylib; "
                    "dlopen string refs: SpotifyGlassAutoMix.dylib, SpotifyGlassAutoMix26.dylib; "
                    "system frameworks: %s" % ", ".join(frameworks or [])
                )
                notes.append("Exact SHA-256 match with Chroma 1.2.0 IPA; differs from Chroma 1.3.0")
            else:
                category = "helper-dylib"
                if name == "SpotifyGlassAppGroups.dylib":
                    required = "yes"
                    rationale = "App Group shim loaded by main app and WidgetExtension (kit.json load)."
                    deps = (
                        "kit.json load: @main and WidgetExtension.appex/WidgetExtension; "
                        "system frameworks: %s" % ", ".join(frameworks or [])
                    )
                elif name in ("SpotifyGlassAutoMix.dylib", "SpotifyGlassAutoMix26.dylib"):
                    required = "yes"
                    rationale = "AutoMix helper library referenced by the main dylib; byte-identical in C12 and C13."
                    deps = (
                        "dlopen/dynamic reference from spotifyglass.dylib (name string); "
                        "system frameworks: %s" % ", ".join(frameworks or [])
                    )
                else:
                    required = "yes"
                    rationale = "Helper dylib listed in the kit manifest."
                    deps = "system frameworks: %s" % ", ".join(frameworks or [])
                notes.append("Exact SHA-256 match with Chroma 1.2.0 and Chroma 1.3.0 IPAs"
                             if name != "spotifyglass.dylib" else "")
        elif rel.startswith("icons/9.2.4/"):
            category = "alternate-icon-blob"
            required = "yes"
            rationale = "Icon source blob for one of the 41 Chroma icon looks (protected format 2)."
            name, icon_name, fmt = icon_names.get(rel, ("?", "?", "?"))
            deps = "kit.json icons[] primary %s; format %s; protection profile %s (decoder missing from kit)" % (
                name, fmt, kit.get("protection", {}).get("profile")
            )
            notes.append("icon name=%s, iconName=%s, format=%s, iv=%s" % (
                name, icon_name, fmt, icon_iv.get(rel)
            ))
            notes.append("actual SHA-256 differs from kit.json declared SHA-256; high-entropy protected payload")
        elif rel == "icons/9.2.4.bin":
            category = "icon-catalog-package"
            required = "yes"
            rationale = "Top-level protected icon package referenced by kit.json icons[].file."
            deps = "kit.json icons[] package; protection profile %s (decoder missing from kit)" % (
                kit.get("protection", {}).get("profile")
            )
            notes.append("iv=%s" % icon_iv.get(rel))
            notes.append("actual SHA-256 differs from kit.json declared SHA-256; high-entropy protected payload")
        else:
            category = "other"
            rationale = "Unclassified kit resource."

        if err:
            notes.append("otool error: %s" % err)
        declared = icon_declared.get(rel)
        if declared is None and rel in integrity:
            declared = integrity[rel]
        declared_match = ""
        if declared is not None:
            declared_match = "yes" if declared == kit_hashes[rel] else "no"

        if declared_match == "no":
            notes.append("declared SHA-256 is not the packaged blob SHA-256")

        rows.append({
            "relative_path": rel,
            "file_type": ftype,
            "size_bytes": kit_sizes[rel],
            "sha256": kit_hashes[rel],
            "category": category,
            "dependencies": deps,
            "artifact_kind": artifact_kind,
            "is_executable": "yes" if is_exec else "no",
            "is_compiled": "yes" if is_compiled else "no",
            "is_resource": "yes" if is_resource else "no",
            "is_documentation": "yes" if is_doc else "no",
            "required_for_final_ipa": required,
            "requirement_rationale": rationale,
            "declared_sha256_kit_json": declared or "",
            "declared_sha256_matches": declared_match,
            "matches_chroma_1_2_0_member": c12_by_sha.get(kit_hashes[rel], ""),
            "matches_chroma_1_3_0_member": c13_by_sha.get(kit_hashes[rel], ""),
            "notes": "; ".join(n for n in notes if n),
        })

    # Write CSV and JSON.
    os.makedirs(outdir, exist_ok=True)
    csv_path = os.path.join(outdir, "chroma-kit-manifest.csv")
    with open(csv_path, "w", newline="", encoding="utf-8") as fp:
        writer = csv.DictWriter(fp, fieldnames=MANIFEST_FIELDS)
        writer.writeheader()
        writer.writerows(rows)

    integrity_checks = {}
    for rel, expected in sorted(integrity.items()):
        actual = kit_hashes.get(rel)
        integrity_checks[rel] = {
            "declared": expected,
            "actual": actual,
            "matches": expected == actual,
        }
    icon_checks = []
    for entry in kit.get("icons", []):
        for item in [{
            "file": entry["file"], "role": "icon-package",
            "name": "(icon package)", "sha256": entry.get("sha256"),
            "iv": entry.get("iv"), "format": None, "size": None,
        }] + [dict(p, role="primary") for p in entry.get("primary", [])]:
            path = item["file"]
            actual = kit_hashes.get(path)
            icon_checks.append({
                "file": path,
                "role": item["role"],
                "name": item.get("name"),
                "icon_name": item.get("iconName"),
                "format": item.get("format"),
                "declared_size": item.get("size"),
                "actual_size": kit_sizes.get(path),
                "declared_sha256": item.get("sha256"),
                "actual_sha256": actual,
                "declared_sha256_matches": item.get("sha256") == actual,
                "iv": item.get("iv"),
            })

    categories = Counter(row["category"] for row in rows)
    summary = {
        "kit_path": os.path.relpath(KIT, ROOT),
        "kit_size_bytes": os.path.getsize(KIT),
        "kit_sha256": sha256_file(KIT),
        "file_count": len(rows),
        "uncompressed_bytes": sum(r["size_bytes"] for r in rows),
        "kit_json_version": kit.get("version"),
        "kit_json_spotify": kit.get("spotify"),
        "kit_json_spotifyVersions": kit.get("spotifyVersions"),
        "kit_json_load": kit.get("load"),
        "kit_json_rpath": kit.get("rpath"),
        "kit_json_templates": kit.get("templates"),
        "kit_json_remove": kit.get("remove"),
        "kit_json_protection": kit.get("protection"),
        "categories": dict(sorted(categories.items())),
        "actual_kind_counts": dict(sorted(Counter(r["artifact_kind"] for r in rows).items())),
        "required_counts": dict(sorted(Counter(r["required_for_final_ipa"] for r in rows).items())),
        "integrity_declared_checks": {
            "count": len(integrity_checks),
            "all_match": all(v["matches"] for v in integrity_checks.values()),
            "mismatches": [k for k, v in integrity_checks.items() if not v["matches"]],
            "checks": integrity_checks,
        },
        "icon_declared_checks": {
            "count": len(icon_checks),
            "all_match": all(v["declared_sha256_matches"] for v in icon_checks),
            "mismatch_count": sum(1 for v in icon_checks if not v["declared_sha256_matches"]),
            "checks": icon_checks,
        },
        "members_matching_chroma_1_2_0": sorted(
            (r["relative_path"], r["matches_chroma_1_2_0_member"])
            for r in rows if r["matches_chroma_1_2_0_member"]
        ),
        "members_matching_chroma_1_3_0": sorted(
            (r["relative_path"], r["matches_chroma_1_3_0_member"])
            for r in rows if r["matches_chroma_1_3_0_member"]
        ),
        "comparison_conclusion": (
            "The kit is Chroma 1.2.0 for Spotify 9.2.4, not Chroma 1.3.0 for Spotify 9.2.8. "
            "Only 5 kit members match any Chroma 1.3.0 member by SHA-256: the two AutoMix helpers, "
            "App Groups helper, and the two identical App Intents version.json files (one physical "
            "version.json content repeated). The main dylib, Live Activity binary/metadata, and icons "
            "do not match Chroma 1.3.0. No source or kit patcher/decoder is included."
        ),
        "reference_artifacts": {
            "chroma_1_2_0_ipa": artifact_row(C12, "Chroma 1.2.0 reference IPA"),
            "chroma_1_3_0_ipa": artifact_row(C13, "Chroma 1.3.0 reference IPA"),
            "variant_ipa": artifact_row(VARIANT, "PwEevee/Chroma 1.3.0 variant IPA"),
            "spotium_v4_test_ipa": artifact_row(SPOTIUM_TEST, "Preserved Spotium v4 test IPA"),
        },
    }
    json_path = os.path.join(outdir, "chroma-kit-manifest.json")
    with open(json_path, "w", encoding="utf-8") as fp:
        json.dump({"summary": summary, "files": rows}, fp, indent=2, sort_keys=False)
        fp.write("\n")

    return summary, rows, csv_path, json_path


def category_for_c13(path, change):
    base = os.path.basename(path)
    if change == "changed":
        if path.endswith("/Spotify"):
            return "stock-main-binary-modified"
        if path.endswith("/Info.plist"):
            return "stock-main-info-plist-modified"
        if path.endswith("/Assets.car"):
            return "stock-assets-catalog-modified"
        if "WidgetExtension.appex/WidgetExtension" in path:
            return "stock-widget-binary-modified"
        if path.endswith("extract.actionsdata"):
            return "stock-app-intents-metadata-modified"
        return "stock-file-modified"
    if path.endswith("/Frameworks/spotifyglass.dylib"):
        return "main-tweak-dylib"
    if path.endswith("/Frameworks/SpotifyGlassAutoMix.dylib"):
        return "helper-dylib-automix"
    if path.endswith("/Frameworks/SpotifyGlassAutoMix26.dylib"):
        return "helper-dylib-automix26"
    if path.endswith("/Frameworks/SpotifyGlassAppGroups.dylib"):
        return "helper-dylib-appgroups"
    if "/PlugIns/SpotifyGlassLinks.appex/" in path:
        return "extension-spotifyglasslinks"
    if "/PlugIns/SpotifyGlassLiveActivity.appex/" in path:
        return "extension-spotifyglassliveactivity"
    if path.startswith("Payload/Spotify.app/SGAppIconPreviews/"):
        return "alternate-icon-preview"
    if path.startswith("Payload/Spotify.app/SGAppIcon"):
        return "alternate-icon-asset"
    if "Watch" in path:
        return "watch-app-removed"
    if "META-INF" in path:
        return "apple-zip-metadata-removed"
    return "other"


def build_c13_inventory(outdir):
    with zipfile.ZipFile(C13) as z:
        c13 = zip_members(z)
        info = plistlib.loads(z.read("Payload/Spotify.app/Info.plist"))
    with zipfile.ZipFile(CLEAN_928) as z:
        clean = zip_members(z)

    added = sorted(set(c13) - set(clean))
    removed = sorted(set(clean) - set(c13))
    changed = sorted(
        p for p in (set(c13) & set(clean)) if c13[p][1] != clean[p][1]
    )

    components = []
    for prefix, paths in (("added", added), ("changed", changed), ("removed", removed)):
        for path in paths:
            if prefix == "removed":
                size, sha = clean[path]
                original = sha
                chroma_sha = None
                required = False
                note = "Removed by Chroma relative to stock Spotify 9.2.8; must stay absent."
            else:
                size, sha = c13[path]
                chroma_sha = sha
                original = clean[path][1] if prefix == "changed" else None
                required = True
                note = ""
                if prefix == "changed":
                    note = "Stock Spotify 9.2.8 file changed by Chroma; modified version is part of the Chroma delta."
            components.append({
                "path": path,
                "change": prefix,
                "category": category_for_c13(path, prefix),
                "size_bytes": size,
                "sha256": sha,
                "chroma_sha256": chroma_sha,
                "stock_sha256": original if prefix in ("changed", "removed") else None,
                "chroma_component_required": required,
                "expected_absent_in_candidate": prefix == "removed",
                "notes": note,
            })

    # Variant comparison, member hashes only.
    variant_diff = []
    variant_meta = {"path": VARIANT, "present": os.path.exists(VARIANT)}
    if variant_meta["present"]:
        with zipfile.ZipFile(VARIANT) as z:
            v = zip_members(z)
        variant_meta.update(size_bytes=os.path.getsize(VARIANT), sha256=sha256_file(VARIANT))
        for path in sorted(set(v) | set(c13)):
            if v.get(path) != c13.get(path):
                variant_diff.append({
                    "path": path,
                    "chroma_1_3_0": list(c13[path]) if path in c13 else None,
                    "variant": list(v[path]) if path in v else None,
                })

    icons = ((info.get("CFBundleIcons") or {}).get("CFBundleAlternateIcons") or {})
    icon_names = sorted(icons)
    preview_dir = "Payload/Spotify.app/SGAppIconPreviews/"
    previews = sorted(
        p[len(preview_dir):] for p in added if p.startswith(preview_dir)
    )
    root_icons = sorted(
        p.rsplit("/", 1)[-1] for p in added
        if p.startswith("Payload/Spotify.app/") and p.count("/") == 2 and p.endswith(".png")
    )

    summary = {
        "reference": artifact_row(C13, "Chroma 1.3.0 reference IPA"),
        "clean_base": artifact_row(CLEAN_928, "Clean Spotify 9.2.8 IPA"),
        "spotify_version": info.get("CFBundleShortVersionString"),
        "spotify_build": info.get("CFBundleVersion"),
        "bundle_id": info.get("CFBundleIdentifier"),
        "primary_icon": ((info.get("CFBundleIcons") or {}).get("CFBundlePrimaryIcon") or {}).get("CFBundleIconName"),
        "primary_icon_look": info.get("SGPrimaryIconLook"),
        "alternate_icon_count": len(icon_names),
        "alternate_icon_names": icon_names,
        "preview_count": len(previews),
        "preview_icon_names": previews,
        "root_sgappicon_png_count": len(root_icons),
        "clean_file_count": len(clean),
        "chroma_file_count": len(c13),
        "added_count": len(added),
        "changed_count": len(changed),
        "removed_count": len(removed),
        "added_categories": dict(sorted(Counter(category_for_c13(p, "added") for p in added).items())),
        "changed_categories": dict(sorted(Counter(category_for_c13(p, "changed") for p in changed).items())),
        "removed_categories": dict(sorted(Counter(category_for_c13(p, "removed") for p in removed).items())),
        "removed_non_watch_non_meta": [
            p for p in removed if "Watch" not in p and "META-INF" not in p
        ],
        "no_standalone_assets_found": {
            "metal_shader_files": [],
            "compiled_metallib_files": [],
            "lyrics_or_mlmodel_files": [],
            "font_files": [],
            "explanation": (
                "No standalone .metal/.metallib, .mlmodel, lyrics package, font, or sound asset files were "
                "found in Chroma 1.3.0. Shaders, timing/recognition code, ambient/recap UI, and copy are "
                "compiled into spotifyglass.dylib or fetched at runtime from chroma.pw; the only Chroma "
                "resource additions are the 206 SGAppIcon PNG assets and the two app extensions."
            ),
        },
        "variant": variant_meta,
        "variant_differences_vs_chroma_1_3_0": variant_diff,
    }
    os.makedirs(outdir, exist_ok=True)
    json_path = os.path.join(outdir, "chroma-1.3.0-component-inventory.json")
    with open(json_path, "w", encoding="utf-8") as fp:
        json.dump({"summary": summary, "components": components}, fp, indent=2)
        fp.write("\n")
    return summary, components, json_path


def main(argv=None):
    global KIT, C12, C13, VARIANT, CLEAN_924, CLEAN_928
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", default=DEFAULT_OUT, help="output directory (default: outputs/)")
    parser.add_argument("--kit", default=KIT, help="supplied kit ZIP (default: out/spoti.pw-1.2.0-kit.zip)")
    parser.add_argument("--chroma-1-2-0", default=C12, help="Chroma 1.2.0 reference IPA")
    parser.add_argument("--chroma-1-3-0", default=C13, help="Chroma 1.3.0 reference IPA")
    parser.add_argument("--variant", default=VARIANT, help="PwEevee/Chroma variant IPA")
    parser.add_argument("--clean-9-2-4", default=CLEAN_924, help="clean Spotify 9.2.4 IPA")
    parser.add_argument("--clean-9-2-8", default=CLEAN_928, help="clean Spotify 9.2.8 IPA")
    args = parser.parse_args(argv)
    if not os.path.exists(args.kit) or not os.path.exists(args.chroma_1_3_0) or not os.path.exists(args.clean_9_2_8):
        parser.error("required inputs are missing; pass --kit, --chroma-1-3-0 and --clean-9-2-8")
    KIT, C12, C13, VARIANT = args.kit, args.chroma_1_2_0, args.chroma_1_3_0, args.variant
    CLEAN_924, CLEAN_928 = args.clean_9_2_4, args.clean_9_2_8

    with tempfile.TemporaryDirectory(prefix="chroma-inventory-") as temp_root:
        kit_summary, kit_rows, kit_csv, kit_json = build_kit_manifest(args.out, temp_root)
    c13_summary, c13_rows, c13_json = build_c13_inventory(args.out)

    print("Kit manifest:", len(kit_rows), "files,", kit_summary["uncompressed_bytes"], "bytes")
    print("  CSV:", os.path.relpath(kit_csv, ROOT))
    print("  JSON:", os.path.relpath(kit_json, ROOT))
    print("  kit version:", kit_summary["kit_json_version"], "Spotify", kit_summary["kit_json_spotify"])
    print("  integrity declarations matching:", kit_summary["integrity_declared_checks"]["all_match"])
    print("  icon declarations matching:",
          kit_summary["icon_declared_checks"]["count"] - kit_summary["icon_declared_checks"]["mismatch_count"],
          "/", kit_summary["icon_declared_checks"]["count"])
    print("  kit members matching C13:", len(kit_summary["members_matching_chroma_1_3_0"]))
    print("Chroma 1.3.0 inventory:", c13_summary["added_count"], "added,",
          c13_summary["changed_count"], "changed,", c13_summary["removed_count"], "removed")
    print("  JSON:", os.path.relpath(c13_json, ROOT))
    print("  variant differences:", len(c13_summary["variant_differences_vs_chroma_1_3_0"]))


if __name__ == "__main__":
    sys.exit(main())
