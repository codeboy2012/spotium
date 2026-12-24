#!/usr/bin/env python3
"""Read-only live verification of the Phase 20 preview update policy on the temporary repository.

It inspects the existing temporary prerelease, checks the real compiled preview parser against
the live GitHub API response, verifies the production parser never exposes the preview, and
records the honest live limitation: no IPA asset is published, so the live release is discovered
but not offered. Controlled fixtures cover asset acceptance. It never writes to GitHub and never
prints credentials."""
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request

ENDPOINT = "https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20"
LATEST = "https://api.github.com/repos/codeboy2012/spotium/releases/latest"
REPO = "https://api.github.com/repos/codeboy2012/spotium"
NOTICE = ("Temporary public repository for Spotium v4 development and internal testing. This repository "
          "exists to preview the project and test GitHub-dependent functionality such as update checks. "
          "It is not an official release, supported update channel, or stable distribution. This repository "
          "is temporary and is expected to be taken down when Spotium v4 is officially released.")
MARKER = "Spotium development preview (unstable)"
HEADERS = {"Accept": "application/vnd.github+json", "User-Agent": "Spotium-Phase20-Verification"}


def github_token():
    for variable in ("GITHUB_TOKEN", "GH_TOKEN"):
        value = os.environ.get(variable, "").strip()
        if value:
            return value
    try:
        result = subprocess.run(["git", "credential", "fill"], input="protocol=https\nhost=github.com\n\n",
                                text=True, capture_output=True, timeout=10)
        if result.returncode == 0:
            for line in result.stdout.splitlines():
                if line.startswith("password="):
                    return line.split("=", 1)[1].strip()
    except (OSError, subprocess.SubprocessError):
        pass
    return ""


TOKEN = github_token()
if TOKEN:
    HEADERS["Authorization"] = "Bearer " + TOKEN
print("authenticated GitHub API request:", bool(TOKEN))


def get(url):
    req = urllib.request.Request(url, headers=HEADERS)
    try:
        with urllib.request.urlopen(req, timeout=20) as response:
            return response.status, json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        body = error.read().decode("utf-8", "replace")
        try:
            payload = json.loads(body)
        except ValueError:
            payload = body[:200]
        return error.code, payload


def run_parser(path, releases):
    payload = json.dumps(releases).encode("utf-8")
    result = subprocess.run([path], input=payload, capture_output=True)
    return result.returncode, result.stdout.decode("utf-8", "replace")


checks = []
status, releases = get(ENDPOINT)
print("releases endpoint:", ENDPOINT, "HTTP", status)
if status != 200 or not isinstance(releases, list):
    print("releases error payload:", str(releases)[:200])
    checks.append(("releases list is reachable", False))
    releases = []

checks.append(("releases list is reachable", status == 200 and isinstance(releases, list)))
prereleases = [r for r in releases if isinstance(r, dict) and (r.get("prerelease") or "-" in (r.get("tag_name") or ""))]
active_prereleases = [r for r in releases if isinstance(r, dict) and r.get("prerelease") is True and r.get("draft") is False]
stable = [r for r in releases if isinstance(r, dict) and r.get("draft") is False and r.get("prerelease") is False
          and all(part.isdigit() for part in (r.get("tag_name") or "").lstrip("vV").split("."))]
print("release count:", len(releases), "stable:", len(stable), "prerelease/development:", len(prereleases),
      "non-draft prerelease:", len(active_prereleases))
for r in releases:
    print(" -", r.get("tag_name"), "prerelease=", r.get("prerelease"), "draft=", r.get("draft"),
          "assets=", len(r.get("assets") or []))
checks.append(("no stable release is published in the temporary repository", len(stable) == 0))
checks.append(("a non-draft development prerelease exists", len(active_prereleases) >= 1 and
               all(isinstance(r.get("draft"), bool) and r.get("draft") is False for r in active_prereleases)))
checks.append(("no release publishes a proprietary IPA or other asset", all(len(r.get("assets") or []) == 0 for r in releases)))
checks.append(("live prerelease body has the exact temporary notice",
               bool(active_prereleases) and all(NOTICE in (r.get("body") or "") for r in active_prereleases)))
checks.append(("live prerelease body is explicitly marked as a Spotium development preview",
               bool(active_prereleases) and all(MARKER in (r.get("body") or "") for r in active_prereleases)))
live_tag = active_prereleases[0].get("tag_name") if active_prereleases else ""
live_match = re.fullmatch(r"v(\d+\.\d+\.\d+)-dev\.([1-9]\d*)-preview", live_tag or "")
expected_asset = ("Spotium-%s-dev.%s-unstable.ipa" % (live_match.group(1), live_match.group(2))) if live_match else ""

preview_parser = os.environ.get("PHASE20_PREVIEW_PARSER", "")
prod_parser = os.environ.get("PHASE20_PRODUCTION_PARSER", "")
if preview_parser:
    code, out = run_parser(preview_parser, releases)
    print("preview parser output:\n" + out.strip())
    lines = out.strip().splitlines()
    header = lines[0] if lines else ""
    checks.append(("compiled preview parser reads the live response", code == 0 and "policy=development-preview" in header))
    checks.append(("compiled preview parser discovers the live prerelease tag and expected IPA asset",
                   any(("tag=" + live_tag + " ") in line and ("expected=" + expected_asset) in line for line in lines)
                   if live_tag and expected_asset else False))
    checks.append(("compiled preview parser refuses to offer the live prerelease without an IPA asset",
                   "offered=0" in header and any("reason=missing_ipa_asset" in line for line in lines)))
    checks.append(("compiled preview parser offers no unvalidated asset", "release version=" not in out))
else:
    checks.extend([("compiled preview parser reads the live response", False),
                   ("compiled preview parser discovers the live prerelease tag and expected IPA asset", False),
                   ("compiled preview parser refuses to offer the live prerelease without an IPA asset", False),
                   ("compiled preview parser offers no unvalidated asset", False)])

if prod_parser:
    code, out = run_parser(prod_parser, releases)
    print("production parser output:\n" + out.strip())
    lines = out.strip().splitlines()
    header = lines[0] if lines else ""
    checks.append(("compiled production parser sees no stable release in the temporary repository",
                   code == 0 and "policy=production" in header and "valid=1 offered=0" in header
                   and "release version=" not in out))
else:
    checks.append(("compiled production parser sees no stable release in the temporary repository", False))

lstatus, latest = get(LATEST)
print("latest release endpoint:", LATEST, "HTTP", lstatus)
checks.append(("latest endpoint returns 404 or a stable release, never a prerelease",
               lstatus == 404 or (lstatus == 200 and isinstance(latest, dict) and not latest.get("prerelease")
                                  and not latest.get("draft") and latest.get("tag_name") in [r.get("tag_name") for r in stable])))

rstatus, repo = get(REPO)
print("repository endpoint:", REPO, "HTTP", rstatus)
if rstatus == 200 and isinstance(repo, dict):
    print("full_name:", repo.get("full_name"), "description:", repo.get("description"), "homepage:", repo.get("homepage"))
    checks.append(("repository is codeboy2012/spotium", repo.get("full_name") == "codeboy2012/spotium"))
    checks.append(("repository website is spotium.dpdns.org", (repo.get("homepage") or "").rstrip("/") == "https://spotium.dpdns.org"))
    desc = (repo.get("description") or "").lower()
    checks.append(("description identifies temporary development/testing repository", "temporary" in desc and ("development" in desc or "testing" in desc)))
else:
    print("repo error payload:", str(repo)[:200])
    checks.extend([("repository is codeboy2012/spotium", False),
                   ("repository website is spotium.dpdns.org", False),
                   ("description identifies temporary development/testing repository", False)])

failed = 0
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
    if not ok:
        failed += 1
print("live preview update check: %d/%d checks passed" % (len(checks) - failed, len(checks)))
print("live asset limitation: the live prerelease has no IPA asset; the compiled preview parser discovers it and")
print("computes %s, rejects it as missing_ipa_asset, and offers nothing." % (expected_asset or "the expected IPA asset name"))
print("Full asset acceptance is covered by deterministic controlled fixtures in harness/phase20/update_policy_main.m.")
sys.exit(1 if failed else 0)
