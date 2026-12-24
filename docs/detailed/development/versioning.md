# Spotium v4 versioning and release identity

This page is the current reference for Spotium's release identity, versioning scheme and the
metadata migration required for the upcoming **Spotium v4** release. It is planning and audit
material only. No version constant, package identifier, build setting, release or IPA was
changed by the documentation work that created it.

## Release identity

- **Project:** Spotium.
- **Upcoming release:** **Spotium v4**. Current user-facing material (README, docs, release notes
  and site references) must use Spotium v4, not `3.6.2`, for the upcoming release.
- **Intended initial publication:** a GitHub prerelease / development preview. No Spotium v4
  prerelease has been published yet.
- **Target date:** 24 December 2026, only if repository, build and release checks are ready.
- **Stabilization target:** before 31 December 2026, only if testing and verification support it.
- **Official stable v4:** only after the actual foundation, compatibility and release
  verification requirements are satisfied. They are not satisfied today (see
  [verification status](../verification/verification-status.md)).
- **Dates are targets, not guarantees.** A target date passing does not mean a milestone
  happened. Do not promise stability by 31 December 2026.

`3.6.2` is the final stable version line of the predecessor project **PwEevee** and an inherited
baseline inside this source tree. It is historical version information, not the version identity
of the upcoming Spotium release.

## Milestones kept separate

| Milestone | Meaning | Current state |
|---|---|---|
| Phase 22 — repository and documentation transformation | Human/developer/agent docs, README, media, validation and reports | Documentation/presentation work only; not proof that an IPA is release-ready; no app behaviour change |
| Spotium v4 prerelease | Initial development-preview publication on GitHub | **Not published**; target 24 December 2026 only if checks are ready |
| Stabilization | Testing, bug fixes and compatibility verification after preview feedback | **Not complete**; target before 31 December 2026 only if results support it |
| Official stable Spotium v4 | Stable release after all mandatory gates pass | **Not released**; foundation, compatibility, verification and provenance requirements remain |

Canonical machine-readable facts are in
[status-facts.json](../verification/status-facts.json). The audit and migration report with
recorded GitHub metadata is `outputs/phase22-version-identity-audit.md`; the final repository
transformation record is `outputs/phase22-repository-transformation/REPOSITORY-STATUS.md`. The
planned future rename of PwEevee and `main`/`testing` branch mapping are documented separately in
[the repository transition plan](repository-transition.md); that plan is not executed here.

## Spotium v4 versioning scheme

The existing build and update code already uses a three-part numeric version with a development
preview suffix. The scheme for Spotium v4 keeps that structure:

| Purpose | Version (`version.txt`) | Tag | Expected asset name |
|---|---|---|---|
| Initial Spotium v4 development preview | `4.0.0` with preview build `1` | `v4.0.0-dev.1-preview` | `Spotium-4.0.0-dev.1-unstable.ipa` |
| Later v4 development previews | `4.0.0` with preview build `N` (2, 3, …) | `v4.0.0-dev.N-preview` | `Spotium-4.0.0-dev.N-unstable.ipa` |
| Official stable Spotium v4 | `4.0.0` | `v4.0.0` | Only after all mandatory gates pass and publication is explicitly authorized |

Rules for the v4 preview:

- The version string is `4.0.0-dev.N`; the GitHub tag is `v4.0.0-dev.N-preview`.
- The preview build number is passed to the tweak build as `SG_DEVELOPMENT_PREVIEW_BUILD`. For
  `scripts/pipeline.sh --development-preview`, set `SG_DEV_BUILD` (positive integer, default `1`)
  in the environment; the pipeline uses it for the expected asset name
  (`Spotium-<version>-dev.<N>-unstable.ipa`) and passes it as `SG_DEVELOPMENT_PREVIEW_BUILD`. The
  value must match the tag, asset name and compiled preview version. Never reuse a preview number.
- A preview must be explicitly marked as an unstable development preview from
  `codeboy2012/spotium`, may be unstable, is intended for testing and feedback, is not an
  official stable release, and is not suitable for everyday use. Say this wherever it is offered.
- A v4 preview must use its own new tag. Do not rename or reuse the existing
  `v3.6.2-dev.1-preview` tag, and do not label that earlier test preview as Spotium v4.
- A stable release must not be produced from a preview build. It needs the canonical foundation
  gate, fail-closed IPA verification, Spotify 9.2.4 compatibility policy, licensing/provenance
  clearance and recorded verification required by the [release process](release-process.md).

The development-preview update parser in `tweak/Sources/App/About/UpdateParser.m` accepts tags of
the form `v<major>.<minor>.<patch>-dev.<n>-preview` and expects
`Spotium-<version>-unstable.ipa`. By code inspection, `v4.0.0-dev.1-preview` is structurally
valid. The current build version comes from `SG_VERSION`, which is compiled from `version.txt`,
and from `SG_DEVELOPMENT_PREVIEW_BUILD`. No parser or build change was made in this audit.

## Audit of current metadata

Checked on 24 December 2026 against the working tree at `HEAD 2f04df5` plus the uncommitted
documentation changes.

| Item | Current state | Finding | Required migration work (not done here) |
|---|---|---|---|
| `version.txt` | `3.6.2` | Inherited PwEevee stable version baseline, not the upcoming Spotium release identity | Move the single version source to `4.0.0` only as release work; rebuild and recheck the tweak package, IPA overlay, in-app About/MoD version, preview banner, backup/usage metadata, package filename and all version-dependent tests |
| `tweak/Makefile` | `SG_VERSION` and `PACKAGE_VERSION` read `version.txt` | No separate v4 constant exists; changing `version.txt` changes app/package version strings | Keep reading the single version source; verify the resulting package and compiled strings after the version migration |
| `tweak/control` | `Package: com.spotipw`, `Name: Spotium`, no `Version:` line | Package identifier `com.spotipw`, tweak name `spotifyglass`, bundle/package layout and preference prefix `spotifyglass.*` are legacy identifiers | Decide whether to keep them for upgrade continuity or introduce Spotium identifiers. Renaming needs signing/entitlement, migration and user-data decisions; not a docs-only edit |
| Build/preview metadata (`scripts/pipeline.sh`, `plist/liquid-glass.plist` overlay) | `SpotiumBuildDesignation` is generated as `Spotium <MOD_VERSION> — Development Preview (unstable)`; preview asset is `Spotium-<MOD_VERSION>-dev.<N>-unstable.ipa` | With `version.txt` at `3.6.2`, running the preview path now would still label a build `3.6.2` | After the version migration, rebuild only in an authorized environment and verify `Spotium 4.0.0 — Development Preview (unstable)`, `SpotiumDevelopmentPreviewBuild`, tag/asset names and the unstable warning |
| Update channels (`UpdateParser`, `Update.m`, channels) | Production feed is the legacy PwEevee production endpoint with stable-only parsing; preview builds compile `SG_DEVELOPMENT_PREVIEW=1` and accept only marked `codeboy2012/spotium` prereleases with one validated expected IPA asset; caches/notices are isolated | Version scheme is structurally ready for a future v4 tag, but existing parser fixtures and build settings use `3.6.2` examples and the current preview build version would still be `3.6.2-dev.1` | Keep production and preview isolation unchanged. After the version migration, add v4 fixture coverage and verify the compiled preview build reports `4.0.0-dev.1`, rejects the zero-asset existing test preview, and still rejects production/stable cross-over |
| GitHub tags and releases (this testing repository) | One tag and prerelease: `v3.6.2-dev.1-preview`; GitHub title is *Spotium 4.0.0 Development Preview (unstable, temporary repository)*; prerelease=true, draft=false, target `main`, 0 assets, published `2026-12-24T06:46:37Z`. The predecessor PwEevee repository has 24 tags and 21 releases with 44 assets (30 IPA, 12 `.deb`, 1 Markdown report, 1 `SHA256SUMS.txt`), including publicly downloadable legacy `PwEevee-3.6.2.ipa` and `.deb`; those are not Spotium v4 | Tag/version line is 3.6.2 while the title says 4.0.0. The entry is an earlier update-check test preview from the 3.6.2 baseline, **not a Spotium v4 release**; its zero assets cause preview builds to reject it as `missing_ipa_asset` | Preserve both repositories' tag and release history, including all PwEevee legacy releases/assets. Do not rename or delete the test preview or legacy releases. When explicitly authorized and checks pass, create a separate `v4.0.0-dev.1-preview` prerelease with matching title, version metadata and validated asset details. Correcting the old title would need explicit owner approval; no external change was made here |
| Legacy sideloader feeds (`source-stable.json`, `source-beta.json`) | Still self-described as Spotium Stable / Spotium Beta with PwEevee URLs/assets; highest listed version is 3.6.0, with old 3.5.9 RCs and 1.x–2.x history | Legacy PwEevee source metadata, not Spotium v4 channel or release metadata. Branding tests pin the current PwEevee `iconURL` | Do not present them as v4 preview/stable channels. Owner decision needed on new identifiers, URLs, version entries and channel retirement; update branding tests only with that migration. No JSON feed was edited here |
| PwEevee stable history (`CHANGELOG.md` historical section and preserved legacy changelog) | Lists PwEevee v3.6.0, v3.6.1 and v3.6.2 as predecessor stable releases | Accurate historical records | Preserve as PwEevee history; never relabel them Spotium v4 releases |
| Documentation and website references | Current README/CHANGELOG/human docs now use Spotium v4 for the upcoming release and identify the existing test preview as not v4; historical PwEevee/Chroma research and Phase 19–21 snapshots retain their recorded 3.6.2 artifacts accurately | Docs previously let the existing `3.6.2`-tagged prerelease read as the current Spotium release | Keep new documentation on Spotium v4. The external `https://spotium.dpdns.org/` predecessor page is still offline and unchanged; there is no site source here |
| Issue template | Bug report placeholder was `3.6.2-dev.1` | Suggested the old preview as the example build identifier | Placeholder updated to a v4 preview example; no app metadata changed |
| CI IPA workflow (`.github/workflows/build-ipa.yml`) | Fail-closed foundation check, then downloads a kit from the repo or `PwEevee` fallback and `chroma.pw/patcher.mjs` | Still tied to the upstream kit/patcher flow, not Spotium v4 release publication | No release workflow change made; migrate/retire only as release engineering work with owner approval. It creates no GitHub release and remains fail-closed |

## What this documentation audit did not change

- No change to `version.txt`, `tweak/Makefile`, `tweak/control`, `source-stable.json`,
  `source-beta.json`, `UpdateParser`, update channels, pipeline logic, app source, build
  configuration, tests or CI behaviour.
- No version bump, tag, GitHub release, release edit, IPA, `.deb` or asset upload.
- No rewrite of historical PwEevee records, preserved phase reports, or legacy evidence.
- No change to the 77-requirement foundation gate (still blocked at 32/77 complete, 45 unmet),
  fail-closed IPA verification, Spotify 9.2.4-only policy, preview/production isolation or
  licensing/provenance boundaries.

## Minimum readiness work before a Spotium v4 preview publication

All of these are prerequisites; completing some does not satisfy the others:

1. Explicit owner authorization for the specific publication, with distribution/provenance
   questions resolved or separately cleared for that preview.
2. Version migration complete and verified: `version.txt` at `4.0.0`, preview build number
   (`SG_DEV_BUILD` for the pipeline / `SG_DEVELOPMENT_PREVIEW_BUILD` for the tweak build) matching
   `v4.0.0-dev.N-preview`, display/designation strings, package/plist metadata, app About/update
   UI, tag, asset name and checksum consistent.
3. Repository, build and release checks ready; the preview path still refuses unsupported
   Spotify versions, requires Pixie and valid inputs, and runs mandatory IPA verification.
4. The release is marked unstable, is for testing and feedback, is not an official stable
   release, and clearly warns against everyday use. The release must not claim device or Spotify
   runtime verification that has not happened.
5. Stable v4 remains blocked until the canonical foundation gate passes and the compatibility,
   verification and release requirements in [release-process.md](release-process.md) are met.
