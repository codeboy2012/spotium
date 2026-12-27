# Spotium v4 versioning and release identity

This page is the current reference for Spotium's release identity, versioning scheme and the
metadata for the upcoming **Spotium v4** release. The original audit was planning material. The
subsequent v4 identity implementation migrated `version.txt`, the tweak package metadata and the
user-facing build identity, and Build 158 (26 December 2026) completed the repository cleanup:
`SG_VERSION` and `.release-please-manifest.json` are `4.0.0`, and legacy persisted identifiers,
production feed URLs and signing help links stay unchanged as compatibility safeguards. No tag,
release, upload or IPA publication has happened; local dev.3 artifacts stay unpublished.

## Release identity

- **Project:** Spotium.
- **Upcoming release:** **Spotium v4**. Current user-facing material (README, docs, release notes
  and site references) must use Spotium v4, not `3.6.2`, for the upcoming release. The production
  tweak now uses `SGVersion.h`: `SGSpotiumIdentity()` returns `Spotium v4`, and
  `SGSpotiumVersionDisplay()` adds ` · Development Build N` only in builds compiled with
  `SG_DEVELOPMENT_PREVIEW=1`. Public builds carry no build number.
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
| Current Spotium v4 development preview | `4.0.0` with preview build `159` | `v4.0.0-dev.159-preview` | `Spotium-4.0.0-dev.159-unstable.ipa` |
| Later v4 development previews | `4.0.0` with preview build `N` (for example 1, 3, 160, …) | `v4.0.0-dev.N-preview` | `Spotium-4.0.0-dev.N-unstable.ipa` |
| Official stable Spotium v4 | `4.0.0` | `v4.0.0` | Only after all mandatory gates pass and publication is explicitly authorized |

Rules for the v4 preview:

- The version string is `4.0.0-dev.N`; the GitHub tag is `v4.0.0-dev.N-preview`.
- The preview build number is passed to the tweak build as `SG_DEVELOPMENT_PREVIEW_BUILD`; the
  `tweak/Makefile` default, `SGVersion.h` fallback and `UpdateParser.m` fallback are `159`. For
  `scripts/pipeline.sh --development-preview`, set `SG_DEV_BUILD` (positive integer, default `159`,
  or `SG_DEVELOPMENT_PREVIEW_BUILD` when only that variable is set). If both variables are set and
  disagree, the pipeline refuses with an error instead of silently choosing one. The pipeline uses
  the value for the expected asset name (`Spotium-<version>-dev.<N>-unstable.ipa`) and passes it as
  `SG_DEVELOPMENT_PREVIEW_BUILD`. The value must match the tag, asset name and compiled preview
  version. Never reuse a preview number. Stable builds (`SG_DEVELOPMENT_PREVIEW=0`) do not expose a
  development build number in the app, plist metadata, or package.
- A preview is a public alpha release from `codeboy2012/spotium`: you can use it daily, but it
  may be unstable and features may be incomplete; bugs and incomplete features are expected.
  It is intended for testing and feedback, is not an official stable release, and users should
  report any issues they encounter. Say this wherever it is offered. The release requires the
  explicit `Spotium development preview (unstable)` body marker; that technical marker is
  unchanged.
- A v4 preview must use its own new tag. Do not rename or reuse the existing
  `v3.6.2-dev.1-preview` tag, and do not label that earlier test preview as Spotium v4.
- A stable release must not be produced from a preview build. It needs the canonical foundation
  gate, fail-closed IPA verification, Spotify 9.2.4 compatibility policy, licensing/provenance
  clearance and recorded verification required by the [release process](release-process.md).

The development-preview update parser in `tweak/Sources/App/About/UpdateParser.m` accepts tags of
the form `v<major>.<minor>.<patch>-dev.<n>-preview` and expects
`Spotium-<version>-unstable.ipa`. By code inspection, `v4.0.0-dev.159-preview` is structurally
valid. The current build version comes from `SG_VERSION`, which is compiled from `version.txt`
(now `4.0.0`), and from `SG_DEVELOPMENT_PREVIEW_BUILD` (default `159`, so preview display is
`Spotium v4 · Development Build 159`). The preview parser rules are unchanged; the Phase 23
simulation fixtures keep their historical `4.0.0` / `4.0.0-dev.1` baseline.

## Audit of current metadata

Checked on 24 December 2026 against the working tree at `HEAD 2f04df5` plus the uncommitted
documentation changes; current-state rows below reflect Build 158 (26 December 2026).

| Item | Current state | Finding | Migration status |
|---|---|---|---|
| `version.txt` | `4.0.0` (migrated from the inherited `3.6.2` baseline) | Single internal version source for Spotium v4; the predecessor PwEevee `3.6.2` records stay historical | Keep reading the single version source; the tweak package rebuilt as `4.0.0` and all version-dependent tests were updated |
| `tweak/Makefile` | `SG_VERSION` and `PACKAGE_VERSION` read `version.txt` (now `4.0.0`) | `SGVersion.h` holds the user-facing `Spotium v4` identity and the compile-gated preview build number; no separate public version constant is duplicated | Keep reading the single version source; verify the resulting package and compiled strings after later version changes |
| `tweak/control` | `Package: com.spotipw`, `Name: Spotium`, no `Version:` line | Package identifier `com.spotipw`, tweak name `spotifyglass`, bundle/package layout and preference prefix `spotifyglass.*` are legacy identifiers | Decide whether to keep them for upgrade continuity or introduce Spotium identifiers. Renaming needs signing/entitlement, migration and user-data decisions; not a docs-only edit |
| Build/preview metadata (`scripts/pipeline.sh`, `plist/liquid-glass.plist` overlay) | `SpotiumBuildDesignation` is generated as `Spotium v<major> · Development Build <N> — Development Preview (Alpha)`; preview asset is `Spotium-<MOD_VERSION>-dev.<N>-unstable.ipa`; defaults and fallbacks use `N = 159` | `version.txt` is `4.0.0`; public builds (`SG_DEVELOPMENT_PREVIEW=0`) show `Spotium v4` with no build number and no `SpotiumDevelopmentPreviewBuild` metadata | The production tweak package was rebuilt for `4.0.0`; a preview IPA still needs the authorized pipeline, signing inputs, Pixie and the verifier. Verify `Spotium v4 · Development Build 159 — Development Preview (Alpha)`, `SpotiumDevelopmentPreviewBuild = 159`, tag/asset names and the public-alpha warning when it runs |
| Update channels (`UpdateParser`, `Update.m`, channels) | Production feed is the legacy PwEevee production endpoint with stable-only parsing; preview builds compile `SG_DEVELOPMENT_PREVIEW=1` and accept only marked `codeboy2012/spotium` prereleases with one validated expected IPA asset; caches/notices are isolated | Version scheme is structurally ready for a future v4 tag. The Phase 23 simulation fixtures now use the `4.0.0` / `4.0.0-dev.1` baseline; the existing test preview remains historical | Keep production and preview isolation unchanged. The local simulation checks `4.0.0-dev.1` and rejection of the zero-asset earlier preview; live testing-release checks still need a genuinely published v4 prerelease |
| GitHub tags and releases (this testing repository) | One tag and prerelease: `v3.6.2-dev.1-preview`; GitHub title is *Spotium 4.0.0 Development Preview (unstable, temporary repository)*; prerelease=true, draft=false, target `main`, 0 assets, published `2026-12-24T06:46:37Z`. The predecessor PwEevee repository has 24 tags and 21 releases with 44 assets (30 IPA, 12 `.deb`, 1 Markdown report, 1 `SHA256SUMS.txt`), including publicly downloadable legacy `PwEevee-3.6.2.ipa` and `.deb`; those are not Spotium v4 | Tag/version line is 3.6.2 while the title says 4.0.0. The entry is an earlier update-check test preview from the 3.6.2 baseline, **not a Spotium v4 release**; its zero assets cause preview builds to reject it as `missing_ipa_asset` | Preserve both repositories' tag and release history, including all PwEevee legacy releases/assets. Do not rename or delete the test preview or legacy releases. When explicitly authorized and checks pass, create a separate `v4.0.0-dev.1-preview` prerelease with matching title, version metadata and validated asset details. Correcting the old title would need explicit owner approval; no external change was made here |
| Legacy sideloader feeds (`source-stable.json`, `source-beta.json`) | Still self-described as Spotium Stable / Spotium Beta with PwEevee URLs/assets; highest listed version is 3.6.0, with old 3.5.9 RCs and 1.x–2.x history | Legacy PwEevee source metadata, not Spotium v4 channel or release metadata. Branding tests pin the current PwEevee `iconURL` | Do not present them as v4 preview/stable channels. Owner decision needed on new identifiers, URLs, version entries and channel retirement; update branding tests only with that migration. No JSON feed was edited here |
| PwEevee stable history (`CHANGELOG.md` historical section and preserved legacy changelog) | Lists PwEevee v3.6.0, v3.6.1 and v3.6.2 as predecessor stable releases | Accurate historical records | Preserve as PwEevee history; never relabel them Spotium v4 releases |
| Documentation and website references | Current README/CHANGELOG/human docs now use Spotium v4 for the upcoming release and identify the existing test preview as not v4; historical PwEevee/Chroma research and Phase 19–21 snapshots retain their recorded 3.6.2 artifacts accurately | Docs previously let the existing `3.6.2`-tagged prerelease read as the current Spotium release | Keep new documentation on Spotium v4. The external `https://spotium.dpdns.org/` predecessor page is still offline and unchanged; there is no site source here |
| Issue template | Bug report placeholder was `3.6.2-dev.1` | Suggested the old preview as the example build identifier | Placeholder now shows the current development build `159` and explains that stable builds omit it; no app metadata changed |
| CI workflows (`.github/workflows/build-ipa.yml`, `validate.yml`, `cla.yml`) | Build workflow is manual only, read-only permissions, runs the fail-closed foundation gate, pins production channel, creates no release or upload and exits 3 on clean input. `validate.yml` runs read-only static checks on push/pull request with no secrets; the obsolete Chroma kit/patcher workflow and `chroma.pw/patcher.mjs` download path are removed | Build stays fail-closed at the foundation gate; CI is not an installation route and no release is published | Build 158 replaced the obsolete workflow and added the validator; keep action commits pinned and permissions read-only |

## What the documentation audit did not change

- That earlier audit made no change to `version.txt`, `tweak/Makefile`, `tweak/control`,
  `source-stable.json`, `source-beta.json`, `UpdateParser`, update channels, pipeline logic, app
  source, build configuration, tests or CI behaviour.
- The subsequent implementation migrated `version.txt` to `4.0.0` and added the v4 identity in the
  tweak, banner, About page and update page. `source-stable.json`, `source-beta.json`, update
  channels, parser policy (`UpdateParser`), pipeline logic and CI behaviour were not rewritten.
  The package metadata now builds as version `4.0.0` from `version.txt`.
- No tag, GitHub release, release edit, IPA, `.deb` or asset upload was published.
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
4. The release carries the public-alpha warning: you can use it daily, but it may be unstable,
   bugs and incomplete features are expected, and users should report any issues they
   encounter. It is for testing and feedback and is not an official stable release. The release
   must not claim device or Spotify runtime verification that has not happened.
5. Stable v4 remains blocked until the canonical foundation gate passes and the compatibility,
   verification and release requirements in [release-process.md](release-process.md) are met.
