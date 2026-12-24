# Getting started

Spotium is a modification for the Spotify iPhone app. It is currently a **development source
tree**, not a public release: there is no downloadable build, no stable channel and no release
schedule. A build can only be made by a developer from a clean Spotify 9.2.4 IPA, and the pipeline
is currently blocked (see [Known issues](known-issues.md)).

## Requirements

- **Spotify 9.2.4** installed on the iPhone is the only supported host version. Spotify 9.2.8 and
  other versions are unsupported; Spotium warns you and does not enable 9.2.8-specific code.
- **iOS 16 or newer** (the tweak's deployment target). The **Redesigned look needs iOS 18 or
  newer**; on iOS 17 and older Spotium runs the native look. Liquid Glass is optional: it is used
  on iOS 26+, while iOS 18 uses dark system-material fallbacks.
- A **signed IPA** containing Spotium, built and installed by a developer. Installing an unsigned
  or self-signed modified IPA requires a signing method that matches the patched app's bundle
  identifier and entitlements (including App Groups used by the Live Activity and Safari
  extensions).
- No Spotium account or sign-in exists in this tree. Chroma account/Plus features are not
  implemented.

Read [SECURITY.md](../../SECURITY.md) before installing any modified Spotify build: it runs with
Spotify's permissions and can access your local network when the Web Player is enabled.

## Installing a development build (when one is available)

No IPA was produced in Phases 5–11 because the canonical build is blocked at the foundation gate
(an authorized, buildable Chroma 9.2.4 foundation is missing) and distribution is not authorized.
If a developer gives you a signed build built from this tree:

1. Make sure Spotify 9.2.4 is the app that the build is based on. Do not install it over a
   different Spotify version.
2. Install the signed IPA with the developer's usual method (for example `scripts/install.sh` with
   `.signing.env`, or a signing service/AltStore-style tool that preserves the entitlements).
3. Open Spotify and approve any permission prompts (for example Local Network if you enable the
   Web Player; Motion & Fitness for head gestures; Live Activities in iOS Settings → Spotify).
4. Expect an **unverified build**: no feature in this tree has been exercised on a device in Phases
   5–8. Read [Known issues](known-issues.md) first.

If Spotify shows a warning row at first launch (unsupported version, missing capability key,
injected EeveeSpotify, or a signing limitation), read it before using the affected features. Tap
the row for details.

## Finding Spotium

- Open **Spotify → Settings → Mod Settings** (the row is added near the bottom/top of Spotify's
  Settings list).
- Or open the **side drawer** (profile/menu) and choose **Mod Settings**.
- Or **long-press Home** on the tab bar.
- On the first launch, the welcome tour explains the two looks and the main areas. You can replay
  it from the **Mod** section at the bottom of Mod Settings.
- Some features apply immediately; switches marked with a restart note need Spotify to be closed
  and reopened (Spotium offers to restart).

## A quick tour

| Area | What it offers | Details |
|---|---|---|
| Appearance | Redesigned UI (iOS 18+, on by default; Liquid Glass on iOS 26+, system materials on iOS 18), accent colour, AMOLED black, Home gradient, app fonts, app icon | [Player looks](player-looks.md) |
| Player | Native/redesigned player options, Now Playing bar, Vibrations, Lock screen widget, Blocked artists, Gestures, AirPods gestures, Lyrics | [Settings reference](settings-reference.md) |
| Audio effects | 12 effects, presets, headphone correction (AutoEq), per-output presets | [Audio effects](audio-effects.md) |
| Lyrics | Sources, word timing, translations, romanisation, meanings, lock-screen current line, animated lock-screen artwork | [Lyrics](lyrics.md) |
| Pixie Download Manager | On-device downloads, artist downloads, Offline Backup, offline lyrics | [Pixie Download Manager](pixie-download-manager.md) |
| Privacy & ads | Telemetry blocking, ad/upsell filtering, clutter hiding, blocked artists | [Settings reference](settings-reference.md) |
| AI content | Labels for AI-generated artist/track content | [Settings reference](settings-reference.md) |
| Listening stats | Local play log and streaming-history export | [Settings reference](settings-reference.md) |
| Web Player | Control playback from a browser on your Wi-Fi, optional temporary public link | [Settings reference](settings-reference.md) and [SECURITY.md](../../SECURITY.md) |
| Local Files | Play audio files stored in Spotify's Documents folder, edit tags/covers, import LRC | [Settings reference](settings-reference.md) |
| Live Activity | Lock-screen/Dynamic Island lyrics, queue and controls (iOS 17+) | [Settings reference](settings-reference.md) |
| All flags / Labs | Search and override Spotify's own feature flags | [Settings reference](settings-reference.md) |

## Everyday safety

- **Reset all settings** (Mod → Reset all settings) clears Spotium's preferences and restarts
  Spotify. It does not delete files Spotium or Pixie saved in Spotify's container.
- Settings can be exported/imported as JSON from Mod Info (About). Treat exports as personal data.
- Do not share your Web Player public link: anyone with it can view and control playback while
  the tunnel is on.
- Changing Spotify versions or updating Spotify can break hooks. Use Spotify 9.2.4 with this tree.

## Next steps

- [Settings reference](settings-reference.md)
- [Known issues](known-issues.md)
- [Verification status](../research/verification-status.md)
- [README](../../README.md)
