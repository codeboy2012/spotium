# Workflow: releases, IPA pipeline and update checks

Read [sensitive-subsystems.md](../references/sensitive-subsystems.md), the
[release process](../../docs/detailed/development/release-process.md), [packaging and installation](../../docs/detailed/architecture/packaging-and-installation.md),
[verification status](../../docs/detailed/verification/verification-status.md) and the
[licensing review](../../outputs/licensing-redistribution-review.md) before touching this area.

## Hard rules

- **No stable Spotium release exists.** Do not create a stable release, tag, IPA asset or
  download claim. Do not publish IPAs, `.deb` files or decrypted Spotify inputs.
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
- The current GitHub prerelease has no IPA asset; it must be rejected as a missing asset rather
  than offered. GitHub Issues is disabled; do not point users to issues for support.

## If asked to cut a development preview

Only after explicit owner instruction, with a clean authorized 9.2.4 input, run the preview
pipeline locally and inspect its verifier output. Do not upload the resulting IPA to GitHub or
create a release in this repository unless the owner separately and explicitly authorizes that
specific publish action. Never attach a stable release, and record the true asset/status metadata
from GitHub rather than inventing availability.
