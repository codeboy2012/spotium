#!/usr/bin/env python3
"""Read-only live verification that the development-preview update endpoint targets the temporary
repository and that its real GitHub API responses obey the stable-release rules. It never writes
to GitHub and never prints credentials."""
import json
import os
import pathlib
import subprocess
import sys
import urllib.error
import urllib.request

ENDPOINT = "https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20"
LATEST = "https://api.github.com/repos/codeboy2012/spotium/releases/latest"
REPO = "https://api.github.com/repos/codeboy2012/spotium"
HEADERS = {"Accept": "application/vnd.github+json", "User-Agent": "Spotium-Phase19-Verification"}


def github_token():
    """Use an explicit token or the local git credential helper without ever printing it."""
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


def stable(tag):
    if not isinstance(tag, str):
        return False
    text = tag[1:] if tag[:1].lower() == "v" else tag
    parts = text.split(".")
    return bool(parts) and all(part.isdigit() for part in parts)


status, releases = get(ENDPOINT)
print("releases endpoint:", ENDPOINT, "HTTP", status)
checks = []
parser_path = os.environ.get("PHASE19_PARSER", "")
if status == 200 and isinstance(releases, list):
    stable_releases = [r for r in releases if isinstance(r, dict) and not r.get("draft") and not r.get("prerelease") and stable(r.get("tag_name"))]
    prereleases = [r for r in releases if isinstance(r, dict) and (r.get("prerelease") or not stable(r.get("tag_name")))]
    print("release count:", len(releases), "stable:", len(stable_releases), "prerelease/development:", len(prereleases))
    for r in releases:
        print(" -", r.get("tag_name"), "prerelease=", r.get("prerelease"), "assets=", len(r.get("assets") or []))
    checks.append(("releases list is reachable", True))
    checks.append(("no development prerelease is treated as stable", all(not stable(r.get("tag_name")) for r in prereleases)))
    no_ipa = all(not any((asset.get("name") or "").lower().endswith(".ipa") for asset in (r.get("assets") or [])) for r in releases)
    checks.append(("no release publishes a proprietary IPA asset", no_ipa))
    if parser_path:
        payload = json.dumps(releases).encode("utf-8")
        parsed = subprocess.run([parser_path], input=payload, capture_output=True)
        out = parsed.stdout.decode("utf-8", "replace")
        print("C parser output:", out.strip().replace("\n", " | "))
        ok = parsed.returncode == 0 and ("parser valid=1 stable=%d" % len(stable_releases)) in out
        for release in stable_releases:
            ok = ok and ("stable version=%s " % release["tag_name"].lstrip("vV")) in out
        checks.append(("real UpdateParser agrees with live stable filtering", ok))
else:
    print("releases error payload:", str(releases)[:200])
    checks.append(("releases list is reachable", False))

lstatus, latest = get(LATEST)
print("latest release endpoint:", LATEST, "HTTP", lstatus)
checks.append(("latest endpoint returns 404 or a stable release, never a prerelease",
               lstatus == 404 or (lstatus == 200 and isinstance(latest, dict) and not latest.get("prerelease") and not latest.get("draft") and stable(latest.get("tag_name")))))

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
print("live update check: %d/%d checks passed" % (len(checks) - failed, len(checks)))
sys.exit(1 if failed else 0)
