# Architecture overview

Spotium is a single Theos tweak (`tweak/Sources`, built into the `spotifyglass` dylib) injected
into the decrypted Spotify iOS app, plus small helper extensions built by `scripts/pipeline.sh`.
The primary target is **Spotify 9.2.4** (build `920402656`). The current tree also contains the
required **Pixie Download Manager 1.5** engine (`vendor/vitrine-pixie/`, compiled into
`SpotifyAudioProbe.dylib` by the upstream builder) and helper binaries/dylibs for the widget,
Safari extension, App Groups and optional FLEX inspection.

No compiled IPA is currently produced by this tree: `scripts/pipeline.sh` stops at
`scripts/verify-foundation.py` (exit 3/4/5). The standalone tweak package builds. See
[packaging and installation](packaging-and-installation.md).

## Layer model

The source tree is split into four layers with one-way imports enforced by
`scripts/check-layers.sh` and run by `tweak/Makefile` before every build:

```mermaid
flowchart BT
    Core["Core + Headers + Settings + Diagnostics"]
    Shared["Shared: behaviour shared by both looks"]
    Native["Native: Spotify's screens, SGNativeUI()"]
    Redesigned["Redesigned: system-material/Liquid Glass look, SGRedesignedUI()"]
    App["App: Mod Settings, About, onboarding"]
    Core --> Shared
    Core --> Native
    Core --> Redesigned
    Settings --> App
    Shared --> Native
    Shared --> Redesigned
    Native --> App
    Redesigned --> App
    Shared --> App
```

| Layer | Purpose | Gate / rules |
|---|---|---|
| `Core/`, `Headers/`, `Diagnostics/` | Logging, preferences, look selection, capability detection, flag forcers, glass helpers, view-tree walking, C import rebinding, Spotify class headers, FLEX diagnostics | No imports of higher layers |
| `Settings/` | Mod Settings page framework (`SGPage`, `SGModPage`, `SGPageStyle`, `SGGlowSwitch`) | May import `Core`/`Headers` only |
| `Shared/` | Features that draw nothing on Spotify's screens (works under either look) | May import `Core`/`Settings`/`Headers`; no look gate |
| `Native/` | Tweaks on Spotify's own screens, active only when Redesigned UI is off | Every hook `%ctor` starts `if (!SGNativeUI()) return;` |
| `Redesigned/` | The redesign and its Kit, active only when Redesigned UI is on and iOS ≥ 18; Liquid Glass is optional (iOS 26+), with system-material fallbacks on iOS 18 | Every hook `%ctor` starts `if (!SGRedesignedUI()) return;`; flag-registration ctors register forcers first, then gate `%init` |
| `App/` | Root Mod Settings page, composed Player/Lyrics/Appearance pages, Mod Info/About, onboarding and environment warnings | May import all layers |

The two looks never run together. When both need a change to the same Spotify screen, each layer
keeps its own implementation (`SG…` native, `SGR…` redesign) and its own keys. Cross-layer access
goes through `Core` registries (`Core/SGFlagForce.h`) or functions declared low and defined high
(for example `SGOpenModSettings`).

## Subsystem map

| Subsystem | Main location | Entry points | Details |
|---|---|---|---|
| Look selection | `tweak/Sources/Core/SGUIMode.m`, `tweak/Sources/Core/SGUIMode.h` | `SGRedesignedUI()`, `SGNativeUI()`, `SGRedesignedUIStored()`, `SGRedesignAvailable()` | [Initialization](initialization.md) |
| Preferences and settings UI | `Core/SGPrefs.*`, `Settings/*`, `App/ModSettings.x`, `App/Pages.m` | `SGFlag`, `SGEnabled`, `SGSetEnabled`, `SGModPage`, `SGRegisterPages()` | [Settings](settings-and-preferences.md) |
| Runtime hooking and rebinding | Logos `%hook`/`%ctor`, `Core/SGRebind.*`, `Core/SGLog.*` | `%init`, `SGRebindImport`, `SGRequireClasses` | [Hooking](hooking-and-runtime-resolution.md) |
| Flags | `Shared/Flags/*`, `Core/SGFlagForce.*` | `Flags.x` provider hook, generated `SGFlagList.m`, All flags/Labs pages | [Settings](settings-and-preferences.md) |
| Player state/control | `Shared/Player/PlayerState.*`, `PlayerControl.*`, `PlayerEvents.*` | `SGAddPlayerStateObserver`, `SGPlayerState`, `SGPlayer*` | [Player](player-and-playback.md) |
| Speed/pitch, gestures, sleep timer | `Shared/Player/SpeedPitch*`, `SGTimePitch.*`, `KeyCommands.*`, `SleepTimer.*`, `Shared/Gestures`, `Shared/HeadGestures` | import-slot rebinding, `SPTPlayerState.playbackSpeed` hook, menus | [Player](player-and-playback.md) |
| Audio effects | `Shared/AudioEffects/*` | `AudioEffects.x` rebinds `AudioOutputUnitStart`; `AudioEffects.h` setters; `AudioEffectsPage.h` pages | [Audio effects](audio-effects.md) |
| Haptics | `Shared/Haptics/*` | `ControlHaptics.x`, `MusicHaptics.x`, `SGMusicAnalyzer.m`, `HapticsSettings.m` | [Player](player-and-playback.md) |
| Lyrics | `Shared/Lyrics`, `LyricsSources`, `LyricsTranslation`, `LyricsMeanings`, `LockScreenLyrics`, `Redesigned/Lyrics`, `Native/Lyrics` | `KaraokeSource.x`, `LyricsHook.x`, `SGRKaraokeView.m`, `LockScreenLyrics.x` | [Lyrics](lyrics.md) |
| Lock-screen artwork | `Shared/LockScreenArtwork/*` | `MPNowPlayingInfoCenter` hooks, Canvas/Apple Music fetchers | [Lyrics](lyrics.md) |
| Pixie downloads | `vendor/vitrine-pixie/`, `Shared/Pixie/*`, `Shared/AdBlock/AdNetwork.x`, `Shared/Lyrics/KaraokeSource.x` | pipeline engine build, `SGPixie*` wrappers, menus, offline lyrics bridge | [Pixie](pixie.md) |
| Local files | `Shared/LocalFiles/*` | Documents scan/import, `spotify:local:` URIs, "Your Files" pages | [Player](player-and-playback.md) |
| Web Player | `Shared/WebPlayer/*`, `vendor/cloudflare-tunnel/` | local HTTP server on 8787, optional Quick Tunnel, settings page | [Networking](networking.md) |
| Live Activity | `Shared/LiveActivity/*`, `extension/LiveActivity/` | `LiveActivity.x`, Swift bridge, App Intents metadata merge | [Networking](networking.md) / [Packaging](packaging-and-installation.md) |
| Privacy, ads and flags | `Shared/AdBlock/*`, `Shared/Privacy/*`, `Shared/Flags/*` | `NSURLProtocol`, delegate hooks, protobuf response filtering | [Networking](networking.md) |
| Listening stats and AI markers | `Shared/ListeningStats/*`, `Shared/AIContent/*` | `SGPlayerStateObserver`, play-log TSV/export, flag forcer | [Settings](settings-and-preferences.md) |
| Fonts and icons | `Shared/Fonts/*`, `App/About/AppIcon.m`, `icons/`, `scripts/app-icons.py` | `UIFont`/CoreText hooks, alternate icon injection | [Player](player-and-playback.md) / [Packaging](packaging-and-installation.md) |
| Onboarding, environment warnings, About/Updates | `App/Onboarding/*`, `App/About/*`, `App/Banner/*` | Mod Settings constructor, signing/usage/update checks | [Initialization](initialization.md) |
| Extensions and shim | `extension/OpenSpotify`, `extension/LiveActivity`, `extension/AppGroups` | pipeline builds and injection | [Packaging](packaging-and-installation.md) |

## How a feature is put together

A typical feature in `Shared/`, `Native/` or `Redesigned/` is a directory with:

- `<Feature>.h` — preference keys (`SGKey…` with `spotifyglass.` values) and public functions.
- `<Screen>.x` / `<Mechanism>.x` — Logos hooks ending in a `%ctor` with the layer gate (if any),
  `%init`, and `SGRequireClasses(...)` for classes the feature needs.
- `<Feature>Settings.m` — `SGModPage` sections/rows built with `Settings/SGModPage.h`, assembled into
  the root/module pages by `App/Pages.m` or `App/ModSettings.x`.
- `<Model>.m` — plain Objective-C/Swift logic that can be compiled and tested in a host harness
  without Spotify.

`tweak/Makefile` globs every `.m`, `.x` and `.swift` under `Sources/`, so adding a feature requires
no Makefile edit. `Core/` and `Shared/` helpers that need host tests are kept Foundation-only so
`harness/phase7` and `harness/vitrine` can compile the production file on macOS.

## Feature flow examples

- **Lyrics:** Spotify requests lyrics → `LyricsHook.x` swaps in lines from `LyricsSources` when the
  chain has a better answer → `KaraokeSource.x` keeps lines and the player clock → the redesign's
  `SGRKaraokeView` renders word timing, translations and pronunciation; `LockScreenLyrics.x`
  rewrites the artist field of `MPNowPlayingInfoCenter`; `OfflineLyrics.x` saves downloaded tracks'
  lines into Pixie's patched SQLite table when present.
- **Audio effects:** `MusicHaptics`, `SpeedPitch` and `AudioEffects` each rebind Spotify's import of
  `AudioOutputUnitStart` and add their render notify; the audio-effects notify runs each finished
  buffer through `SGDSPEngine` before the speaker. `AutoEq.m`'s single route observer calls
  `SGDSPOutputChanged` before AutoEq's per-output correction.
- **Pixie download:** Spotify's player context menu → `PlayerDownload.x` footer row → Pixie's
  `SAPDownloadTrackReporting` and banner. Settings → `PixieSettings.m` → engine's
  `SAPCreateDownloadsSettings`. Network attributes/remote config are rewritten by `AdNetwork.x` +
  `PixieNetwork.m` when the engine reports the relevant capabilities.

## Design rules and constraints

- **Two looks, never both:** do not merge the native and redesign copies of the same screen/editor.
- **iOS 18 floor; Liquid Glass optional:** capability checks live only in `Core/SGCapabilities.h`
  (`UIGlassEffect` and selectors, tinted glass, scroll-edge classes, material selection).
  `Core/SGGlass.m` and `Redesigned/Kit/SGRGlass.m` draw Liquid Glass on iOS 26+ and dark
  system-material/solid fallbacks on iOS 18; screens do not add their own iOS 26 redesign gates.
  There are no Liquid Glass-specific settings rows; `spotifyglass.redesign.untested` is removed at
  launch and unrelated settings are preserved.
- **Keys** start with `spotifyglass.` except the deliberate legacy `spotipw.usage` telemetry
  preference and persisted compatibility paths/keys. Switches are generally read at launch; the
  exceptions (audio effects, haptics, Live Activity, Web Player, local files, tab editor, Home
  gradient colours/strength/height, environment warnings) apply as they change.
- **Fail soft:** missing Spotify classes/selectors/symbols log and disable the affected hooks or
  return a safe fallback (`Unknown`, nil, pass-through). Pixie symbols are resolved only from the
  mapped `SpotifyAudioProbe.dylib` image.
- **Spotify 9.2.8 is unsupported and fail-closed.** `Core/SGSpotifySupport.h` uses exact-match
  support lists (9.2.4 supported, 9.1.90 likely, everything else unsupported).
- **No second download engine.** Pixie is required and default-on in the pipeline; `--no-pixie` /
  `PIXIE=0` is a diagnostic hatch only.
- **Honest evidence:** static presence of a class/selector/flag is not runtime verification. See
  [Verification status](../verification/verification-status.md) and
  [Feature matrix](../verification/feature-matrix.md).

## Related documents

- [Initialization](initialization.md)
- [Hooking and runtime resolution](hooking-and-runtime-resolution.md)
- [Settings and preferences](settings-and-preferences.md)
- [Spotify compatibility](spotify-compatibility.md)
- [Packaging and installation](packaging-and-installation.md)
- [Developer guide: adding a feature](../development/adding-a-feature.md)
