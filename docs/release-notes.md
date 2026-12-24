# Release notes

## Current status

- **Spotium stable release:** none. No stable Spotium build has been produced or authorized.
- **Published development preview (unstable):** GitHub lists one release,
  [`v3.6.2-dev.1-preview`](https://github.com/codeboy2012/spotium/releases/tag/v3.6.2-dev.1-preview),
  published 24 December 2026 at 06:46 UTC, titled *Spotium 4.0.0 Development Preview (unstable,
  temporary repository)*, with zero downloadable assets. Check
  [GitHub Releases](https://github.com/codeboy2012/spotium/releases) for live metadata.
- **Unreleased work:** changes merged after that publication are listed under **Unreleased**
  below and in [CHANGELOG.md](../CHANGELOG.md). They are not in the published preview.
- **Canonical v4 IPA build:** blocked by the fail-closed foundation gate — 32 of 77 required
  Chroma 1.2 features complete, 45 unmet. Distribution is not authorized while provenance
  questions remain.
- **Verification:** no feature has been verified inside Spotify 9.2.4 on a physical device. See
  [verification status](detailed/verification/verification-status.md) and the
  [feature matrix](detailed/verification/feature-matrix.md).

## Unreleased development changes (unstable, not yet published)

**Added**

- In-app Licenses page showing Spotium's GPL-3.0 notice and verbatim bundled third-party texts.
- Per-song memory now saves and restores the reverb room preset with speed, pitch and reverb.

**Changed**

- Repository documentation is split into human guides, detailed engineering references and agent
  instructions; the README is a short project homepage with a simulator media gallery.
- Documentation and presentation changes do not alter app behaviour or feature status.

**Fixed**

- Dependent settings rows stay visible, explain why they are disabled and cannot be changed while
  their controlling switch is off.
- Out-of-order, overlapping and malformed lyric timing is handled defensively; failed source
  requests are not cached as “no lyrics”.
- Licence texts are generated verbatim from tracked files and checked in tests.

**Removed**

- Nothing user-facing was removed in these unreleased changes.

**Known issues**

- No public IPA exists; the canonical pipeline is blocked (32/77 complete, 45 unmet).
- No feature is verified in Spotify 9.2.4 or on a device.
- Remaining provenance questions block distribution of compiled builds.

**Compatibility**

- Spotify 9.2.4 only; 9.2.8 is unsupported and fail-closed. Native look iOS 16+; Redesigned look
  iOS 18+; Live Activity iOS 17+; animated lock-screen artwork iOS 26+.

## Published preview — v3.6.2-dev.1-preview (unstable)

Published 24 December 2026 at 06:46 UTC; prerelease; zero downloadable assets. This GitHub release
is an update-check test entry for the temporary repository, with the temporary-repository notice
and an explanation that preview builds reject it as missing the expected IPA asset. It is not a
stable release or supported update channel, and its source snapshot predates the unreleased work
above. Production builds never expose it.

For the structured history, including the published preview and the preceding stable PwEevee
releases, see [CHANGELOG.md](../CHANGELOG.md). The full predecessor changelog is preserved in
[legacy PwEevee changelog](detailed/historical-development-reports/legacy-pweevee-changelog.md).
