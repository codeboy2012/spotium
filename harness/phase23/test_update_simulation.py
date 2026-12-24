#!/usr/bin/env python3
"""Phase 23 simulated-update and channel-isolation checks.

Runs the real compiled update parser in production and development-preview modes against a
local, clearly marked synthetic fixture. The fixture is not published and never changes GitHub
release data. It exercises discovery, version comparison, ordering, prerelease identification,
asset metadata, update availability, simulated statistics, duplicate handling, missing/invalid
metadata rejection, and production-channel rejection.

Live testing-release checks require a genuinely published prerelease and are reported as pending
until publication. This script never writes to GitHub.
"""
import argparse
import collections
import json
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
FIXTURE = ROOT / "harness/phase23/fixtures/simulated-updates.json"
PROBE = ROOT / "harness/phase23/update_probe.m"
PARSER = ROOT / "tweak/Sources/App/About/UpdateParser.m"
SIM_MARKER = "SIMULATED TEST DATA — NOT A REAL SPOTIUM RELEASE"
PREVIEW_MARKER = "Spotium development preview (unstable)"
SUPPORTED_CURRENT = "3.6.2-dev.1"


def compile_probe(output, preview):
    version = (ROOT / "version.txt").read_text(encoding="utf-8").strip()
    cmd = ["xcrun", "--sdk", "macosx", "clang", "-fobjc-arc", "-Wall", "-Wextra", "-Werror",
           "-framework", "Foundation", "-I", str(ROOT / "tweak/Sources")]
    if preview:
        cmd += ["-DSG_DEVELOPMENT_PREVIEW=1", f'-DSG_VERSION="{version}"',
                "-DSG_DEVELOPMENT_PREVIEW_BUILD=1"]
    cmd += ["-o", str(output), str(PROBE), str(PARSER)]
    subprocess.run(cmd, check=True)
    return version


def run_probe(binary, releases):
    payload = json.dumps(releases).encode("utf-8")
    result = subprocess.run([str(binary)], input=payload, capture_output=True, check=False)
    try:
        return result.returncode, json.loads(result.stdout.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise RuntimeError(f"probe returned invalid JSON (exit {result.returncode}): {error}\n"
                           f"stderr={result.stderr.decode('utf-8', 'replace')[:500]}")


def stat_rows(probe, releases, *, simulated_tags):
    accepted = probe["releases"]
    seen = set()
    unique_entries = []
    duplicates = 0
    for entry in accepted:
        if entry["version"] in seen:
            duplicates += 1
            continue
        seen.add(entry["version"])
        unique_entries.append(entry)
    diagnostics = probe["diagnostics"]
    reasons = collections.Counter(d["reason"] for d in diagnostics if not d["valid"])
    return {
        "label": "SIMULATED TEST STATISTICS — NOT REAL SPOTIUM RELEASES",
        "releaseRecords": len(releases),
        "uniqueTags": len({r["tag_name"] for r in releases}),
        "duplicateAcceptedEntriesRemoved": duplicates,
        "simulatedRecords": sum(1 for r in releases if SIM_MARKER in r["body"]),
        "acceptedEntries": len(accepted),
        "acceptedUnique": len(unique_entries),
        "acceptedSimulated": sum(1 for e in unique_entries if SIM_MARKER in e["notes"]),
        "offeredUpdatesUnique": sum(1 for e in unique_entries if e["offeredUpdate"]),
        "offeredUpdateVersions": [e["version"] for e in sorted(
            unique_entries, key=lambda x: (x["newerThanCurrent"], x["version"]), reverse=True)
            if e["offeredUpdate"]],
        "diagnosticReasons": dict(sorted(reasons.items())),
        "simulatedTags": sorted(simulated_tags),
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--json", type=pathlib.Path, help="write simulated statistics JSON here")
    args = parser.parse_args()

    raw = json.loads(FIXTURE.read_text(encoding="utf-8"))
    checks = []

    def check(condition, name, detail=""):
        checks.append((name, bool(condition), detail))

    check(raw.get("simulated") is True, "fixture declares itself simulated")
    check(SIM_MARKER in raw.get("notice", ""), "fixture notice has unmistakable synthetic label")
    releases = raw.get("releases")
    check(isinstance(releases, list) and len(releases) >= 6, "fixture has release cases")
    check(all(SIM_MARKER in (r.get("body") or "") for r in releases),
          "every synthetic record carries the simulated marker")
    check(all(PREVIEW_MARKER in (r.get("body") or "") for r in releases),
          "every synthetic record carries the preview marker")
    check(not any((r.get("name") or "").startswith("Spotium 4.0.0 Development") for r in releases),
          "fixture does not reuse real release names")

    with tempfile.TemporaryDirectory(prefix="spotium-phase23-update.") as tmp:
        tmp_path = pathlib.Path(tmp)
        prod_bin = tmp_path / "probe-production"
        preview_bin = tmp_path / "probe-preview"
        version = compile_probe(prod_bin, preview=False)
        compile_probe(preview_bin, preview=True)
        check(version == "3.6.2", "version.txt remains the current inherited 3.6.2 baseline",
              f"version.txt={version}")

        preview_exit, preview = run_probe(preview_bin, releases)
        prod_exit, production = run_probe(prod_bin, releases)
        check(preview_exit == 0 and preview.get("parsed"), "preview build parser returns entries")
        check(preview.get("policy") == "development-preview", "preview build policy is development-preview")
        check(preview.get("currentPreviewVersion") == SUPPORTED_CURRENT,
              "preview build current version is 3.6.2-dev.1", preview.get("currentPreviewVersion", ""))
        check(prod_exit == 0 and production.get("policy") == "production",
              "production build policy is production")
        check(production.get("currentPreviewVersion") == "",
              "production build does not compile current preview version")
        check(production["releases"] == [],
              "production client rejects all synthetic/preview/testing entries")
        check(all(not d["valid"] for d in production["diagnostics"]),
              "production diagnostics mark every fixture entry rejected")
        check(all(d["reason"] in {"prerelease_release", "invalid_version_metadata", "malformed_release"}
                  for d in production["diagnostics"]),
              "production rejection reasons stay fail-closed",
              str(production["diagnostics"]))

        diag = {d["tag_name"]: d for d in preview["diagnostics"]}
        check(diag["v4.0.0-dev.99-preview"]["valid"], "valid synthetic preview entry accepted")
        check(diag["v4.0.0-dev.100-preview"]["valid"], "newer synthetic preview entry accepted")
        check(diag["v3.5.0-dev.1-preview"]["valid"], "older synthetic preview entry parses")
        check(diag["v4.0.0-dev.101-preview"]["reason"] == "missing_ipa_asset",
              "missing IPA asset reports missing_ipa_asset",
              diag["v4.0.0-dev.101-preview"]["reason"])
        check(diag["v4.0.0-dev.102-preview"]["reason"] == "invalid_asset_digest",
              "invalid asset metadata is rejected",
              diag["v4.0.0-dev.102-preview"]["reason"])
        check(diag["v4.0.0-dev.103-testing"]["reason"] == "invalid_version_metadata",
              "testing-only -testing tag is not treated as an installable preview IPA",
              diag["v4.0.0-dev.103-testing"]["reason"])

        entries = preview["releases"]
        by_version = {}
        for entry in entries:
            by_version.setdefault(entry["version"], entry)
        check(entries[0]["version"] == "4.0.0-dev.100",
              "release ordering puts the newest preview first",
              str([e["version"] for e in entries]))
        order = [e["version"] for e in entries]
        check(order.index("4.0.0-dev.100") < order.index("4.0.0-dev.99") < order.index("3.5.0-dev.1"),
              "release ordering is newest to oldest")
        check(by_version["4.0.0-dev.100"]["newerThanCurrent"] and by_version["4.0.0-dev.99"]["newerThanCurrent"],
              "version comparison marks newer builds as updates")
        check(not by_version["3.5.0-dev.1"]["newerThanCurrent"],
              "version comparison does not offer an older build")
        check(by_version["4.0.0-dev.100"]["expectedAssetName"] == "Spotium-4.0.0-dev.100-unstable.ipa",
              "expected preview asset discovery")
        check(by_version["4.0.0-dev.100"]["assetName"] == "Spotium-4.0.0-dev.100-unstable.ipa",
              "asset metadata includes the discovered name")
        check(by_version["4.0.0-dev.100"]["assetSize"] == 123456790 and
              by_version["4.0.0-dev.100"]["assetDigest"].startswith("sha256:"),
              "asset metadata includes size and digest")
        check(by_version["4.0.0-dev.100"]["download"].endswith(
            "/v4.0.0-dev.100-preview/Spotium-4.0.0-dev.100-unstable.ipa"),
            "asset download URL stays in the temporary repository")
        check(by_version["4.0.0-dev.100"]["isDevelopmentPreview"] is True,
              "prerelease is identified as a development preview")
        check(by_version["4.0.0-dev.100"]["label"] == "4.0.0-dev.100 (unstable development preview)",
              "preview UI label identifies unstable development preview",
              by_version["4.0.0-dev.100"]["label"])
        check("SIMULATED TEST DATA — NOT A REAL SPOTIUM RELEASE" in by_version["4.0.0-dev.100"]["notes"],
              "test client can identify synthetic fixture from parsed notes")
        check(by_version["4.0.0-dev.99"]["offeredUpdate"] and by_version["4.0.0-dev.100"]["offeredUpdate"],
              "update availability computed for newer synthetic entries")
        check(not by_version["3.5.0-dev.1"]["offeredUpdate"],
              "older synthetic entry is not offered as an update")

        sim_tags = {r["tag_name"] for r in releases}
        stats = stat_rows(preview, releases, simulated_tags=sim_tags)
        check(stats["releaseRecords"] == len(releases), "statistics count all fixture records")
        check(stats["uniqueTags"] == len({r["tag_name"] for r in releases}),
              "statistics count unique tags")
        check(stats["duplicateAcceptedEntriesRemoved"] == 1,
              "duplicate synthetic accepted entry is counted once",
              str(stats["duplicateAcceptedEntriesRemoved"]))
        check(stats["simulatedRecords"] == len(releases), "all records are labelled simulated")
        check(stats["offeredUpdatesUnique"] == 2,
              "update count presentation shows two unique newer simulated updates",
              str(stats["offeredUpdatesUnique"]))
        check(stats["diagnosticReasons"].get("missing_ipa_asset") == 1,
              "statistics count one missing-asset case")
        check(stats["diagnosticReasons"].get("invalid_asset_digest") == 1,
              "statistics count one invalid-metadata case")
        check(stats["diagnosticReasons"].get("invalid_version_metadata") == 1,
              "statistics count one invalid-version/testing-tag case")
        check(not production["releases"], "production statistics include zero test updates")

        # A dedicated testing-client view: only prerelease, explicitly simulated entries count as
        # simulated updates; production entries never use this view.
        def classify_testing_entry(release):
            if release.get("prerelease") is not True or release.get("draft") is not False:
                return "not_testing_prerelease"
            name = release.get("name") or ""
            body = release.get("body") or ""
            if SIM_MARKER in body or "SIMULATED TEST" in name:
                return "simulated_test_update"
            return "testing_release"

        classes = collections.Counter(classify_testing_entry(r) for r in releases)
        check(classes["simulated_test_update"] == len(releases),
              "testing-channel classifier identifies every fixture record as simulated")
        check(classes["testing_release"] == 0,
              "synthetic fixture never looks like a genuine testing release")

        # Production contract static checks: endpoint and compiled separation unchanged.
        channel_h = (ROOT / "tweak/Sources/App/About/UpdateChannel.h").read_text(encoding="utf-8")
        check('SG_UPDATE_CHANNEL_PRODUCTION_URL @"https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20"'
              in channel_h, "production update endpoint is unchanged")
        check('SG_UPDATE_DEVELOPMENT_PREVIEW_URL @"https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20"'
              in channel_h, "development-preview endpoint stays isolated to the temporary repository")
        check(production["releases"] == [] and preview["releases"],
              "production and preview parsing stay isolated")

        result = {
            "label": stats["label"],
            "fixture": raw["fixture_id"],
            "notice": raw["notice"],
            "checks": [{"name": n, "pass": ok, "detail": d} for n, ok, d in checks],
            "statistics": stats,
            "preview": {
                "policy": preview["policy"],
                "currentPreviewVersion": preview["currentPreviewVersion"],
                "acceptedEntries": len(preview["releases"]),
                "orderedVersions": order,
            },
            "production": {
                "policy": production["policy"],
                "acceptedEntries": len(production["releases"]),
                "endpointUnchanged": True,
            },
            "liveTestingRelease": "not-run (password/publishing blocker; requires a published testing release)",
        }
        if args.json:
            args.json.parent.mkdir(parents=True, exist_ok=True)
            args.json.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")

    failed = [c for c in checks if not c[1]]
    for name, ok, detail in checks:
        print(("PASS " if ok else "FAIL ") + name + (f" [{detail}]" if not ok and detail else ""))
    print("SIMULATED UPDATE STATISTICS — NOT REAL SPOTIUM RELEASES")
    print(f"  release records: {stats['releaseRecords']} (unique tags: {stats['uniqueTags']}, "
          f"duplicate accepted entries removed: {stats['duplicateAcceptedEntriesRemoved']})")
    print(f"  simulated records: {stats['simulatedRecords']}; accepted unique preview entries: "
          f"{stats['acceptedUnique']}; offered unique simulated updates: {stats['offeredUpdatesUnique']}")
    print(f"  diagnostic reasons: {json.dumps(stats['diagnosticReasons'], sort_keys=True)}")
    print(f"  production accepted entries: {len(production['releases'])}")
    print(f"synthetic update simulation: {len(checks) - len(failed)}/{len(checks)} checks passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
