# Documentation migration — Phase 22 repository transformation

Date: 24 December 2026

## Baseline and history

- Final-pass baseline commit: `66d402e` — the earlier Phase 22 README-ordering and Spotium v4
  identity work was committed first so this pass could build on a clean tree.
- Earlier history preserved: `a079a5c` (first human-first repository redesign), `2f04df5` (merge
  of the remote README tagline edit), `e129865` (Phase 21), `e0933a3` (Phase 20) and all prior
  commits. No reset, clean, rebase, squash or force-push was used.
- Target structure in the brief was used as a starting point and adapted to existing stable
  paths so the change did not create link churn or break historical evidence.

## Structure: target vs actual

| Target in brief | Actual repository | Reason and migration |
|---|---|---|
| `docs/getting-started/` folder | `docs/getting-started.md` plus `docs/faq.md`, `docs/compatibility.md`, `docs/troubleshooting.md` | Flat human docs already kept all visitor pages shallow and linked; no move needed. Human pages remain under `docs/` with `docs/README.md` hub. |
| `docs/detailed/compatibility/` | `docs/detailed/spotify-compatibility/` | More descriptive existing folder; contains 9.2.4 contract, compatibility matrix and unexecuted device checklist. All links verified. |
| `docs/detailed/licensing/` | `docs/detailed/licensing-and-provenance/` | Existing folder carries both licensing and provenance evidence; renaming would churn legal/audit links for no reader benefit. |
| `docs/detailed/historical-reports/` | `docs/detailed/historical-development-reports/` | Existing historical folder already contains the preserved Chroma audit, locked-feature plan, implementation record and legacy PwEevee changelog. |
| `agents/instructions/` folder | `agents/instructions.md` plus `agents/workflows/`, `agents/references/`, `agents/procedures/`, `agents/README.md` | Agent material is already under `agents/`; root `AGENTS.md` is the concise entry index. No empty `templates/` folder was invented because no prompt templates exist. |
| `.skills/` | `.skills/` (136 Markdown files) | Already present external/tool skill pack; preserved unchanged and not mixed into product docs. |
| `assets/{branding,screenshots,recordings}` | Same | Already present; public gallery and provenance verified. |
| Reports under `outputs/phase22-repository-transformation/` | Created with ten required files | New final report set; existing earlier `outputs/phase22-*.md` records preserved with banners pointing here. |

The brief explicitly says the tree is an organizational target, not permission to move everything
blindly. The existing structure already met the acceptance criteria (human docs in `docs/`,
engineering docs in `docs/detailed/`, agent docs under `agents/`, root `AGENTS.md` concise) while
retaining stable links. This adaptation is recorded rather than performing a cosmetic rename.

## Changes made in this final pass

1. **`README.md` rewritten** to the 16-section order with 16 ShieldCN picture badges, grouped
   simulator gallery, user-value feature overview, Documentation section, and
   `Contributing and community` / `Acknowledgements` / `License` endings. See
   [README-REDESIGN.md](README-REDESIGN.md).
2. **`CHANGELOG.md` updated** to add `Security`, complete category entries for the earlier test
   preview and unreleased work, and a distinct `Planned work (not scheduled)` section. See
   [CHANGELOG-AUDIT.md](CHANGELOG-AUDIT.md).
3. **`scripts/validate-docs.py` extended**:
   - 16-section README contract, 15 ShieldCN repository badges + Agent-friendly badge, dark/light
     picture pairing, group labels and `codeboy2012/spotium` identifiers;
   - Documentation section, Support anchor, stale-heading rejection and Agent-friendly badge
     exception;
   - seven Unreleased changelog categories including Security and a Planned work section;
   - `AGENTS.md` must link `agents/README.md`, workflows and references;
   - relative links/fences now also checked under tracked `outputs/` Markdown (116 root records
     and the 10 final reports; ignored local `outputs/*/` folders are not scanned) and `.github/`
     (209 Markdown files checked after this pass, up from 82); inline-code spans are stripped
     before link parsing;
   - README What's new topics are cross-checked against the matching CHANGELOG Unreleased
     categories so category drift fails validation.
4. **Agent documentation updated**:
   - `agents/workflows/documentation-and-media.md` now describes the final 16-section README,
     badge contract, gallery categories, seven changelog categories and report folder;
   - `AGENTS.md` and `agents/README.md` link the final `FINAL-REVIEW.md` report;
   - `agents/README.md` points at the transformation reports.
5. **Human/detail docs updated**:
   - `docs/README.md` adds a maintainer link to the final transformation report;
   - `docs/detailed/development/repository-structure.md` maps the new reports folder and links
     the final review;
   - `docs/detailed/development/release-process.md` marks Phase 22 documentation work complete
     as a documentation milestone (still not release readiness);
   - `docs/detailed/development/versioning.md` links the final repository status report;
   - `docs/detailed/verification/verification-status.md` adds the final-pass status and report
     references.
6. **Earlier broken links fixed**:
   - `outputs/phase10-runtime-readiness.md`: old `../docs/research/spotify-9.2.4-compatibility.md`
     → `../docs/detailed/spotify-compatibility/spotify-9.2.4-compatibility.md`.
   - `outputs/phase8-repository-audit.md`: old `../docs/research/feature-matrix.md` and
     `../docs/research/verification-status.md` → current `docs/detailed/verification/` paths.
   - `.github/pull_request_template.md`: `CLA.md` link changed to the absolute repository URL
     `https://github.com/codeboy2012/spotium/blob/main/CLA.md` so it resolves in GitHub's PR
     template context.
7. **Earlier Phase 22 reports marked** as historical snapshots with a banner pointing to this
   folder; no old report deleted or silently rewritten.
8. **New final reports created** under `outputs/phase22-repository-transformation/`:
   `README-REDESIGN.md`, `DOCUMENTATION-INVENTORY.md`, `DOCUMENTATION-MIGRATION.md`,
   `AGENT-DOCUMENTATION.md`, `BADGE-VALIDATION.md`, `SCREENSHOT-GALLERY-AUDIT.md`,
   `CHANGELOG-AUDIT.md`, `LINK-VALIDATION.md`, `REPOSITORY-STATUS.md` and `FINAL-REVIEW.md`.
   `.gitignore` line `/outputs/*/` hid the new folder, so one scoped exception
   `!/outputs/phase22-repository-transformation/` was added; all other `outputs/*/` folders,
   IPAs, signing material and local evidence remain ignored.

## Earlier moves preserved (not redone)

The first Phase 22 pass already moved long root documents into the current structure without
deleting them:

- `CHROMA-PLUS-FEATURE-AUDIT.md` → `docs/detailed/historical-development-reports/`
- `LOCKED-FEATURE-IMPORT-PLAN.md` → `docs/detailed/historical-development-reports/`
- `SPOTIUM-IMPLEMENTATION-RECORD.md` → `docs/detailed/historical-development-reports/`
- `DEEPSEEK.md` → `agents/deepseek.md` (pointer to shared agent entry)
- original changelog → `docs/detailed/historical-development-reports/legacy-pweevee-changelog.md`
- legacy promotional WebPs → `docs/detailed/research-and-evidence/legacy-media/` with provenance
  warning; not used in the public gallery
- earlier user/architecture/research docs → `docs/` and `docs/detailed/` with redirects/links
  updated in code and tests where required.

No additional documentation file was moved in this final pass. This avoids breaking generators,
harness path pins and historical links while still meeting the target information architecture.

## Preservation rules verified

- Root legal files (`LICENSE`, `NOTICE.md`, `COMMERCIAL-USE.md`, `CLA.md`) were not edited; the
  licensing validator still checks the GPL-3.0 SHA-256 and exact authorized-successor sentences.
- Historical reports retain their phase claims; old counts such as 10/77 are clearly historical
  and current status is 32/77 complete, 45 unmet.
- No app source, `tweak/`, `version.txt`, `source-*.json`, `scripts/pipeline.sh`,
  `verify-foundation.py`, `verify-ipa.py`, `.github/workflows/` or build configuration changed.
- No Chroma ODS archive, legacy screenshots, IPA, `.deb`, signing material or secret was added.
