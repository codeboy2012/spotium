# Release process

**No Spotium stable release is authorized or ready, and no Spotium v4 prerelease has been
published.** This page describes release identity, the v4 versioning scheme and the gates that
must pass before anything is published. See [versioning and release identity](versioning.md) for
the full metadata audit and migration work.

## Release identity and milestones

- **Project:** Spotium. **Upcoming release:** **Spotium v4**, planned version `4.0.0`.
  `3.6.2` is the historical PwEevee baseline, not the upcoming Spotium version identity.
- **Initial publication:** GitHub prerelease / development preview. Target date: **24 December
  2026**, only if repository, build and release checks are ready. **Not published yet.**
- **Stabilization target:** before **31 December 2026**, only if testing and verification support
  it. Do not promise stability by that date.
- **Official stable v4:** only after the mandatory foundation, compatibility and release
  verification requirements pass.
- **Dates are targets, not guarantees.** Never record a milestone as complete before the
  corresponding checks and publication (if any) exist.
- A Spotium v4 development preview is a public alpha release: you can use it daily, but it may
  be unstable and features may be incomplete; bugs and incomplete features are expected. It is
  for testing and feedback, is not an official stable release, and users should report any
  issues they encounter.

Milestones stay separate:

| Milestone | Status | Meaning |
|---|---|---|
| Phase 22 — repository and documentation transformation | Documentation/presentation work complete (first pass committed; final badge/gallery/report pass follows); not release-ready proof | Human/developer/agent docs, README, media, validation, reports; no app behaviour change |
| Spotium v4 prerelease | **Not published**; target 24 December 2026 if checks are ready | Initial development-preview publication |
| Stabilization | **Not complete**; target before 31 December 2026 if testing/verification support it | Testing, bug fixes and compatibility verification |
| Official stable v4 | **Not released**; mandatory gates have not passed | Stable release after every gate below |

A completed README or documentation redesign does not mean the IPA is release-ready. A
successful build does not mean the source-foundation gate has passed.

## Planned Spotium v4 version and tag scheme

| Purpose | Version (`version.txt`) | GitHub tag | Expected asset |
|---|---|---|---|
| Current Spotium v4 development preview | `4.0.0`, preview build `174` (`4.0.0-dev.174`) | `v4.0.0-dev.174-preview` | `Spotium-4.0.0-dev.174-unstable.ipa` |
| Later Spotium v4 development previews | `4.0.0`, preview build `N` (`4.0.0-dev.N`, for example 1, 3, 160) | `v4.0.0-dev.N-preview` | `Spotium-4.0.0-dev.N-unstable.ipa` |
| Official stable Spotium v4 | `4.0.0` | `v4.0.0` | Only after all gates and explicit authorization |

The existing preview parser accepts the `v<major>.<minor>.<patch>-dev.<n>-preview` tag form by
code inspection. `version.txt` must hold `4.0.0` before a v4 build is made. For pipeline previews
set `SG_DEV_BUILD` (positive integer, default `174`, or `SG_DEVELOPMENT_PREVIEW_BUILD` when only
that variable is set); the pipeline names the asset from it and passes it to the tweak build as
`SG_DEVELOPMENT_PREVIEW_BUILD`. The `tweak/Makefile` default and the `SGVersion.h` / `UpdateParser.m`
fallbacks are also `174`, so the preview display is `Spotium v4 · Development Build 174`. If
`SG_DEV_BUILD` and `SG_DEVELOPMENT_PREVIEW_BUILD` are both set and disagree, the pipeline refuses
instead of silently overwriting one. The preview build number must match the tag, asset name and
compiled version. Stable builds do not expose a development build number. Never reuse a preview
number or the existing `v3.6.2-dev.1-preview` tag. Publication requires a new, distinct release;
do not rename or delete existing release records to make them fit v4.

## Current gate status

Checked 24 December 2026. Canonical facts: [status-facts.json](../verification/status-facts.json).

| Gate | Status | Evidence |
|---|---|---|
| Licence/redistribution decision | **Distribution not authorized** | Phase 11 aligned root `LICENSE` to GPL-3.0 (owner-approved) to match Pixie/Vitrine; remaining provenance questions (Chroma-derived rights, Pixie 1.5 source delta, AutoFLEX) remain open. See [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md) and `outputs/licensing-redistribution-review.md` |
| Accepted foundation IPA / source-foundation contract | **Blocked — 32/77 complete, 45 unmet** | Clean 9.2.4 reference exists under `~/Downloads/SpotifyIPAs/` but `scripts/verify-foundation.py` refuses it by policy (exit 3); compiled-only Chroma returns exit 5 and no authorized buildable Chroma 9.2.4 foundation exists. `verify-source-foundation.py` is BLOCKED (exit 3). See `outputs/phase11-completion-report.md` and `outputs/phase21-remaining-blockers.md` |
| Reproducible full pipeline build | **Blocked** | Cannot pass the foundation gate; Pixie build and `verify-pixie.py` therefore cannot run in the canonical path |
| Device verification of user features | **Not done** | 0 features verified in Spotify 9.2.4 or on a device; no signed IPA installed; device checklists are unexecuted |
| Docs/CI checks | Host/static checks pass | Documentation validator, branding audit, static harnesses and regression suite are host-only evidence; they do not verify app runtime |
| Version choice | **Migrated to `4.0.0` in Build 158** | Upcoming release is Spotium v4; `version.txt`, `SG_VERSION` and package metadata are `4.0.0`. Legacy persisted identifiers and production feed URLs stay unchanged as compatibility safeguards; published preview tags still remain distinct |
| Published GitHub release (this testing repository) | **One earlier test preview, 0 assets; not Spotium v4** | `v3.6.2-dev.1-preview` published 24 December 2026 06:46 UTC, prerelease, titled *Spotium 4.0.0 Development Preview (unstable, temporary repository)*; tag/title mismatch; rejected by preview update checks as `missing_ipa_asset`. The predecessor PwEevee repository separately keeps 21 historical public releases with 44 assets (30 IPA, 12 `.deb`, 1 Markdown report, 1 `SHA256SUMS.txt`); those legacy builds are not Spotium v4. Preserve both records |

## Intended gates

### Prerequisites for an initial Spotium v4 development preview

A prerelease skips only the canonical foundation acceptance for building. It does not bypass
licensing, compatibility, verification or publication authorization:

1. **Distribution clearance or explicit preview authorization.** Resolve provenance questions or
   obtain explicit owner authorization for that specific preview publication; until then
   distribution of compiled builds remains unauthorized.
2. **Version metadata verified for the build.** `version.txt` is `4.0.0`; choose and record the
   preview build number, and verify display/designation strings, package/plist metadata,
   About/update UI, tag, asset name and checksums match the v4 scheme. Legacy persisted
   identifiers and feed URLs stay as compatibility safeguards until separately migrated.
3. **Ready repository, build and release checks.** Use an authorized clean decrypted Spotify 9.2.4
   input and the explicit `--development-preview` path; keep Pixie required, refuse 9.2.8, run
   mandatory `verify-ipa.py`, `check-publishable.sh` and preflight checks, and verify the compiled
   preview parser rejects the zero-asset earlier test preview.
4. **Honest preview metadata.** Mark the GitHub release `prerelease=true`, use the v4 title/tag,
   state that it is a public alpha release: users can use it daily, it may be unstable, and bugs
   and incomplete features are expected; it is for testing and feedback, is not an official
   stable release, and users should report any issues they encounter. Record only checks that
   actually ran. Do not claim Spotify runtime or device verification.
5. **Owner-authorized publication.** Publish a release or asset only when the owner explicitly
   authorizes that specific action. No preview publication is authorized by this page.

### Testing-only encrypted prereleases and synthetic update fixtures

These categories are separate from official releases and development previews. None of them is a
Spotium v4 preview, a stable release or evidence of device/runtime verification.

| Category | Where | Identity and content | Update and statistics handling |
|---|---|---|---|
| Official Spotium release | Canonical Spotium repository after the planned rename | Stable, fully verified release after every gate; none exists today | Production stable-only channel; never hosted in the temporary testing repository |
| Development preview | `codeboy2012/spotium` temporary repository | Public-alpha prerelease tag `vX.Y.Z-dev.N-preview`, body marker `Spotium development preview (unstable)`, exactly one validated `Spotium-X.Y.Z-dev.N-unstable.ipa` asset | Accepted by the preview parser only when every tag, repository, marker, URL, asset and digest rule passes. No Spotium v4 preview is published; `v3.6.2-dev.1-preview` has no asset and is rejected as `missing_ipa_asset` |
| Testing-only prerelease | `codeboy2012/spotium` temporary repository only | Clearly identified testing prerelease (for example tag `v4.0.0-dev.1-testing`, title `Spotium v4 — Encrypted Development Testing Build`) carrying exactly one password-protected AES-256 ZIP named `Spotium-v4-Development-Preview-Testing.zip` that contains one development IPA. Marked experimental, temporary, not official and not for everyday use; password is never disclosed. A historical testing build made before the Build 158 version migration may still contain inherited 3.6.2 source metadata and must not be described as an official Spotium v4 build. | Not an installable update feed: the preview parser rejects the `-testing` tag and ZIP asset, and testing-channel builds disable update checks. Never a stable release. Each test entry is separate from genuine release counts |
| Synthetic update fixture | Local test harness only, `harness/phase23/fixtures/` | Clearly labelled `SIMULATED TEST DATA — NOT A REAL SPOTIUM RELEASE`; preview-shaped JSON for parser, ordering, missing/invalid metadata, duplicate and statistics tests | Never uploaded or published as a GitHub release. Excluded from genuine release/update statistics; test output must be labelled simulated. The preview parser can parse preview-shaped fixture entries; the production parser rejects every prerelease/test entry |

Encrypted testing archive process (owner-authorized testing only; no password value is ever written
to docs, scripts, metadata or logs):

1. Build from current source with `scripts/pipeline.sh <clean-9.2.4.ipa> --development-preview` and
   keep every verifier and Pixie requirement active. Never reuse or rename a stale IPA as a new
   build.
2. Run the applicable IPA, Pixie, preview-metadata and update-isolation verifiers and record the
   artifact SHA-256, size, source commit and remaining foundation blockers.
3. Set `SPOTIUM_TEST_ARCHIVE_PASSWORD` in the environment. If it is missing, stop before packaging
   or publishing; never invent, hardcode or print a password.
4. Package with `harness/phase23/package_encrypted_archive.py package <ipa>
   outputs/Spotium-v4-Development-Preview-Testing.zip` (requires `pyzipper`). The helper enforces
   the exact archive filename, writes genuine WinZip AES-256 (AE-2, method 99, key strength 3),
   and verifies the temporary archive (no-password and wrong-password opens fail, the configured
   password opens it, extracted bytes match the recorded IPA SHA-256) before atomically renaming
   it to the final filename. Any failed verification removes the temporary archive and leaves no
   final file. It prints only verification booleans and hashes, never the password.
5. Upload only the encrypted ZIP to a new, clearly marked prerelease on `codeboy2012/spotium`; check
   the tag does not already exist, upload no plaintext IPA, create no stable release and leave the
   historical `v3.6.2-dev.1-preview` release untouched.
6. Download the published ZIP into a temporary directory and independently verify repository,
   tag, prerelease status, single asset, asset size, archive SHA-256, AES-256 headers and extracted
   IPA SHA-256, and confirm no plaintext IPA was published. Only then update human release-status
   documents and the report.

Synthetic update fixtures test update discovery, version comparison, release ordering, prerelease
identification, asset metadata, availability, duplicate handling, missing/invalid metadata and
release/update counts without touching GitHub. Their statistics are always reported as
simulated and are never added to genuine production or preview update statistics.

### Official stable v4 gates (in order)

1. **Resolve remaining provenance and licensing.** Root `LICENSE` is GPL-3.0 (Phase 11,
   owner-approved). Before stable distribution, resolve the remaining provenance questions in
   [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md), prepare the complete corresponding-source and
   notice bundle, and obtain any required legal review. Do not mix this into feature work.
2. **Obtain an accepted buildable foundation.** Supply an authorized, buildable Chroma 9.2.4
   foundation (source or source-carrying kit) that `scripts/verify-foundation.py <ipa> --mode v4`
   accepts and that satisfies the 77-requirement source contract, or obtain an explicit owner
   decision that changes the v4 gate contract. Keep reference IPAs unmodified and out of commits.
   The current 32/77 complete, 45 unmet result is a failure, not a partial pass.
3. **Build and verify the canonical IPA.** Run `scripts/pipeline.sh` with Pixie on; require
   `verify-pixie.py` success and extension builds, then pass `verify-ipa.py` and
   `check-publishable.sh`. Record the exact commands, package hash and IPA hash in
   `outputs/test-results.md`.
4. **Device validation.** Sign with a matching profile and install on a physical device. Run the
   device checklists against Spotify 9.2.4 and record device model, iOS version, Spotify build,
   package/IPA hashes, steps and outcomes. Update
   `docs/detailed/verification/verification-status.md` and only the feature statuses justified by
   real results. Any failed or partial result stays recorded.
5. **Freeze scope and migrate version metadata.** Set `version.txt` to `4.0.0` (already done only
   as part of release work, not in docs edits), verify every derived version/package/update/UI
   string, update `CHANGELOG.md` with only verified release history for v4, and update README
   status/limitations and feature docs to match the tested build. Keep `Unreleased` notes for
   unshipped work.
6. **Checks.** Run all host suites, `harness/phase7`, `harness/pixie`, `harness/vitrine`,
   `check-layers.sh`, branding audit self-test and quiet run, docs validation, feature-matrix
   `--check`, and CI workflows that can run without secrets. CI's `build-ipa.yml` must use the
   foundation gate and must not bypass it.
7. **Owner-authorized publication.** Only with explicit owner instruction: create a signed tag
   (`v4.0.0`) and GitHub release with the verified artifact/checksum and changelog entry. Follow
   `SECURITY.md` and the CLA/authorship records. Never publish from a working tree that still has
   failing required checks or unresolved licence obligations.
8. **Post-release record.** Record the release commit/tag, hashes, verification evidence and any
   known regressions in the implementation record and changelog. Do not rewrite history.

## What must not happen

- No stable/public framing of an untested development build.
- No separating a preview from its public-alpha warning: daily use is allowed, but bugs and incomplete features are expected and users must be asked to report issues.
- No publishing binaries while provenance questions or the foundation blocker are unresolved
  unless a specific preview publication has been explicitly authorized after clearance.
- No claiming that stable v4 readiness or stabilization by 31 December 2026 is guaranteed.
- No rewriting historical PwEevee 3.6.2/3.6.1/3.6.0 records as Spotium v4 releases, and no
  renaming or deleting the earlier `v3.6.2-dev.1-preview` test entry.
- No fake screenshots, changelog entries for unshipped versions, or compatibility claims.
- No history rewrite to tidy release history; use normal additive workflow with explicit owner
  approval for any tag/push.

## Related documents

- [Versioning and release identity](versioning.md)
- [Planned repository transition](repository-transition.md)
- [Building](building.md)
- [Testing](testing.md)
- [Verification status](../verification/verification-status.md)
- [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md)
- [Current changelog](../../../CHANGELOG.md)
- [Legacy PwEevee changelog](../historical-development-reports/legacy-pweevee-changelog.md)
