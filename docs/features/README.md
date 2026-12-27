# Feature overview

Spotium's feature presentation uses four plain-language labels:

- **Verified in Spotify** — complete, usable and verified in the target Spotify runtime with
  recorded Spotify runtime and physical-device evidence.
- **Experimental** — implemented in source with host, static and/or simulator checks; Spotify
  runtime and/or physical-device verification is still pending. Experimental features may not
  work reliably in Spotify.
- **In development** — partial, or waiting for a missing Spotify contract.
- **Not currently available** — not implemented, blocked or unauthorized.

**No feature is Verified in Spotify yet.** Nothing in this tree has been verified inside Spotify
9.2.4 on a physical device, and no public build is offered. Source existence, host/static tests
and simulator harness renders are not Spotify runtime or device evidence. Treat every
implemented feature as experimental until device evidence is recorded. The complete 85-ID
audit, individual evidence and remaining work are preserved in the
[feature matrix](../detailed/verification/feature-matrix.md).

This feature overview describes product status. Repository-level restrictions, such as GitHub
Issues being disabled in the temporary testing repository, are temporary testing choices, not
feature limitations; see the [FAQ](../faq.md) and [planned repository transition](../detailed/development/repository-transition.md).

## Looks and appearance

| Feature | Status | Summary | Details |
|---|---|---|---|
| Redesigned look (iOS 18+) | Experimental | Clean-sheet tab bar, Home, Search, Library, player and lyrics. Liquid Glass on iOS 26+; dark material fallbacks on iOS 18. | [Player looks](../guides/player-looks.md) |
| Native look (iOS 16+) | Experimental | Keeps Spotify's own screens and adds Spotium's hide switches, glass controls, gradients and accent options. | [Player looks](../guides/player-looks.md) |
| Accent, fonts, icons, AMOLED, Home gradient | Experimental | Accent presets and automatic cover colour; system and imported fonts; alternate icons when built by the pipeline; AMOLED for Native; Home gradient. | [Settings reference](../guides/settings-reference.md) |
| Settings search and look pages | Experimental | Search across Mod Settings, restart-required bar, preview cards, lyrics style/timing/translation/pronunciation pages, backup and reset. Simulator-rendered. | [Settings reference](../guides/settings-reference.md) |
| Tab bar and mini player | Experimental | Redesigned tab bar and mini-player options: icons only, Apple-style icons, fade under the tab bar, square cover, Play-only controls and artist under the title, refreshed live from settings. Build and simulator checked only; not verified inside Spotify. | [Settings reference](../guides/settings-reference.md) |

## Player and lyrics

| Feature | Status | Summary | Details |
|---|---|---|---|
| Redesigned player | Experimental | Rebuilt player layout, artwork field, lyrics view, footer and landscape layout. Simulator harness renders the real player source. | [Player looks](../guides/player-looks.md) |
| Lyrics chain | Experimental | Imported LRC, Spicy Lyrics (own key), BiniLyrics, AMLL, Musixmatch, Unison, NetEase, LRCLIB, PetitLyrics, QQ Music, KuGou and Genius, merged into one timed result; optional on-device translation and Keep screen on. QQ Music, KuGou and part of LRCLIB are adapted from GPL-3.0 Glassify, AMLL and Spicy Lyrics from GPL-3.0 Vitrine; live replies are not verified inside Spotify. | [Lyrics](lyrics.md) |
| Apple Music-style lyrics | Experimental | Word and line highlighting, estimated word timing, duets, instrumental dots, pronunciation, translation, meanings and delay. Translation includes on-device Apple Translation and Apple Intelligence on iOS 26+ (adapted from GPL-3.0 Vitrine), alongside the public and cloud translators. | [Lyrics](lyrics.md) |
| Game Mode | Experimental | Adds `MixWithOthers` and drops `DuckOthers` from Spotify's audio-session category requests while enabled; games and iOS can still interrupt playback. Helper checks only, not verified inside Spotify. | [Settings reference](../guides/settings-reference.md) |
| Lock-screen lyrics and animated artwork | Experimental | Current sung line on the lock screen, optional line splitting and gap; iOS 26+ Canvas/Apple Music animated cover artwork. | [Lyrics](lyrics.md) |
| Clean-room player shaders | Experimental | Five optional Metal shader backgrounds for the Redesigned player, driven by audio and lyrics; `spotium.shader` v1 import/export. Not Chroma WGSL compatible. | [Settings reference](../guides/settings-reference.md#player-shaders-clean-room-metal) |

## Audio and playback

| Feature | Status | Summary | Details |
|---|---|---|---|
| Audio effects | Experimental | Output gain/limiter, compander, bass boost, 15-band EQ, Graphic EQ, convolver, ViPER DDC, Liveprog, reverb, widening, balance, crossfeed and tube modelling. | [Audio effects](audio-effects.md) |
| Presets and headphone correction | Experimental | Built-in and user presets, AutoEq curve lookup/cache, per-output presets and auto-applied corrections. | [Audio effects](audio-effects.md) |
| Speed and pitch | Experimental | Tempo and pitch adjustment through Apple's time/pitch audio unit; also used by sleep-timer fade. | [Settings reference](../guides/settings-reference.md) |
| Per-song memory | Experimental | Remembers speed, pitch and reverb per track across track changes and Spotify restarts (up to 500 tracks). | [Audio effects](audio-effects.md) |
| Sleep timer and haptics | Experimental | Quick timers, end-of-track/album, fade, Vibration controls and Music Haptics analyser. | [Settings reference](../guides/settings-reference.md) |
| Gesture zones, head gestures, hardware keys | In development / Experimental | Double-tap artwork zones are inert on Spotify 9.2.4 because a required host class is absent; head gestures and keyboard hooks are guarded but unverified. | [Troubleshooting](../troubleshooting.md) |

## Downloads, local media and integrations

| Feature | Status | Summary | Details |
|---|---|---|---|
| Pixie Download Manager | Experimental | Required download engine (Pixie 1.5 / Vitrine-Pixie), download/offline rows, Offline Backup and offline lyrics storage. | [Pixie Download Manager](../guides/pixie-download-manager.md) |
| Local Files | Experimental | Browse, import and play audio from Spotify's Documents folder; edit tags/covers; imported LRC lyrics. | [Settings reference](../guides/settings-reference.md) |
| Web Player | Experimental | Opt-in local web page on port 8787; optional on-device Cloudflare Quick Tunnel link with per-session key. | [SECURITY.md](../../SECURITY.md) |
| Live Activity | Experimental | Lock-screen/Dynamic Island lyrics, queue and control views (iOS 17+), driven by local updates. | [Settings reference](../guides/settings-reference.md) |
| Listening stats | Experimental | Local play log, Spotify streaming-history import, 24-hour chart, streaks and top lists. | [Settings reference](../guides/settings-reference.md) |
| Safari extension “Open in Spotify” | Experimental | Opens Spotify links from Safari in the app; extension routing tests exist, extension runtime unverified. | [Compatibility](../compatibility.md) |
| App Groups shim | Experimental | Moves widget App Group reads to the re-signed app's group; build-time component, runtime unverified. | [Architecture](../detailed/architecture/packaging-and-installation.md) |

## Settings, customisation and privacy

| Feature | Status | Summary | Details |
|---|---|---|---|
| Workshop (local and built-in) | Experimental | Six categories (Shaders, Lyrics shaders, Tab-bar styles, Lock-screen styles, Presets, Audio presets) with validated local `spotium.workshop` v1 files. Nothing is downloaded or uploaded. | [Settings reference](../guides/settings-reference.md#workshop-local-and-built-in-content) |
| Privacy, ad blocking and clutter | Experimental | Client-side telemetry blocking, clean shared links (tracking parameters removed from copied/shared Spotify links), ad/upsell filtering, clutter hiding and blocked-artist filtering. No server-side subscription rewrite. | [Settings reference](../guides/settings-reference.md) |
| AI content markers | Experimental | Optional Spotify AI badge flags and an “Include likely AI” option. | [Settings reference](../guides/settings-reference.md) |
| Flags, Labs and diagnostics | Experimental | Searchable remote-config flags, Labs page, local problem/crash reports, ten-language Spotium UI and settings search. | [Settings reference](../guides/settings-reference.md) |

## Not currently available

- **Spotium v4 public installable release or IPA download** — no Spotium v4 IPA is distributed;
  the canonical pipeline is blocked by the foundation gate. The predecessor **PwEevee**
  repository keeps historical public releases with IPA/.deb assets; those legacy builds are not
  Spotium v4.
- **Chroma Plus / Hub / cloud Workshop / server compiler / AI translation flow** — proprietary or
  unauthorized services, not implemented.
- **Chroma WGSL shaders, themes/Looks, tab-bar shaders, HDR, visualizer backgrounds** — not
  implemented; Spotium's shader format and local Workshop are separate clean-room work.
- **Sing / stem mixer / Stage**, animated covers in Spotify's own player, custom logo editors,
  Shazam recognition, ambient sounds, recap games, community chat linking and AutoMix parity.
- **iPad and iPhone Duo layouts**, full app-wide language coverage of Spotify-owned screens, and
  problem-report upload.
- **Verified Spotify 9.2.4 runtime or physical-device operation** for any listed feature.
