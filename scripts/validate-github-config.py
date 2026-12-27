#!/usr/bin/env python3
"""Validate Spotium's GitHub configuration.

Checks the issue forms, the canonical label manifest, and the GitHub Actions
workflows without requiring PyYAML: Ruby's stdlib YAML parser converts each
file to JSON first.
"""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GITHUB = ROOT / ".github"

checks = 0
failures: list[str] = []


def check(ok: bool, message: str) -> None:
    global checks
    checks += 1
    if ok:
        print(f"PASS {message}")
    else:
        print(f"FAIL {message}")
        failures.append(message)


def load_yaml(path: Path):
    try:
        result = subprocess.run(
            ["ruby", "-ryaml", "-rjson", "-e", "puts JSON.generate(YAML.load_file(ARGV[0]))", str(path)],
            capture_output=True, text=True, check=False,
        )
    except FileNotFoundError:
        raise SystemExit("ruby is required to parse YAML configuration")
    if result.returncode != 0:
        raise SystemExit(f"could not parse {path.relative_to(ROOT)}: {result.stderr.strip()}")
    return json.loads(result.stdout)


def yaml_on_key(workflow: dict):
    # Ruby's YAML 1.1 parser turns the `on` key into true, which JSON renders as "true".
    for key in ("on", "true"):
        if key in workflow:
            return workflow[key]
    return None


def walk_run_scripts(node):
    if isinstance(node, dict):
        for key, value in node.items():
            if key == "run" and isinstance(value, str):
                yield value
            else:
                yield from walk_run_scripts(value)
    elif isinstance(node, list):
        for item in node:
            yield from walk_run_scripts(item)


def walk_uses(node):
    if isinstance(node, dict):
        for key, value in node.items():
            if key == "uses" and isinstance(value, str):
                yield value
            else:
                yield from walk_uses(value)
    elif isinstance(node, list):
        for item in node:
            yield from walk_uses(item)


def main() -> int:
    labels_path = GITHUB / "labels.yml"
    check(labels_path.is_file(), ".github/labels.yml exists")
    labels_data = load_yaml(labels_path) if labels_path.is_file() else {}
    labels = labels_data.get("labels") or []
    names = [label.get("name") for label in labels]
    check(len(labels) > 0 and all(isinstance(name, str) and name for name in names), "label manifest has named labels")
    check(len(names) == len(set(names)), "label names are unique")
    for label in labels:
        name = label.get("name", "?")
        check(bool(re.fullmatch(r"[0-9a-fA-F]{6}", str(label.get("color", "")))), f"label '{name}' has a 6-digit hex color")
        check(isinstance(label.get("description"), str) and 0 < len(label["description"]) <= 100, f"label '{name}' has a description")
    required_labels = {
        "bug", "regression", "crash", "feature-request", "compatibility", "documentation",
        "area:player", "area:lyrics", "area:artwork", "area:lock-screen", "area:live-activity",
        "area:widgets", "area:settings", "area:ui", "area:updates", "area:privacy", "area:installer",
        "needs-triage", "needs-reproduction", "confirmed", "in-progress", "blocked", "duplicate", "wontfix",
        "priority:critical", "priority:high", "priority:normal", "priority:low",
    }
    missing_labels = sorted(required_labels - set(names))
    check(not missing_labels, f"label manifest covers required labels (missing: {', '.join(missing_labels) or 'none'})")
    check("enhancement" not in names, "manifest uses feature-request instead of the duplicate enhancement label")

    bug_path = GITHUB / "ISSUE_TEMPLATE" / "bug_report.yml"
    bug = load_yaml(bug_path) if bug_path.is_file() else {}
    check(bug_path.is_file(), "bug report issue form exists")
    body = bug.get("body") or []
    ids = {item.get("id") for item in body if item.get("id")}
    required_ids = {
        "checks", "spotium-version", "preview-build", "spotify-version", "ios-version", "device-model",
        "area", "expected-behavior", "actual-behavior", "reproduction-steps", "reproducible",
        "began-after-update", "error-info", "diagnostics",
    }
    missing_ids = sorted(required_ids - ids)
    check(not missing_ids, f"bug form has required fields (missing: {', '.join(missing_ids) or 'none'})")
    bug_text = bug_path.read_text(encoding="utf-8") if bug_path.is_file() else ""
    check("does **not** automatically submit" in bug_text and "never uploaded automatically" in bug_text,
          "bug form explains that reports are never uploaded automatically")
    check("Never post signing certificates" in bug_text and "private account information" in bug_text,
          "bug form warns against private account data and signing material")
    area = next((item for item in body if item.get("id") == "area"), {})
    area_options = area.get("attributes", {}).get("options", [])
    expected_areas = {"Crash", "Installation", "Startup", "Spotify compatibility", "Lyrics", "Player",
                      "Artwork", "Lock Screen", "Live Activity", "Widgets", "Settings", "UI and appearance",
                      "Performance", "Privacy", "Update system", "Other"}
    check(set(area_options) == expected_areas, "bug form area dropdown lists all 16 required categories")
    bug_labels = bug.get("labels") or []
    check(isinstance(bug_labels, list) and "bug" in bug_labels and "needs-triage" in bug_labels,
          "bug form applies bug and needs-triage labels")
    check(all(label in names for label in bug_labels), "bug form labels exist in the label manifest")

    feature_path = GITHUB / "ISSUE_TEMPLATE" / "feature_request.yml"
    feature = load_yaml(feature_path) if feature_path.is_file() else {}
    check(feature_path.is_file(), "feature request issue form exists")
    feature_labels = feature.get("labels") or []
    check(isinstance(feature_labels, list) and "feature-request" in feature_labels, "feature form applies feature-request")
    check(all(label in names for label in feature_labels), "feature form labels exist in the label manifest")
    feature_text = feature_path.read_text(encoding="utf-8") if feature_path.is_file() else ""
    check("Issues is disabled" not in feature_text and "Issues are disabled" not in feature_text,
          "feature form does not claim GitHub Issues is disabled")
    check("Development Preview — Alpha" in feature_text and
          "server-controlled ad removal" in feature_text.lower() and
          "out of scope" in feature_text.lower(),
          "feature form states the preview status and keeps server-controlled ad removal out of scope")

    config_path = GITHUB / "ISSUE_TEMPLATE" / "config.yml"
    config = load_yaml(config_path) if config_path.is_file() else {}
    check(config.get("blank_issues_enabled") is False, "blank issues are disabled")
    links = config.get("contact_links") or []
    link_urls = {link.get("url") for link in links}
    check(any(str(url).endswith("#support") for url in link_urls), "issue config links to the support guide")
    check(any("SECURITY.md" in str(url) for url in link_urls), "issue config links to the security policy")
    check("disabled" not in config_path.read_text(encoding="utf-8").lower(), "issue config does not claim Issues is disabled")

    workflow_dir = GITHUB / "workflows"
    expected_workflows = {"build-ipa.yml", "cla.yml", "validate.yml"}
    actual_workflows = {path.name for path in workflow_dir.glob("*.yml")} if workflow_dir.is_dir() else set()
    check(expected_workflows <= actual_workflows, "build, CLA and validation workflows exist")
    for path in sorted(workflow_dir.glob("*.yml")):
        workflow = load_yaml(path)
        check(yaml_on_key(workflow) is not None, f"{path.name} declares a trigger")
        for action in walk_uses(workflow):
            check(bool(re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+@[0-9a-f]{40}", action)),
                  f"{path.name} pins action {action.split('@')[0]} to a full commit SHA")
        text = path.read_text(encoding="utf-8")
        check("chroma.pw" not in text and "patcher.mjs" not in text and "filebin" not in text,
              f"{path.name} does not depend on the removed Chroma patcher or filebin upload")
        for script in walk_run_scripts(workflow):
            check("${{ inputs." not in script and "${{ github.event." not in script,
                  f"{path.name} keeps user inputs out of inline shell interpolation")

    build_path = workflow_dir / "build-ipa.yml"
    build = load_yaml(build_path) if build_path.is_file() else {}
    triggers = yaml_on_key(build) or {}
    dispatch = triggers.get("workflow_dispatch") if isinstance(triggers, dict) else None
    inputs = (dispatch or {}).get("inputs") or {}
    expected_inputs = {"configuration", "operation", "artifact_type", "verification", "compatibility_target",
                       "dev_build", "spotify_ipa_url", "spotify_ipa_sha256", "verify_run_id", "verify_artifact_name"}
    check(expected_inputs <= set(inputs), "build workflow declares the documented dispatch inputs")
    expected_choices = {
        "configuration": ["production", "development-preview"],
        "operation": ["full-build", "build-and-verify", "verify-only"],
        "artifact_type": ["package-only", "unsigned-ipa", "signed-ipa"],
        "verification": ["standard", "full"],
        "compatibility_target": ["spotify-9.2.4"],
    }
    for name, options in expected_choices.items():
        spec = inputs.get(name) or {}
        check(spec.get("type") == "choice" and spec.get("options") == options,
              f"build workflow input '{name}' offers exactly {options}")
        check(str(spec.get("default", "")) != "signed-ipa" and spec.get("default") != "production",
              f"build workflow input '{name}' does not default to a production release or signed artifact")
    check("permissions" in build and build.get("permissions") == {"contents": "read", "actions": "read"},
          "build workflow has least-privilege read-only permissions")
    build_text = build_path.read_text(encoding="utf-8") if build_path.is_file() else ""
    check(not re.search(r"\bgh release\b|action-gh-release|create-release|npm publish|twine upload", build_text),
          "build workflow creates no release or public upload")
    check("retention-days:" in build_text, "artifact upload sets a retention period")
    check("upload-artifact" in build_text and "download-artifact" in build_text, "build workflow uses pinned artifact actions")
    check("GITHUB_STEP_SUMMARY" in build_text and "Production IPA build blocked by the source-foundation gate" in build_text,
          "build workflow writes a summary and explains the production foundation block")
    check("SIGN_P12_BASE64" in build_text and "SIGN_PROFILE_BASE64" in build_text and "SIGN_P12_PASSWORD" in build_text,
          "signing uses optional GitHub Secrets only")
    check("umask 077" in build_text and "trap 'rm -rf" in build_text, "signing material is decoded with restricted permissions and cleaned up")
    check("--development-preview" in build_text and "--require-pixie" in build_text,
          "build workflow runs the preview pipeline and Pixie verifier")
    check("refs/tags/$tag" in build_text, "preview build checks that the preview tag does not already exist")

    validate_path = workflow_dir / "validate.yml"
    validate = load_yaml(validate_path) if validate_path.is_file() else {}
    check(validate.get("permissions") == {"contents": "read"}, "validate workflow has read-only permissions")
    validate_text = validate_path.read_text(encoding="utf-8") if validate_path.is_file() else ""
    check("pull_request" in validate_text and "secrets." not in validate_text,
          "validate workflow is safe for fork pull requests and uses no secrets")

    cla_path = workflow_dir / "cla.yml"
    cla_text = cla_path.read_text(encoding="utf-8") if cla_path.is_file() else ""
    check("timeout-minutes:" in cla_text and "pull_request_target" in cla_text,
          "CLA workflow keeps its bounded pull_request_target design")

    print(f"\n{checks - len(failures)}/{checks} GitHub configuration checks passed")
    if failures:
        print("Failures:")
        for failure in failures:
            print(f"  - {failure}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
