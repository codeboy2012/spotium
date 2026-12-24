# Workflow: releases, IPA pipeline and update checks

Read [sensitive-subsystems.md](../references/sensitive-subsystems.md), the
[release process](../../docs/detailed/development/release-process.md),
[versioning and release identity](../../docs/detailed/development/versioning.md),
[packaging and installation](../../docs/detailed/architecture/packaging-and-installation.md),
[verification status](../../docs/detailed/verification/verification-status.md) and the
[licensing review](../../outputs/licensing-redistribution-review.md) before touching this area.

## Hard rules

- **No stable Spotium release exists and no Spotium v4 prerelease is published yet.** The
  upcoming release is **Spotium v4** (planned version `4.0.0`), not PwEevee `3.6.2`. Do not create
  a release, tag, IPA asset or download claim without explicit owner authorization and ready
  checks. Publish nothing here; never publish IPAs, `.deb` files or decrypted Spotify inputs.
- **Keep milestones and targets honest.** Phase 22 documentation work, the Spotium v4 prerelease,
  stabilization and official stable v4 are separate milestones. Date targets (24 December 2026
  for initial preview if checks are ready; before 31 December 2026 for stabilization if testing
  and verification support it) are not guarantees. Describe a preview as possibly unstable, for
  testing/feedback, not official stable and not suitable for everyday use.
- **Only `spotium` may be pushed**, and only when the user explicitly requests it. Never push to
  `pweevee` or `upstream`, and never rewrite history.
- **Do not weaken the foundation gate.** `scripts/pipeline.sh` runs `scripts/verify-foundation.py`
  in v4 mode. The current authorized environment lacks a buildable Chroma 9.2.4 foundation, so
  the gate is expected to exit 3 with 32/77 complete and 45 unmet. That failure is the correct
  fail-closed result.
- **The preview bypass is narrow and explicit.** `--development-preview` skips only the blocked
  foundation gate; it still requires Spotify 9.2.4, Pixie, publishable inputs and mandatory IPA
  verification. Output is an unsigned `-dev.<n>-unstable.ipa` that the builder signs. It has not
  been run inside Spotify or on a device and must not be published.
- **Spotify 9.2.4 only.** Pipeline and Pixie target selection refuse 9.2.8 and other versions.
  Do not add a profile or support claim without owner authorization and evidence.
- **Distribution remains unauthorized** while provenance questions remain (see
  `COMMERCIAL-USE.md`, `NOTICE.md`, `outputs/licensing-redistribution-review.md`).

## Update-channel isolation

Read [docs/guides/settings-reference.md](../../docs/guides/settings-reference.md) (update notes)
and run `python3 harness/phase20/test_static.py` and `python3 harness/phase21/test_static.py`
after any update-related edit.

- Production builds use the production PwEevee feed only; they never use `codeboy2012/spotium`
  or preview resources.
- Development-preview builds (`SG_DEVELOPMENT_PREVIEW=1`) use only
  `https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20` and accept only
  explicitly marked unstable Spotium prereleases from this repository with one validated expected
  IPA asset. Drafts, stable releases, unmarked prereleases, wrong repositories, missing assets and
  invalid asset names/URLs are rejected.
- Preview and production release caches, checked flags, notice state and version comparisons are
  separate keys. Never make a preview build read a production cache or vice versa.
- The existing GitHub prerelease is the earlier `v3.6.2-dev.1-preview` test entry (tag/version
  3.6.2 line, GitHub title currently mentions 4.0.0). It is **not Spotium v4**, has 0 assets, and
  must be rejected as a missing asset rather than offered. Its record is preserved: do not rename
  or delete it. A future v4 preview needs a new `v4.0.0-dev.N-preview` tag with matching version
  and asset (`Spotium-4.0.0-dev.N-unstable.ipa`), after the version migration.
- GitHub Issues is disabled; do not point users to issues for support.

## If asked to cut a development preview

Only after explicit owner instruction and after the version migration is complete: with a clean
authorized 9.2.4 input, run the preview pipeline locally and inspect its verifier output. Verify
that a build labelled Spotium v4 uses `version.txt` `4.0.0`, a matching preview build number and
no stale `3.6.2` labels. Do not upload the resulting IPA to GitHub or create a release in this
repository unless the owner separately and explicitly authorizes that specific publish action.
Never attach a stable release, never reuse the `v3.6.2-dev.1-preview` tag, and record the true
asset/status metadata from GitHub rather than inventing availability.
