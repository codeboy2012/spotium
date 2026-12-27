# Getting started

Spotium is a modification for the Spotify iPhone app. The upcoming release is **Spotium v4**;
the project is currently a **development source tree**, not a public release. Spotium v4
prerelease is **not published yet**; the target date is 24 December 2026 only if repository,
build and release checks are ready, and stabilization is targeted before 31 December 2026 only
if testing and verification support it. These dates are targets, not guarantees. A stable release
is a more mature release for general use: it has completed stability, compatibility and release
verification, has fewer known issues than development previews, and shows no internal development
build numbers. There is no published Spotium v4 IPA, no stable channel and no promised release
date; local dev.3 artifacts exist only on the maintainer's machine and are not published or
verified on a device. The canonical IPA pipeline is
blocked by the fail-closed v4 foundation gate; a separate, explicitly labelled development-preview
(alpha) path exists for maintainers in an authorized local environment. See
[Release notes](release-notes.md).

## Requirements

- **Spotify 9.2.4** (build `920402656`) on the iPhone is the only supported target. Spotify
  9.2.8 and other versions are unsupported and refused by the pipeline; if the tweak is loaded
  manually, Mod Settings shows an environment warning.
- **iOS 16 or newer** (the tweak's deployment target). The **Redesigned look needs iOS 18 or
  newer**; below iOS 18 Spotium runs the Native look. On iOS 26+ the redesign uses Liquid Glass
  where available; iOS 18 uses dark system-material fallbacks.
- **Live Activity** needs iOS 17+. **Animated lock-screen artwork** and Liquid Glass need iOS 26+.
- A **signed IPA** containing Spotium, built and signed in an authorized environment with a
  certificate and provisioning profile that match the build's bundle identifier and entitlements
  (including App Groups used by the Live Activity and Safari extensions).
- No Spotium account or sign-in exists. Chroma account/Plus features are not implemented.

Read [SECURITY.md](../SECURITY.md) before installing any modified Spotify build: it runs with
Spotify's permissions and can access your local network only while the optional Web Player is
enabled.

## Is there something I can install?

**No published Spotium v4 build.** Local internal dev.3 artifacts exist only on the
maintainer's machine and are not published or verified on a device. This repository attaches no IPA
or `.deb` to its GitHub Releases, and the project website is not a Spotium download source. Do
not expect a ready-to-use Spotium v4 installer.

- The predecessor **PwEevee** repository still hosts historical public releases with IPA and
  `.deb` assets (21 releases, 44 assets, including `PwEevee-3.6.2.ipa`). Those are legacy
  PwEevee builds, not Spotium v4, and are not verified or supported here.
- This repository's single GitHub release is an earlier **unstable development test preview**
  (`v3.6.2-dev.1-preview`, from the inherited 3.6.2 line) with **no IPA asset**. It is **not
  Spotium v4**. The upcoming Spotium v4 development preview is also intended to be a GitHub
  prerelease. A development preview is a public alpha release: you can use it daily, but it
  may be unstable and features may be incomplete; bugs and incomplete features are expected.
  It is for testing and feedback, is not an official stable release, and users should report
  any issues they encounter through GitHub Issues (structured bug-report forms) or by email to
  **codeboy2012@spotium.dpdns.org**. Development-preview builds in the app show a persistent
  warning that the build is
  a public alpha, permits daily use, and asks users to report issues. Installing Spotium does
  not automatically send diagnostics.
- A developer can compile the standalone tweak package from source; see
  [building](detailed/development/building.md). The full IPA pipeline is blocked by the
  foundation gate unless the explicit `--development-preview` flag is used in an authorized
  environment with a clean decrypted Spotify 9.2.4 input. That path creates an unsigned
  development-preview (alpha) artifact for testing; it has not been run inside Spotify or on a device.
- If a developer gives you a signed build created from this tree, treat it as **unverified**:
  check that it is based on Spotify 9.2.4, install it with the developer's signing method, and
  read [Troubleshooting](troubleshooting.md) first. No feature in this tree has been verified on
  a physical device.

## Finding Spotium

Once a build is loaded in Spotify:

- Open **Spotify → Settings → Mod Settings**, or
- open the **side drawer** (profile/menu) and choose **Mod Settings**, or
- **long-press Home** on the tab bar.
- On first launch a welcome tour explains the two looks. Replay it from **Mod → Welcome tour**.
- Some settings apply immediately; rows that need a restart show a restart note. Spotium offers
  to restart Spotify when needed.

## A quick tour

| Area | What it offers | Status | Details |
|---|---|---|---|
| Appearance | Redesigned UI (iOS 18+), Native look, accent colour, fonts, app icon, Home gradient | Experimental | [Player looks](guides/player-looks.md) |
| Settings | Search all settings, local problem reports, licenses, backup/reset, ten-language Spotium UI | Experimental | [Settings reference](guides/settings-reference.md) |
| Player & lyrics | Redesigned player, lyrics sources, timing, translations, pronunciation, meanings, lock screen | Experimental | [Lyrics](features/lyrics.md) |
| Audio effects | EQ, bass, compander, reverb, convolver, crossfeed, presets, AutoEq, per-song memory | Experimental | [Audio effects](features/audio-effects.md) |
| Pixie Download Manager | On-device downloads, offline backup and offline lyrics through the bundled engine | Experimental | [Pixie Download Manager](guides/pixie-download-manager.md) |
| Local Files | Browse and play audio in Spotify's Documents folder, edit tags/covers, import LRC | Experimental | [Settings reference](guides/settings-reference.md) |
| Web Player | Local browser controls on port 8787; optional temporary Cloudflare Quick Tunnel link | Experimental | [Settings reference](guides/settings-reference.md) and [SECURITY.md](../SECURITY.md) |
| Live Activity | Lock-screen/Dynamic Island lyrics, queue and controls (iOS 17+) | Experimental | [Settings reference](guides/settings-reference.md) |
| Privacy & flags | Telemetry blocking, ad/upsell filtering, clutter hiding, AI labels, Spotify flag overrides | Experimental | [Settings reference](guides/settings-reference.md) |
| Gestures & haptics | Vibration controls, Music Haptics, gesture zones, head gestures, keyboard shortcuts | Experimental / In development | [Settings reference](guides/settings-reference.md) |
| Workshop | Local and built-in content for shaders, lyrics styles, tab-bar styles, lock-screen styles, presets | Experimental | [Settings reference](guides/settings-reference.md) |

“Experimental” means the code exists and host, static or simulator checks pass; it does not mean
the feature has been verified inside Spotify 9.2.4 or on a device. Chroma Plus/Hub/cloud features
are **Not currently available**. See [feature overview](features/README.md) for the complete
honest status list.

## Everyday safety

- **Reset all settings** (Mod → Reset all settings) clears Spotium's preferences and restarts
  Spotify. It does not delete files Spotium or Pixie saved in Spotify's container.
- Settings can be exported/imported as JSON from Mod Info (About). Treat exports as personal
  data and do not share them publicly.
- Do not share your Web Player public link: anyone with it can view and control playback while
  the tunnel is on.
- Updating Spotify can break hooks. Stay on Spotify 9.2.4 with this tree.

## Next steps

- [Features](features/README.md) and [FAQ](faq.md)
- [Compatibility](compatibility.md) and [Troubleshooting](troubleshooting.md)
- [Verification status](detailed/verification/verification-status.md)
- [Repository README](../README.md)
