# Changelog

This changelog describes user-visible changes for **Spotium v4**. Spotium has **no stable release**.
The upcoming Spotium v4 initial publication is intended to be a GitHub prerelease /
development preview; **no Spotium v4 prerelease has been published yet**. Existing release
metadata is visible on [GitHub Releases](https://github.com/codeboy2012/spotium/releases).
Testing-only encrypted prerelease archives and synthetic update fixtures are separate testing
categories: they are not Spotium v4 previews, stable releases or genuine release/update history.

## Release identity and targets

- **Upcoming release:** Spotium v4, planned version `4.0.0`. See
  [versioning and release identity](docs/detailed/development/versioning.md).
- **Initial publication:** GitHub prerelease / development preview. Target date:
  **24 December 2026**, only if repository, build and release checks are ready. It is not
  published yet.
- **Stabilization target:** before **31 December 2026**, only if testing and verification support
  it.
- **Official stable v4:** only after the foundation, compatibility and release verification
  requirements are satisfied. They are not met today: the foundation gate is blocked at 32 of 77
  required features complete and 45 unmet, no feature is verified in Spotify 9.2.4 or on a
  device, and distribution provenance questions remain.
- These dates are **targets, not guarantees**. A completed repository and documentation redesign
  (Phase 22) does not make an IPA release-ready, and a successful build does not mean the
  source-foundation gate has passed. A development preview is a public alpha release: you can use it
  daily, but it may be unstable and features may be incomplete; bugs and incomplete features are
  expected. It is for testing and feedback, is not an official stable release, and users should
  report any issues they encounter. A stable release is a more mature release for general use:
  it has completed stability, compatibility and release verification, has fewer known issues
  than development previews, and shows no internal development build numbers.

## Milestones kept separate

| Milestone | Status |
|---|---|
| Phase 22 — repository and documentation transformation | Documentation/presentation work only; not release-ready proof, no app behaviour change |
| Build 158 — repository cleanup and identity standardization (26 December 2026) | Metadata, docs, issue forms, labels, read-only CI and small source corrections; no release or IPA publication |
| Spotium v4 prerelease — initial development preview | **Not published**; target 24 December 2026 only if checks are ready |
| Stabilization — testing, bug fixes and compatibility verification | **Not complete**; target before 31 December 2026 only if results support it |
| Official stable Spotium v4 | **Not released**; mandatory foundation, compatibility and release gates have not passed |

## Planned work (not scheduled)

These items are planned for Spotium v4. They are not released, not part of any current preview, and carry no promised date:

- Complete the 77-requirement source-foundation contract (currently 32/77 complete, 45 unmet) and pass the fail-closed IPA pipeline.
- Record real Spotify 9.2.4 runtime and physical-device verification; none exists today.
- Clear distribution provenance and finish migrating legacy persisted identifiers and update-feed metadata to the v4 scheme (version and package metadata are now `4.0.0`).
- Publish a Spotium v4 development preview only after repository, build and release checks are ready and the owner authorizes that publication.

## Development previews (alpha)

### Published preview (earlier test build, not Spotium v4) — [`v3.6.2-dev.1-preview`](https://github.com/codeboy2012/spotium/releases/tag/v3.6.2-dev.1-preview) — 24 December 2026

GitHub metadata at publication: published 24 December 2026 at 06:46 UTC, prerelease, target
`main`, tagged `v3.6.2-dev.1-preview`, titled *Spotium 4.0.0 Development Preview (unstable,
temporary repository)*, with **no downloadable assets**. The tag and version line come from the
inherited PwEevee 3.6.2 baseline while the title mentions 4.0.0, so the metadata is inconsistent.
This entry is an earlier update-check test preview from the temporary repository; it is **not
Spotium v4**, not an official release and not a supported update channel. It added only a
temporary GitHub prerelease entry to test update discovery and asset validation without offering
a binary. Preview builds reject it as `missing_ipa_asset`. Its source snapshot predates the
unreleased work below.

#### Added

- A temporary GitHub prerelease entry for update discovery testing only; no app binary was attached.

#### Changed

- None.

#### Fixed

- None.

#### Removed

- None.

#### Security

- No binary was distributed. Preview update validation rejects the entry as missing its expected IPA asset.

#### Known Issues

- The release has no IPA asset, so preview update checks reject it and offer no update.
- It is not a Spotium v4 release and does not imply any Spotium v4 tag, version or date.

#### Compatibility

- Spotify 9.2.4 (build `920402656`) only; Spotify 9.2.8 is unsupported and fail-closed, and
  9.1.90 is a legacy reference only. Native look iOS 16+; Redesigned look iOS 18+.

### Unreleased development changes (alpha — may be unstable, not yet published)

Planned for Spotium v4; no Spotium v4 version, tag, publication date or availability is implied.
These user-visible changes were merged after the earlier test preview and are **not** part of
`v3.6.2-dev.1-preview`.

#### Added

- **Licences in the app:** a Licenses page shows Spotium's GPL-3.0 notice and the verbatim texts
  of bundled third-party components.
- **Per-song reverb room memory:** speed, pitch, reverb on/off, reverb amount and reverb room
  preset can be saved and restored per track (up to 500 tracks).
- **Lyric sources:** Spicy Lyrics, AMLL (via Vitrine), PetitLyrics, QQ Music, KuGou and Genius,
  alongside the existing providers; optional on-device translation with Apple Intelligence.
- **Player and appearance:** Game Mode, Clean shared links, Keep screen on, Hold cover for 2×
  speed, Hide Switch to video, tab-bar fade and mini-player artist overlay.
- **Bug reporting:** structured GitHub issue forms, a canonical label manifest and richer local
  diagnostic and crash metadata (build, Spotify, iOS, device).

#### Changed

- **Spotium v4 release identity:** current README, docs and release notes use Spotium v4 for the
  upcoming release and keep the earlier 3.6.2-line test preview separate from it. Internal version
  metadata migration was completed in Build 158.
- **Build 158 identity and repository cleanup:** `SG_VERSION` is `4.0.0`, the About identity derives
  from it, and legacy persisted identifiers, production feed URLs and signing help links stay
  unchanged as compatibility safeguards. The obsolete Chroma kit/patcher workflow was replaced
  with a read-only validation workflow and an explicit, fail-closed IPA build workflow; docs,
  issue forms, labels and the documentation validator were aligned.
- **Repository presentation (not app behaviour):** a human-first README with working navigation
  (Website, Documentation, Release, Contact), all 15 ShieldCN repository statistics badges, the
  Agent-friendly badge and a categorized simulator media gallery with provenance; clearer
  release-notes and status language that separates testing-repository restrictions, product
  limits and verification levels; the planned [repository transition plan](docs/detailed/development/repository-transition.md);
  and separate human docs (`docs/`), engineering detail (`docs/detailed/`) and agent guidance
  (`agents/`, with root `AGENTS.md` as a concise index).
- **Dependent settings:** rows controlled by another switch stay in place, dimmed and disabled,
  with an explanation and VoiceOver hint instead of disappearing.
- **Development previews (alpha):** update checks accept only explicitly marked Spotium prereleases
  from this repository with a validated IPA asset; the existing test preview has none and is
  rejected.
- **Documentation links and tooling:** moved-doc references, validators, feature-matrix output
  path and branding classifications were updated for the new layout.

#### Fixed

- **Lyrics timing:** out-of-order or overlapping lines, negative times, malformed timing entries
  and page splitting are handled more defensively.
- **Lyrics source failures:** a failed lyric-source request is not cached as “no lyrics”; a
  completed empty result is cached.
- **Licence integrity:** generated in-app licence texts are checked verbatim against the tracked
  licence files.
- **Preview isolation:** preview and production update caches, notice state and version
  comparisons no longer mix.
- **Accessibility and stability:** custom tab items and disabled settings cells expose
  accessibility labels and traits; karaoke source ownership is atomic; artwork helper tasks are
  cleared; privacy counters are batched; App Group path logging is private.
- **Honest ad-block wording:** the setting describes filtering app ad requests on this device
  rather than implying server-controlled Spotify ads are removed.

#### Removed

- The obsolete Chroma kit/patcher GitHub Actions workflow and its `chroma.pw/patcher.mjs`
  download path were removed. No user-facing product feature was removed; Chroma promotional
  content, Plus-gated entries and compiled reference IPA handling were already absent from
  maintained code.

#### Security

- Preview update checks stay fail-closed: only explicitly marked unstable `codeboy2012/spotium`
  prereleases with one validated HTTPS IPA asset are accepted; drafts, stable releases, unmarked
  prereleases, wrong repositories, missing assets and invalid URLs are rejected.
- In-app licence texts are generated verbatim from tracked files and checked; no signing material,
  credentials or decrypted Spotify inputs are committed.
- GitHub Actions use read-only default permissions, pinned action commits, no pull-request
  secrets and no release or upload step; issue forms warn users not to share private account data.
- No known unresolved security issue remains in these unreleased changes.

#### Known Issues

- **No Spotium v4 public installable build.** This temporary testing repository attaches no IPA
  to its only release. The predecessor PwEevee repository keeps historical public releases with
  IPA/.deb assets (21 releases, 44 assets, including `PwEevee-3.6.2.ipa`); those legacy builds
  are not Spotium v4. The canonical v4 IPA pipeline is blocked by the fail-closed foundation
  gate (32 of 77 required Chroma 1.2 features complete, 45 unmet), and distribution of compiled
  builds is not authorized while provenance questions remain.
- **No Spotium v4 prerelease or stable release exists.** This testing repository's only GitHub
  release entry is the earlier 3.6.2-line test preview with no IPA asset.
- **No device or Spotify runtime verification.** No feature has been verified inside Spotify 9.2.4
  or on a physical iPhone. Host, static and simulator checks do not prove runtime behaviour.
- **Features not available:** Chroma Plus/Hub/online Workshop, themes/Looks, tab-bar shaders, HDR,
  visualizer backgrounds, Sing/stem mixing, custom logo editors, Shazam recognition, ambient
  sounds, recap games and AutoMix parity.
- **Gesture zones are inert on Spotify 9.2.4** where a required host class is absent; head
  gestures and keyboard shortcuts remain unverified.
- **Pixie download lifecycle is unverified on a device** (initiation, progress, export, Offline
  Backup, offline-lyrics rendering, cleanup).
- **Local dev.3 artifacts only.** `outputs/Spotium-v4-dev.3-unsigned.ipa` and
  `outputs/Spotium-v4-dev.3-unstable.ipa` exist only on the maintainer's machine; they are not
  published, not attached to a release and not device-verified. Legacy persisted identifiers and
  production update feed URLs remain unchanged as compatibility safeguards.
- **Localisation is incomplete.** Spotium-owned UI strings are translated for 10 languages, but
  many hardcoded strings remain English-only; full internationalisation is future work.
- **The project website [spotium.dpdns.org](https://spotium.dpdns.org/) is currently an offline
  predecessor page**, not a Spotium download or update source.

#### Compatibility

- **Spotify 9.2.4** (build `920402656`) only. Spotify 9.2.8 is unsupported and fail-closed;
  Spotify 9.1.90 is a legacy reference only.
- **iOS 16+** for the Native look; **iOS 18+** for the Redesigned look (iOS 26+ uses Liquid Glass
  where available, iOS 18 uses dark material fallbacks); **iOS 17+** for Live Activity; **iOS 26+**
  for animated lock-screen artwork.
- No Spotium v4 release, publication date or IPA availability is implied.

## Stable releases (predecessor PwEevee — historical)

Spotium is the authorized successor to **PwEevee**. These were stable releases of the predecessor
repository, not Spotium v4 releases:

- **PwEevee v3.6.2** — 17 December 2026
- **PwEevee v3.6.1** — 16 December 2026
- **PwEevee v3.6.0** — 6 December 2026

The complete PwEevee release history and detailed entries are preserved in the
[legacy PwEevee changelog](docs/detailed/historical-development-reports/legacy-pweevee-changelog.md).
Older entries describe earlier features and paths and are not claims about the current Spotium
tree.
