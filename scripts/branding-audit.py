#!/usr/bin/env python3
"""Audit the Spotium workspace for legacy, retired or foreign product branding.

The audit scans current text files and path names across the whole workspace,
including hidden files, generated text outputs and harnesses. It excludes Git
internals, dependency/build caches, binary blobs, sensitive signing config and
its own script/report/inventory artifacts.

Every match is classified by explicit rules below. Allowed matches are reported
with a category, action and reason; a match with no rule is unexpected and makes
the script exit with status 1. Policy bypass cases are self-tested on every run.
Run it before a release:

    python3 scripts/branding-audit.py
    python3 scripts/branding-audit.py --inventory outputs/branding-audit-inventory.tsv
"""
from __future__ import annotations

import argparse
import csv
import os
import re
import sys
from collections import Counter, defaultdict
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SELF = Path(__file__).resolve()

# Canonical identities and variants. Order matters: longer compounds starting at
# the same offset win over shorter names.
IDENTITIES = [
    ("EeveeSpotifyReincarnated", re.compile(r"eeveespotifyreincarnated", re.I)),
    ("EeveeSpotify", re.compile(r"eevee\s*spotify(?:anime)?|eeveecustom|\beevify\b", re.I)),
    ("PwEevee", re.compile(r"pw(?:eevee|e{3,})", re.I)),
    ("Spoti.pw", re.compile(r"spoti\.pw|\bspotipw\b", re.I)),
    ("spot.pw", re.compile(r"\bspot\.pw\b", re.I)),
    ("Chroma", re.compile(r"\bchroma(?!tic)(?:\.pw)?", re.I)),
    ("Taurus", re.compile(r"\btaurus\b", re.I)),
    ("Tarnes", re.compile(r"\btarnes\b", re.I)),
    ("SpotifyGlass", re.compile(r"spotifyglass", re.I)),
    ("Freebuff", re.compile(r"\bfreebuff\b", re.I)),
]
IDENTITY_NAMES = [name for name, _ in IDENTITIES]

EXCLUDED_DIRS = {".git", ".theos", "build", "node_modules", "target"}
EXCLUDED_FILES = {".signing.env", ".DS_Store"}
AUDIT_ARTIFACTS = re.compile(r"^outputs/branding-audit(?:-inventory\.tsv|\.md)?$")
INVENTORY_HEADER = "kind\tidentity\tcategory\taction\tpath\tline\tcolumn\tmatch\tcontext\treason"
BINARY_SUFFIXES = {
    ".png", ".jpg", ".jpeg", ".webp", ".gif", ".ico", ".icns", ".car", ".a", ".o",
    ".dylib", ".deb", ".ipa", ".zip", ".bin", ".dat", ".mp3", ".wav", ".m4a", ".flac",
    ".mp4", ".mov", ".pdf", ".ttf", ".otf", ".woff", ".woff2", ".pyc", ".so",
}
HISTORICAL_DOCS = re.compile(
    r"^(CHANGELOG\.md|docs/detailed/verification/known-issues-technical\.md|"
    r"docs/detailed/historical-development-reports/.*)$"
)


@dataclass(frozen=True)
class FilenameRule:
    pattern: re.Pattern
    identity: str
    category: str
    action: str
    reason: str


FILENAME_RULES = [
    FilenameRule(re.compile(r"^\.freebuff/?$"), "Freebuff", "external_dependency", "retain",
                 "Freebuff Desktop workspace marker folder; hidden tooling, not product branding."),
    FilenameRule(re.compile(r"^(?:docs/detailed/historical-development-reports/)?CHROMA-PLUS-FEATURE-AUDIT\.md$"), "Chroma", "historical_reference", "retain",
                 "Historical audit document filename."),
    FilenameRule(re.compile(r"^docs/detailed/historical-development-reports/legacy-pweevee-changelog\.md$"), "PwEevee", "historical_reference", "retain",
                 "Historical predecessor changelog filename."),
    FilenameRule(re.compile(r"^icons/.*[Cc]hroma.*\.png$"), "Chroma", "obsolete_branding", "retain_excluded_from_catalog",
                 "Original Chroma artwork kept unchanged; scripts/app-icons.py excludes it from the catalog."),
    FilenameRule(re.compile(r"^icons/(EeveeCustom|EeveeSpotifyAnime|Eevify)\.png$"), "EeveeSpotify", "obsolete_branding", "retain_neutral_title",
                 "Original EeveeSpotify-era artwork kept for existing selections; picker title is neutral."),
    FilenameRule(re.compile(r"^out/chroma-.*\.ipa$"), "Chroma", "obsolete_branding", "retain_old_artifact",
                 "Old generated build artifact from an earlier version; retained untouched, do not distribute."),
    FilenameRule(re.compile(r"^out/spoti\.pw-.*\.zip$"), "Spoti.pw", "obsolete_branding", "retain_old_artifact",
                 "Old generated kit archive from an earlier version; retained untouched, do not distribute."),
    FilenameRule(re.compile(r"^outputs/chroma-.*"), "Chroma", "historical_reference", "retain",
                 "Chroma foundation audit/reconstruction report or manifest; not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/chroma-.*"), "PwEevee", "historical_reference", "retain",
                 "Chroma/PwEevee compatibility audit report filename; not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/ipa-forensics(?:/.*)?$"), "Chroma", "historical_reference", "retain",
                 "Extracted Desktop IPA forensic evidence and manifests kept read-only for analysis; not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/ipa-forensics(?:/.*)?$"), "PwEevee", "historical_reference", "retain",
                 "Extracted Desktop IPA forensic evidence and manifests kept read-only for analysis; not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/ipa-forensics(?:/.*)?$"), "SpotifyGlass", "historical_reference", "retain",
                 "Extracted Desktop IPA forensic evidence and manifests kept read-only for analysis; not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/ipa-forensics(?:/.*)?$"), "Spoti.pw", "historical_reference", "retain",
                 "Extracted Desktop IPA forensic evidence and manifests kept read-only for analysis; not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/ipa-forensics(?:/.*)?$"), "Taurus", "historical_reference", "retain",
                 "Extracted Desktop IPA forensic evidence and manifests kept read-only for analysis; not shipped in the product."),
    FilenameRule(re.compile(r"^docs/detailed/research-and-evidence/chroma(?:/.*)?$"), "Chroma", "historical_reference", "retain",
                 "Chroma 1.3.0 research documentation and pending screenshot folder; not shipped in the product."),
    FilenameRule(re.compile(r"^docs/detailed/research-and-evidence/chroma-parity\.md$"), "Chroma", "historical_reference", "retain",
                 "Maintained Chroma parity summary documentation; not shipped in the product."),
    FilenameRule(re.compile(r"^scripts/chroma-inventory\.py$"), "Chroma", "historical_reference", "retain",
                 "Chroma kit/component inventory tool; not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/phase5-chroma-disposition\.json$"), "Chroma", "historical_reference", "retain",
                 "Phase 5 disposition data for the 85 Chroma feature IDs; audit record, not shipped in the product."),
    FilenameRule(re.compile(r"^scripts/phase5-chroma-disposition\.py$"), "Chroma", "historical_reference", "retain",
                 "Phase 5 generator for the 85-ID Chroma disposition and unified matrix; audit tooling, not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/phase6-chroma-disposition\.json$"), "Chroma", "historical_reference", "retain",
                 "Phase 6 updated disposition data for the 85 Chroma feature IDs; audit record, not shipped in the product."),
    FilenameRule(re.compile(r"^scripts/phase6-chroma-disposition\.py$"), "Chroma", "historical_reference", "retain",
                 "Phase 6 generator for the updated 85-ID Chroma disposition; audit tooling, not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/phase7-chroma-disposition\.json$"), "Chroma", "historical_reference", "retain",
                 "Phase 7 updated disposition data for the 85 Chroma feature IDs; audit record, not shipped in the product."),
    FilenameRule(re.compile(r"^scripts/phase7-chroma-disposition\.py$"), "Chroma", "historical_reference", "retain",
                 "Phase 7 generator for the updated 85-ID Chroma disposition, matrix and origin analysis; audit tooling, not shipped in the product."),
    FilenameRule(re.compile(r"^scripts/chroma-ods-intake\.py$"), "Chroma", "historical_reference", "retain",
                 "Chroma ODS screenshot intake workflow script; audit tooling, not shipped in the product."),
    FilenameRule(re.compile(r"^scripts/chroma-evidence-intake\.py$"), "Chroma", "historical_reference", "retain",
                 "Phase 8 Chroma visual evidence intake script; audit tooling, not shipped in the product."),
    FilenameRule(re.compile(r"^scripts/validate-chroma-evidence\.py$"), "Chroma", "historical_reference", "retain",
                 "Phase 8 Chroma evidence validator; audit tooling, not shipped in the product."),
    FilenameRule(re.compile(r"^scripts/chroma-video-frames\.swift$"), "Chroma", "historical_reference", "retain",
                 "Phase 8 read-only Chroma video frame extractor; audit tooling, not shipped in the product."),
    FilenameRule(re.compile(r"^scripts/phase8-chroma-reports\.py$"), "Chroma", "historical_reference", "retain",
                 "Phase 8 visual/functional comparison report generator; audit tooling, not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/phase8-chroma-disposition\.json$"), "Chroma", "historical_reference", "retain",
                 "Phase 8 updated disposition data for the 85 Chroma feature IDs; audit record, not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/phase8-chroma-.*\.md$"), "Chroma", "historical_reference", "retain",
                 "Phase 8 visual or functional Chroma-to-Spotium comparison report; audit record, not shipped in the product."),
    FilenameRule(re.compile(r"^outputs/phase14-chroma-visual-comparison\.md$"), "Chroma", "historical_reference", "retain",
                 "Requested Phase 14 Chroma visual comparison report; audit record, not shipped in the product."),
    FilenameRule(re.compile(r"^tweak/spotifyglass\.plist$"), "SpotifyGlass", "internal_identifier", "retain",
                 "Theos filter plist filename; internal tweak name kept for compatibility."),
    FilenameRule(re.compile(r"^out/(SpotifyGlassAppGroups\.dylib|extension/.*SpotifyGlass.*)$"), "SpotifyGlass",
                 "internal_identifier", "retain", "Generated build/extension artifact using the internal compatibility name."),
]


@dataclass
class Finding:
    kind: str          # text | filename
    identity: str
    category: str
    action: str
    path: str
    line: int
    column: int
    match: str
    context: str
    reason: str


def verdict(category: str, reason: str, action: str = "retain") -> tuple[str, str, str]:
    return category, action, reason


def literal_at(line: str, pos: int) -> str | None:
    """Return the double-quoted literal containing pos, or None when outside one."""
    start = None
    i = 0
    while i < len(line):
        if line[i] == '"':
            backslashes = 0
            j = i - 1
            while j >= 0 and line[j] == "\\":
                backslashes += 1
                j -= 1
            if backslashes % 2 == 1:
                i += 1
                continue
            if start is None:
                if i > pos:
                    return None
                start = i
            else:
                if pos < i:
                    return line[start + 1:i]
                start = None
        i += 1
    return None


def is_comment(line: str) -> bool:
    s = line.lstrip()
    return s.startswith("//") or s.startswith("/*") or s.startswith("*") or s.startswith("#")


def is_http_repo_ref(line: str, start: int, matched: str) -> bool:
    """True when this PwEevee occurrence is the tail of an http(s) current-repo URL."""
    if matched.lower() != "pweevee":
        return False
    return bool(re.search(r"https?://[^\s\"'<>()]*codeboy2012/$", line[:start], re.I))


def allowed_spotifyglass_literal(lit: str) -> bool:
    if re.fullmatch(r"spotifyglass(?:[.-][A-Za-z0-9_.%@-]*)?", lit):
        return True
    if re.fullmatch(r"com\.spotifyglass(?:\.[A-Za-z0-9_.-]+)+", lit):
        return True
    if lit == "spotify:internal:spotifyglass":
        return True
    return bool(re.fullmatch(r"\[spotifyglass\](?:\s.*)?", lit))


def allowed_spoti_literal(lit: str) -> bool:
    return bool(re.fullmatch(r"spoti\.pw(?:/.*)?", lit) or re.fullmatch(r"spotipw\.(?:usage|install|asked)", lit))


def classify_text(identity: str, rel: str, line: str, matched: str, start: int,
                  literal: str | None, plist_key: str | None) -> tuple[str, str, str] | None:
    """Return (category, action, reason) for an allowed match, or None to flag it."""

    # Extracted third-party IPA payloads are read-only forensic evidence, not product UI.
    if rel.startswith("outputs/ipa-forensics/"):
        return verdict("historical_reference", "Extracted Desktop IPA forensic evidence kept read-only for analysis; not shipped in the product.")

    # Phase 15 Workshop research archive: documentation and evidence only, never shipped in the product.
    if rel.startswith("workshop/"):
        return verdict("historical_reference", "Phase 15 Workshop research archive and inferred schema documentation; not shipped in the product.")

    # Display metadata must never expose a legacy product name.
    if plist_key == "CFBundleDisplayName":
        return None
    if plist_key == "CFBundleName":
        if identity == "SpotifyGlass" and re.fullmatch(
                r"\s*<string>SpotifyGlass(?:LiveActivity|Links|AppGroups)</string>\s*", line):
            return verdict("internal_identifier", "Internal extension executable/bundle name; not the displayed product name.")
        return None
    if rel.startswith(("extension/", "out/extension/")) and rel.endswith(".json"):
        if re.search(r'"(?:name|short_name|title|display_name|description)"\s*:', line):
            return None

    if rel == "NOTICE.md" and identity in ("PwEevee", "Spoti.pw", "Chroma", "EeveeSpotify", "Vitrine", "Taurus", "SpotifyGlass"):
        return verdict("attribution_licensing", "Root licensing notice recording PwEevee authorized-successor permission, provenance categories and third-party attribution; not shipped in the product.")

    # Sanitized recovery records: environment, provenance, manifests and handoff report only.
    if rel.startswith("recovery/"):
        return verdict("historical_reference", "Sanitized recovery provenance, environment, manifest or handoff record naming upstream projects, licence findings and gate identifiers; not shipped in the product.")

    # Historical planning, changelog and implementation records.
    if HISTORICAL_DOCS.match(rel):
        return verdict("historical_reference", "Historical planning, changelog or implementation record; not shipped in the product.")
    if rel.startswith("outputs/"):
        return verdict("historical_reference", "Generated build or audit record kept for history; not shipped in the product.")
    # Phase 2 research directory mandated by the user; documentation only, never shipped.
    if rel.startswith("docs/detailed/research-and-evidence/chroma/"):
        return verdict("historical_reference", "Chroma 1.3.0 research documentation and pending screenshot folder; not shipped in the product.")
    # Phase 5 research directories mandated by the user; documentation only, never shipped.
    if rel.startswith("docs/detailed/research-and-evidence/pixie/") or rel.startswith("docs/detailed/research-and-evidence/vitrine/"):
        return verdict("historical_reference", "Phase 5 Vitrine and Pixie research documentation/evidence; not shipped in the product.")
    if rel == "docs/detailed/research-and-evidence/phase5-progress-log.md":
        return verdict("historical_reference", "Phase 5 audit and implementation progress log; not shipped in the product.")
    if rel == "docs/detailed/research-and-evidence/phase6-progress-log.md":
        return verdict("historical_reference", "Phase 6 implementation progress log; not shipped in the product.")
    if rel == "docs/detailed/research-and-evidence/phase7-progress-log.md":
        return verdict("historical_reference", "Phase 7 implementation progress log; not shipped in the product.")
    # Maintained documentation (human docs, detailed architecture/development/compatibility/
    # verification/licensing/provenance, media provenance) and agent documentation. These pages
    # record provenance, compatibility, internal identifiers and verification status honestly;
    # they are documentation only and are never shipped in the product.
    if rel.startswith(("docs/", "agents/", "assets/")) or rel == "AGENTS.md":
        if identity == "SpotifyGlass":
            return verdict("internal_identifier", "Documentation of internal preference keys, log tags or identifiers; not shipped in the product.")
        if identity in ("Chroma", "PwEevee", "Spoti.pw", "EeveeSpotify", "EeveeSpotifyReincarnated", "Taurus"):
            return verdict("historical_reference", "Human, architecture, compatibility, provenance, verification or agent documentation naming historical projects; not shipped in the product.")
        return None
    if rel == "docs/README.md":
        return verdict("historical_reference", "Documentation index; lists research and architecture pages, not shipped in the product.")
    if rel == "README.md" and identity == "SpotifyGlass":
        return verdict("internal_identifier", "Top-level README documents the internal preference key prefix and tweak identifier.")
    # Vendored Pixie 1.5 engine source (GPL-3.0) keeps upstream attribution and compatibility names.
    if rel.startswith("vendor/vitrine-pixie/"):
        if identity == "SpotifyGlass":
            return verdict("internal_identifier", "Vendored Pixie upstream tooling names the internal tweak dylib spotifyglass, which Spotium retains.")
        return verdict("attribution_licensing", "Vendored GPL-3.0 Pixie/Vitrine upstream source attribution and compatibility reference; not Spotium branding.")

    # The current repository URL must stay until the planned repository transition.
    if identity == "PwEevee":
        if is_http_repo_ref(line, start, matched):
            return verdict("compatibility", "Current GitHub repository URL, API endpoint or raw asset URL; keep until the planned v4 transition.")
        if rel.startswith(".github/"):
            return verdict("compatibility", "Current GitHub repository guard or fallback slug; keep until the planned v4 transition.")

    # Hidden tooling and third-party reference material.
    if rel == ".freebuff/.gitignore" and identity == "Freebuff":
        return verdict("external_dependency", "Freebuff Desktop workspace marker; not product branding.")

    # Top-level documentation, licences and credits.
    if rel == "README.md" and identity in ("Chroma", "Spoti.pw"):
        return verdict("attribution_licensing", "Upstream Chroma credit and licence note in README; accurate attribution must stay.")
    if rel == "README.md" and identity in ("PwEevee", "EeveeSpotify", "EeveeSpotifyReincarnated"):
        return verdict("attribution_licensing", "Top-level README documents legacy repository/workflow URLs, the injected-tweak environment warning and third-party attribution; not product branding.")
    if rel in ("CONTRIBUTING.md", "SECURITY.md") and identity in ("Chroma", "PwEevee", "Spoti.pw", "EeveeSpotify", "EeveeSpotifyReincarnated"):
        return verdict("historical_reference", "Contribution or security documentation names upstream projects, blocked Chroma features and workflow URLs; not shipped in the product.")
    if rel in ("CONTRIBUTING.md", "SECURITY.md") and identity == "SpotifyGlass":
        return verdict("internal_identifier", "Contribution/security documentation names the internal preference key prefix and log tag; compatibility-sensitive.")
    if rel == "LICENSE" and identity == "Spoti.pw":
        return verdict("attribution_licensing", "Required Notice copyright URL for upstream author; do not change licence terms.")
    if rel == "COMMERCIAL-USE.md":
        return verdict("attribution_licensing", "Licensing status and third-party attribution table; historical component names are required for provenance.")

    # Product source code: inspect the individual literal, not the whole line.
    if rel.startswith("tweak/Sources/"):
        if rel.startswith("tweak/Sources/Shared/Shader/") and identity == "Chroma" and literal is None and is_comment(line):
            return verdict("compatibility", "Clean-room shader comments state that Chroma's private WGSL packages and endpoints are not used; no Chroma code or assets are present.")
        if identity == "SpotifyGlass":
            if literal is not None:
                if allowed_spotifyglass_literal(literal):
                    return verdict("internal_identifier", "Internal preference key, identifier, filename or log/notification namespace; compatibility-sensitive.")
                return None
            if matched != matched.lower() and literal is None:
                # Capitalised product-style names are allowed only as code identifiers/comments, not in UI literals.
                return verdict("internal_identifier", "Internal SG/SpotifyGlass class, file or comment reference; compatibility-sensitive.")
            return verdict("internal_identifier", "Internal SG/SpotifyGlass class, file, key or log identifier; compatibility-sensitive.")
        if identity == "Spoti.pw":
            if literal is not None:
                if allowed_spoti_literal(literal):
                    return verdict("compatibility", "Persisted legacy folder path or preference key; retained so existing imports and settings survive.")
                return None
            if is_comment(line):
                return verdict("compatibility", "Persisted legacy folder path or preference key documented in a comment; retained so existing imports and settings survive.")
            return None
        if identity == "PwEevee":
            if literal is not None:
                return None
            if is_comment(line):
                return verdict("attribution_licensing", "Source provenance comment acknowledging reused or adapted PwEevee code; preserve attribution.")
            return None
        if rel == "tweak/Sources/App/Onboarding/EnvironmentWarning.m" and identity == "EeveeSpotify":
            return verdict("compatibility", "Environment warning detects an injected conflicting EeveeSpotify tweak and names it for the user; not Spotium branding.")
        if rel == "tweak/Sources/Shared/Legal/SGLicenseCatalog.m" and identity == "EeveeSpotify":
            return verdict("attribution_licensing", "In-app licence catalogue credits EeveeSpotify lineage under GPL-3.0; required third-party attribution.")
        if identity == "EeveeSpotify":
            if literal is None and is_comment(line):
                return verdict("attribution_licensing", "Source provenance comment referencing EeveeSpotify equalizer behaviour; preserve attribution.")
            return None
        if identity == "EeveeSpotifyReincarnated":
            if literal is None and is_comment(line) and rel in ("tweak/Sources/App/LookPages.m", "tweak/Sources/Redesigned/Kit/SGRGlassDesign.x") and "GPL-3.0" in line:
                return verdict("attribution_licensing", "Source provenance comment crediting GPL-3.0 EeveeSpotifyReincarnated Liquid Glass options adapted into Spotium's own settings and hooks; preserve attribution.")
            return None
        if identity == "Taurus":
            if literal is None and is_comment(line):
                return verdict("attribution_licensing", "Source provenance comment identifying Taurus-derived ad-block logic or reference; preserve attribution.")
            return None
        return None

    if rel.startswith("extension/"):
        if identity == "SpotifyGlass":
            if literal is not None:
                if allowed_spotifyglass_literal(literal):
                    return verdict("internal_identifier", "Internal extension log/identifier namespace; compatibility-sensitive.")
                return None
            return verdict("internal_identifier", "Internal extension executable or bundle identifier; keep for compatibility with generated appex metadata.")
        return None

    if rel.startswith("scripts/"):
        if rel == "scripts/verify-preflight.py" and identity in ("Chroma", "PwEevee", "Spoti.pw"):
            return verdict("historical_reference", "Build-time provenance validation checks the authorized-successor notice wording; not shipped in the product.")
        if rel in ("scripts/chroma-inventory.py", "scripts/verify-foundation.py", "scripts/verify-reconstruction.py",
                   "scripts/verify-source-foundation.py") \
                and identity in ("Chroma", "PwEevee", "Spoti.pw"):
            return verdict("historical_reference", "Chroma foundation/reconstruction audit, inventory or gate implementation; not shipped in the product.")
        if rel == "scripts/phase5-chroma-disposition.py" and identity in ("Chroma", "PwEevee", "Taurus"):
            return verdict("historical_reference", "Phase 5 feature-disposition generator mapping the 85 Chroma IDs against Spotium/PwEevee/Vitrine/Pixie; not shipped in the product.")
        if rel == "scripts/phase6-chroma-disposition.py" and identity in ("Chroma", "EeveeSpotify"):
            return verdict("historical_reference", "Phase 6 updated feature-disposition generator mapping the 85 Chroma IDs against Spotium/PwEevee/Vitrine/Pixie; not shipped in the product.")
        if rel == "scripts/phase7-chroma-disposition.py" and identity in ("Chroma", "EeveeSpotify", "PwEevee"):
            return verdict("historical_reference", "Phase 7 updated feature-disposition generator mapping the 85 Chroma IDs against Spotium/PwEevee/Vitrine/Pixie; not shipped in the product.")
        if rel == "scripts/chroma-ods-intake.py" and identity == "Chroma":
            return verdict("historical_reference", "Chroma ODS screenshot intake workflow; reads user-delivered screenshots without modifying them; not shipped in the product.")
        if rel == "scripts/chroma-evidence-intake.py" and identity == "Chroma":
            return verdict("historical_reference", "Phase 8 Chroma visual evidence intake: indexes the ODS archive read-only and writes the evidence library; not shipped in the product.")
        if rel == "scripts/validate-chroma-evidence.py" and identity == "Chroma":
            return verdict("historical_reference", "Phase 8 Chroma evidence validator; not shipped in the product.")
        if rel == "scripts/chroma-video-frames.swift" and identity == "Chroma":
            return verdict("historical_reference", "Phase 8 read-only extractor for the official Chroma homepage clips; not shipped in the product.")
        if rel == "scripts/phase8-chroma-reports.py" and identity == "Chroma":
            return verdict("historical_reference", "Phase 8 generator for the Chroma-to-Spotium comparison reports; documentation tooling, not shipped in the product.")
        if rel == "scripts/phase19-roadmap-inventory.py" and identity in ("Chroma", "Spoti.pw", "EeveeSpotify", "PwEevee"):
            return verdict("historical_reference", "Phase 19 Chroma roadmap inventory generator; reads public release notes, not shipped in the product.")
        if rel == "scripts/phase20-roadmap-audit.py" and identity in ("Chroma", "Spoti.pw", "EeveeSpotify", "PwEevee"):
            return verdict("historical_reference", "Phase 20 roadmap audit generator over the preserved Phase 19 Chroma/spoti.pw inventory; documentation tooling, not shipped in the product.")
        if rel == "scripts/generate-feature-matrix.py" and identity in ("Chroma", "PwEevee"):
            return verdict("historical_reference", "Generates docs/detailed/verification/feature-matrix.md from the Chroma disposition data; documentation tooling, not shipped in the product.")
        if rel == "scripts/generate-phase14-full-audit.py" and identity in ("Chroma", "PwEevee"):
            return verdict("historical_reference", "Generates the Phase 14 85-ID full feature audit from the Chroma disposition data; documentation tooling, not shipped in the product.")
        if rel == "scripts/validate-docs.py" and identity in ("Chroma", "PwEevee", "EeveeSpotify", "Vitrine", "Taurus", "Spoti.pw"):
            return verdict("historical_reference", "Documentation validator containing legacy-branding, authorized-successor and licensing contradiction guard lists; tooling, not shipped in the product.")
        if rel == "scripts/validate-github-config.py" and identity == "Chroma":
            return verdict("compatibility", "Static validator asserts that the removed Chroma patcher and filebin download paths are absent from the workflows; tooling, not shipped in the product.")
        if identity == "SpotifyGlass":
            return verdict("internal_identifier", "Internal build script, executable name or log prefix; compatibility-sensitive.")
        if identity == "Chroma" and rel == "scripts/pipeline.sh":
            return verdict("historical_reference", "Fail-closed foundation gate comment/message naming the Chroma reference; not shipped in the product.")
        if identity == "Chroma" and rel == "scripts/app-icons.py":
            return verdict("compatibility", "Intentional exclusion of Chroma-branded source artwork from the generated icon catalog.")
        if identity == "EeveeSpotify":
            if rel == "scripts/app-icons.py":
                return verdict("internal_identifier", "Legacy icon filename key and neutral picker-title override; alternate icon identifiers stay stable for existing selections.")
            if rel == "scripts/pipeline.sh" and is_comment(line):
                return verdict("historical_reference", "Comment comparing the bundle-id convention with EeveeSpotify and other mods; historical rationale.")
        return None

    if rel.startswith("harness/"):
        if rel.startswith("harness/shader/") and identity == "Chroma":
            return verdict("historical_reference", "Clean-room shader harness negative tests reject Chroma format/WGSL packages and check that no Chroma endpoints are called; not shipped in the product.")
        if rel == "harness/branding/test.sh" and identity in ("Spoti.pw", "SpotifyGlass", "PwEevee"):
            return verdict("compatibility", "Negative branding guard checks that current UI copy does not expose legacy names.")
        if rel == "harness/foundation/test.sh" and identity == "Chroma":
            return verdict("historical_reference", "Foundation gate tests against the Chroma reference artifacts; not shipped in the product.")
        if rel in ("harness/reconstruction/test.sh", "harness/reconstruction/gate_test.py") \
                and identity in ("Chroma", "PwEevee"):
            return verdict("historical_reference", "Reconstruction completeness harness/tests for the Chroma/PwEevee matrix; not shipped in the product.")
        if rel.startswith("harness/phase7/") and identity in ("Chroma", "EeveeSpotify"):
            return verdict("historical_reference", "Phase 7 harness tests for the reconstructed features, environment warnings and ODS intake; not shipped in the product.")
        if rel.startswith("harness/phase8/") and identity in ("Chroma", "PwEevee", "Spoti.pw", "EeveeSpotify"):
            return verdict("historical_reference", "Phase 8 documentation validator harness; not shipped in the product.")
        if rel.startswith(("harness/phase10/", "harness/phase11/", "harness/phase12/", "harness/phase13/", "harness/phase14/", "harness/phase19/", "harness/phase20/", "harness/phase21/")) and identity in ("Chroma", "PwEevee", "EeveeSpotify", "Vitrine", "Taurus", "Spoti.pw"):
            return verdict("historical_reference", "Phase 10/11/12/13/14/19/20/21 verifier, foundation-contract, licensing, channel-boundary, roadmap, update-policy, reconstruction and feature-accounting harness tests; not shipped in the product.")
        if identity == "SpotifyGlass":
            return verdict("internal_identifier", "Harness parity test or stub for internal spotifyglass keys, logs or identifiers.")
        if identity == "Spoti.pw" and rel in ("harness/local-files/local_test.m", "harness/lockart/main.m", "harness/phase17/paste_test.m"):
            return verdict("compatibility", "Harness fixture for the persisted legacy folder skip and cache path.")
        if identity == "Chroma" and rel in ("harness/icons/test.sh", "harness/regression/test.sh"):
            return verdict("compatibility", "Regression guard that keeps Chroma artwork out of the catalog and old Chroma promotional strings out of the UI.")
        if identity == "EeveeSpotify" and rel == "harness/icons/test.sh":
            return verdict("compatibility", "Regression test for the stable legacy icon alternate identifier and its neutral picker title.")
        return None

    if rel.startswith("vendor/") and identity == "Spoti.pw" and rel.startswith("vendor/audio/"):
        return verdict("attribution_licensing", "Provenance note for the vendored EEL2 parser: spoti.pw's own code, not third party.")

    if rel == "agents/references/tweaks.md":
        if identity == "SpotifyGlass":
            return verdict("internal_identifier", "Developer documentation of internal log tags and identifiers.")
        if identity == "Spoti.pw":
            return verdict("compatibility", "Developer documentation of the persisted audio-effects library path.")
        return None
    if rel == "AGENTS.md" and identity == "SpotifyGlass":
        return verdict("internal_identifier", "Project instructions for internal spotifyglass keys and log tags.")
    if rel == "tweak/control" and identity == "Spoti.pw":
        return verdict("compatibility", "Debian package identifier com.spotipw; keep for package and upgrade compatibility.")
    if rel == "tweak/Makefile" and identity == "SpotifyGlass":
        return verdict("internal_identifier", "Theos build settings using the internal tweak name and filter plist filename.")
    if rel.startswith("out/") and identity == "SpotifyGlass":
        return verdict("internal_identifier", "Generated extension output using internal executable and bundle names.")
    if rel == "scripts/validate-github-config.py" and identity == "Chroma":
        return verdict("compatibility", "Static validator asserts that the removed Chroma patcher and filebin download paths are absent from the workflows; not shipped in the product.")
    if rel.startswith(".github/") and identity == "Chroma":
        return verdict("historical_reference", "Fail-closed foundation gate step/comment naming the compiled-only Chroma reference; the obsolete patcher download is gone and nothing is shipped in the product.")

    if rel in ("source-stable.json", "source-beta.json", "update.json"):
        if identity == "EeveeSpotify":
            return verdict("historical_reference", "Historical release entry for v2.0.0 or v2.1.0-pre; keep published history.")
        if identity == "PwEevee":
            if re.search(r"\bpw(?:eevee|e{3,})[-_]", line, re.I) or "codeboy2012" in line.lower() or "url" in line.lower():
                return verdict("compatibility", "Current repository URL, encoded download URL or persisted source-feed/news identifier (including the pweeee typo); keep for update compatibility.")
            return verdict("historical_reference", "Historical release notes in the update/source feed; keep published history.")
    return None


def matches_in(text: str) -> list[tuple[int, int, str, str]]:
    """Return non-overlapping (start, end, identity, matched_text) matches in text."""
    candidates = []
    for priority, (identity, pattern) in enumerate(IDENTITIES):
        for m in pattern.finditer(text):
            candidates.append((m.start(), -(m.end() - m.start()), priority, m.end(), identity, m.group(0)))
    candidates.sort()
    chosen = []
    end = -1
    for start, _neg_len, _priority, stop, identity, matched in candidates:
        if start < end:
            continue
        chosen.append((start, stop, identity, matched))
        end = stop
    return chosen


def classify_filename(identity: str, rel: str, matched: str, column: int) -> Finding:
    # Phase 15 Workshop research archive: documentation and evidence only, never shipped in the product.
    if rel.startswith("workshop/"):
        return Finding("filename", identity, "historical_reference", "retain", rel, 0, column, matched, rel,
                       "Phase 15 Workshop research archive; not shipped in the product.")
    for rule in FILENAME_RULES:
        if rule.identity == identity and rule.pattern.match(rel):
            return Finding("filename", identity, rule.category, rule.action, rel, 0, column, matched, rel, rule.reason)
    return Finding("filename", identity, "unexpected", "fix_or_allowlist", rel, 0, column, matched, rel, "No filename allow rule.")


def scan_workspace(excluded_paths: set[Path]) -> tuple[list[Finding], int, int]:
    findings: list[Finding] = []
    text_files = 0
    entries = 0

    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = sorted(d for d in dirnames if d not in EXCLUDED_DIRS)
        for dirname in dirnames:
            path = Path(dirpath) / dirname
            rel = path.relative_to(ROOT).as_posix()
            entries += 1
            for start, _end, identity, matched in matches_in(dirname):
                findings.append(classify_filename(identity, rel + "/" if not rel.endswith("/") else rel, matched, start + 1))

        for filename in sorted(filenames):
            path = Path(dirpath) / filename
            rel = path.relative_to(ROOT).as_posix()
            if filename in EXCLUDED_FILES or path.resolve() == SELF or path.resolve() in excluded_paths or AUDIT_ARTIFACTS.match(rel):
                continue
            entries += 1
            for start, _end, identity, matched in matches_in(filename):
                findings.append(classify_filename(identity, rel, matched, start + 1))

            if path.suffix.lower() in BINARY_SUFFIXES:
                continue
            if path.suffix.lower() == ".tsv":
                try:
                    with path.open(encoding="utf-8", errors="ignore") as probe:
                        if probe.readline().rstrip("\n") == INVENTORY_HEADER:
                            continue
                except OSError:
                    pass
            try:
                raw = path.read_bytes()
            except OSError:
                continue
            if b"\x00" in raw[:8192]:
                continue
            text_files += 1
            last_plist_key = None
            for lineno, line in enumerate(raw.decode("utf-8", errors="replace").splitlines(), 1):
                stripped = line.strip()
                key_match = re.fullmatch(r"<key>(.*?)</key>", stripped)
                plist_key = last_plist_key if stripped.startswith("<string") else None
                for start, _end, identity, matched in matches_in(line):
                    literal = literal_at(line, start)
                    result = classify_text(identity, rel, line, matched, start, literal, plist_key)
                    context = line.strip()
                    if len(context) > 240:
                        context = context[:237] + "..."
                    if result is None:
                        findings.append(Finding("text", identity, "unexpected", "fix_or_allowlist", rel, lineno, start + 1, matched, context, "No allow rule."))
                    else:
                        category, action, reason = result
                        findings.append(Finding("text", identity, category, action, rel, lineno, start + 1, matched, context, reason))
                if key_match:
                    last_plist_key = key_match.group(1)
                elif stripped.startswith("<string") or stripped in ("</dict>", "</array>"):
                    last_plist_key = None
    return findings, text_files, entries


def self_test() -> tuple[list[str], int]:
    """Policy negative/positive fixtures that guard known bypass patterns."""
    cases = [
        ("display name", False, "SpotifyGlass", "extension/LiveActivity/Info.plist", "<string>SpotifyGlass</string>", 0, "CFBundleDisplayName"),
        ("bundle name brand", False, "SpotifyGlass", "extension/LiveActivity/Info.plist", "<string>SpotifyGlass</string>", 0, "CFBundleName"),
        ("bundle name executable", True, "SpotifyGlass", "extension/LiveActivity/Info.plist", "<string>SpotifyGlassLiveActivity</string>", 0, "CFBundleName"),
        ("lowercase UI prose", False, "SpotifyGlass", "tweak/Sources/Foo.m", 'SGNote(@"Welcome to spotifyglass");', 0, None),
        ("spoti.pw UI prose", False, "Spoti.pw", "tweak/Sources/Foo.m", 'SGNote(@"Visit spoti.pw now", path:@"spoti.pw/Lyrics");', 0, None),
        ("spoti.pw path literal", True, "Spoti.pw", "tweak/Sources/Foo.m", 'SGNote(@"Visit spoti.pw now", path:@"spoti.pw/Lyrics");', 1, None),
        ("PwEevee UI prose", False, "PwEevee", "tweak/Sources/Foo.m", 'SGNote(@"Powered by PwEevee — https://github.com/codeboy2012/PwEevee");', 0, None),
        ("PwEevee repo URL", True, "PwEevee", "tweak/Sources/Foo.m", 'SGNote(@"Powered by PwEevee — https://github.com/codeboy2012/PwEevee");', 1, None),
        ("internal key literal", True, "SpotifyGlass", "tweak/Sources/Foo.m", 'static NSString *const k = @"spotifyglass.amoled";', 0, None),
        ("source repo URL literal", True, "PwEevee", "tweak/Sources/Foo.m", 'NSString *u = @"https://github.com/codeboy2012/PwEevee";', 0, None),
        ("manifest display name", False, "SpotifyGlass", "extension/OpenSpotify/Resources/manifest.json", '  "name": "SpotifyGlass",', 0, None),
        ("in-app licence EeveeSpotify credit", True, "EeveeSpotify", "tweak/Sources/Shared/Legal/SGLicenseCatalog.m",
         'document(@"eeveespotify", @"EeveeSpotify", @"licenses.eevee_subtitle",', 0, None),
        ("other EeveeSpotify UI prose", False, "EeveeSpotify", "tweak/Sources/Shared/Localization/SGLocalization.m",
         '@"licenses.example": @"EeveeSpotify",', 0, None),
        ("sanitized recovery provenance record", True, "Chroma", "recovery/provenance/upstream-repositories.md",
         "| spoti.pw (Chroma) | upstream licence finding |", 0, None),
    ]
    failures = []
    for label, should_allow, identity, rel, line, occurrence, plist_key in cases:
        matches = [m for m in matches_in(line) if m[2] == identity]
        if len(matches) <= occurrence:
            failures.append(f"{label}: fixture did not produce match #{occurrence}")
            continue
        start, _end, ident, matched = matches[occurrence]
        result = classify_text(ident, rel, line, matched, start, literal_at(line, start), plist_key)
        if (result is not None) != should_allow:
            failures.append(f"{label}: expected {'allow' if should_allow else 'flag'}, got {result}")
    return failures, len(cases)


def write_inventory(path: Path, findings: list[Finding]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f, delimiter="\t", lineterminator="\n")
        writer.writerow(["kind", "identity", "category", "action", "path", "line", "column", "match", "context", "reason"])
        for item in sorted(findings, key=lambda x: (x.path, x.line, x.column, x.identity, x.kind)):
            writer.writerow([item.kind, item.identity, item.category, item.action, item.path,
                             item.line if item.kind == "text" else "", item.column,
                             item.match, item.context, item.reason])


def print_summary(findings: list[Finding], text_files: int, entries: int) -> None:
    unexpected = [f for f in findings if f.category == "unexpected"]
    text = [f for f in findings if f.kind == "text"]
    names = [f for f in findings if f.kind == "filename"]

    print("Spotium branding audit")
    print(f"Scanned {text_files} text files and {entries} path entries; "
          f"{len(text)} text occurrences, {len(names)} legacy-named path occurrences.")
    print()
    print(f"{'Identity':<28} {'Text':>6} {'Files':>6} {'Paths':>6}")
    files_by_identity: dict[str, set[str]] = defaultdict(set)
    for f in text:
        files_by_identity[f.identity].add(f.path)
    for identity in IDENTITY_NAMES:
        n_text = sum(1 for f in text if f.identity == identity)
        n_names = sum(1 for f in names if f.identity == identity)
        print(f"{identity:<28} {n_text:>6} {len(files_by_identity[identity]):>6} {n_names:>6}")

    print()
    categories = [
        ("obsolete_branding", "Obsolete branding"),
        ("user_facing_legacy", "User-facing legacy branding"),
        ("internal_identifier", "Internal identifiers"),
        ("compatibility", "Compatibility references"),
        ("attribution_licensing", "Attribution and licensing"),
        ("historical_reference", "Historical references"),
        ("external_dependency", "External dependencies"),
        ("uncertain", "Uncertain findings"),
    ]
    print(f"{'Classification':<30} {'Text':>6} {'Paths':>6}")
    for key, label in categories:
        print(f"{label:<30} {sum(1 for f in text if f.category == key):>6} {sum(1 for f in names if f.category == key):>6}")

    if unexpected:
        print(f"\nUNEXPECTED legacy branding: {len(unexpected)} occurrence(s)", file=sys.stderr)
        for f in unexpected:
            where = f"{f.path}:{f.line}:{f.column}" if f.kind == "text" else f.path
            print(f"  {where}: [{f.identity}] {f.match!r}: {f.context}", file=sys.stderr)
        print("\nAdd a narrow rule with a reason, or remove the legacy branding.", file=sys.stderr)
    else:
        print("\nResult: PASS - 0 unexpected legacy branding occurrences.")
    print("Note: 'paths' counts legacy-named directories/files, not text occurrences.")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--inventory", metavar="PATH", help="write every finding and its classification to a TSV file")
    parser.add_argument("--quiet", action="store_true", help="suppress the summary on success; errors are still printed")
    parser.add_argument("--self-test", action="store_true", help="run policy bypass fixtures and exit")
    args = parser.parse_args()

    failures, case_count = self_test()
    if failures:
        print("Branding audit self-test FAILED:", file=sys.stderr)
        for failure in failures:
            print(f"  {failure}", file=sys.stderr)
        return 2
    if args.self_test:
        print(f"Branding audit self-test: {case_count} cases passed.")
        return 0

    excluded = {Path(args.inventory).resolve()} if args.inventory else set()
    findings, text_files, entries = scan_workspace(excluded)
    if args.inventory:
        write_inventory(Path(args.inventory), findings)
    unexpected = any(f.category == "unexpected" for f in findings)
    if not args.quiet or unexpected:
        print_summary(findings, text_files, entries)
    return 1 if unexpected else 0


if __name__ == "__main__":
    raise SystemExit(main())
