# Phase 22 — Spotium v4 version identity audit

Date: 24 December 2026

> **Earlier Phase 22 record.** This identity audit remains accurate; final repository state,
> badge/media/link validation and delivery are recorded in
> [REPOSITORY-STATUS.md](phase22-repository-transformation/REPOSITORY-STATUS.md) and
> [FINAL-REVIEW.md](phase22-repository-transformation/FINAL-REVIEW.md).
Scope: Documentation, release presentation and metadata audit only. No app behaviour, version
constant, package identifier, update channel, build configuration, release or asset was changed.

## Direction correction recorded

The upcoming Spotium release is **Spotium v4**. The earlier Phase 22 assumption that identified
the upcoming Spotium release as `3.6.2` was wrong and is superseded. `3.6.2` is the final stable
version line of the predecessor **PwEevee** and the inherited baseline in this tree; historical
PwEevee records are preserved unchanged.

- Project: **Spotium**.
- Upcoming release: **Spotium v4**, planned version `4.0.0`.
- Intended initial publication: GitHub prerelease / development preview; **not published yet**.
- Target date: **24 December 2026**, only if repository, build and release checks are ready.
- Stabilization target: before **31 December 2026**, only if testing and verification support it.
- Official stable v4: only after the actual foundation, compatibility and release verification
  requirements are satisfied.
- Dates are targets, not guarantees.

A Spotium v4 development preview may be unstable, is intended for testing and feedback, is not an
official stable release, and users should not assume it is suitable for everyday use. Stability
by 31 December 2026 is not promised.

## Milestones kept separate

| Milestone | State at this audit |
|---|---|
| Phase 22 — repository and documentation transformation | Documentation/presentation work in the worktree; not release-ready proof; no app behaviour change |
| Spotium v4 prerelease — initial development preview | **Not published**; target 24 December 2026 only if checks are ready |
| Stabilization — testing, bug fixes and compatibility verification | **Not complete**; target before 31 December 2026 only if results support it |
| Official stable Spotium v4 | **Not released**; mandatory gates have not passed |

A completed README/documentation redesign does not mean an IPA is release-ready. A successful
build does not mean the source-foundation gate has passed. The gate remains **BLOCKED at 32/77
complete, 45 unmet**; there is no Spotify 9.2.4 runtime or physical-device verification, and
compiled-build distribution is not authorized while provenance questions remain.

## Versioning scheme determined

The existing preview mechanism already supports the planned v4 form. The scheme for Spotium v4 is:

| Purpose | Version (`version.txt`) | GitHub tag | Expected asset |
|---|---|---|---|
| Initial v4 development preview | `4.0.0`, preview build `1` (`4.0.0-dev.1`) | `v4.0.0-dev.1-preview` | `Spotium-4.0.0-dev.1-unstable.ipa` |
| Later v4 development previews | `4.0.0`, preview build `N` (`4.0.0-dev.N`) | `v4.0.0-dev.N-preview` | `Spotium-4.0.0-dev.N-unstable.ipa` |
| Official stable v4 | `4.0.0` | `v4.0.0` | Only after all mandatory gates and explicit authorization |

`UpdateParser.m` generically accepts `v<major>.<minor>.<patch>-dev.<n>-preview` tags and expects
`Spotium-<version>-unstable.ipa`; by code inspection `v4.0.0-dev.1-preview` is structurally valid.
`SG_VERSION` is compiled from `version.txt`, so the version source must move to `4.0.0` before
any v4 build is labelled correctly. No parser, test or build change was made here.

Full rules and prerequisites: `docs/detailed/development/versioning.md`.

## Metadata audit results

Checked against the working tree at baseline `HEAD 2f04df5` and live GitHub metadata read on
24 December 2026.

| Item | Finding | Migration / disposition |
|---|---|---|
| `version.txt` | `3.6.2` — inherited PwEevee baseline, not the upcoming release identity | Leave unchanged in docs work; migrate to `4.0.0` as release work and re-verify every derived string |
| `tweak/Makefile` | `SG_VERSION`/`PACKAGE_VERSION` read `version.txt`; no separate v4 constant | Keep single source; rebuild/verify after version migration |
| `tweak/control` | `Package: com.spotipw`, `Name: Spotium`, no `Version:` line; legacy tweak/preference identifiers | Decide continuity vs rename separately; renaming needs signing/migration decisions |
| Build/preview metadata (`scripts/pipeline.sh`, plist overlay) | Designation generated as `Spotium <MOD_VERSION> — Development Preview (unstable)`; asset uses `dev.<N>`. For pipeline previews, `SG_DEV_BUILD` (positive integer, default `1`) names the asset and is passed to the tweak build as `SG_DEVELOPMENT_PREVIEW_BUILD` | With `3.6.2` still set, a preview run now would still label `3.6.2`; rebuild/verify only after migration and authorization, with `SG_DEV_BUILD` matching the tag and asset |
| Update channels (`UpdateParser`, `Update.m`) | Production uses legacy PwEevee feed; preview builds accept only marked `codeboy2012/spotium` prereleases with one validated expected asset; caches isolated. Fixtures/build settings still use `3.6.2` examples | Keep isolation unchanged; after version migration add v4 fixture coverage and verify compiled preview reports `4.0.0-dev.1` and rejects the zero-asset existing preview |
| GitHub release/tag | One tag/release: tag `v3.6.2-dev.1-preview`; title *Spotium 4.0.0 Development Preview (unstable, temporary repository)*; prerelease=true, draft=false, target `main`, 0 assets; published `2026-12-24T06:46:37Z` | Tag/version line is 3.6.2 while title says 4.0.0: an earlier 3.6.2-line update-check test preview, **not Spotium v4**. Preserve it; do not rename/delete/reuse. Any v4 preview must be a distinct later `v4.0.0-dev.1-preview` release with matching metadata. No GitHub change made |
| Legacy sideloader feeds (`source-stable.json`, `source-beta.json`) | Self-described Spotium stable/beta feeds with legacy PwEevee URLs/assets; highest version 3.6.0, older RCs/history; branding tests pin the PwEevee `iconURL` | Legacy PwEevee metadata, not v4 channels. Owner decision and separate migration needed; not edited here |
| PwEevee stable history | `CHANGELOG.md` predecessor list and `legacy-pweevee-changelog.md` list PwEevee v3.6.2/v3.6.1/v3.6.0 | Preserve as PwEevee history; never relabel as Spotium v4 releases |
| External website `https://spotium.dpdns.org/` | Offline predecessor page; no site source in this repository | Docs describe it honestly and do not claim it is a Spotium v4/v4 download source; site not modified |
| `.github/workflows/build-ipa.yml` | Fail-closed `verify-foundation.py --mode v4`; downloads kit from repo or legacy PwEevee fallback and `chroma.pw/patcher.mjs` | Not a v4 release workflow; migration/retirement requires separate release-engineering work and authorization. Unchanged |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | Build-id placeholder suggested `3.6.2-dev.1` | Placeholder changed to a Spotium v4 preview example; no app/build effect |

## Documentation changes made

- Current user-facing identity updated to **Spotium v4** in `README.md`, `CHANGELOG.md`,
  `docs/release-notes.md`, `docs/README.md`, `docs/getting-started.md`, `docs/faq.md`,
  `docs/compatibility.md` and `docs/troubleshooting.md`; existing `v3.6.2-dev.1-preview` is
  identified as an earlier 3.6.2-line test preview, not Spotium v4.
- Added `docs/detailed/development/versioning.md` and linked it from the detailed index, release
  process, setup/building/repository-structure/packaging docs, verification status, README/agent
  indexes and agent workflows.
- Rewrote `CHANGELOG.md` and `docs/release-notes.md` around Spotium v4 identity, conditional
  targets, separate preview/Unreleased sections, the earlier non-v4 test preview and historical
  PwEevee stable releases. Added a concise Spotium v4 release-identity/targets block to
  `docs/detailed/development/release-process.md` and aligned its gate status with 32/77.
- Updated `docs/detailed/verification/status-facts.json` (schema v2) with `project`,
  `legacy_version_baseline`, `upcoming_release` (Spotium v4, `4.0.0`, unpublished, targets,
  prerelease initial publication) and `published_preview.is_spotium_v4: false` with classification.
- Extended `scripts/validate-docs.py` (not weakened) to load and enforce the new facts, require
  Spotium v4 identity and target/preview wording in README/CHANGELOG/release notes, require the
  earlier preview section to say it is not Spotium v4 with no downloadable assets, require the
  versioning page and current human-docs references, and refuse an undocumented `version.txt`
  change. README visible-word budget raised from 950 to 1000 to fit the required identity/target
  wording; actual count is recorded in `outputs/phase22-documentation-validation.md`.
- Updated agent instructions, sensitive-subsystems required reading, release workflow,
  documentation workflow, detailed docs index, `AGENTS.md` and the bug-report placeholder.
- Clarified `docs/guides/settings-reference.md` and other human release/status wording so the
  live `v3.6.2-dev.1-preview` entry is named as an earlier test preview, not Spotium v4, and no
  Spotium v4 prerelease is published; removed an unverified website-rebuild claim from the FAQ;
  corrected the `Spotify v4` typo; and documented `SG_DEV_BUILD` for pipeline preview numbering
  in `versioning.md` and `release-process.md`.
- Updated `outputs/phase22-repository-redesign.md` and
  `outputs/phase22-documentation-validation.md` with the correction, new counts and validation
  state. The uncommitted README-ordering follow-up and this correction remain uncommitted; no
  commit or push was made.

## Explicitly not done

- No change to `version.txt` (`3.6.2`), `tweak/Makefile`, `tweak/control`, `source-stable.json`,
  `source-beta.json`, `UpdateParser`/update code/channels, pipeline scripts, plist, app source,
  tests or CI behaviour.
- No version bump, tag, GitHub release creation/rename/deletion, IPA, `.deb`, asset upload or
  publication; no stable or prerelease milestone claimed as reached. The existing
  `v3.6.2-dev.1-preview` entry has 0 assets and was rejected by preview update checks as
  `missing_ipa_asset`; no IPA is attached to any release.
- No rewrite of historical PwEevee 3.6.2/3.6.1/3.6.0 records, preserved phase reports or legacy
  evidence.
- No weakening of the 77-requirement foundation gate, fail-closed IPA verification, Spotify
  9.2.4-only policy, preview/production isolation or licensing/provenance boundaries.
- No modification to the external website or any external service.

## Required readiness work before a v4 preview or stable release

1. Owner authorization for that specific publication; resolve or explicitly clear distribution
   provenance for a preview (stable distribution still requires full resolution).
2. Complete and verify version migration to `4.0.0`, preview build number, designation strings,
   package/plist metadata, About/update UI, tag/asset naming and checksums; decide legacy
   package/feed migration separately.
3. Confirm repository, build and release checks are ready, run mandatory preflight/verifier
   checks in an authorized environment, and keep the preview warning and honest limitations.
4. Publish a new, distinct v4 prerelease only after authorization; keep `v3.6.2-dev.1-preview`
   untouched.
5. Stable v4 waits for foundation gate passage (currently 32/77 complete, 45 unmet), mandatory
   IPA verification, Spotify 9.2.4 runtime/device validation and licensing/provenance clearance
   under `docs/detailed/development/release-process.md`.

## Verification

Run after the edits (results recorded in `outputs/phase22-documentation-validation.md`):

- `python3 scripts/validate-docs.py`
- `python3 scripts/branding-audit.py --self-test` and `--quiet`
- `python3 scripts/generate-feature-matrix.py --check`
- `python3 -m py_compile scripts/validate-docs.py`
- `sh harness/phase8/test.sh`, `python3 harness/phase11/test_phase11.py`,
  `python3 harness/phase19/test_static.py`, `python3 harness/phase20/test_static.py`,
  `python3 harness/phase21/test_static.py`
- `sh harness/regression/test.sh` and `sh scripts/check-layers.sh`

These are documentation/host/static checks only; they do not build an IPA or verify Spotify
runtime/device behaviour. One follow-up `freebuff-auditor` review exercised the compiled update
parser with v4 defines, `harness/phase19/test.sh` and live GitHub metadata, and reported one set
of findings. All worthwhile findings were fixed (human-doc preview wording, FAQ website claim,
README scope/wording, `Spotium v4` typo, validator counts, `SG_DEV_BUILD` guidance, broader
validator guardrails and helper cleanup) and focused checks rerun. No second audit was run.
