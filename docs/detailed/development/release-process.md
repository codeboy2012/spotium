# Release process

**No release is authorized or ready.** This page describes the intended process only so future
maintainers know what must be true before anything is published. Phases 5–8 did not create a
release, tag, changelog version bump or distribution artifact.

## Current gate status

| Gate | Status | Evidence |
|---|---|---|
| Licence/redistribution decision | **Partially resolved; distribution still not authorized** | Phase 11 aligned root `LICENSE` to GPL-3.0 (owner-approved) to match Pixie/Vitrine; remaining provenance questions remain open. See [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md), `outputs/phase11-completion-report.md` |
| Accepted foundation IPA | **Blocked** | Clean 9.2.4 reference exists under `~/Downloads/SpotifyIPAs/` but `scripts/verify-foundation.py` refuses it by policy (exit 3); no authorized buildable Chroma 9.2.4 foundation exists (compiled-only exit 5). See `outputs/phase11-completion-report.md` |
| Reproducible full pipeline build | **Blocked** | Cannot pass the foundation gate; Pixie build and `verify-pixie.py` therefore cannot run |
| Device verification of user features | **Not done** | No signed IPA installed; checklists `outputs/spotium-v4-test-plan.md` and `docs/detailed/spotify-compatibility/spotify-924-device-validation.md` are unexecuted |
| Docs/CI checks | Passing for host/static checks | `outputs/test-results.md` §13 |
| Version choice | Not made | `version.txt` stays `3.6.2`; no version bump is implied by Phase 8 |

## Intended release gates (in order)

1. **Resolve remaining provenance and licensing.** The root `LICENSE` is now GPL-3.0 (Phase 11,
   owner-approved). Before distribution, resolve the remaining provenance questions recorded in
   [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md) (Chroma-derived rights, the Pixie 1.5 source delta,
   AutoFLEX), prepare the complete corresponding-source and notice bundle, and obtain any required
   legal review. Do not mix this into feature work; it needs explicit owner approval. Until then,
   do not distribute binaries.
2. **Obtain an accepted buildable foundation.** Supply an authorized, buildable Chroma 9.2.4
   foundation (source or source-carrying kit) that `scripts/verify-foundation.py <ipa> --mode v4`
   accepts, or obtain an explicit owner decision that changes the v4 gate contract. Keep reference
   IPAs unmodified and out of commits.
3. **Build and verify the canonical IPA.** Run `scripts/pipeline.sh` with Pixie on; require
   `verify-pixie.py` success and extension builds. Record the exact commands, package hash and IPA
   hash in `outputs/test-results.md`.
4. **Device validation.** Sign with a matching profile and install on a physical device. Run the
   two device checklists against Spotify 9.2.4 and record device model, iOS version, Spotify build,
   package/IPA hashes, steps and outcomes. Update `docs/detailed/verification/verification-status.md` and only
   the feature statuses justified by real results. Any failed or partial result stays recorded.
5. **Freeze scope.** Update `CHANGELOG.md` with only verified release history for the chosen
   version; bump `version.txt` and metadata consistently only at this point. Update the README
   status/limitations and feature docs so they match the tested build. Keep `Unreleased` notes for
   unshipped work.
6. **Checks.** Run all host suites, `harness/phase7`, `harness/pixie`, `harness/vitrine`,
   `check-layers.sh`, branding audit self-test and quiet run, docs validation, feature-matrix
   `--check`, and CI workflows that can run without secrets. CI's `build-ipa.yml` must use the
   foundation gate and must not bypass it.
7. **Owner-authorized publication.** Only with explicit owner instruction: create a signed tag
   and GitHub release with the verified artifact/checksum and changelog entry. Follow
   `SECURITY.md` and the CLA/authorship records. Never publish from a working tree that still has
   failing required checks or unresolved licence obligations.
8. **Post-release record.** Record the release commit/tag, hashes, verification evidence and any
   known regressions in the implementation record and changelog. Do not rewrite history.

## What must not happen

- No stable/public framing of an untested development build.
- No publishing binaries while provenance questions or the foundation blocker are unresolved.
- No “release” created from the working tree as it stands (uncommitted Phase 5–10 changes,
  foundation-blocked pipeline, no device evidence).
- No fake screenshots, changelog entries for unshipped versions, or compatibility claims.
- No history rewrite to tidy release history; use normal additive workflow with explicit owner
  approval for any tag/push.

## Related documents

- [Building](building.md)
- [Testing](testing.md)
- [Verification status](../verification/verification-status.md)
- [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md)
- [CHANGELOG.md](../historical-development-reports/legacy-pweevee-changelog.md)
