# Troubleshooting

Spotium is an early development project. This page explains the known blockers and gaps in plain
language. Exact per-feature evidence is in the
[verification status](detailed/verification/verification-status.md) and
[feature matrix](detailed/verification/feature-matrix.md); historical detail is preserved in the
[technical known-issues archive](detailed/verification/known-issues-technical.md).

## There is no Spotium v4 IPA or stable release

- **No published Spotium v4 download exists.** Local internal dev.3 artifacts exist only on
  the maintainer's machine and are not published or device-verified. This temporary testing
  repository attaches no IPA or `.deb` to its GitHub Releases; its only GitHub release is the
  earlier test prerelease `v3.6.2-dev.1-preview` (inherited 3.6.2 line), not Spotium v4, with no
  assets. The predecessor
  **PwEevee** repository keeps historical public releases with IPA/.deb assets (21 releases, 44
  assets, including `PwEevee-3.6.2.ipa`); those legacy builds are not Spotium v4. No Spotium v4
  prerelease or stable release exists yet.
- **Spotium v4 prerelease is not published yet.** The target date is 24 December 2026 only if
  repository, build and release checks are ready; stabilization is targeted before 31 December
  2026 only if testing and verification support it. Dates are targets, not guarantees. A preview
  is a public alpha release: you can use it daily, but it may be unstable and features may be
  incomplete; bugs and incomplete features are expected. It is for testing and feedback, is not
  an official stable release, and users should report any issues they encounter through GitHub
  Issues or email.
- **The canonical IPA pipeline is blocked.** `scripts/pipeline.sh` runs a fail-closed foundation
  gate first. A clean Spotify 9.2.4 base is refused by policy because an authorized, buildable
  Chroma 9.2.4 foundation is missing. The gate reports **32 of 77** required Chroma 1.2 features
  complete and **45 unmet**.
- **A local development-preview build path exists.** The explicit
  `--development-preview` flag skips only the blocked foundation gate, requires a clean decrypted
  Spotify 9.2.4 input, Pixie and the publishable-input checks, and emits an unsigned
  development-preview (alpha) IPA that the builder must sign. It publishes nothing and has not
  been run inside Spotify or on a device.
- **Distribution is not authorized.** The root licence is GPL-3.0, but open provenance questions
  (including Chroma-derived files, the Pixie 1.5 source delta and optional AutoFLEX) remain. See
  [COMMERCIAL-USE.md](../COMMERCIAL-USE.md).
- **The GitHub Actions IPA workflow is blocked** by the same foundation gate and is not a working
  installation route.

## Installation and signing

- A signed build needs a certificate and provisioning profile matching the patched app's bundle
  identifier and entitlements, including App Groups used by the Live Activity and Safari
  extensions. The app keeps Spotify's bundle identifier; a mismatched signing profile can stop
  the lock-screen player card from opening the app.
- Never share signing certificates, provisioning profiles, `.signing.env`, decrypted IPAs or
  account credentials. No official signed build is offered.
- Environment warnings can appear if an older IPA predates required Info.plist keys (for example
  `MusicHapticsSupported=true`). They indicate a stale build, not a supported configuration.
- No installation has been verified on a physical device in the current v4 tree.

## Spotify and iOS compatibility

- **Spotify 9.2.4 (build 920402656) is the only supported target.** Spotify 9.2.8 is unsupported
  and fail-closed in the pipeline. Spotify 9.1.90 is a legacy reference only.
- **Redesigned look requires iOS 18+**; the Native look needs iOS 16+. Live Activity needs iOS
  17+; animated lock-screen artwork and Liquid Glass need iOS 26+.
- If Spotify renames a hooked class or selector, the affected hook stays inactive and logs a
  missing-class message. Static presence of a class or flag is not runtime proof.
- **Double-tap artwork gesture zones are inert on Spotify 9.2.4** because a required host class
  is absent. Head gestures and keyboard shortcuts have guarded hooks but remain unverified.
- iPad, iPhone Duo, full landscape polish and physical iOS 18 fallback behaviour are unverified.

## Why a feature is missing or does not work

- **No feature is verified on a device.** Host/static checks, a compiled `.deb`, and simulator
  harnesses cannot prove runtime behaviour inside Spotify. The simulator gallery uses fixtures
  for Spotify's view tree, artwork, lyrics and mock dock.
- **Chroma parity is not claimed.** Chroma Plus/Hub, online Workshop, cloud translation, server
  shaders, themes/Looks, tab-bar shaders, HDR, visualizer backgrounds, Sing/stem mixing and other
  blocked features are **Not currently available**.
- **Workshop is local only.** It reads validated local files in `Documents/Spotium/Workshop` and
  built-in entries; it does not download or upload anything.
- **Audio effects are unverified.** Audible output, quality, latency, route switching and hardware
  formats have not been tested on a device. Start at low volume.
- **Lyrics sources and hooks are unverified in Spotify.** Lock-screen lyrics only swap the artist
  line. Offline lyrics depend on Pixie's SQLite patch and Spotify's schema.
- **Pixie's download lifecycle is unverified.** No download, export, Offline Backup, network
  rewrite or offline-lyrics behaviour has been exercised on a device.
- **Listening stats** can miss repeat-one plays and the last play if Spotify terminates before the
  termination notification is handled. The page, chart and VoiceOver behaviour are unverified.
- **Music Haptics** needs supported hardware and does nothing while Spotify is in the background.
  Vibration controls are tested only on a host harness.
- **Local files** are limited to Spotify's Documents folder and local URI format; device playback
  is unverified.
- **Live Activity** uses local updates only, starts only while Spotify is in front, and taps may
  take a second or two. It is unverified on a device.
- **Web Player** runs only while Spotify is in the foreground on Wi-Fi. Public tunnel links are
  temporary and grant playback control to anyone who has the URL and key.
- **Backup and reset:** Reset all settings removes `spotifyglass.*` preferences and restarts
  Spotify, but leaves saved files (listening log, audio assets, fonts, LRC files, local covers,
  offline lyrics) and the legacy `spotipw.usage` key. Settings exports are personal data.

## Reporting a problem

GitHub Issues is enabled on the temporary repository: use the structured
[bug report form](https://github.com/codeboy2012/spotium/issues/new?template=bug_report.yml)
(or the [feature request form](https://github.com/codeboy2012/spotium/issues/new?template=feature_request.yml)),
or email **codeboy2012@spotium.dpdns.org**. Include:

- your iPhone model and iOS version;
- the Spotify version (Spotium targets 9.2.4 only);
- the Spotium version and development-preview build number when applicable, and whether it is a
  development preview;
- whether the problem is a reproducible bug, crash, broken setting, regression or compatibility
  issue;
- clear steps to reproduce, expected vs actual behavior, and any `[spotifyglass]` log lines or a
  local problem report from Mod Info;
- diagnostic attachments only if you choose; check them for private data first;
- screenshots or a screen recording if useful.

Installing Spotium does not automatically submit bug reports or diagnostics; you decide what to
attach. Do **not** send signing certificates, provisioning profiles, decrypted IPAs, Spotify
account credentials or private account data. Security issues follow [SECURITY.md](../SECURITY.md)
and are reported privately by email only.

## Related documents

- [Getting started](getting-started.md) and [Compatibility](compatibility.md)
- [Release notes](release-notes.md)
- [Verification status](detailed/verification/verification-status.md)
- [Feature matrix](detailed/verification/feature-matrix.md)
- [Technical known-issues archive](detailed/verification/known-issues-technical.md)
- [Detailed known limitations from development](../outputs/phase14-known-limitations.md)
