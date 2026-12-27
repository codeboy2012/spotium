# Workflow: releases, IPA pipeline and update checks

Read [sensitive-subsystems.md](../references/sensitive-subsystems.md), the
[release process](../../docs/detailed/development/release-process.md),
[versioning and release identity](../../docs/detailed/development/versioning.md),
[planned repository transition](../../docs/detailed/development/repository-transition.md),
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
  and verification support it) are not guarantees. Describe a Spotium v4 development preview as
  a public alpha release usable daily that may be unstable, with bugs and incomplete features
  expected, for testing/feedback, not official stable, and users asked to report any issues.
- **Only `spotium` may be pushed**, and only when the user explicitly requests it. Never push to
  `pweevee` or `upstream`, and never rewrite history. The planned PwEevee → Spotium rename and
  `testing` branch mapping are described in
  [repository-transition.md](../../docs/detailed/development/repository-transition.md); they are
  not authorized by this workflow and remain unexecuted.
- **Do not weaken the foundation gate.** `scripts/pipeline.sh` runs `scripts/verify-foundation.py`
  in v4 mode. The current authorized environment lacks a buildable Chroma 9.2.4 foundation, so
  the gate is expected to exit 3 with 32/77 complete and 45 unmet. That failure is the correct
  fail-closed result.
- **The preview bypass is narrow and explicit.** `--development-preview` skips only the blocked
  foundation gate; it still requires Spotify 9.2.4, Pixie, publishable inputs and mandatory IPA
  verification. Output is an unsigned `-dev.<n>-unstable.ipa` that the builder signs. It has not
  been run inside Spotify or on a device and must not be published as a preview IPA or stable
  release.
- **Testing-only encrypted archive exception:** only when the owner explicitly authorizes that
  specific testing publication, a clearly marked testing prerelease on `codeboy2012/spotium` may
  carry one password-protected AES-256 ZIP containing a fresh development IPA. Never upload the
  plaintext IPA separately, never create a stable release, never describe an inherited 3.6.2
  build as official Spotium v4, and read the password only from
  `SPOTIUM_TEST_ARCHIVE_PASSWORD`. If the variable is missing, stop packaging and publishing. See
  the testing-only section in
  [release-process.md](../../docs/detailed/development/release-process.md). Synthetic update
  fixtures stay local and test-only; they are never GitHub releases or genuine statistics.
- **Spotify 9.2.4 only.** Pipeline and Pixie target selection refuse 9.2.8 and other versions.
  Do not add a profile or support claim without owner authorization and evidence.
- **Distribution remains unauthorized for normal builds** while provenance questions remain (see
  `COMMERCIAL-USE.md`, `NOTICE.md`, `outputs/licensing-redistribution-review.md`). Only the
  explicitly owner-authorized encrypted testing archive exception above may be published.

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
  and asset (`Spotium-4.0.0-dev.N-unstable.ipa`). Version metadata is now `4.0.0` (Build 158).
- A testing-only prerelease (`-testing` tag with an encrypted ZIP) is a separate category: the
  preview parser must reject it, and it must not be offered as an installable in-app update or
  counted as an official preview/stable release. Synthetic update fixtures under
  `harness/phase23/fixtures/` are local simulated data only; label any stats as simulated and
  never publish them or add them to genuine update statistics.
- GitHub Issues is enabled in this temporary testing repository with structured bug-report and
  feature-request forms; the README Support section points to them with the email fallback.
  Keep the four fixed navigation badges (Website, Documentation, Release, Contact) unchanged;
  the Issue forms live under the Support section, not as a navigation badge. Security reports
  remain email-only. After any future rename, recheck update endpoints, Issues settings and the
  testing raw-resource branch as required by the transition plan.

## If asked to cut a development preview

Only after explicit owner instruction: with a clean authorized 9.2.4 input, run the preview
pipeline locally and inspect its verifier output. Verify that a build labelled Spotium v4 uses
`version.txt` `4.0.0`, a matching preview build number and no stale `3.6.2` labels. Do not upload the resulting IPA to GitHub or create a release in this
repository unless the owner separately and explicitly authorizes that specific publish action.
Never attach a stable release, never reuse the `v3.6.2-dev.1-preview` tag, and record the true
asset/status metadata from GitHub rather than inventing availability. Confirm the compiled
warning says the build is a public alpha, permits daily use, and asks users to report issues,
and confirm the signing, IPA, Pixie, foundation, entitlement and compatibility safeguards remain
unchanged.
