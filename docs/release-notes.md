# Release notes

## Release identity

Spotium's upcoming release is **Spotium v4** (planned version `4.0.0`). Spotium has **no stable
release**, and **no Spotium v4 prerelease has been published yet**. This temporary testing
repository's only GitHub release is an earlier test preview from the inherited PwEevee 3.6.2
version line; it is **not Spotium v4**. The predecessor PwEevee repository keeps historical public
releases with IPA/.deb assets (21 releases, 44 assets); those legacy builds are not Spotium v4.

## Targets (not guarantees)

- **Initial publication:** a GitHub prerelease / development preview. The target date is
  **24 December 2026**, only if repository, build and release checks are ready.
- **Stabilization target:** before **31 December 2026**, only if testing and verification support
  it.
- **Official stable v4:** only after the actual foundation, compatibility and release
  verification requirements are satisfied.

These dates are targets, not guarantees. A preview may be unstable, is intended for testing and
feedback, is not an official stable release and is not for everyday use. Completing the repository
and documentation redesign does not mean the IPA is release-ready. A successful build does not
mean the source-foundation gate has passed.

## Current status

- **Spotium v4 prerelease:** **not published**. No Spotium v4 tag, release or IPA exists.
- **Testing-only encrypted archives:** a separate testing category, not a Spotium v4 preview or
  auto-update. When present on this temporary repository, a clearly marked testing prerelease
  carries only a password-protected AES-256 ZIP for internal testing, never a plaintext IPA or
  stable release. Local synthetic update fixtures are labelled simulated and never count as
  releases.
- **Canonical v4 IPA build:** **blocked** by the fail-closed foundation gate — 32 of 77 required
  Chroma 1.2 features complete, 45 unmet. Distribution is not authorized while provenance
  questions remain. See [compatibility](compatibility.md) and [getting started](getting-started.md).
- **Verification:** no feature has been verified inside Spotify 9.2.4 on a physical device. See
  [verification status](detailed/verification/verification-status.md).
- **Version migration:** internal version metadata is still the inherited `3.6.2` baseline.
  Moving it to the v4 scheme (`4.0.0`, tag `v4.0.0-dev.1-preview` for a preview) is pending
  release work; no app or build constant was changed by documentation work. See
  [versioning and release identity](detailed/development/versioning.md).

## Milestones kept separate

| Milestone | Status |
|---|---|
| Repository and documentation transformation | Documentation/presentation work only; not release-ready proof |
| Spotium v4 prerelease — initial development preview | **Not published**; target 24 December 2026 only if checks are ready |
| Stabilization — testing, bug fixes and compatibility verification | **Not complete**; target before 31 December 2026 only if results support it |
| Official stable Spotium v4 | **Not released**; mandatory gates have not passed |

## Unreleased work planned for Spotium v4 (not published)

No Spotium v4 version, tag, publication date or availability is implied. These changes were
merged after the earlier test preview and are not part of `v3.6.2-dev.1-preview`.

**Added**

- In-app Licenses page showing Spotium's GPL-3.0 notice and verbatim bundled third-party texts.
- Per-song memory now saves and restores the reverb room preset with speed, pitch and reverb.

**Changed**

- Repository documentation is split into human guides, detailed engineering references and agent
  instructions; the README is a short project homepage with a simulator media gallery.
- Current user-facing material uses Spotium v4 for the upcoming release and keeps the earlier
  3.6.2-line test preview separate.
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

- No Spotium v4 public IPA exists (legacy PwEevee releases remain public but are not v4); the
  canonical pipeline is blocked (32/77 complete, 45 unmet).
- No feature is verified in Spotify 9.2.4 or on a device.
- Remaining provenance questions block distribution of compiled builds.
- Internal version/package metadata migration to the v4 scheme is not done yet.

**Compatibility**

- Spotify 9.2.4 only; 9.2.8 is unsupported and fail-closed. Native look iOS 16+; Redesigned look
  iOS 18+; Live Activity iOS 17+; animated lock-screen artwork iOS 26+.

## Earlier published test preview (not Spotium v4)

[`v3.6.2-dev.1-preview`](https://github.com/codeboy2012/spotium/releases/tag/v3.6.2-dev.1-preview)
was published 24 December 2026 at 06:46 UTC; prerelease; zero downloadable assets. Its tag and
version line are 3.6.2, while its GitHub title currently says *Spotium 4.0.0 Development Preview
(unstable, temporary repository)*. That mismatch comes from its origin as an update-check test
entry before the v4 versioning migration. It is **not Spotium v4**, not a stable release and not a
supported update channel; preview builds reject it as missing the expected IPA asset. Its source
snapshot predates the unreleased work above. For the structured history, including this test
preview and the preceding stable PwEevee releases, see [CHANGELOG.md](../CHANGELOG.md). The full
predecessor history is preserved in the
[legacy PwEevee changelog](detailed/historical-development-reports/legacy-pweevee-changelog.md).
