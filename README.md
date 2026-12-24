<p align="center">
  <img src="assets/branding/AppIcon.appiconset/AppIcon-iphone-60x60@3x.png" width="96" alt="Spotium app icon">
</p>

<h1 align="center">Spotium</h1>

<p align="center">Spotium v4 — a feature rich iOS tweak for Spotify, built to enhance functionality, customization, and the overall listening experience.</p>

Spotium v4 is an open-source Theos tweak that adds its own interface, lyrics, audio effects and utilities to your own copy of Spotify on iPhone.

<p align="center">
  <a href="https://spotium.dpdns.org/"><img alt="Website" src="https://img.shields.io/badge/Website-spotium.dpdns.org-blue?style=flat-square"></a>
  <a href="docs/README.md"><img alt="Documentation" src="https://img.shields.io/badge/Documentation-Read-2ea44f?style=flat-square"></a>
  <a href="https://github.com/codeboy2012/spotium/issues"><img alt="Issues" src="https://img.shields.io/badge/Issues-disabled-lightgrey?style=flat-square"></a>
  <a href="mailto:codeboy2012@spotium.dpdns.org"><img alt="Contact" src="https://img.shields.io/badge/Contact-email-blue?style=flat-square"></a>
</p>

## Repository statistics

Badges load dynamically from shields.io (not hardcoded). GitHub Issues is disabled — use
[Support](#support). No public IPA; see
[status](#latest-release-and-current-development-status).

| Stars | Forks | Contributors |
|:--:|:--:|:--:|
| [![Stars](https://img.shields.io/github/stars/codeboy2012/spotium?style=flat-square&label=stars)](https://github.com/codeboy2012/spotium/stargazers) | [![Forks](https://img.shields.io/github/forks/codeboy2012/spotium?style=flat-square&label=forks)](https://github.com/codeboy2012/spotium/forks) | [![Contributors](https://img.shields.io/github/contributors/codeboy2012/spotium?style=flat-square&label=contributors)](https://github.com/codeboy2012/spotium/graphs/contributors) |

| Open Issues | Latest Release | License |
|:--:|:--:|:--:|
| [![Open Issues](https://img.shields.io/github/issues/codeboy2012/spotium?style=flat-square&label=open%20issues)](https://github.com/codeboy2012/spotium/issues) | [![Latest Release](https://img.shields.io/github/v/release/codeboy2012/spotium?include_prereleases&style=flat-square&label=latest%20release)](https://github.com/codeboy2012/spotium/releases) | [![License](https://img.shields.io/github/license/codeboy2012/spotium?style=flat-square&label=license)](LICENSE) |

## What Spotium is

Not affiliated with Spotify; distributes no Spotify binary or IPA. Spotium v4 is upcoming;
PwEevee 3.6.2 is history.

Choose **Redesigned** (iOS 18+) for a clean-sheet interface, or **Native** (iOS 16+) to keep
Spotify's screens with extra controls. Both share lyrics, audio effects, Pixie downloads, local
files, Web Player, stats and privacy tools. Spotium v4 does **not** unlock Premium or remove
server-side audio ads.

## Screenshots and screen recordings

Captured **24 December 2026** in an **iPhone 16e, iOS 26.3 Simulator harness** — **not Spotify
or a device**. Track names, artwork, lyrics and dock preview are fixtures; screens use real
source. [Provenance](assets/README.md).

| Player (simulator) | Lyrics (simulator) | Settings (simulator) |
|:--:|:--:|:--:|
| [![Player, simulator](assets/screenshots/player-look-simulator.jpg)](assets/recordings/player-lyrics-simulator.mp4) | [![Lyrics, simulator](assets/screenshots/player-lyrics-simulator.jpg)](assets/recordings/player-lyrics-simulator.mp4) | [![Settings, simulator](assets/screenshots/settings-home-simulator.jpg)](assets/screenshots/settings-home-simulator.jpg) |

| Lyrics style (simulator) | Vibrations (simulator) | Workshop (simulator) |
|:--:|:--:|:--:|
| [![Lyrics style, simulator](assets/screenshots/settings-lyrics-style-simulator.jpg)](assets/recordings/settings-lyrics-style-simulator.mp4) | [![Vibrations, simulator](assets/screenshots/settings-vibrations-simulator.jpg)](assets/screenshots/settings-vibrations-simulator.jpg) | [![Workshop, simulator](assets/screenshots/workshop-simulator.jpg)](assets/screenshots/workshop-simulator.jpg) |

**Recordings (simulator):** [player to lyrics](assets/recordings/player-lyrics-simulator.mp4)
(5 s) · [lyrics style](assets/recordings/settings-lyrics-style-simulator.mp4) (3 s). Native look
and Audio effects have no genuine capture yet. Legacy art and Chroma media are historical only.

## Feature overview

- **Available** — verified in Spotify. None yet.
- **Experimental** — source plus host/static/simulator checks; runtime/device verification pending.
- **In development** — partial or blocked by a missing Spotify contract.
- **Not currently available** — not implemented, blocked or unauthorized.

| Area | Status | Summary |
|---|---|---|
| Looks, settings, Workshop | Experimental | Two looks, settings, local content. |
| Player, lyrics, audio effects | Experimental | Player, lyrics, EQ, reverb, AutoEq. |
| Pixie, local files, Web Player, Live Activity | Experimental | Downloads, offline lyrics, local playback, web controls. |
| Privacy, flags, stats, haptics, gestures | Experimental / In development | Filtering, flags, stats, vibrations; gesture zones inert on 9.2.4. |
| Chroma Plus/Hub/cloud, public release | Not currently available | Not implemented or blocked; no public IPA. |

Nothing is ready for daily use; see [features](docs/features/README.md) and
[matrix](docs/detailed/verification/feature-matrix.md).

## How Spotium works

A Theos tweak (Objective-C and Logos) injected into a decrypted Spotify IPA you supply locally.
One stored look runs per launch. No Spotium account, backend or analytics exist; the optional Web
Player tunnel is started by you.

## Latest release and current development status

> **Temporary public repository for Spotium v4 development and internal testing. This repository exists to preview the project and test GitHub-dependent functionality such as update checks. It is not an official release, supported update channel, or stable distribution. This repository is temporary and is expected to be taken down when Spotium v4 is officially released.**

- **No stable Spotium release exists. Upcoming release: Spotium v4.** Initial development preview
  **not published yet**. Targets: 24 December 2026 if repository, build and release checks are
  ready; stabilization before 31 December 2026 if testing and verification support it. Dates are
  targets, not guarantees. It may be unstable, is for testing and feedback, is not an official
  stable release and is not for everyday use; development previews, not official releases.
  Official stable v4 requires all mandatory foundation, compatibility and release checks.
- **Earlier published test preview (not Spotium v4):** GitHub lists
  [`v3.6.2-dev.1-preview`](https://github.com/codeboy2012/spotium/releases/tag/v3.6.2-dev.1-preview)
  (24 December 2026), from the inherited 3.6.2 line, with **no downloadable IPA asset**. Preview
  update checks reject it.
- **The canonical v4 IPA build is blocked.** The fail-closed foundation gate reports **32 of 77**
  required Chroma 1.2 features complete and **45 unmet**; no authorized, buildable Chroma 9.2.4
  foundation exists.
- **No feature is verified in Spotify 9.2.4 or on a device.** See
  [verification status](docs/detailed/verification/verification-status.md).

## What's new

### Added
- Licenses page with verbatim third-party texts; simulator media gallery.

### Changed
- Dependent rows stay visible when disabled; new homepage, [changelog](CHANGELOG.md) and docs.

### Fixed
- Safer lyric timing and page splitting; per-song reverb-room memory.

### Removed
- None.

### Known Issues
- Gesture zones are inert on Spotify 9.2.4; Native look and Audio effects have no genuine capture yet; no runtime or device verification.

## Compatibility and requirements

Spotify **9.2.4** (build `920402656`) only; 9.2.8 is unsupported and fail-closed, 9.1.90 is
legacy reference. iOS 16+ Native; iOS 18+ Redesigned (iOS 26+ Liquid Glass); iOS 17+ Live
Activity; iOS 26+ animated lock-screen art. Building needs macOS, Xcode, Theos, GNU make, `ldid`,
`dpkg-deb`, `cyan`, Python 3 with Pillow; Rust 1.86+ optional. See
[compatibility](docs/compatibility.md).

## Getting started and installation availability

**No ready-to-install public build exists.** No installable file is on GitHub Releases;
[spotium.dpdns.org](https://spotium.dpdns.org/) is an offline predecessor page, **not** a
Spotium download source. See [getting started](docs/getting-started.md), [FAQ](docs/faq.md) and
[compatibility](docs/compatibility.md).

- **Build from source:** [setup](docs/detailed/development/setup.md) and
  [building](docs/detailed/development/building.md). Tweak builds with Theos; the canonical IPA
  pipeline is blocked by the gate.
- **Maintainers with clean decrypted 9.2.4 input** may run
  `scripts/pipeline.sh <path-to-9.2.4.ipa> --development-preview`: skips only the blocked gate,
  emits an unsigned unstable IPA, publishes nothing; not run in Spotify or on a device.
- **Never commit** certificates, profiles, `.signing.env` or decrypted IPAs; no binaries are published.

## Contributing and support

### Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md), [setup](docs/detailed/development/setup.md),
[adding a feature](docs/detailed/development/adding-a-feature.md) and
[testing](docs/detailed/development/testing.md). PRs accept the [CLA](CLA.md), keep layers, add
focused tests, state what ran and never claim device verification. No IPAs, build outputs,
signing material or unauthorized assets. See [commercial use](COMMERCIAL-USE.md).

### Support

Issues are disabled. Email **codeboy2012@spotium.dpdns.org** with iOS/Spotify versions, build id
and steps. Never send signing material, credentials or decrypted IPAs.
[SECURITY.md](SECURITY.md) · [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) ·
[Releases](https://github.com/codeboy2012/spotium/releases). Website:
[spotium.dpdns.org](https://spotium.dpdns.org/) — offline predecessor page, **not** a
Spotium download source. Lineage: [PwEevee](https://github.com/codeboy2012/PwEevee),
[skopevoj/spoti.pw](https://github.com/skopevoj/spoti.pw).

## Acknowledgements and licensing

Built on **PwEevee**, **Pixie 1.5 / Vitrine-Pixie**, historical **Chroma / spoti.pw**,
**libbs2b**, **WDL EEL2**, **stb_vorbis**, **AutoEq** and **Cloudflare Quick Tunnel**. No Chroma
binaries or assets. See [third-party components](docs/detailed/licensing-and-provenance/third-party-components.md)
and [NOTICE.md](NOTICE.md).

## License

The root [LICENSE](LICENSE) is the **GNU General Public License version 3.0** (GPL-3.0), matching
`vendor/vitrine-pixie/LICENSE`; new Spotium code is GPL-3.0 unless stated otherwise.

**Spotium is an authorized successor project to PwEevee.** The predecessor's copyright holder
grants additional permission for eligible PwEevee code only; this is not a general relicensing,
and third-party components keep their licences. See [NOTICE.md](NOTICE.md) and
[COMMERCIAL-USE.md](COMMERCIAL-USE.md). Provenance questions mean **compiled-build distribution
is not yet authorized**. Not legal advice; not affiliated with Spotify.
