#!/usr/bin/env python3
"""Validate the Spotium documentation set against the source tree.

Checks:
  * required documentation files exist;
  * Markdown code fences are balanced;
  * relative links (and Markdown heading anchors) resolve;
  * inline-code repository paths exist (in the maintained documentation set);
  * Make targets and script commands referenced in the maintained set exist;
  * required README sections are present;
  * stale branding and unsupported "works on device"/"fully supported" claims are absent;
  * every CH-* feature ID exists in the authoritative disposition (outputs/phase8-chroma-disposition.json,
    falling back to outputs/phase7-chroma-disposition.json), and its statuses match the Phase 7 baseline;
  * docs/research/feature-matrix.md contains all 85 IDs and is current;
  * no documentation marks a feature `implemented_verified`.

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
    "README.md",
    "NOTICE.md",
    "CONTRIBUTING.md",
    "SECURITY.md",
    "CHANGELOG.md",
    "CODE_OF_CONDUCT.md",
    "docs/README.md",
    "docs/tweaks.md",
    "docs/architecture/overview.md",
    "docs/architecture/initialization.md",
    "docs/architecture/hooking-and-runtime-resolution.md",
    "docs/architecture/settings-and-preferences.md",
    "docs/architecture/player-and-playback.md",
    "docs/architecture/audio-effects.md",
    "docs/architecture/lyrics.md",
    "docs/architecture/pixie.md",
    "docs/architecture/networking.md",
    "docs/architecture/spotify-compatibility.md",
    "docs/architecture/packaging-and-installation.md",
    "docs/development/setup.md",
    "docs/development/building.md",
    "docs/development/testing.md",
    "docs/development/debugging.md",
    "docs/development/adding-a-feature.md",
    "docs/development/repository-structure.md",
    "docs/development/release-process.md",
    "docs/user/getting-started.md",
    "docs/user/settings-reference.md",
    "docs/user/player-looks.md",
    "docs/user/audio-effects.md",
    "docs/user/lyrics.md",
    "docs/user/pixie-download-manager.md",
    "docs/user/known-issues.md",
    "docs/research/feature-matrix.md",
    "docs/research/chroma-parity.md",
    "docs/research/spotify-9.2.4-compatibility.md",
    "docs/research/vitrine-integration.md",
    "docs/research/third-party-components.md",
    "docs/research/verification-status.md",
    "outputs/phase8-repository-audit.md",
    "outputs/phase8-completion-report.md",
]

MAINTAINED_DIRS = [
    "docs/architecture",
    "docs/development",
    "docs/user",
]
RESEARCH_MAINTAINED = [
    "docs/research/feature-matrix.md",
    "docs/research/chroma-parity.md",
    "docs/research/spotify-9.2.4-compatibility.md",
    "docs/research/vitrine-integration.md",
    "docs/research/third-party-components.md",
    "docs/research/verification-status.md",
    "docs/research/phase8-progress-log.md",
]
ROOT_MAINTAINED = [
    "README.md",
    "NOTICE.md",
    "CONTRIBUTING.md",
    "SECURITY.md",
    "CHANGELOG.md",
    "CODE_OF_CONDUCT.md",
    "docs/README.md",
    "docs/tweaks.md",
    "COMMERCIAL-USE.md",
]

README_SECTIONS = [
    "what spotium is",
    "project status",
    "supported spotify version",
    "features",
    "pixie download manager",
    "screenshots",
    "installation",
    "build from source",
    "testing",
    "architecture",
    "known limitations",
    "third-party",
    "contributing",
    "documentation index",
    "links",
]

PATH_PREFIXES = (
    "scripts/", "tweak/", "docs/", "extension/", "harness/", "vendor/", "outputs/",
    "plist/", "assets/", ".github/", "icons/", "out/",
)
PATH_RE = re.compile(r"`([^`\n]+)`")
LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
FENCE_RE = re.compile(r"^\s*(```|~~~)")
HEADING_RE = re.compile(r"^(#{1,6})\s+(.*?)\s*#*\s*$")
ID_RE = re.compile(r"\bCH-[A-Z]{2}-\d{2}\b")
BANNED_CLAIMS = [
    re.compile(r"\bfully supported\b", re.I),
    re.compile(r"\bworks on (?:a )?device\b", re.I),
    re.compile(r"\btested on (?:a |an |the )?(?:real )?(?:iPhone|device)\b", re.I),
    re.compile(r"\bdevice-verified\b", re.I),
]
BANNED_BRANDING = [
    re.compile(r"Powered by PwEevee", re.I),
    re.compile(r"PwEevee UI", re.I),
    re.compile(r"Chroma parity (?:is )?(?:achieved|complete)", re.I),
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


def maintained_files() -> list[Path]:
    files: list[Path] = []
    for rel in ROOT_MAINTAINED + RESEARCH_MAINTAINED:
        p = ROOT / rel
        if p.exists():
            files.append(p)
    for d in MAINTAINED_DIRS:
        folder = ROOT / d
        if folder.is_dir():
            files.extend(sorted(folder.glob("*.md")))
    return files


def check_links(path: Path, text: str, cache: dict[Path, set[str]], findings: list[str]) -> None:
    in_fence = False
    for lineno, line in enumerate(text.splitlines(), 1):
        if FENCE_RE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        for raw in LINK_RE.findall(line):
            target = raw.strip().split()[0].strip("<>")
            if not target or target.startswith(("#", "http://", "https://", "mailto:")):
                if target.startswith("#") and target != "#":
                    anchor = target[1:]
                    if anchor not in headings(text):
                        findings.append(f"{path.relative_to(ROOT)}:{lineno}: missing anchor {target}")
                continue
            if target.startswith("//"):
                continue
            file_part, _, anchor = target.partition("#")
            resolved = (path.parent / file_part).resolve()
            try:
                rel = resolved.relative_to(ROOT)
            except ValueError:
                findings.append(f"{path.relative_to(ROOT)}:{lineno}: link leaves repository: {target}")
                continue
            if not resolved.exists():
                findings.append(f"{path.relative_to(ROOT)}:{lineno}: broken relative link: {target}")
                continue
            if anchor and resolved.is_file() and resolved.suffix == ".md":
                if resolved not in cache:
                    cache[resolved] = headings(resolved.read_text(encoding="utf-8", errors="ignore"))
                if anchor not in cache[resolved]:
                    findings.append(f"{path.relative_to(ROOT)}:{lineno}: missing anchor {target}")


def make_targets() -> set[str]:
    text = (ROOT / "Makefile").read_text(encoding="utf-8")
    return set(re.findall(r"^([A-Za-z0-9_.-]+):", text, re.M))


def check_inline_paths(path: Path, text: str, findings: list[str]) -> None:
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
            token = token.rstrip(".,;:)")
            candidate = token.split("#", 1)[0]
            if candidate.endswith("/"):
                ok = (ROOT / candidate).is_dir()
            else:
                ok = (ROOT / candidate).exists()
            if not ok:
                findings.append(f"{path.relative_to(ROOT)}:{lineno}: referenced path does not exist: {candidate}")


def check_commands(path: Path, text: str, targets: set[str], findings: list[str]) -> None:
    for lineno, line in enumerate(text.splitlines(), 1):
        # Only treat make invocations that look like commands: wrapped in backticks, or at the
        # start of a line (optionally after "$ " or indentation). This avoids English "make ...".
        candidates = re.findall(r"`[^`]*\bmake\s+([A-Za-z][A-Za-z0-9_-]*)[^`]*`", line)
        m = re.match(r"\s*(?:\$\s*)?make\s+([A-Za-z][A-Za-z0-9_-]*)", line)
        if m:
            candidates.append(m.group(1))
        for target in candidates:
            if target not in targets:
                findings.append(f"{path.relative_to(ROOT)}:{lineno}: unknown make target: {target}")
        for m in re.finditer(r"(?<![\w/])(?:sh|bash|python3)\s+((?:scripts|harness|tweak)/[\w./-]+)", line):
            rel = m.group(1).rstrip(".,;:)]")
            if not (ROOT / rel).exists():
                findings.append(f"{path.relative_to(ROOT)}:{lineno}: command references missing file: {rel}")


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
    for path in maintained_files():
        rel = path.relative_to(ROOT)
        text = path.read_text(encoding="utf-8")
        # Balanced code fences.
        fences = sum(1 for line in text.splitlines() if FENCE_RE.match(line))
        if fences % 2:
            findings.append(f"{rel}: unbalanced Markdown code fences ({fences})")
        check_links(path, text, cache, findings)
        # CHANGELOG.md records historical releases and removed paths/commands; only structural
        # checks (fences above, links, IDs, branding) apply there. Current docs get the full set.
        historical = rel.as_posix() == "CHANGELOG.md"
        if not historical and rel.as_posix() != "docs/research/feature-matrix.md":
            check_inline_paths(path, text, findings)
        if not historical:
            check_commands(path, text, targets, findings)
        for m in ID_RE.finditer(text):
            if m.group(0) not in ids:
                findings.append(f"{rel}: unknown feature ID {m.group(0)}")
        if not historical:
            for pattern in BANNED_CLAIMS:
                for m in pattern.finditer(text):
                    findings.append(f"{rel}: unsupported verification claim: {m.group(0)!r}")
        for pattern in BANNED_BRANDING:
            for m in pattern.finditer(text):
                findings.append(f"{rel}: stale branding phrase: {m.group(0)!r}")
        if not historical:
            for pattern in LICENSE_CONTRADICTIONS:
                for m in pattern.finditer(text):
                    findings.append(f"{rel}: contradictory licensing statement: {m.group(0)!r}")
        if not historical and "implemented_verified" in text:
            findings.append(f"{rel}: mentions implemented_verified; no feature has device verification")
        if rel.name == "README.md" and rel.parent == ROOT:
            lower = text.lower()
            for section in README_SECTIONS:
                if section not in lower:
                    findings.append(f"README.md: missing required section/topic: {section}")

    # Feature matrix must contain all 85 IDs, be current, and only use authoritative statuses.
    matrix = ROOT / "docs" / "research" / "feature-matrix.md"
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
    files = maintained_files()
    print(f"documentation validation OK: {len(files)} maintained Markdown files, {len(REQUIRED)} required files, "
          f"{len(ids)} feature IDs, no broken links or unsupported claims")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
