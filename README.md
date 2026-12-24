<p align="center">
  <img src="docs/icon.png" width="96" alt="Spotium app icon">
</p>

<h1 align="center">Spotium</h1>

<p align="center">A feature rich iOS tweak for Spotify, built to enhance functionality, customization, and the overall listening experience.</p>

<p align="center">
  <a href="https://github.com/codeboy2012/PwEevee/issues"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/Issues.svg?logo=lu%3AGithub&amp;variant=secondary&amp;mode=dark"><img alt="Issues" src="https://shieldcn.dev/badge/Issues.svg?logo=lu%3AGithub&amp;variant=secondary&amp;mode=light"></picture></a>
  <a href="https://spotium.dpdns.org/"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/Website.svg?logo=lu%3AGlobe&amp;variant=secondary&amp;mode=dark"><img alt="Website" src="https://shieldcn.dev/badge/Website.svg?logo=lu%3AGlobe&amp;variant=secondary&amp;mode=light"></picture></a>
  <a href="docs/README.md"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/Documentation.svg?logo=lu%3ABookOpen&amp;variant=secondary&amp;mode=dark"><img alt="Documentation" src="https://shieldcn.dev/badge/Documentation.svg?logo=lu%3ABookOpen&amp;variant=secondary&amp;mode=light"></picture></a>
  <a href="mailto:codeboy2012@spotium.dpdns.org"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/Contact.svg?logo=lu%3AMail&amp;variant=secondary&amp;mode=dark"><img alt="Contact" src="https://shieldcn.dev/badge/Contact.svg?logo=lu%3AMail&amp;variant=secondary&amp;mode=light"></picture></a>
</p>

## What Spotium is

Spotium is a Theos tweak for the decrypted Spotify iOS app. It adds two looks: **Redesigned**, a
clean-sheet interface available on iOS 18 and newer (dark system-material fallbacks on iOS 18,
Liquid Glass on iOS 26 and newer), and **Native**, which keeps Spotify's own screens and adds
Spotium's switches and tools. It also adds lyrics features, audio effects, haptics, downloads,
local files, a second-screen web player, a Live Activity and many smaller utilities.

Spotium changes how Spotify looks and adds features of its own. It does not unlock Spotify
subscription features: your account keeps what its plan gives it, and client-side ad blocking does
not remove server-controlled audio ads.

Spotium is not affiliated with Spotify. No Spotify IPA is distributed here; build inputs are files
you supply.

> **Temporary public repository for Spotium v4 development and internal testing. This repository exists to preview the project and test GitHub-dependent functionality such as update checks. It is not an official release, supported update channel, or stable distribution. This repository is temporary and is expected to be taken down when Spotium v4 is officially released.**
>
> Builds distributed here are unstable development previews, not official releases. Each preview
> build shows: “Spotium {version_number} is not released to the public yet. This build is marked as
> unstable and should not be used for daily use.” The project website is
> [spotium.dpdns.org](https://spotium.dpdns.org/).

## Project status

**Development source tree, not a released product.** This worktree is based on version `3.6.2`
(`version.txt`) and contains development work through Phase 20. Important limits:

- **Official v4 IPA builds remain blocked; a clearly labelled development preview exists.** The
  normal `scripts/pipeline.sh` path still runs `scripts/verify-foundation.py` first and refuses
  clean, already-built or compiled-only bases (exit 3, 4 or 5). A clean Spotify 9.2.4 reference
  is refused by v4 policy because the required authorized, source-maintained Chroma 9.2.4
  foundation is missing (public source is 0.22.0-era under PolyForm Strict; Chroma 1.2/1.3 are
  compiled-only). Phase 20 keeps the complete count at **32/77** required Chroma 1.2 features
  (`implemented_unverified_in_spotium`), so 45 remain (19 incomplete, 10 missing source, 10
  authorization-blocked, 2 reconstructable, 3 unknown, 1 Vitrine-only). Phase 20 reviewed the four
  reconstructable requirements: `CH-MI-19` (app language) and `CH-MI-21` (page transitions) were
  reclassified to `implemented_incomplete_in_spotium` based on existing Phase 15B source and
  tests, with limits; `CH-DA-06` (podcasts/audiobooks) and `CH-MI-16` (profile) remain
  `missing_reconstructable` because the required Spotify 9.2.4 contracts/evidence are absent.
  `scripts/verify-source-foundation.py` still reports **BLOCKED** (exit 3). See the
  [Phase 20 implementation report](outputs/phase20-implementation-report.md) and
  [Phase 20 feature status](outputs/phase20-feature-status.json). The explicit
  `scripts/pipeline.sh <clean-9.2.4.ipa> --development-preview` path skips only that blocked gate
  to build an unstable development artifact, and requires Pixie, the publishable input check,
  the development metadata and `scripts/verify-ipa.py`. The Phase 20 local artifact is
  `outputs/Spotium-3.6.2-dev.1-unstable.ipa` (157,023,786 bytes, SHA-256
  `b22933bd73fe861951928643f7f851ec5ab33b4835d4b748bce3a0466fab16b5`; rebuilt from the clean
  Spotify 9.2.4 input; not committed or published, and no IPA is distributed by the repository).
  It is **not** a verified Chroma-compatible release, and it has not been installed on a device
  or run in Spotify. The older `outputs/Spotium-v4-test.ipa` is a pre-Pixie test artifact that
  fails four unified-verifier checks; it is not rebuilt from this source.
- **Root licence is GPL-3.0; Spotium is the authorized successor to PwEevee; distribution is
  still not authorized.** Phase 11 aligned the tracked root `LICENSE` with upstream PwEevee's GNU
  GPL-3.0 text with owner approval. The PwEevee README also declares Spotium the authorized
  successor and grants additional permission for eligible PwEevee code only; third-party
  components keep their own licences and notices. See [NOTICE.md](NOTICE.md),
  [Commercial use and licensing](COMMERCIAL-USE.md), the
  [Phase 11 report](outputs/phase11-completion-report.md) and the
  [licensing review](outputs/licensing-redistribution-review.md). Remaining provenance
  questions (including Chroma-derived files, the Pixie 1.5 source delta and AutoFLEX) still
  block distribution.
- **Phase 19–20 development warning and isolated update policy.** Development preview builds
  (`SG_DEVELOPMENT_PREVIEW=1`, default off) show a persistent, non-dismissible amber warning at
  the top of Mod Settings: “Spotium {version_number} is not released to the public yet. This
  build is marked as unstable and should not be used for daily use.” The warning is localized
  in all ten supported languages, survives restarts, and is accompanied by a Development
  Preview row in Mod Info, IPA naming (`Spotium-<version>-dev.<build>-unstable.ipa`), Info.plist
  keys and this repository's temporary notice. **Update policy is strictly isolated:** production
  builds keep the existing production endpoint, accept only valid stable releases, reject drafts
  and prereleases, never expose this temporary repository's previews, and contain no preview
  repository/marker strings. Preview builds use only `codeboy2012/spotium` and accept only an
  explicitly marked unstable Spotium development prerelease with one fully validated expected
  IPA asset; drafts, stable releases, unmarked prereleases, wrong repositories and non-GitHub
  URLs are rejected. Preview and production caches, notice state and version comparisons are
  separate (`spotifyglass.update.preview.*` vs `spotifyglass.update.*`), and every preview
  update is labelled “(unstable development preview)”. The live temporary prerelease
  `v3.6.2-dev.1-preview` is discovered with expected asset `Spotium-3.6.2-dev.1-unstable.ipa` but
  has no IPA asset, so it is honestly rejected as `missing_ipa_asset` and not offered; no IPA
  was uploaded to GitHub. See [update channel validation](outputs/phase20-update-channel-validation.md),
  [Phase 20 test results](outputs/phase20-test-results.md), [IPA build report](outputs/phase20-build-and-ipa-report.md)
  and the [Phase 19 GitHub repository report](outputs/phase19-github-repository-report.md).
- **Device verification is missing.** Phase 14 reconstructed the Chroma-like settings look and
  audited all 85 Chroma IDs (`harness/phase14/test.sh`: 51 helper checks, 9/9 static tests and
  40/40 simulator cases on iOS 26.3). Phase 18 added `harness/phase18/test.sh`; Phase 19 added
  per-song speed/pitch/reverb memory (CH-MP-06) plus focused update-parser, localization,
  banner/static and live GitHub checks. Phase 20 added isolated production/development-preview
  update policies and tests, added the reverb room preset to per-song memory, audited the
  425-entry roadmap, audited runtime readiness and rebuilt the development IPA. Host, static and
  simulator checks pass for the listed harnesses, and the tweak package and development IPA build
  succeed. No feature in this tree has been verified in Spotify 9.2.4 runtime or on a real
  device; the development IPA is packaging-verified only, and official v4 release readiness
  remains **BLOCKED**. See [Verification status](docs/research/verification-status.md), the
  [Phase 20 implementation report](outputs/phase20-implementation-report.md) and the
  [Phase 20 runtime readiness report](outputs/phase20-runtime-readiness.md).
- The separate tweak package (`tweak/`) can be compiled locally; see
  [Build from source](#build-from-source).

## Supported Spotify version

| Target | Status | Notes |
|---|---|---|
| **Spotify 9.2.4** (build `920402656`) | **Primary target** | Source, static checks and host tests target this version. Correctness on a device is still unverified for recent features. |
| Spotify 9.1.90 (build `919002269`) | Likely / legacy reference | Recognised as “likely” by environment warnings. Has a checked-in Pixie profile and harness coverage, but no Spotium runtime test. |
| Spotify 9.2.8 (build `920802985`) | **Unsupported, fail-closed** | `scripts/pipeline.sh` refuses it (Pixie target selection exits 3). No full compatibility is claimed. |
| Any other version | Unsupported | Environment warnings in Mod Settings show the version as unsupported. |

- **Redesigned look:** iOS 18 or newer. Liquid Glass is used on iOS 26+; iOS 18 uses dark system
  materials, solid accents and colour-only fallback cards.
- **Native look:** iOS 16 or newer.
- **Live Activity:** iOS 17 or newer.
- **Lock-screen animated artwork:** iOS 26 or newer.
- **Hardware keyboard shortcuts, music haptics and head gestures:** implemented in source; each
  has host and platform requirements that remain unverified on a device.

## Features

Status words here mean: **implemented** = source exists and host/static checks plus the tweak
package build pass; **partial** = only part of the feature exists; **blocked** = no legitimate
source or permission exists. Every implemented and partial feature listed below is **unverified on
a device** unless stated otherwise.

### Interface and appearance

- **Redesigned look (iOS 18+)** — clean-sheet shell with a tab bar, search field, now playing bar,
  full-screen player, Apple Music style lyrics page, decluttered Home, tinted Search cards,
  Library, Playlist, Album and Artist pages, and the shared podcast episode page template. On
  iOS 26+ it uses Liquid Glass; on iOS 18 those surfaces use dark system-material and solid
  fallbacks. *Implemented, simulator-checked on iOS 18.6/26.3, unverified on a device.*
- **Native look (iOS 16.1+)** — Spotify's own screens with optional AMOLED black, accent colour,
  soft top edge, Home gradient, tab bar composition, glass lyrics card, hide/declutter switches and
  queue/device controls. *Implemented, unverified.*
- **Accent colour, true black and app-wide font** — separate stored choices per look; font choices
  include system designs, installed families and imported font files. *Implemented, unverified.*
- **Searchable settings look (Phase 13)** — pure black settings pages with rounded cards,
  uppercase section labels, preview cards, swatch and choice grids, checkmark styles, a restart bar
  and settings search, covering accent and automatic accent, Liquid Glass top edge/touch, fonts,
  lyric styles/timing/translation/pronunciation/meanings, lock-screen split/gap, listening stats,
  AI badge preview, updates, backup/reset, Home/Search/Library settings, tab bar/mini player,
  Add a Tab, sleep timer and vibrations. *Source + host/static checks + package build; partial where
  reference sub-features are unavailable, unverified on a device (see
  `outputs/phase13-completion-report.md`).*
- **Alternate app icons** — 82 PNGs in the local-only `icons/` library (not committed to the
  temporary public repository because some third-party icon artwork is unverified), 73 added to
  the built IPA by `scripts/app-icons.py` (legacy branded artwork is excluded). *Packet build/static only.*
- **Tab bar and mini player** — pick tabs, reorder them, hide them, add tabs from Spotify glyphs or
  `spotify:` links, and choose mini-player controls. *Partial / unverified.*
- **Welcome tour and environment warnings** — first-run tour and red warning rows for unsupported
  Spotify versions, injected EeveeSpotify, and missing Info.plist support keys. *Implemented,
  unverified.*

### Lyrics and singing

- **Multi-source lyrics chain** — BiniLyrics and Unison (Apple Music TTML, word timing, backing
  vocals, pronunciation and translations), Musixmatch, NetEase, LrcLib, imported LRC files and
  local files. Sources are ordered by the user and merged into the best answer. *Implemented,
  includes host tests for TTML/LRC/Romanise; unverified on a device.*
- **Apple Music style lyrics** — word-by-word timing where the source provides it, estimated timing
  inside line-timed lyrics when enabled, duet alignment, translations, romanisation, meanings and
  lyric delay with an optional delay per audio output. *Partial / unverified.*
- **Lock-screen lyrics and animated artwork** — current sung line replaces the artist row on the
  lock screen, with optional splitting of long lines and a configurable gap between lines; on
  iOS 26, the track's Canvas or an Apple Music animated cover can play as the lock-screen artwork.
  *Animated artwork source exists; neither feature is verified on a device.*
- **Landscape lyrics and player** — side-by-side lyrics/player layout and auto-hide controls in the
  redesign. *Implemented, unverified.*
- Not implemented or blocked: Chroma's Plus lyric shader store, automatic lyric timing/Sync &
  Share, rhyme highlighting, Plus translation flow (Gemini) and Chroma lock-screen styles/extras.

### Playback, audio and haptics

- **Audio effects** — output gain and limiter, compander, dynamic bass boost, 15-band equalizer,
  Graphic EQ, convolver impulse responses, ViPER DDC files, Liveprog (EEL2) scripts, reverb, stereo
  widening, crossfeed, analog modelling, built-in/user presets, AutoEq headphone corrections and
  per-output presets. *Implemented with host tests for core maths; audio output unverified on a
  device.*
- **Speed, pitch and output gain** — applied to Spotify's audio with Apple's time/pitch unit; also
  used for the sleep timer fade. Speed and pitch are session-only. *Implemented, simulator/Mac
  harnesses; unverified on a device.*
- **Gestures** — configurable double-tap zones on the player artwork; **AirPods/head gestures**
  using Core Motion nod/shake detection; **hardware keyboard shortcuts** (Space, Cmd+Left,
  Cmd+Right). *Implemented, unverified.*
- **Vibrations and Music Haptics** — control feedback with adjustable strength, and a real-time
  kick/snare/bass analyzer that drives Core Haptics. *Implemented, Mac harness for the analyzer;
  unverified on a device.*
- **Sleep timer** — controls in the Live Activity and Spotify's own timer integration with a fade.
  *Implemented, simulator harness; unverified on a device.*
- **Live Activity (iOS 17+)** — lock-screen/Dynamic Island views for lyrics, queue and a control
  panel, driven by local updates. *Implemented, unverified.*
- **Hardware controls and local files** — Local Files browser ("Your Files") with import, metadata
  edits, covers and `spotify:local:` playback; full audio effects/Live Activity wiring. *Implemented,
  simulator harness for local files; unverified on a device.*

### Downloads: Pixie Download Manager

**Pixie Download Manager 1.5 is required and on by default in the build pipeline.** Its vendored
engine (`vendor/vitrine-pixie/`, GPL-3.0) is compiled into `SpotifyAudioProbe.dylib` and patched
into Spotify. Spotium host code provides the Mod Settings row, player context-menu Download row,
artist context-menu “Download artist…” picker entry, network capability rewrites, Offline Backup
support and offline lyrics storage.

- Diagnostic escape hatch: `scripts/pipeline.sh --no-pixie` or `PIXIE=0` leaves Pixie out and names
  the result `*-nopixie-DIAGNOSTIC.ipa`. That is **not** a complete Spotium v4 build.
- Detailed documentation: [User guide](docs/user/pixie-download-manager.md) and
  [architecture](docs/architecture/pixie.md).
- **No download, export, share, Offline Backup, network rewrite or offline-lyrics behaviour has
  been verified on a device.** The unexecuted checklist is
  [the 9.2.4 device validation checklist](docs/research/pixie/spotify-924-device-validation.md).

### Local media, second screen and integrations

- **Web Player** — an opt-in local web page served from the phone on port 8787 to show the current
  track, controls and live lyrics. An optional public link uses an on-device Rust Cloudflare Quick
  Tunnel engine with a per-session access key. *Implemented; simulator/loopback tests pass;
  unverified on a device.*
- **Local Files** — import and play audio files from Spotify's Documents folder, edit displayed
  tags and covers, search, and use imported LRC lyrics. *Implemented; simulator tests with real
  WAV/AAC files pass; unverified on a device.*
- **Safari extension “Open in Spotify”** — opens Spotify links from Safari in the app. *Content
  routing tests pass; extension runtime unverified.*
- **App Groups shim** — moves Spotify's widget App Group reads to the re-signed IPA's group so the
  home-screen widget can use the mod's app group. *Built by the pipeline; runtime unverified.*
- **Listening stats** — local play recording (no data leaves the phone), import of Spotify's basic
  or extended streaming-history export (JSON/zip), a “When you listen” 24-hour chart, Today/Mostly/
  current and best streaks, week/month/year/all-time pages with top tracks/artists/albums, export
  and share. *Host tests cover the play-log maths (including the Phase 8 additions); page and chart
  unverified on a device.*
- **AI content markers** — two switches that force Spotify's own AI artist badge flags (AI badge,
  plus optional “likely AI”). *Host/static tests only; badge rendering unverified.*
- **Software keyboard/hardware keys, AI markers, listening stats** are shared by both looks.

### Privacy, customisation and utilities

- **Ad and upsell blocking** — client-side hiding of ad services/components, empty ad responses,
  upsell pop-ups and Search promos/social proof; server-side subscription state is never rewritten.
  *Source/static tests only; device unverified.*
- **Telemetry blocking** — an `NSURLProtocol` that answers known analytics endpoints locally and
  counts blocked requests.
- **Remote-config flags** — searchable All flags page (Auto/Off/On/number/text), Labs page, curated
  flags on feature pages, and a flag provider hook with override tracking. Generated flag table
  (`Shared/Flags/SGFlagList.m`, 2,504 flags from the 9.2.4 IPA) is gitignored.
- **Settings backup/import, reset all settings, app icon picker, update check, signing warning and
  Mod Info page** — implemented in `App/About/` and `App/ModSettings.x`. *Unverified on a device.*
- **Local problem and crash reports, App Language and settings-wide search** — local JSON reports
  with uncaught-exception capture, a Spotium-owned language choice (Automatic plus ten languages)
  on Spotium pages, a Search all settings row over every root section (including Appearance) and
  nested settings page, and a Pronunciation Alphabet choice (Latin or Hangul). *Host-tested;
  simulator-checked where applicable; unverified in Spotify.*
- **Workshop (local and built-in content)** — a Spotium-native Workshop in Mod Settings with the
  categories Shaders, Lyrics shaders, Tab-bar styles, Lock-screen styles, Presets and Audio presets.
  Built-in entries and local `spotium.workshop` version 1 files in `Documents/Spotium/Workshop` are
  validated before use; presets apply atomically with rollback; the page links to Shader settings,
  Audio effects presets and local Problem reports. Nothing is downloaded or uploaded, and Chroma's
  Workshop entries are not read. *Host-tested and simulator-checked; unverified in Spotify or on a
  device.*
- **Local settings only:** settings live in Spotify's `NSUserDefaults` under `spotifyglass.*`
  (plus the legacy `spotipw.usage` telemetry key and a few legacy paths documented in
  [Settings and preferences](docs/architecture/settings-and-preferences.md)).

Not implemented or blocked in the current working tree: Chroma themes/Looks, Chroma's Plus/tab-bar
shaders, HDR and visualizer (a separate clean-room Metal player shader renderer exists, unverified
in Spotify), animated covers in Spotify's own player, custom logo editors, Chroma Hub and the
online Chroma Workshop (a separate Spotium-native local Workshop now exists; see above),
Shazam music recognition, ambient sounds, recap games, podcast/audiobook page contracts,
problem/crash report upload, community chat linking, AutoMix, Sing/stem mixer/Stage, iPad and
iPhone Duo layouts, app-wide language coverage of Spotify-owned screens, and Chroma
1.3/Plus/server features. A Spotium-owned ten-language table, settings-wide search, local
diagnostic reports and the pronunciation Alphabet choice are partial implementations; see
[the Phase 15B implementation report](outputs/phase15b-implementation-report.md), the
[Phase 16 implementation report](outputs/phase16-implementation-report.md), the
[Phase 17 source-foundation recovery report](outputs/phase17-source-foundation-recovery.md) and the
[Phase 18 implementation report](outputs/phase18-implementation-report.md). The full 85-ID
status is in [the feature matrix](docs/research/feature-matrix.md).

## Screenshots

**No device screenshots exist for the current source tree.** Phase 14 captured rendered settings-page
screenshots in a standalone iPhone 16e iOS 26.3 simulator harness (Spotify/network stub). The earlier
pass is preserved in `outputs/phase14-screenshots/` with [Phase 14 visual comparison](outputs/phase14-visual-comparison.md);
the later look-reconstruction pass is in `outputs/phase14-simulator-evidence/` (22 captures +
`manifest.json`) with [Phase 14 Chroma visual comparison](outputs/phase14-chroma-visual-comparison.md).
These are simulator settings-page captures with a mock dock, not full-app or device screenshots. Static files from earlier builds are
kept locally for history but not committed to the temporary public repository; they are not
evidence for the current implementation:

- `docs/media/` — 11 WebP images used by the earlier README (`player`, `lyrics`, `covers`,
  `translation`, `lock-screen`, `cd`, `shaders`, `tab-bar`, `glass`, `sound`, `tab-bar-shader`).
  Several show features that are not implemented in this tree (for example shaders and animated
  covers in the player), so they are **unverified legacy artwork**, not current feature claims.
- `docs/screenshots/` — 11 WebP images from earlier releases (album, audio effects, live activity,
  lock-screen lyrics, lyrics, player, sing, spatial voice, speed-pitch, tab bar, translate). They
  are retained locally as history and are not committed; `sing` and `spatial-voice` are blocked
  features in the current matrix.
- **Chroma ODS evidence library (Phase 8):** 307 on-device Chroma screenshots
  (`CH-ODS-001`–`CH-ODS-307`), 31 official website clips (reused from the earlier inventory, not
  duplicated) and 13 reference stills are inventoried read-only in the
  [unified evidence index](outputs/chroma-evidence-index.md), with
  [contact sheets](outputs/chroma-contact-sheets/), extracted
  [video frames](outputs/chroma-video-frames/), the
  [visual comparison](outputs/phase8-chroma-visual-comparison.md) and the
  [functional comparison](outputs/phase8-chroma-functional-comparison.md). Raw media, video
  frames, contact sheets and screenshots stay local-only and are not committed to the temporary
  public repository. The originals in
  `~/Desktop/Chroma ODS/` were not changed. Official clips are promotional demonstrations, not
  device recordings; screenshots show Chroma, not Spotium, and verify nothing on a device. See
  [intake status](outputs/chroma-ods-intake-status.md) and
  [ODS intake workflow](docs/research/chroma/chroma-ods-intake-workflow.md).

## Installation

**No IPA is distributed, and this tree cannot currently produce a canonical Spotium IPA.** The
foundation gate in `scripts/pipeline.sh` refuses the available base types until an authorized,
complete foundation exists. See [Project status](#project-status).

When a build is possible in an authorized environment, the intended path is:

1. Supply a decrypted Spotify IPA supported by the selected build profile (primary target:
   **9.2.4**). The pipeline picks the `.ipa` given on the command line or the first file in `ipa/`.
2. Run the build (see [Build from source](#build-from-source)). The pipeline runs the foundation
   check, builds the tweak, assembles extensions/icons, applies Pixie with target selection and
   verification, and stages the output atomically in `out/`.
3. Sign the resulting unsigned IPA with your own certificate (for example SideStore, Feather,
   AltStore, Sideloadly or `scripts/install.sh` with `zsign`).
4. The app keeps Spotify's bundle identifier, so it installs over Spotify. Sign with a bundle ID
   that matches your certificate's App ID, or tapping the lock-screen player card will not open the
   app. `scripts/install.sh` reads the App ID from the provisioning profile; `make install` uses
   it. A signing warning row in Mod Settings also reports a mismatch.

The GitHub Actions workflow `.github/workflows/build-ipa.yml` exists for a future kit-based release
flow. It first runs the same fail-closed foundation check on the supplied IPA, then downloads a
release kit from `codeboy2012/PwEevee` and the external `chroma.pw/patcher.mjs` script. With the
current foundation gate, a plain decrypted IPA is rejected; treat the workflow as
**intended but currently blocked**, not as a working install path.

### Prerequisites

- macOS with full Xcode that provides an **iPhoneOS 26+ SDK** and `swiftc` (required by the
  pipeline, its Live Activity/Safari extensions and the tweak's iOS 16.0 deployment target build);
  preflight also resolves a 26+ SDK under `$THEOS/sdks`.
- [Theos](https://theos.dev) in `$THEOS` (default `~/theos`).
- `gmake`, `ldid`, `dpkg-deb`, `python3`, and `cyan`
  (`uv tool install 'cyan @ git+https://github.com/asdfzxcvbn/pyzule-rw'`), plus Pillow for icon
  generation. `xz`/`lzma` is optional (gzip fallback is used when missing).
- Rust 1.86+ and the Rust targets listed in `vendor/cloudflare-tunnel/README.md` for the Web
  Player tunnel engine (built automatically by the tweak Makefile).
- For signing/installing: `zsign` and `ideviceinstaller` (`brew install zsign ideviceinstaller`).
- Node.js 24+ for the Safari content-script tests; macOS host tools for host harnesses; an iOS
  Simulator for simulator harnesses.

Detailed setup: [docs/development/setup.md](docs/development/setup.md).

## Build from source

The detailed guide is [docs/development/building.md](docs/development/building.md). Common commands:

```sh
# Standalone tweak compile + package (works in the current workspace)
cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package

# Full IPA pipeline (blocked by the foundation gate in the current workspace)
./scripts/pipeline.sh path/to/decrypted-9.2.4.ipa --no-flex -o out/Spotium.ipa

# Root Makefile entry points
make build      # FLEX + glass IPA into out/ (pipeline)
make release    # IPA without FLEX (pipeline)
make install    # build, sign with .signing.env, install over USB
make trees      # record view trees from a FLEX build (needs trees tooling)
make session    # clean snapshots screen by screen into trees/clean/
make log        # stream [spotifyglass] log lines from a connected device
make flags      # regenerate the flag table from the IPA
```

`make trees`, `make session` and `make log` need a device/recording setup; `ipa/` and `trees/` are
gitignored and created on demand. `scripts/install.sh` signs and installs with variables from a
gitignored `.signing.env` (`SIGN_P12`, `SIGN_PROFILE`, `SIGN_P12_PASSWORD`); never commit
credentials or certificates.

## Testing

Run the source-level suites first (no device needed):

```sh
sh harness/phase7/test.sh
sh harness/pixie/test.sh
sh harness/vitrine/test.sh
sh harness/phase8/test.sh
sh harness/phase9/test.sh
sh harness/phase10/test.sh
sh harness/phase15b/test.sh
sh harness/phase16/test.sh
sh harness/phase11/test.sh
sh harness/phase12/test.sh
sh harness/phase19/test.sh
sh harness/phase20/test.sh
python3 scripts/phase20-roadmap-audit.py
sh scripts/check-layers.sh
python3 scripts/branding-audit.py --quiet
python3 scripts/validate-docs.py
sh harness/regression/test.sh
sh harness/compat/test.sh
```

Simulator compatibility checks for the redesign (run on booted simulator runtimes):

```sh
sh harness/compat/build_sim.sh
sh harness/compat/run_sim.sh <ios-18-udid>
sh harness/compat/run_sim.sh <ios-26-udid>
sh harness/compat/tabbar_sim.sh <ios-18-udid>
sh harness/compat/tabbar_sim.sh <ios-26-udid>
```

The full catalogue, simulator/generator harnesses, environment needs and known failures are in
[docs/development/testing.md](docs/development/testing.md) and
[outputs/test-results.md](outputs/test-results.md). The reported Phase 8 harness failures (`icons`,
`morph`, `player`, `update`, audio-effects CLI) are fixed; Phase 10 adds the 26-test
`harness/phase10/test.sh` suite, Phase 11 adds the 9-test `harness/phase11/test.sh` licensing and
verifier suite, Phase 12 adds the 12-test `harness/phase12/test.sh` source-foundation contract
and verifier-hardening suite, Phase 13 adds `harness/phase13/test.sh` (78 pure-helper checks
and 7 wiring tests), and Phase 14 adds `harness/phase14/test.sh` (51 helper checks, 9 static/audit
tests, 5 update-channel host builds and rendered simulator cases, now 40/40 including eight Phase 16
Workshop cases and three Phase 18 Library/Labs cases) plus the passing `harness/sleep-timer/test.sh` for the 22 targeted
settings/feature implementations. Phase 16 adds `harness/phase16/test.sh` (118 Workshop host
checks, 42 diagnostics lifecycle checks, 773 static integration checks). Phase 17 adds
`harness/phase17/test.sh` and Phase 18 adds `harness/phase18/test.sh` (static wiring, flag-table
and seeding-behavior checks and the Local Files simulator harness). Phase 19 adds
`harness/phase19/test.sh`; Phase 20 adds `harness/phase20/test.sh` (isolated production/preview
update policy fixtures, compiled cache/state isolation, per-song reverb-room checks and live
GitHub validation) and `scripts/phase20-roadmap-audit.py`. The full 85-ID audit and continuation
plan are `outputs/phase14-full-feature-audit.json` and
`outputs/phase14-feature-implementation-plan.md`. All listed host suites pass. Do not treat a source/static test as device verification.

## Architecture

Spotium is one Theos tweak plus small extensions. Source layers never import upward:

```mermaid
flowchart TD
    Core["Core + Headers + Settings + Diagnostics"]
    Shared["Shared: both looks"]
    Native["Native: Spotify screens, SGNativeUI()"]
    Redesigned["Redesigned: system-material/Liquid Glass look, SGRedesignedUI()"]
    App["App: Mod Settings, About, onboarding"]
    Core --> Shared
    Core --> Native
    Core --> Redesigned
    Shared --> Native
    Shared --> Redesigned
    Native --> App
    Redesigned --> App
    Shared --> App
```

- `Core/`, `Settings/`, `Headers/`, `Diagnostics/` — preferences, look selection, glass helpers,
  flag forcers, view-tree logging, settings page framework.
- `Shared/` — features that draw nothing on Spotify's screens (lyrics, audio effects, haptics,
  Pixie, listening stats, AI markers, local files, Web Player, privacy).
- `Native/` and `Redesigned/` — one look each; never both. Every hook constructor starts with the
  look gate (the flag-registration-only constructors register forcers but still gate `%init`).
- `App/` — Mod Settings root and combined pages, onboarding, Mod Info.
- `extension/` — Live Activity widget, Open in Spotify Safari extension, AppGroups shim.
- `scripts/` — build pipeline, gate/verifiers, icon/extension tools, audit and intake tooling.
- `harness/` — host, simulator and static test harnesses.

Full architecture: [docs/architecture/overview.md](docs/architecture/overview.md) and the
architecture documents linked there.

## Known limitations

- **No canonical IPA build or release:** foundation gate exit 3/4/5; the root licence is GPL-3.0
  after the Phase 11 alignment, but distribution is not authorized while provenance questions and
  the missing buildable foundation remain. See [Known issues](docs/user/known-issues.md).
- **Device verification absent for recent features:** UI, audio output, haptics, downloads,
  network rewrites, offline lyrics, route changes, lock-screen rendering and keyboard input are
  unverified on a device. The redesign's iOS 18 fallbacks have host/static checks and iOS 18.6
  simulator coverage, but no physical iOS 18 device run.
- **Spotify 9.2.8 is unsupported and fail-closed.** 9.1.90 is “likely” only; no runtime claim.
- **Chroma parity is not claimed.** Six Phase 7 implementations reduce gaps; most Chroma features
  remain partial, missing, blocked or incompatible. See
  [Chroma parity](docs/research/chroma-parity.md).
- **Pixie** limitations: responses larger than 4 MiB pass through unrewritten; multi-device lyric
  edit conflicts rely on row ownership only; 9.2.8 has no profile and its generic build leaves
  export/diagnostics off. Artist download is a context-menu row rather than a header button.
- **Static presence of a class, selector or flag in Spotify is not proof of runtime behaviour.**
- The old `outputs/Spotium-v4-test.ipa` lacks Phase 7 plist additions (`MusicHapticsSupported=true`)
  and Pixie 1.5, so environment warnings in it report the missing key.
- The older test IPA predates `MusicHapticsSupported=true` in `plist/liquid-glass.plist`, so
  environment warnings in it report the missing key until it is rebuilt.

## Third-party acknowledgments

Spotium builds on the work of others. Full attribution and licence status:
[docs/research/third-party-components.md](docs/research/third-party-components.md).

| Component | Origin | Licence / status |
|---|---|---|
| PwEevee (upstream predecessor) | `codeboy2012/PwEevee` | GPL-3.0; authorized-successor declaration grants additional permission for eligible owner-controlled PwEevee code only; third-party material excluded; existing GPL-3.0 rights unchanged. Exact wording and documented adapted files: [NOTICE.md](NOTICE.md) |
| Chroma / upstream tweak lineage | Vojtěch Škopek (`skopevoj/spoti.pw`) | Tracked lineage rights not individually established; compiled Chroma binaries remain PolyForm Strict reference only; root alignment and PwEevee successor permission do not relicense this lineage |
| Pixie Download Manager 1.5 (Vitrine-Pixie engine) | Glongq/Vitrine-Pixie via Vitrine at `25deb9a6…`, vendored in `vendor/vitrine-pixie/` | GPL-3.0; attribution kept in source and build notices |
| Vitrine host adaptations (Fonts, KeyCommands, ListeningStats, Pixie/Pixie-adjacent host files) | Vitrine at `25deb9a6…` | GPL-3.0; attribution headers retained |
| EeveeSpotify / EeveeSpotifyReincarnated lineage | Upstream GPL projects, referenced through vendored Pixie source and adapted store | GPL-3.0; attribution kept |
| AutoEq headphone data | `jaakkopasanen/AutoEq` | MIT (data fetched at runtime; attribution in source) |
| libbs2b (crossfeed) | `alexmarsev/libbs2b` | MIT (`vendor/audio/libbs2b/COPYING`) |
| WDL EEL2 (Liveprog) | Cockos WDL | zlib-style licence (`vendor/audio/wdl/LICENSE`) |
| Cloudflare Quick Tunnel engine | `lordmacu/cloudflare-quick-tunnel-rs` v0.3.1 + Spotium C ABI wrapper | MIT OR Apache-2.0 (wrapper MIT) |
| stb_vorbis | Sean Barrett, embedded in Pixie export stack | MIT option, notices in `PixieExportLicenses/M4A-NOTICES.md` |
| AutoFLEX inspector (`vendor/com.hopeless.autoflex_0.0.1_iphoneos-arm.deb`) | hopeless / FLEX | Package ships no licence file; optional `make build`/`make install FLEX=1` only |
| Theos, cyan, Apple frameworks | External build tools/system SDKs | Their own terms |

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) and the repository rules in [AGENTS.md](AGENTS.md). Pull
requests require agreeing to the [Contributor License Agreement](CLA.md) by ticking the box in the
pull request template. Keep changes inside the layer rules, add or update tests where behavior
changes, never claim device verification without a recorded device result, and never commit
signing material or reference IPAs. See [docs/development/adding-a-feature.md](docs/development/adding-a-feature.md).

## Documentation index

Start at [docs/README.md](docs/README.md). Key pages:

- **Architecture:** [overview](docs/architecture/overview.md), [initialization](docs/architecture/initialization.md),
  [hooking and runtime resolution](docs/architecture/hooking-and-runtime-resolution.md),
  [settings and preferences](docs/architecture/settings-and-preferences.md),
  [player and playback](docs/architecture/player-and-playback.md), [audio effects](docs/architecture/audio-effects.md),
  [lyrics](docs/architecture/lyrics.md), [Pixie](docs/architecture/pixie.md),
  [networking](docs/architecture/networking.md), [Spotify compatibility](docs/architecture/spotify-compatibility.md),
  [packaging and installation](docs/architecture/packaging-and-installation.md).
- **Development:** [setup](docs/development/setup.md), [building](docs/development/building.md),
  [testing](docs/development/testing.md), [debugging](docs/development/debugging.md),
  [adding a feature](docs/development/adding-a-feature.md), [repository structure](docs/development/repository-structure.md),
  [release process](docs/development/release-process.md), and the original [tweaks guide](docs/tweaks.md).
- **User:** [getting started](docs/user/getting-started.md), [settings reference](docs/user/settings-reference.md),
  [player looks](docs/user/player-looks.md), [audio effects](docs/user/audio-effects.md),
  [lyrics](docs/user/lyrics.md), [Pixie](docs/user/pixie-download-manager.md), [known issues](docs/user/known-issues.md).
- **Research and verification:** [feature matrix](docs/research/feature-matrix.md),
  [Chroma parity](docs/research/chroma-parity.md), [Spotify 9.2.4 compatibility](docs/research/spotify-9.2.4-compatibility.md),
  [Vitrine integration](docs/research/vitrine-integration.md), [third-party components](docs/research/third-party-components.md),
  [verification status](docs/research/verification-status.md), [Phase 7 completion report](outputs/phase7-completion-report.md),
  [Phase 8 repository audit](outputs/phase8-repository-audit.md),
  [Phase 8 completion report](outputs/phase8-completion-report.md), [Phase 9 completion report](outputs/phase9-completion-report.md),
  [Phase 9 test results](outputs/phase9-test-results.md), [build pipeline audit](outputs/phase9-build-pipeline-audit.md),
  [Phase 9 runtime readiness](outputs/phase9-runtime-readiness.md), [Phase 10 completion report](outputs/phase10-completion-report.md),
  [Phase 10 test results](outputs/phase10-test-results.md), [Phase 10 pipeline verification](outputs/phase10-pipeline-verification.md),
  [Phase 10 runtime readiness](outputs/phase10-runtime-readiness.md), [Phase 11 completion report](outputs/phase11-completion-report.md),
  [Phase 12 completion report](outputs/phase12-completion-report.md), [Phase 13 completion report](outputs/phase13-completion-report.md),
  [Phase 14 completion report](outputs/phase14-completion-report.md), [Phase 14 visual comparison](outputs/phase14-visual-comparison.md),
  [Phase 14 Chroma visual comparison](outputs/phase14-chroma-visual-comparison.md),
  [Phase 14 full 85-ID audit](outputs/phase14-full-feature-audit.json),
  [Phase 14 implementation plan](outputs/phase14-feature-implementation-plan.md),
  [Phase 14 testing-repository audit](outputs/phase14-testing-repository-audit.md),
  [Phase 17 source-foundation recovery](outputs/phase17-source-foundation-recovery.md),
  [Phase 18 implementation report](outputs/phase18-implementation-report.md),
  [Phase 19 implementation report](outputs/phase19-implementation-report.md),
  [Phase 19 test results](outputs/phase19-test-results.md),
  [Phase 19 roadmap inventory](outputs/phase19-roadmap-inventory.md),
  [Phase 19 compatibility assessment](outputs/phase19-spotify-compatibility.md),
  [Phase 19 IPA build report](outputs/phase19-ipa-build-report.md),
  [Phase 19 GitHub repository report](outputs/phase19-github-repository-report.md),
  [Phase 19 independent audit](outputs/phase19-independent-audit.md),
  [Phase 19 remaining blockers](outputs/phase19-remaining-blockers.md),
  [Phase 19 launch readiness](outputs/phase19-launch-readiness.md),
  [Phase 20 implementation report](outputs/phase20-implementation-report.md),
  [Phase 20 feature status](outputs/phase20-feature-status.json),
  [Phase 20 test results](outputs/phase20-test-results.md),
  [Phase 20 update channel validation](outputs/phase20-update-channel-validation.md),
  [Phase 20 roadmap priorities](outputs/phase20-roadmap-priorities.md),
  [Phase 20 runtime readiness](outputs/phase20-runtime-readiness.md),
  [Phase 20 build and IPA report](outputs/phase20-build-and-ipa-report.md),
  [Phase 20 remaining blockers](outputs/phase20-remaining-blockers.md),
  [Phase 20 independent audit](outputs/phase20-independent-audit.md),
  [test results](outputs/test-results.md).
- **Chroma ODS evidence:** [unified evidence index](outputs/chroma-evidence-index.md),
  [visual comparison](outputs/phase8-chroma-visual-comparison.md),
  [functional comparison](outputs/phase8-chroma-functional-comparison.md),
  [screenshot index](outputs/chroma-screenshot-index.md), [intake status](outputs/chroma-ods-intake-status.md),
  [intake workflow](docs/research/chroma/chroma-ods-intake-workflow.md).

## Links

- **Temporary public development repository:** [codeboy2012/spotium](https://github.com/codeboy2012/spotium)
  (configured remote `spotium`). It is for Spotium v4 development previews and GitHub-dependent
  testing, and will be taken down when Spotium v4 officially releases. It is **not** an official
  release repository or permanent supported update channel. Development-preview builds
  (`SG_DEVELOPMENT_PREVIEW=1`) link to it and use its Releases API for update checks; the default
  production endpoint in `tweak/Sources/App/About/UpdateChannel.h` is unchanged, production never
  exposes this repository's previews, and preview builds accept only explicitly marked unstable
  Spotium development prereleases with a fully validated expected IPA asset. No proprietary
  Spotify binaries or IPAs are published here; the live prerelease currently has no asset, so the
  preview parser rejects it as `missing_ipa_asset` rather than offering an update.
- Historical predecessor repository: [codeboy2012/PwEevee](https://github.com/codeboy2012/PwEevee)
  (configured remote `pweevee`); `upstream` points to [skopevoj/spoti.pw](https://github.com/skopevoj/spoti.pw).
  See the [testing-repository audit](outputs/phase14-testing-repository-audit.md) and the
  [Phase 19 GitHub repository report](outputs/phase19-github-repository-report.md).
- [Issues](https://github.com/codeboy2012/PwEevee/issues) and [pull requests](https://github.com/codeboy2012/PwEevee/pulls)
- Website: [spotium.dpdns.org](https://spotium.dpdns.org/)
- Contact: [codeboy2012@spotium.dpdns.org](mailto:codeboy2012@spotium.dpdns.org)
- [Contributor License Agreement](CLA.md) · [Security policy](SECURITY.md) ·
  [Code of Conduct](CODE_OF_CONDUCT.md) · [Changelog](CHANGELOG.md)

## License

The tracked root [LICENSE](LICENSE) is the **GNU General Public License version 3.0** (GPL-3.0).
Phase 11 aligned it with the verified upstream [codeboy2012/PwEevee](https://github.com/codeboy2012/PwEevee)
license text with owner approval; the bytes match `vendor/vitrine-pixie/LICENSE`
(SHA-256 `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`). Newly developed
Spotium code is licensed under GPL-3.0 unless a file or component states another licence.

Spotium is the **authorized successor project to PwEevee**. The PwEevee README declares that the
copyright holder, `codeboy2012`, grants Spotium additional permission to use, copy, modify, adapt,
and distribute **eligible** PwEevee code under Spotium's applicable licensing terms,
notwithstanding GPL-3.0. The permission applies only to code for which `codeboy2012` holds the
necessary copyright or licensing authority. Third-party contributions, dependencies and components
remain under their own licences and obligations; existing GPL-3.0 rights of PwEevee users remain
unchanged. It is an additional permission, not a general relicensing. The exact wording, scope
limits, documented adapted files and open provenance questions are in [NOTICE.md](NOTICE.md) and
[COMMERCIAL-USE.md](COMMERCIAL-USE.md).

Parts of the tree are under other licences: the vendored Pixie engine and adapted Vitrine files are
GPL-3.0, `vendor/audio/wdl` is zlib-licensed, `vendor/audio/libbs2b` is MIT, and
`vendor/cloudflare-tunnel` is MIT OR Apache-2.0. Files that state their own licence keep it.
Attribution headers, copyright notices and third-party licence files are preserved. Compiled
Chroma artifacts and files whose provenance is not established are not relicensed by the root
alignment or the successor permission.

Remaining provenance questions — including any Chroma-derived files whose rights are not
established, the Pixie 1.5 source delta and AutoFLEX — are recorded in
[COMMERCIAL-USE.md](COMMERCIAL-USE.md),
[docs/research/third-party-components.md](docs/research/third-party-components.md) and
[outputs/licensing-redistribution-review.md](outputs/licensing-redistribution-review.md). No
distribution is authorized by this document. Nothing here is legal advice.

Not affiliated with Spotify.
