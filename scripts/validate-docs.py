#!/usr/bin/env python3
"""Validate the Spotium documentation set against the source tree.

Checks:
  * required documentation files exist (root, human docs, detailed docs, agents, assets);
  * Markdown code fences are balanced;
  * relative Markdown links, heading anchors and local HTML src/href attributes resolve;
  * inline-code repository paths exist in the maintained documentation set (gitignored local
    build/reference artifacts may be absent in a clean checkout or CI);
  * Make targets and script commands referenced in the maintained set exist;
  * README section order, line/visible-word budget, required notices, dynamic statistics,
    gallery and license statements are present and support links match repository reality;
  * CHANGELOG publishes the preview separately from Unreleased work and lists all categories;
  * current status facts (release, gate counts, Spotify target, website) come from
    docs/detailed/verification/status-facts.json instead of hardcoded constants;
  * human docs use plain status labels and no internal disposition tokens;
  * docs/, docs/detailed/ and agents/ information-architecture guards exist and old paths are gone;
  * stale branding and unsupported "works on device"/"fully supported" claims are absent;
  * every CH-* feature ID exists in the authoritative disposition and statuses match the Phase 7
    baseline; the 85-ID feature matrix is current and no feature is positively marked
    `implemented_verified`;
  * licensing/provenance consistency (root GPL-3.0, exact successor sentences, README License).

Exit status: 0 when all checks pass, 1 on any finding. No network access, no writes.
"""
from __future__ import annotations

import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

REQUIRED = [
    # Root and legal/community documents
    "README.md",
    "AGENTS.md",
    "CHANGELOG.md",
    "CONTRIBUTING.md",
    "NOTICE.md",
    "COMMERCIAL-USE.md",
    "CLA.md",
    "SECURITY.md",
    "CODE_OF_CONDUCT.md",
    "LICENSE",
    # Human documentation
    "docs/README.md",
    "docs/getting-started.md",
    "docs/troubleshooting.md",
    "docs/faq.md",
    "docs/compatibility.md",
    "docs/release-notes.md",
    "docs/features/README.md",
    "docs/features/audio-effects.md",
    "docs/features/lyrics.md",
    "docs/guides/README.md",
    "docs/guides/settings-reference.md",
    "docs/guides/player-looks.md",
    "docs/guides/pixie-download-manager.md",
    # Detailed documentation
    "docs/detailed/README.md",
    "docs/detailed/architecture/overview.md",
    "docs/detailed/architecture/initialization.md",
    "docs/detailed/architecture/hooking-and-runtime-resolution.md",
    "docs/detailed/architecture/settings-and-preferences.md",
    "docs/detailed/architecture/player-and-playback.md",
    "docs/detailed/architecture/audio-effects.md",
    "docs/detailed/architecture/lyrics.md",
    "docs/detailed/architecture/pixie.md",
    "docs/detailed/architecture/networking.md",
    "docs/detailed/architecture/spotify-compatibility.md",
    "docs/detailed/architecture/packaging-and-installation.md",
    "docs/detailed/development/setup.md",
    "docs/detailed/development/building.md",
    "docs/detailed/development/testing.md",
    "docs/detailed/development/debugging.md",
    "docs/detailed/development/adding-a-feature.md",
    "docs/detailed/development/repository-structure.md",
    "docs/detailed/development/release-process.md",
    "docs/detailed/development/versioning.md",
    "docs/detailed/development/repository-transition.md",
    "docs/detailed/spotify-compatibility/spotify-9.2.4-compatibility.md",
    "docs/detailed/spotify-compatibility/spotify-compatibility-matrix.md",
    "docs/detailed/verification/feature-matrix.md",
    "docs/detailed/verification/verification-status.md",
    "docs/detailed/verification/known-issues-technical.md",
    "docs/detailed/licensing-and-provenance/vitrine-integration.md",
    "docs/detailed/licensing-and-provenance/third-party-components.md",
    "docs/detailed/licensing-and-provenance/pixie-implementation-and-provenance.md",
    "docs/detailed/historical-development-reports/README.md",
    "docs/detailed/historical-development-reports/SPOTIUM-IMPLEMENTATION-RECORD.md",
    "docs/detailed/historical-development-reports/CHROMA-PLUS-FEATURE-AUDIT.md",
    "docs/detailed/historical-development-reports/LOCKED-FEATURE-IMPORT-PLAN.md",
    "docs/detailed/historical-development-reports/legacy-pweevee-changelog.md",
    "docs/detailed/research-and-evidence/chroma-parity.md",
    "docs/detailed/research-and-evidence/legacy-media/README.md",
    # Agent documentation
    "agents/README.md",
    "agents/instructions.md",
    "agents/deepseek.md",
    "agents/references/tweaks.md",
    "agents/references/sensitive-subsystems.md",
    "agents/workflows/changes.md",
    "agents/workflows/build-and-test.md",
    "agents/workflows/releases.md",
    "agents/workflows/documentation-and-media.md",
    "agents/procedures/simulator-media.md",
    # Media provenance and preserved evidence gates
    "assets/README.md",
    "outputs/phase8-repository-audit.md",
    "outputs/phase8-completion-report.md",
]

HUMAN_DOCS = [
    "docs/README.md",
    "docs/getting-started.md",
    "docs/troubleshooting.md",
    "docs/faq.md",
    "docs/compatibility.md",
    "docs/release-notes.md",
    "docs/features/README.md",
    "docs/features/audio-effects.md",
    "docs/features/lyrics.md",
    "docs/guides/README.md",
    "docs/guides/player-looks.md",
    "docs/guides/pixie-download-manager.md",
    "docs/guides/settings-reference.md",
]

ROOT_MAINTAINED = [
    "README.md",
    "AGENTS.md",
    "CHANGELOG.md",
    "CONTRIBUTING.md",
    "NOTICE.md",
    "COMMERCIAL-USE.md",
    "CLA.md",
    "SECURITY.md",
    "CODE_OF_CONDUCT.md",
    "docs/README.md",
    "assets/README.md",
]

DETAILED_MAINTAINED_DIRS = [
    "docs/detailed/architecture",
    "docs/detailed/development",
    "docs/detailed/spotify-compatibility",
    "docs/detailed/verification",
    "docs/detailed/licensing-and-provenance",
]
DETAILED_MAINTAINED_FILES = [
    "docs/detailed/README.md",
    "docs/detailed/research-and-evidence/chroma-parity.md",
    "docs/detailed/historical-development-reports/README.md",
    "docs/detailed/research-and-evidence/legacy-media/README.md",
    "docs/detailed/verification/known-issues-technical.md",
]
# Detailed pages that preserve historical provenance/known-issues wording from earlier phases.
# They still get link/fence checks; old paths, old licence states and old status vocabulary are
# explicitly contextualised by a historical notice at the top of each page.
HISTORICAL_DETAILED_FILES = {
    "docs/detailed/verification/known-issues-technical.md",
    "docs/detailed/licensing-and-provenance/ipa-and-artifact-inventory.md",
    "docs/detailed/licensing-and-provenance/pixie-implementation-and-provenance.md",
}
AGENT_DOCS = [
    "agents/README.md",
    "agents/instructions.md",
    "agents/deepseek.md",
    "agents/references/tweaks.md",
    "agents/references/sensitive-subsystems.md",
    "agents/workflows/changes.md",
    "agents/workflows/build-and-test.md",
    "agents/workflows/releases.md",
    "agents/workflows/documentation-and-media.md",
    "agents/procedures/simulator-media.md",
]

README_HEADINGS = [
    "Repository statistics",
    "What is Spotium?",
    "Screenshots and screen recordings",
    "Feature overview",
    "How Spotium works",
    "Latest release and current development status",
    "What's new",
    "Compatibility and requirements",
    "Installation and getting started",
    "Documentation",
    "Contributing and community",
    "Acknowledgements",
    "License",
]

HUMAN_STATUS_LABELS = ["Verified in Spotify", "Experimental", "In development", "Not currently available"]
TEMP_NOTICE = (
    "Temporary public repository for Spotium v4 development and internal testing. This repository "
    "exists to preview the project and test GitHub-dependent functionality such as update checks. "
    "It is not an official release, supported update channel, or stable distribution. This "
    "repository is temporary and is expected to be taken down when Spotium v4 is officially released."
)
TEMP_LIFETIME = "This repository is temporary and is expected to be taken down when Spotium v4 is officially released."
OFFICIAL_PREVIEW_PHRASE = "development previews, not official releases"
STATUS_FACTS_PATH = ROOT / "docs" / "detailed" / "verification" / "status-facts.json"
README_WORD_BUDGET = 1300
OLD_ROOT_DOCS = [
    "CHROMA-PLUS-FEATURE-AUDIT.md",
    "LOCKED-FEATURE-IMPORT-PLAN.md",
    "DEEPSEEK.md",
    "SPOTIUM-IMPLEMENTATION-RECORD.md",
]
OLD_DOC_DIRS = [
    "docs/user",
    "docs/architecture",
    "docs/development",
    "docs/research",
    "docs/media",
    "docs/screenshots",
]

PATH_PREFIXES = (
    "scripts/", "tweak/", "docs/", "extension/", "harness/", "vendor/", "outputs/",
    "plist/", "assets/", "agents/", ".github/", "icons/", "out/",
)
PATH_RE = re.compile(r"`([^`\n]+)`")
LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
HTML_LINK_RE = re.compile(r"\b(?:href|src)=\"([^\"]+)\"")
FENCE_RE = re.compile(r"^\s*(```|~~~)")
HEADING_RE = re.compile(r"^(#{1,6})\s+(.*?)\s*#*\s*$")
ID_RE = re.compile(r"\bCH-[A-Z]{2}-\d{2}\b")
BANNED_CLAIMS = [
    re.compile(r"\bfully supported\b", re.I),
    re.compile(r"\bworks on (?:a )?device\b", re.I),
    re.compile(r"\btested on (?:a |an |the )?(?:real )?(?:iPhone|device)\b", re.I),
    re.compile(r"\bdevice-verified\b", re.I),
]
NEGATION_RE = re.compile(r"\b(?:not|no|never|nothing|none|without|cannot|can't|isn't|aren't|doesn't|don't|unverified)\b", re.I)
BANNED_BRANDING = [
    re.compile(r"Powered by PwEevee", re.I),
    re.compile(r"PwEevee UI", re.I),
    re.compile(r"Chroma parity (?:is )?(?:achieved|complete)", re.I),
    re.compile(r"\bSpotify v4\b", re.I),
]
HUMAN_INTERNAL_TOKENS = [
    re.compile(r"\bCH-[A-Z0-9]{2,5}-\d+\b"),
    re.compile(r"\bimplemented_(?:verified|unverified|partial|complete)\b"),
    re.compile(r"\bblocked_[a-z_]+\b"),
    re.compile(r"\bsource_complete\b"),
    re.compile(r"\bhost_tested\b"),
    re.compile(r"\bPhase \d+\b"),
]
GPL3_SHA256 = "3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986"
SUCCESSOR_SENTENCES = (
    "**Spotium is an authorized successor project to PwEevee.** The copyright holder, `codeboy2012`, grants Spotium additional permission to use, copy, modify, adapt, and distribute eligible PwEevee code under Spotium's applicable licensing terms, notwithstanding the GNU General Public License version 3.",
    "This additional permission applies only to code for which `codeboy2012` holds the necessary copyright or licensing authority. Third-party contributions, dependencies, and components remain subject to their respective licences and obligations. Existing rights granted to PwEevee users under the GNU GPL-3.0 remain unchanged.",
)
LICENSE_CONTRADICTIONS = (
    re.compile(r"\broot\s+(?:tracked\s+)?(?:`?LICENSE`?|(?:project\s+)?licen[cs]e)\s+(?:is|remains)\s+(?:the\s+)?PolyForm", re.I),
    re.compile(r"\b(?:workspace|repository)\s+`LICENSE`\s+is\s+(?:the\s+)?PolyForm", re.I),
    re.compile(r"\b(?:all|every)\s+(?:tracked\s+)?(?:files?|code)\s+(?:is|are)\s+(?:now\s+)?(?:re)?licen[cs]ed\b", re.I),
    re.compile(r"\b(?:entire|whole)\s+(?:repository|tree|project)\s+(?:is|has been)\s+(?:now\s+)?(?:re)?licen[cs]ed\b", re.I),
    re.compile(r"\badditional permission applies to (?:all|every)\b", re.I),
    re.compile(r"\b(?:third[- ]party (?:code|components?|material)|Pixie|EeveeSpotify|Chroma)\s+(?:is|are)\s+(?:now\s+)?relicen[cs]ed\b", re.I),
    re.compile(r"\b(?:root|GPL-3\.0|successor)\s+alignment\s+relicenses\s+(?:third[- ]party|Chroma|Pixie|EeveeSpotify)\b", re.I),
)


def slug(heading: str) -> str:
    text = heading.strip().lower()
    text = re.sub(r"`([^`]*)`", r"\1", text)
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"[^\w\s-]", "", text, flags=re.UNICODE)
    text = re.sub(r"\s+", "-", text).strip("-")
    return text


def headings(text: str) -> set[str]:
    result: set[str] = set()
    in_fence = False
    counts: dict[str, int] = {}
    for line in text.splitlines():
        if FENCE_RE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        m = HEADING_RE.match(line)
        if m:
            base = slug(m.group(2))
            n = counts.get(base, 0)
            counts[base] = n + 1
            result.add(base if n == 0 else f"{base}-{n}")
    return result


def doc_files() -> list[Path]:
    files: list[Path] = []
    for rel in ROOT_MAINTAINED:
        p = ROOT / rel
        if p.is_file():
            files.append(p)
    for folder_rel in ("docs", "agents", "assets", ".github"):
        folder = ROOT / folder_rel
        if folder.is_dir():
            for p in sorted(folder.rglob("*.md")):
                if p not in files:
                    files.append(p)
    # Only tracked outputs Markdown is validated: root technical records plus the whitelisted
    # final report folders. Local-only /outputs/*/ evidence folders stay ignored and unscanned.
    outputs = ROOT / "outputs"
    output_candidates = list(outputs.glob("*.md")) if outputs.is_dir() else []
    for report_name in ("phase22-repository-transformation", "phase23-development-preview"):
        report_dir = outputs / report_name
        if report_dir.is_dir():
            output_candidates += sorted(report_dir.glob("*.md"))
    for p in output_candidates:
        if p.is_file() and p not in files:
            files.append(p)
    return files


def semantic_files() -> list[Path]:
    paths: list[str] = list(ROOT_MAINTAINED) + list(HUMAN_DOCS) + list(DETAILED_MAINTAINED_FILES) + list(AGENT_DOCS)
    for d in DETAILED_MAINTAINED_DIRS:
        folder = ROOT / d
        if folder.is_dir():
            paths.extend(p.relative_to(ROOT).as_posix() for p in sorted(folder.glob("*.md")))
    seen: set[Path] = set()
    result: list[Path] = []
    for rel in paths:
        p = ROOT / rel
        if p.is_file() and p not in seen and rel != "docs/detailed/verification/feature-matrix.md":
            seen.add(p)
            result.append(p)
    return result


def strip_inline_code(line: str) -> str:
    return re.sub(r"(`+)(.+?)\1", lambda m: " " * len(m.group(0)), line)


def check_links(path: Path, text: str, cache: dict[Path, set[str]], findings: list[str]) -> None:
    rel = path.relative_to(ROOT).as_posix()
    in_fence = False
    for lineno, line in enumerate(text.splitlines(), 1):
        if FENCE_RE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        clean = strip_inline_code(line)
        targets = [raw.strip() for raw in LINK_RE.findall(clean)]
        targets += [raw.strip() for raw in HTML_LINK_RE.findall(clean)]
        for raw in targets:
            target = raw.split()[0].strip("<>") if raw.split() else ""
            if not target or target.startswith(("http://", "https://", "mailto:", "tel:", "data:")):
                continue
            if target.startswith("#"):
                anchor = target[1:]
                if anchor and anchor not in headings(text):
                    findings.append(f"{rel}:{lineno}: missing anchor {target}")
                continue
            if target.startswith("//"):
                continue
            file_part, _, anchor = target.partition("#")
            resolved = (path.parent / file_part).resolve()
            try:
                resolved_rel = resolved.relative_to(ROOT)
            except ValueError:
                findings.append(f"{rel}:{lineno}: link leaves repository: {target}")
                continue
            if not resolved.exists():
                findings.append(f"{rel}:{lineno}: broken relative link: {target}")
                continue
            if anchor and resolved.is_file() and resolved.suffix == ".md":
                if resolved not in cache:
                    cache[resolved] = headings(resolved.read_text(encoding="utf-8", errors="ignore"))
                if anchor not in cache[resolved]:
                    findings.append(f"{rel}:{lineno}: missing anchor {target}")


def make_targets() -> set[str]:
    text = (ROOT / "Makefile").read_text(encoding="utf-8")
    return set(re.findall(r"^([A-Za-z0-9_.-]+):", text, re.M))


def is_gitignored(candidate: str) -> bool:
    """Local build/reference outputs in .gitignore are not part of a clean checkout or CI."""
    result = subprocess.run(
        ["git", "check-ignore", "-q", "--", candidate],
        cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False,
    )
    return result.returncode == 0


def check_inline_paths(path: Path, text: str, findings: list[str]) -> None:
    rel = path.relative_to(ROOT).as_posix()
    in_fence = False
    for lineno, line in enumerate(text.splitlines(), 1):
        if FENCE_RE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        for token in PATH_RE.findall(line):
            token = token.strip()
            if not token.startswith(PATH_PREFIXES):
                continue
            if any(ch in token for ch in "*<>~$|") or "..." in token or " " in token:
                continue
            token = token.rstrip(".,;:)]")
            candidate = token.split("#", 1)[0]
            if not token or "://" in token or ".." in Path(candidate).parts and not candidate.startswith(PATH_PREFIXES):
                continue
            ok = (ROOT / candidate).is_dir() if candidate.endswith("/") else (ROOT / candidate).exists()
            if not ok and not is_gitignored(candidate):
                findings.append(f"{rel}:{lineno}: referenced path does not exist: {candidate}")


def check_commands(path: Path, text: str, targets: set[str], findings: list[str]) -> None:
    rel = path.relative_to(ROOT).as_posix()
    for lineno, line in enumerate(text.splitlines(), 1):
        candidates = re.findall(r"`[^`]*\bmake\s+([A-Za-z][A-Za-z0-9_-]*)[^`]*`", line)
        m = re.match(r"\s*(?:\$\s*)?make\s+([A-Za-z][A-Za-z0-9_-]*)", line)
        if m:
            candidates.append(m.group(1))
        for target in candidates:
            if target not in targets:
                findings.append(f"{rel}:{lineno}: unknown make target: {target}")
        for m in re.finditer(r"(?<![\w/])(?:sh|bash|python3)\s+((?:scripts|harness|tweak)/[\w./-]+)", line):
            command_file = m.group(1).rstrip(".,;:)]")
            if not (ROOT / command_file).exists():
                findings.append(f"{rel}:{lineno}: command references missing file: {command_file}")


def check_licensing(findings: list[str]) -> None:
    license_path = ROOT / "LICENSE"
    vendor_license = ROOT / "vendor" / "vitrine-pixie" / "LICENSE"
    if not license_path.is_file():
        findings.append("missing root LICENSE")
    else:
        data = license_path.read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        if digest != GPL3_SHA256:
            findings.append(f"root LICENSE SHA-256 is {digest}, expected GPL-3.0 {GPL3_SHA256}")
        if not vendor_license.is_file() or data != vendor_license.read_bytes():
            findings.append("root LICENSE does not match vendor/vitrine-pixie/LICENSE")
        text = data.decode("utf-8", errors="ignore")
        if "GNU GENERAL PUBLIC LICENSE" not in text or "Version 3, 29 June 2007" not in text:
            findings.append("root LICENSE is not the GNU GPL-3.0 text")
        if "PolyForm" in text:
            findings.append("root LICENSE contains PolyForm text")
    for rel in ("NOTICE.md", "COMMERCIAL-USE.md"):
        path = ROOT / rel
        if not path.is_file():
            findings.append(f"missing licensing document: {rel}")
            continue
        text = path.read_text(encoding="utf-8")
        for sentence in SUCCESSOR_SENTENCES:
            if sentence not in text:
                findings.append(f"{rel}: missing exact PwEevee authorized-successor declaration sentence")
    readme = ROOT / "README.md"
    if readme.is_file():
        text = readme.read_text(encoding="utf-8")
        if "## License" not in text:
            findings.append("README.md: missing License section")
        else:
            section = text.split("## License", 1)[1]
            if "authorized successor" not in section.lower():
                findings.append("README.md License section: missing authorized-successor statement")
            if "NOTICE.md" not in section:
                findings.append("README.md License section: missing NOTICE.md reference")
            if "eligible" not in section.lower():
                findings.append("README.md License section: missing eligible scope limit")
            if "not a general relicensing" not in section.lower():
                findings.append("README.md License section: missing 'not a general relicensing'")
            if "GNU General Public License version 3.0" not in section:
                findings.append("README.md License section: missing GPL-3.0 statement")
            if "Root `LICENSE`: GNU GPL-3.0" in section:
                findings.append("README.md License section: stale Root `LICENSE`: GNU GPL-3.0 phrasing")


def negated_context(text: str, position: int) -> bool:
    prefix = re.split(r"[.!?\n]", text[:position])[-1]
    return bool(NEGATION_RE.search(prefix))


def visible_word_count(text: str) -> int:
    """Count words a visitor reads, ignoring HTML, URLs, code blocks and Markdown syntax."""
    text = re.sub(r"(?ms)^```.*?^```", " ", text)
    text = re.sub(r"<[^>]+>", " ", text)
    text = re.sub(r"!\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"https?://\S+", " ", text)
    text = re.sub(r"[|#*_`>]", " ", text)
    return len(re.findall(r"[A-Za-z0-9][A-Za-z0-9’'./+-]*", text))


def load_status_facts(findings: list[str]) -> dict:
    try:
        facts = json.loads(STATUS_FACTS_PATH.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        findings.append(f"status-facts.json: cannot load canonical facts: {exc}")
        return {}
    required = {
        "stable_release": bool,
        "project": str,
        "legacy_version_baseline": str,
        "upcoming_release": dict,
        "spotify": dict,
        "foundation": dict,
        "published_preview": dict,
        "issues_enabled": bool,
        "website": str,
    }
    for key, kind in required.items():
        if not isinstance(facts.get(key), kind):
            findings.append(f"status-facts.json: missing or invalid '{key}'")
    upcoming = facts.get("upcoming_release", {})
    for key in ("name", "version", "initial_publication", "target_date", "target_date_label",
                "stabilization_target", "stabilization_target_label"):
        if not isinstance(upcoming.get(key), str):
            findings.append(f"status-facts.json: missing upcoming_release.{key}")
    for key in ("published", "stable_release"):
        if upcoming.get(key) is not False:
            findings.append(f"status-facts.json: upcoming_release.{key} must stay false (not published yet)")
    if upcoming.get("name") != "Spotium v4":
        findings.append("status-facts.json: upcoming_release.name must be 'Spotium v4'")
    if upcoming.get("version") != "4.0.0":
        findings.append("status-facts.json: upcoming_release.version must be '4.0.0'")
    if "prerelease" not in upcoming.get("initial_publication", "").lower():
        findings.append("status-facts.json: upcoming_release.initial_publication must say GitHub prerelease")
    if upcoming.get("dates_are_targets_not_guarantees") is not True:
        findings.append("status-facts.json: target dates must be marked as targets, not guarantees")
    for key in ("supported", "rejected"):
        if not isinstance(facts.get("spotify", {}).get(key), str):
            findings.append(f"status-facts.json: missing spotify.{key}")
    for key in ("complete", "required", "unmet"):
        if not isinstance(facts.get("foundation", {}).get(key), int):
            findings.append(f"status-facts.json: missing foundation.{key}")
    preview_facts = facts.get("published_preview", {})
    for key in ("tag", "date", "published_at"):
        if not isinstance(preview_facts.get(key), str):
            findings.append(f"status-facts.json: missing published_preview.{key}")
    if facts.get("stable_release") is not False:
        findings.append("status-facts.json: stable_release must stay false (no stable release exists)")
    if preview_facts.get("prerelease") is not True:
        findings.append("status-facts.json: published_preview.prerelease must stay true")
    if preview_facts.get("is_spotium_v4") is not False:
        findings.append("status-facts.json: published_preview.is_spotium_v4 must stay false (existing entry is an earlier 3.6.2-line test preview)")
    if not isinstance(preview_facts.get("assets"), int):
        findings.append("status-facts.json: missing published_preview.assets")
    if facts.get("issues_enabled") is not True:
        findings.append("status-facts.json: issues_enabled must be true (GitHub Issues is enabled with structured forms)")
    foundation = facts.get("foundation", {})
    if foundation.get("complete", 0) + foundation.get("unmet", 0) != foundation.get("required", 0):
        findings.append("status-facts.json: foundation complete + unmet must equal required")
    return facts


def flat_text(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip().lower()


def check_v4_communication(text: str, rel: str, findings: list[str], facts: dict) -> None:
    """Require Spotium v4 identity, conditional targets and honest preview wording."""
    flat = flat_text(text)
    upcoming = facts.get("upcoming_release", {})
    name = upcoming.get("name", "Spotium v4")
    if name.lower() not in flat:
        findings.append(f"{rel}: must name the upcoming release '{name}'")
    if upcoming.get("published") is False and "not published" not in flat:
        findings.append(f"{rel}: must state that the upcoming Spotium v4 preview is not published yet")
    for key in ("target_date_label", "stabilization_target_label"):
        value = upcoming.get(key, "")
        if value and value.lower() not in flat:
            findings.append(f"{rel}: missing conditional target date ({value})")
    for phrase in ("targets, not guarantees", "if repository, build and release checks are ready",
                   "if testing and verification support it", "not spotium v4", "not an official stable release",
                   "may be unstable", "testing and feedback", "public alpha", "use it daily",
                   "bugs and incomplete features are expected", "report any issues",
                   "more mature", "general use", "completed stability, compatibility and release verification",
                   "fewer known issues", "no internal development build numbers"):
        if phrase not in flat:
            findings.append(f"{rel}: missing required Spotium v4 target/preview/stable wording: '{phrase}'")


def check_release_notes(text: str, findings: list[str], facts: dict) -> None:
    rel = "docs/release-notes.md"
    flat = flat_text(text)
    if "no stable" not in flat or "no spotium v4 prerelease has been published yet" not in flat:
        findings.append(f"{rel}: must state that no stable release exists and no Spotium v4 prerelease is published yet")
    check_v4_communication(text, rel, findings, facts)
    tag = facts.get("published_preview", {}).get("tag", "")
    if tag and tag not in text:
        findings.append(f"{rel}: must reference the earlier published test preview {tag}")
    if "zero downloadable assets" not in flat and "no ipa asset" not in flat:
        findings.append(f"{rel}: must state that the earlier test preview has no downloadable assets")
    if "v4.0.0-dev.1-preview" not in text or "versioning" not in text.lower():
        findings.append(f"{rel}: must link the planned v4 version/tag scheme")


def check_readme(readme_text: str, findings: list[str], facts: dict) -> None:
    lower = readme_text.lower()
    lines = readme_text.splitlines()
    if len(lines) > 320:
        findings.append(f"README.md: too long for a 2-3 minute homepage ({len(lines)} lines; limit 320)")
    words = visible_word_count(readme_text)
    if words > README_WORD_BUDGET:
        findings.append(f"README.md: too long for a 2-3 minute read ({words} visible words; limit {README_WORD_BUDGET})")

    # Exact H2 structure: opening statistics first, then the required sections in order.
    h2_matches = list(re.finditer(r"(?m)^## (.+?)\s*$", readme_text))
    h2 = [m.group(1).strip() for m in h2_matches]
    for required in README_HEADINGS:
        if required not in h2:
            findings.append(f"README.md: missing required H2 section: {required}")
    ordered = [title for title in h2 if title in README_HEADINGS]
    if ordered != [title for title in README_HEADINGS if title in ordered]:
        findings.append("README.md: required H2 sections are out of order")
    extra = [title for title in h2 if title not in README_HEADINGS]
    if extra:
        findings.append(f"README.md: unexpected H2 sections (order is fixed): {', '.join(extra)}")
    if "## Project Status" in readme_text or "## Project status" in readme_text:
        findings.append("README.md: massive Project Status section must not return")
    for old_heading in ("What Spotium is", "Getting started and installation availability",
                        "Contributing and support", "Acknowledgements and licensing"):
        if old_heading in h2:
            findings.append(f"README.md: stale section heading must not return: {old_heading}")

    # Opening sequence parsed in one pass: logo, title, tagline, one-sentence description,
    # four navigation badges, then immediately Repository statistics.
    header = readme_text[:h2_matches[0].start()] if h2_matches else readme_text
    pos = 0

    def take(pattern: str, label: str, flags: int = 0):
        nonlocal pos
        match = re.compile(pattern, flags).match(header, pos)
        if not match:
            findings.append(f"README.md: opening sequence missing or misordered: {label}")
            return None
        pos = match.end()
        return match

    take(r'\A<p align="center">\s*<img\s+src="assets/branding/AppIcon\.appiconset/AppIcon-iphone-60x60@3x\.png"[^>]*alt="Spotium app icon"[^>]*>\s*</p>\s*\n+', "centred logo image")
    take(r'<h1 align="center">Spotium</h1>\s*\n+', "H1 title Spotium")
    take(r'<p align="center">[^<]+</p>\s*\n+', "centred tagline after the title")
    desc_match = take(r'([^\n]+)\n+', "short description after the tagline")
    if desc_match:
        desc = desc_match.group(1).strip()
        if not re.fullmatch(r"Spotium\b[^.?!\n]*\.", desc) or len(desc.split()) > 40:
            findings.append("README.md: header description must be one short sentence (max 40 words) starting with Spotium")
    nav_match = take(r'<p align="center">\s*(.*?)\s*</p>\s*\n*', "navigation badge paragraph after the description", re.S)
    if nav_match:
        anchor_re = re.compile(r'<a href="([^"]+)">\s*<img alt="([^"]+)" src="([^"]+)">\s*</a>')
        anchors = anchor_re.findall(nav_match.group(1))
        leftover = anchor_re.sub("", nav_match.group(1)).strip()
        expected_nav = [
            ("https://spotium.dpdns.org/", "Website"),
            ("docs/README.md", "Documentation"),
            ("https://github.com/codeboy2012/spotium/releases", "Release"),
            ("mailto:codeboy2012@spotium.dpdns.org", "Contact"),
        ]
        if leftover or [(href, alt) for href, alt, _ in anchors] != expected_nav:
            findings.append("README.md: navigation badges must be exactly Website, Documentation, Release and Contact in that order, with no extra badges or disabled Issues link")
    if header[pos:].strip():
        findings.append("README.md: unexpected content between navigation badges and Repository statistics")

    sections: dict[str, str] = {}
    for index, match in enumerate(h2_matches):
        end = h2_matches[index + 1].start() if index + 1 < len(h2_matches) else len(readme_text)
        sections[match.group(1).strip()] = readme_text[match.end():end]
    if not re.search(r"(?m)^### Support\s*$", sections.get("Contributing and community", "")):
        findings.append("README.md: missing ### Support heading required by the issue-template #support link")
    if not re.search(r"(?m)^### Signing\s*$", sections.get("Installation and getting started", "")):
        findings.append("README.md: missing ### Signing heading required by the preview signing-help link (#signing)")

    # Fixed badge set: four navigation badges and sixteen ShieldCN picture badges
    # (fifteen repository statistics plus the Agent-friendly AGENTS.md link).
    if readme_text.count("img.shields.io/") != 4:
        findings.append("README.md: only the four navigation badges may use img.shields.io")
    stats = sections.get("Repository statistics", "")
    stats_flat = " ".join(stats.split()).lower()
    expected_badges = [
        ("GitHub Stars", "https://www.shieldcn.dev/github/stars/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light", "https://github.com/codeboy2012/spotium"),
        ("GitHub Forks", "https://www.shieldcn.dev/github/forks/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light", "https://github.com/codeboy2012/spotium/forks"),
        ("Watchers", "https://www.shieldcn.dev/github/watchers/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light", "https://github.com/codeboy2012/spotium"),
        ("Branches", "https://www.shieldcn.dev/github/branches/codeboy2012/spotium.svg?variant=ghost&size=sm&mode=light", "https://github.com/codeboy2012/spotium/branches"),
        ("Contributors", "https://www.shieldcn.dev/github/contributors/codeboy2012/spotium.svg?theme=emerald&size=sm&mode=light", "https://github.com/codeboy2012/spotium/graphs/contributors"),
        ("Last Commit", "https://www.shieldcn.dev/github/last-commit/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light", "https://github.com/codeboy2012/spotium/commits/main"),
        ("Commits", "https://www.shieldcn.dev/github/commits/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light", "https://github.com/codeboy2012/spotium/commits/main"),
        ("Open Issues", "https://www.shieldcn.dev/github/open-issues/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light", "https://github.com/codeboy2012/spotium/issues"),
        ("Closed Issues", "https://www.shieldcn.dev/github/closed-issues/codeboy2012/spotium.svg?variant=ghost&size=sm&mode=light", "https://github.com/codeboy2012/spotium/issues?q=is%3Aissue+is%3Aclosed"),
        ("Open PRs", "https://www.shieldcn.dev/github/open-prs/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light", "https://github.com/codeboy2012/spotium/pulls"),
        ("Closed PRs", "https://www.shieldcn.dev/github/closed-prs/codeboy2012/spotium.svg?variant=ghost&size=sm&mode=light", "https://github.com/codeboy2012/spotium/pulls?q=is%3Apr+is%3Aclosed"),
        ("Merged PRs", "https://www.shieldcn.dev/github/merged-prs/codeboy2012/spotium.svg?variant=ghost&size=sm&mode=light", "https://github.com/codeboy2012/spotium/pulls?q=is%3Apr+is%3Amerged"),
        ("CI", "https://www.shieldcn.dev/github/ci/codeboy2012/spotium.svg?variant=secondary&size=sm&mode=light", "https://github.com/codeboy2012/spotium/actions"),
        ("Release", "https://www.shieldcn.dev/github/release/codeboy2012/spotium.svg?size=sm&mode=light", "https://github.com/codeboy2012/spotium/releases"),
        ("License", "https://www.shieldcn.dev/github/license/codeboy2012/spotium.svg?variant=ghost&size=sm&mode=light", "https://github.com/codeboy2012/spotium/blob/main/LICENSE"),
        ("Agent-friendly", "https://www.shieldcn.dev/badge/Agent--friendly-AGENTS.md-D97757.svg?variant=secondary&size=sm&mode=light", "AGENTS.md"),
    ]
    badge_anchor_re = re.compile(r'<a href="([^"]+)"><picture>(.*?)</picture></a>', re.S)
    badge_anchors = badge_anchor_re.findall(stats)
    badge_pictures = list(badge_anchor_re.finditer(stats))
    if len(badge_anchors) != 16 or len(re.findall(r'<picture>', stats)) != 16:
        findings.append("README.md: Repository statistics must contain exactly 16 <picture> badges (15 repository statistics plus Agent-friendly)")
    else:
        for index, (name, light, href) in enumerate(expected_badges):
            got_href, inner = badge_anchors[index]
            dark = light.replace("mode=light", "mode=dark")
            source_re = re.compile(r'<source media="\(prefers-color-scheme: dark\)" srcset="' + re.escape(dark) + r'">')
            img_re = re.compile(r'<img alt="' + re.escape(name) + r'" src="' + re.escape(light) + r'">')
            if got_href != href or not source_re.search(inner) or len(img_re.findall(inner)) != 1:
                findings.append(f"README.md: badge {index + 1} ({name}) must use the required ShieldCN light URL, dark-mode source and link")
            if index < 15 and "codeboy2012/spotium" not in light:
                findings.append(f"README.md: repository badge {name} must reference codeboy2012/spotium")
    if readme_text.count("shieldcn.dev") != 32:
        findings.append("README.md: expected exactly 32 shieldcn.dev URLs (16 light images plus 16 dark sources)")
    if stats.count("shieldcn.dev") != readme_text.count("shieldcn.dev"):
        findings.append("README.md: ShieldCN badges must all sit inside Repository statistics")
    if not re.search(r"documentation[\s\S]*href=\"AGENTS\.md\"", stats, re.I):
        findings.append("README.md: Agent-friendly badge must be in the Documentation group and link to AGENTS.md")
    group_positions = []
    for group in ("repository activity", "project health", "project metadata", "documentation"):
        if group not in stats_flat:
            findings.append(f"README.md: Repository statistics missing badge group: {group}")
        else:
            group_positions.append(stats_flat.find(group))
    if len(group_positions) == 4 and group_positions != sorted(group_positions):
        findings.append("README.md: badge groups must appear in order: Repository activity, Project health, Project metadata, Documentation")
    for label in ("stars", "forks", "watchers", "branches", "contributors", "last commit", "commits",
                  "open issues", "closed issues", "open prs", "closed prs", "merged prs", "release", "ci",
                  "license", "agent-friendly"):
        if label not in stats_flat:
            findings.append(f"README.md: Repository statistics missing label/counter: {label}")
    if "not hardcoded" not in stats_flat and "loaded dynamically" not in stats_flat:
        findings.append("README.md: repository statistics must state that values are dynamic, not hardcoded")
    if "issues is enabled" not in stats_flat:
        findings.append("README.md: repository statistics must note that GitHub Issues is enabled with structured bug-report forms")
    if "does not make an unstable preview a stable release" not in stats_flat:
        findings.append("README.md: Repository statistics must state that the release badge does not make an unstable preview stable")

    # What's new must contain the five user-facing categories, each with content.
    whats_new = sections.get("What's new", "")
    whats_new_h3 = re.findall(r"(?m)^### (.+?)\s*$", whats_new)
    expected_new = ["Added", "Changed", "Fixed", "Removed", "Known Issues"]
    if whats_new_h3 != expected_new:
        findings.append("README.md: What's new must contain exactly these H3 categories in order: Added, Changed, Fixed, Removed, Known Issues")
    elif any(not part.strip() for part in re.split(r"(?m)^### .+$", whats_new)[1:]):
        findings.append("README.md: every What's new category must have content")
    # Shared topics must stay in the same category in README What's new and CHANGELOG Unreleased.
    changelog_path = ROOT / "CHANGELOG.md"
    if whats_new_h3 == expected_new and changelog_path.is_file():
        cl_text = changelog_path.read_text(encoding="utf-8")
        unreleased_match = re.search(
            r"(?ms)^### Unreleased development changes.*?$(.*?)(?=^### |\Z)", cl_text)
        readme_cats: dict[str, str] = {}
        readme_split = re.split(r"(?m)^### (.+?)\s*$", whats_new)
        for i in range(1, len(readme_split), 2):
            readme_cats[readme_split[i].strip().lower()] = readme_split[i + 1].lower()
        cl_cats: dict[str, str] = {}
        if unreleased_match:
            cl_split = re.split(r"(?m)^#### (.+?)\s*$", unreleased_match.group(1))
            for i in range(1, len(cl_split), 2):
                cl_cats[cl_split[i].strip().lower()] = cl_split[i + 1].lower()
        shared_topics = [
            ("Licences page", r"licen[cs]es? (?:page|in the app)", "added"),
            ("per-song reverb-room memory", r"reverb[- ]room memory", "added"),
            ("simulator media gallery", r"simulator (?:media )?gallery", "changed"),
            ("dependent settings", r"dependent settings", "changed"),
            ("lyrics timing", r"lyrics? timing", "fixed"),
            ("page splitting", r"page splitting", "fixed"),
            ("lyric-source caching", r"lyrics?[- ]source", "fixed"),
            ("preview isolation", r"preview(?:/production update)? isolation", "fixed"),
        ]
        for label, pattern, category in shared_topics:
            rx = re.compile(pattern)
            for source, cats in (("README.md: What's new", readme_cats),
                                 ("CHANGELOG.md: Unreleased", cl_cats)):
                if category not in cats or not rx.search(cats[category]):
                    wrong = [name for name, body in cats.items()
                             if name != category and rx.search(body)]
                    if wrong:
                        findings.append(f"{source} places topic '{label}' under {', '.join(wrong)} instead of {category.title()}")
                    else:
                        findings.append(f"{source} missing topic '{label}' under {category.title()}")

    # Required exact notices and claims.
    if TEMP_NOTICE not in readme_text:
        findings.append("README.md: missing exact temporary-repository notice")
    if TEMP_LIFETIME not in readme_text:
        findings.append("README.md: missing temporary-lifetime sentence")
    if OFFICIAL_PREVIEW_PHRASE not in readme_text:
        findings.append("README.md: missing 'development previews, not official releases'")
    website = facts.get("website", "")
    tag = facts.get("published_preview", {}).get("tag", "")
    foundation = facts.get("foundation", {})
    gate_phrase = f"{foundation.get('complete')} of {foundation.get('required')}"
    unmet_phrase = f"{foundation.get('unmet')} unmet"
    if website and website not in readme_text:
        findings.append("README.md: missing project website URL")
    if "predecessor page" not in lower or "spotium download" not in lower:
        findings.append("README.md: website must be described honestly as an offline predecessor page, not a Spotium download source")
    if "no stable spotium release exists" not in lower:
        findings.append("README.md: must state that no stable Spotium release exists")
    check_v4_communication(readme_text, "README.md", findings, facts)
    if gate_phrase not in readme_text or unmet_phrase not in readme_text:
        findings.append(f"README.md: must retain the current fail-closed foundation-gate status ({gate_phrase} complete, {unmet_phrase})")
    supported = facts.get("spotify", {}).get("supported", "")
    rejected = facts.get("spotify", {}).get("rejected", "")
    if supported and rejected and (supported not in readme_text or rejected not in readme_text):
        findings.append(f"README.md: must state the Spotify {supported} target and {rejected} rejection")
    if tag and tag not in readme_text:
        findings.append(f"README.md: must reference the actual GitHub prerelease {tag}")
    if "no installable ipa is published" not in lower and "no ready-to-install public build" not in lower:
        findings.append("README.md: must state that no installable public build exists")
    readme_availability_flat = flat_text(readme_text)
    if "legacy pweevee releases" not in readme_availability_flat:
        findings.append("README.md: must disclose that legacy PwEevee releases remain public (not Spotium v4)")
    for phrase in ("no release carries an ipa", "no ipa or `.deb` is on github releases",
                   "no ipa or `.deb` is attached to github releases", "no public ipa exists",
                   "no public ipa is distributed"):
        if phrase in readme_availability_flat:
            findings.append(f"README.md: unqualified availability claim contradicts downloadable legacy PwEevee releases: '{phrase}'")
    readme_without_agent_badge = re.sub(r'<a href="AGENTS\.md"><picture>.*?</picture></a>', "", readme_text, flags=re.S)
    if re.search(r"\bAGENTS\.md\b|\bagents/|\bAI[- ]agent\b", readme_without_agent_badge):
        findings.append("README.md: must not expose AI-agent instructions or workflows beyond the Agent-friendly badge link")
    docs_section = sections.get("Documentation", "")
    for target in ("docs/README.md", "docs/getting-started.md", "docs/features/README.md", "docs/faq.md",
                   "docs/compatibility.md", "docs/release-notes.md", "CHANGELOG.md", "docs/detailed/README.md",
                   "docs/detailed/development/repository-transition.md"):
        if f"({target})" not in docs_section:
            findings.append(f"README.md: Documentation section missing link to {target}")
    for label in HUMAN_STATUS_LABELS:
        if label not in readme_text:
            findings.append(f"README.md: missing plain status label: {label}")
    if "**Available**" in readme_text or "No feature is marked Available" in readme_text:
        findings.append("README.md: must not use 'Available' as a feature status label (use Verified in Spotify)")
    readme_flat = flat_text(readme_text)
    for needed in ("testing-repository restrictions", "actual product limitations", "verification limitations",
                   "not permanent spotium product limits", "host/static tests", "simulator harness",
                   "spotify runtime", "physical-device"):
        if needed not in readme_flat:
            findings.append(f"README.md: missing testing-repository/product-limit/verification distinction: '{needed}'")
    support_match = re.search(r"(?ms)^### Support\s*$(.*?)(?=^### |\Z)", sections.get("Contributing and community", ""))
    support_flat = flat_text(support_match.group(1)) if support_match else ""
    if "github issues" not in support_flat or "bug report" not in support_flat:
        findings.append("README.md: ### Support must point to GitHub Issues and the structured bug-report form")
    if "codeboy2012@spotium.dpdns.org" not in support_flat:
        findings.append("README.md: ### Support must keep the email fallback address")
    if "automatically" not in support_flat:
        findings.append("README.md: ### Support must state that installing does not automatically send diagnostics")

    # Gallery: every public media file referenced, labelled simulator, documented in assets/README.
    screenshots = sorted(p for p in (ROOT / "assets" / "screenshots").glob("*") if p.is_file())
    recordings = sorted(p for p in (ROOT / "assets" / "recordings").glob("*") if p.is_file())
    if not screenshots:
        findings.append("assets/screenshots: no public screenshots present")
    assets_readme = (ROOT / "assets" / "README.md").read_text(encoding="utf-8") if (ROOT / "assets" / "README.md").is_file() else ""
    for path in screenshots + recordings:
        rel = path.relative_to(ROOT).as_posix()
        if rel not in readme_text:
            findings.append(f"README.md: public media not referenced: {rel}")
        if rel not in assets_readme:
            findings.append(f"assets/README.md: public media missing provenance entry: {rel}")
        if "simulator" not in path.name.lower():
            findings.append(f"{rel}: public media filename must identify it as simulator capture")
        if "chroma" in path.name.lower() or "legacy" in path.name.lower():
            findings.append(f"{rel}: Chroma/legacy media must not be in public assets")
    for path in screenshots:
        if path.stat().st_size > 500 * 1024:
            findings.append(f"{path.relative_to(ROOT)}: screenshot too large ({path.stat().st_size} bytes; optimize for GitHub)")
        if path.suffix.lower() not in {".jpg", ".jpeg", ".png"}:
            findings.append(f"{path.relative_to(ROOT)}: unsupported screenshot format")
    for path in recordings:
        if path.stat().st_size > 1500 * 1024:
            findings.append(f"{path.relative_to(ROOT)}: recording too large ({path.stat().st_size} bytes; optimize for GitHub)")
        if path.suffix.lower() not in {".mp4", ".webm"}:
            findings.append(f"{path.relative_to(ROOT)}: unsupported recording format")
    for m in re.finditer(r"!\[([^\]]*)\]\((assets/screenshots/[^)]+)\)", readme_text):
        if "simulator" not in m.group(1).lower() and "simulator" not in m.group(2).lower():
            findings.append(f"README.md: screenshot not clearly labelled simulator: {m.group(2)}")
    if not re.search(r"all media below.*simulator|simulator harness", readme_text, re.I | re.S):
        findings.append("README.md: gallery must clearly label captures as simulator footage")
    # Docs navigation: docs/README.md must link every human section and detailed index.
    docs_readme = (ROOT / "docs" / "README.md").read_text(encoding="utf-8") if (ROOT / "docs" / "README.md").is_file() else ""
    for target in ("getting-started.md", "features/README.md", "guides/README.md", "troubleshooting.md",
                   "faq.md", "compatibility.md", "release-notes.md", "detailed/README.md"):
        if f"({target})" not in docs_readme and f"(./{target})" not in docs_readme:
            findings.append(f"docs/README.md: missing navigation link to {target}")
    # Agent index is concise and points at the required references.
    agents_md = (ROOT / "AGENTS.md").read_text(encoding="utf-8") if (ROOT / "AGENTS.md").is_file() else ""
    if len(agents_md.splitlines()) > 120:
        findings.append("AGENTS.md: must stay a concise index (limit 120 lines)")
    for ref in ("agents/README.md", "agents/instructions.md", "agents/references/tweaks.md",
                "agents/references/sensitive-subsystems.md", "agents/workflows/build-and-test.md",
                "agents/workflows/documentation-and-media.md", "agents/workflows/releases.md"):
        if ref not in agents_md:
            findings.append(f"AGENTS.md: missing agent index reference to {ref}")
    instructions = (ROOT / "agents" / "instructions.md").read_text(encoding="utf-8") if (ROOT / "agents" / "instructions.md").is_file() else ""
    for needle in ("77-requirement", "9.2.4", "preview", "provenance", "sensitive-subsystems.md", "before editing"):
        if needle.lower() not in instructions.lower():
            findings.append(f"agents/instructions.md: missing required agent instruction keyword: {needle}")
    # Old layout must be gone (no duplicate/contradictory copies).
    for old in OLD_ROOT_DOCS:
        if (ROOT / old).exists():
            findings.append(f"{old}: should have moved out of the repository root")
    for old in OLD_DOC_DIRS:
        if (ROOT / old).exists():
            findings.append(f"{old}/: old documentation directory must not remain")
    for ods in ROOT.rglob("*.ods"):
        if ".git" in ods.parts:
            continue
        findings.append(f"{ods.relative_to(ROOT)}: raw ODS archives must not be committed")
    legacy_media = ROOT / "docs" / "detailed" / "research-and-evidence" / "legacy-media" / "README.md"
    if legacy_media.is_file() and "not" not in legacy_media.read_text(encoding="utf-8").lower():
        findings.append("legacy-media README must state the media is not current proof")


def check_changelog(text: str, findings: list[str], facts: dict) -> None:
    lower = text.lower()
    preview = facts.get("published_preview", {})
    tag = preview.get("tag", "")
    date = preview.get("date", "").lower()
    preview_match = re.search(r"^#{2,4}\s+.*\bPublished preview\b.*$", text, re.M | re.I)
    unreleased_match = re.search(r"^#{2,4}\s+.*\bUnreleased\b.*$", text, re.M | re.I)
    if not preview_match:
        findings.append("CHANGELOG.md: missing a clearly labelled Published preview section")
    if not unreleased_match:
        findings.append("CHANGELOG.md: missing a clearly labelled Unreleased section")
    if preview_match and unreleased_match and unreleased_match.start() < preview_match.start():
        findings.append("CHANGELOG.md: Unreleased work must come after the Published preview section")
    if not re.search(r"^#{2,4}\s+.*\bPlanned\b", text, re.M | re.I):
        findings.append("CHANGELOG.md: missing a clearly labelled Planned work section")
    if "unstable" not in lower:
        findings.append("CHANGELOG.md: development preview must be clearly marked unstable")
    if "no stable release" not in lower and "no stable spotium release" not in lower:
        findings.append("CHANGELOG.md: must state that no stable Spotium release exists")
    if tag and tag not in text:
        findings.append(f"CHANGELOG.md: must reference the actual GitHub prerelease {tag}")
    if date and date not in lower:
        findings.append(f"CHANGELOG.md: must use the actual GitHub prerelease date ({preview.get('date')})")
    if preview.get("assets", 0) == 0 and "no downloadable assets" not in lower and "no ipa asset" not in lower:
        findings.append("CHANGELOG.md: must state the preview has no downloadable IPA asset")
    check_v4_communication(text, "CHANGELOG.md", findings, facts)
    if preview_match:
        rest = text[preview_match.end():]
        next_heading = re.search(r"(?m)^#{2,3}\s+", rest)
        preview_body = rest[:next_heading.start()] if next_heading else rest
        preview_flat = flat_text(preview_body)
        if "not spotium v4" not in preview_flat:
            findings.append("CHANGELOG.md: the Published preview section must say that the earlier test preview is not Spotium v4")
        if preview.get("assets", 0) == 0 and "no downloadable assets" not in preview_flat:
            findings.append("CHANGELOG.md: the Published preview section must state it has no downloadable assets")
    if "predecessor" not in lower or "pweevee" not in lower:
        findings.append("CHANGELOG.md: stable history must be identified as predecessor PwEevee releases")
    if "legacy pweevee" not in lower:
        findings.append("CHANGELOG.md: must disclose that legacy PwEevee releases remain public (not Spotium v4)")
    if "no ipa is attached to any release" in lower:
        findings.append("CHANGELOG.md: unqualified 'no IPA attached to any release' claim contradicts public PwEevee release assets")
    # Post-published changes must be listed under Unreleased, not under the published preview.
    if unreleased_match:
        unreleased_body = text[unreleased_match.end():]
        for category in ("Added", "Changed", "Fixed", "Removed", "Security", "Known Issues", "Compatibility"):
            if not re.search(rf"^#{{2,4}}\s+(?:\*\*)?{re.escape(category)}\b", unreleased_body, re.M | re.I):
                findings.append(f"CHANGELOG.md: Unreleased section missing required category: {category}")


def main() -> int:
    findings: list[str] = []
    cache: dict[Path, set[str]] = {}

    for rel in REQUIRED:
        if not (ROOT / rel).is_file():
            findings.append(f"missing required documentation file: {rel}")
    check_licensing(findings)

    phase7_path = ROOT / "outputs" / "phase7-chroma-disposition.json"
    phase8_path = ROOT / "outputs" / "phase8-chroma-disposition.json"
    phase7 = json.loads(phase7_path.read_text(encoding="utf-8"))
    data = json.loads(phase8_path.read_text(encoding="utf-8")) if phase8_path.is_file() else phase7
    ids = {f["id"] for f in data["features"]}
    statuses = {f["phase8_status"] if "phase8_status" in f else f["phase7_status"] for f in data["features"]}
    if len(ids) != 85:
        findings.append(f"authoritative disposition has {len(ids)} IDs, expected 85")
    if "implemented_verified" in statuses:
        findings.append("authoritative disposition contains implemented_verified without device evidence")
    baseline = {f["id"]: f["phase7_status"] for f in phase7["features"]}
    if data is not phase7:
        current = {f["id"]: f.get("phase8_status") for f in data["features"]}
        if baseline != current:
            findings.append("outputs/phase8-chroma-disposition.json statuses differ from the Phase 7 baseline")

    targets = make_targets()
    # Link/fence checks cover all docs plus agents, assets and root maintained docs.
    for path in doc_files():
        rel = path.relative_to(ROOT).as_posix()
        text = path.read_text(encoding="utf-8")
        fences = sum(1 for line in text.splitlines() if FENCE_RE.match(line))
        if fences % 2:
            findings.append(f"{rel}: unbalanced Markdown code fences ({fences})")
        check_links(path, text, cache, findings)

    human_set = set(HUMAN_DOCS)
    semantic = semantic_files()
    for path in semantic:
        rel = path.relative_to(ROOT).as_posix()
        text = path.read_text(encoding="utf-8")
        historical = rel == "CHANGELOG.md"
        detailed_historical = rel in HISTORICAL_DETAILED_FILES or rel.startswith("docs/detailed/historical-development-reports/")
        agent_doc = rel in set(AGENT_DOCS) or rel == "AGENTS.md"
        if not historical and rel != "docs/detailed/verification/feature-matrix.md" and not detailed_historical:
            check_inline_paths(path, text, findings)
        if not historical and not detailed_historical:
            check_commands(path, text, targets, findings)
        if not detailed_historical:
            for m in ID_RE.finditer(text):
                if m.group(0) not in ids:
                    findings.append(f"{rel}: unknown feature ID {m.group(0)}")
            if not agent_doc:
                for pattern in BANNED_CLAIMS:
                    for m in pattern.finditer(text):
                        if not negated_context(text, m.start()):
                            findings.append(f"{rel}: unsupported verification claim: {m.group(0)!r}")
                for pattern in LICENSE_CONTRADICTIONS:
                    for m in pattern.finditer(text):
                        findings.append(f"{rel}: contradictory licensing statement: {m.group(0)!r}")
                for m in re.finditer(r"implemented_verified", text):
                    if not negated_context(text, m.start()):
                        findings.append(f"{rel}: marks or mentions implemented_verified as a live status without device evidence")
        if not detailed_historical:
            for pattern in BANNED_BRANDING:
                for m in pattern.finditer(text):
                    findings.append(f"{rel}: stale branding phrase: {m.group(0)!r}")
        if rel in human_set:
            for pattern in HUMAN_INTERNAL_TOKENS:
                for m in pattern.finditer(text):
                    findings.append(f"{rel}: internal status/phase token in human documentation: {m.group(0)!r}")
            human_flat = flat_text(text)
            if "prerelease" in human_flat or "stable release" in human_flat:
                if "spotium v4" not in human_flat:
                    findings.append(f"{rel}: release/status wording must name the upcoming release Spotium v4")
            if "v3.6.2-dev.1-preview" in human_flat or "live github prerelease" in human_flat:
                if "not spotium v4" not in human_flat:
                    findings.append(f"{rel}: must state that the earlier 3.6.2-line preview is not Spotium v4")
                if "not published" not in human_flat and "no spotium v4 prerelease" not in human_flat:
                    findings.append(f"{rel}: must state that no Spotium v4 prerelease is published yet")
            if "**Available**" in text or "No feature is marked Available" in text:
                findings.append(f"{rel}: old feature status label 'Available' must not return (use Verified in Spotify)")
            for phrase in ("no release carries an ipa", "no ipa or `.deb` is on github releases",
                           "no ipa or `.deb` is attached to github releases", "no public ipa exists",
                           "no public ipa is distributed"):
                if phrase in human_flat:
                    findings.append(f"{rel}: unqualified availability claim contradicts downloadable legacy PwEevee releases: '{phrase}'")
        if rel in ("docs/README.md", "docs/faq.md", "docs/getting-started.md", "docs/troubleshooting.md",
                    "docs/compatibility.md", "docs/features/README.md", "docs/guides/pixie-download-manager.md"):
            if "pweevee" not in flat_text(text):
                findings.append(f"{rel}: availability wording must disclose that legacy PwEevee releases remain public and are not Spotium v4")
        if rel == "docs/features/README.md":
            for label in HUMAN_STATUS_LABELS:
                if label not in text:
                    findings.append(f"{rel}: missing plain status label: {label}")

    facts = load_status_facts(findings)
    current_state_docs = (
        "README.md", "docs/README.md", "docs/faq.md", "docs/troubleshooting.md",
        "docs/getting-started.md", "docs/compatibility.md", "docs/features/README.md",
        "docs/guides/pixie-download-manager.md", "CONTRIBUTING.md", "SECURITY.md",
        "docs/detailed/development/setup.md", "docs/detailed/development/building.md",
        "docs/detailed/development/versioning.md", "docs/detailed/development/release-process.md",
    )
    for rel in current_state_docs:
        path = ROOT / rel
        if path.is_file() and re.search(r"issues\s+(?:is|are)\s+disabled", flat_text(path.read_text(encoding="utf-8"))):
            findings.append(f"{rel}: stale claim that GitHub Issues is disabled (Issues is enabled with structured forms)")
    for rel in ("CHANGELOG.md", "docs/release-notes.md", "docs/detailed/development/setup.md",
                "docs/detailed/development/release-process.md", "docs/detailed/development/repository-structure.md"):
        path = ROOT / rel
        if path.is_file():
            body_flat = flat_text(path.read_text(encoding="utf-8"))
            for stale in ("version.txt remains the inherited", "still holds the inherited `3.6.2`",
                          "remains the inherited `3.6.2`", "version/package metadata migration is pending",
                          "version migration is pending", "metadata migration to the v4 scheme is not done"):
                if stale in body_flat:
                    findings.append(f"{rel}: stale version-migration claim: '{stale}'")
    readme_path = ROOT / "README.md"
    if readme_path.is_file():
        check_readme(readme_path.read_text(encoding="utf-8"), findings, facts)
    changelog_path = ROOT / "CHANGELOG.md"
    if changelog_path.is_file():
        check_changelog(changelog_path.read_text(encoding="utf-8"), findings, facts)
    release_notes_path = ROOT / "docs" / "release-notes.md"
    if release_notes_path.is_file():
        check_release_notes(release_notes_path.read_text(encoding="utf-8"), findings, facts)
    versioning_path = ROOT / "docs" / "detailed" / "development" / "versioning.md"
    if versioning_path.is_file():
        versioning_flat = flat_text(versioning_path.read_text(encoding="utf-8"))
        for needle in ("v4.0.0-dev.1-preview", "4.0.0-dev.1", "no spotium v4 prerelease has been published yet", "migration", "version.txt"):
            if needle not in versioning_flat:
                findings.append(f"docs/detailed/development/versioning.md: missing required versioning content: '{needle}'")
    version_file = ROOT / "version.txt"
    baseline = facts.get("legacy_version_baseline", "")
    if version_file.is_file() and baseline:
        recorded = version_file.read_text(encoding="utf-8").strip()
        if recorded != baseline:
            findings.append(f"version.txt ({recorded}) differs from status-facts legacy_version_baseline ({baseline}); update the versioning audit and facts when migrating")
    for rel in ("docs/README.md", "docs/getting-started.md", "docs/faq.md", "docs/compatibility.md", "docs/troubleshooting.md"):
        path = ROOT / rel
        if path.is_file():
            body = flat_text(path.read_text(encoding="utf-8"))
            if "spotium v4" not in body:
                findings.append(f"{rel}: must name the upcoming release Spotium v4")
    transition_path = ROOT / "docs" / "detailed" / "development" / "repository-transition.md"
    if transition_path.is_file():
        transition = transition_path.read_text(encoding="utf-8")
        transition_flat = flat_text(transition)
        required_sections = (
            r"(?m)^## 1\. Repository ownership and canonical identity\s*$",
            r"(?m)^## 2\. Existing repository histories\s*$",
            r"(?m)^## 3\. Intended branch mapping\s*$",
            r"(?m)^## 4\. History-preservation requirements\s*$",
            r"(?m)^## 5\. Remote and upstream configuration\s*$",
            r"(?m)^## 6\. Tag and release preservation\s*$",
            r"(?m)^## 7\. GitHub settings and integration considerations\s*$",
            r"(?m)^## 8\. Update endpoint and repository-reference migration\s*$",
            r"(?m)^## 9\. CI and automation migration\s*$",
            r"(?m)^## 10\. Validation and rollback requirements\s*$",
        )
        for index, pattern in enumerate(required_sections, 1):
            if not re.search(pattern, transition):
                findings.append(f"docs/detailed/development/repository-transition.md: missing required numbered section {index}")
        if not re.search(r"(?m)^### Conditions that must be satisfied before execution\s*$", transition):
            findings.append("docs/detailed/development/repository-transition.md: missing explicit preconditions heading")
        if not re.search(r"(?m)^### Migration checklist", transition):
            findings.append("docs/detailed/development/repository-transition.md: missing migration checklist heading")
        for needle in ("planned only", "not started", "no repository was renamed", "codeboy2012/pweevee",
                       "codeboy2012/spotium", "refs/heads/testing", "cla-signatures",
                       "never overwrite canonical", "force-push", "tag and release preservation",
                       "github settings and integration", "update endpoint", "ci and automation",
                       "rollback", "migration checklist", "conditions that must be satisfied before execution",
                       "21 github releases", "44 assets", "30 ipa", "12 `.deb`", "private vulnerability reporting"):
            if needle not in transition_flat:
                findings.append(f"docs/detailed/development/repository-transition.md: missing required transition content: '{needle}'")
    for rel, needle in (("docs/README.md", "detailed/development/repository-transition.md"),
                        ("docs/detailed/README.md", "development/repository-transition.md"),
                        ("docs/detailed/development/versioning.md", "repository-transition.md"),
                        ("docs/detailed/development/release-process.md", "repository-transition.md")):
        path = ROOT / rel
        if path.is_file() and needle not in path.read_text(encoding="utf-8"):
            findings.append(f"{rel}: missing link to the planned repository transition document")

    # Feature matrix must contain all 85 IDs, be current, and only use authoritative statuses.
    matrix = ROOT / "docs" / "detailed" / "verification" / "feature-matrix.md"
    if matrix.is_file():
        matrix_text = matrix.read_text(encoding="utf-8")
        found = set(ID_RE.findall(matrix_text))
        missing = sorted(ids - found)
        extra = sorted(found - ids)
        if missing:
            findings.append(f"feature-matrix.md: missing feature IDs: {', '.join(missing)}")
        if extra:
            findings.append(f"feature-matrix.md: unknown feature IDs: {', '.join(extra)}")
        listed_statuses = set(re.findall(r"`([a-z_]+_in_[a-z_]+|[a-z_]+)`", matrix_text))
        allowed = statuses | {"implemented_verified"}
        suspicious = sorted(s for s in listed_statuses if ("blocked_" in s or "implemented_" in s or s in ("unknown", "missing_reconstructable", "incompatible_with_current_target")) and s not in allowed)
        if suspicious:
            findings.append(f"feature-matrix.md: unknown status tokens: {', '.join(suspicious)}")
        try:
            proc = subprocess.run(
                [sys.executable, str(ROOT / "scripts" / "generate-feature-matrix.py"), "--check"],
                cwd=ROOT, capture_output=True, text=True, timeout=30,
            )
            if proc.returncode != 0:
                findings.append("feature-matrix.md is not current: " + (proc.stderr.strip() or proc.stdout.strip()))
        except OSError as exc:
            findings.append(f"could not run feature-matrix generator check: {exc}")

    if not (ROOT / "outputs" / "chroma-ods-evidence-index.json").exists():
        status = ROOT / "outputs" / "chroma-ods-intake-status.md"
        if not status.is_file():
            findings.append("Chroma ODS intake status missing while evidence index is absent")

    if findings:
        print(f"documentation validation FAILED: {len(findings)} finding(s)")
        for item in findings:
            print(f"  - {item}")
        return 1
    files = doc_files()
    print(f"documentation validation OK: {len(files)} Markdown files checked, {len(REQUIRED)} required files, "
          f"{len(ids)} feature IDs, no broken links, stale layout, or unsupported claims")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
