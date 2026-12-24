# Initialization and startup

This page describes what runs when Spotify loads `spotifyglass.dylib`, in what order, and which
conditions disable parts of the tweak. It is based on the source constructors, not on a live device
trace. No startup path has been runtime-verified on Spotify 9.2.4 in Phases 5–8.

## Injection and load

`scripts/pipeline.sh` injects the tweak package into Spotify's IPA with `cyan`, leaving Spotify's
bundle identifier unchanged by default. The tweak filter (`tweak/spotifyglass.plist`) targets
`com.spotify.client`. The dylib is built with Logos' internal runtime generator
(`spotifyglass_LOGOS_DEFAULT_GENERATOR := internal`), so it swizzles with the Objective-C runtime
and does not depend on Substrate inside the IPA.

`cydiaSubstrate`/Substrate is not used. At load time, dyld maps the app's libraries (including
`SpotifyAudioProbe.dylib` when Pixie is present) and then runs image initializers, so Objective-C
`+load`/Logos `%ctor` constructors and C `__attribute__((constructor))` functions can see the
mapped images. This is why Pixie's symbol probe can locate `SpotifyAudioProbe.dylib` from a
constructor and why `PixieDownloads.m` only checks for the engine's downloader symbol.

## Startup sequence

```mermaid
flowchart TD
    A["dyld maps spotifyglass.dylib (+ SpotifyAudioProbe.dylib)"] --> B["C constructors and Logos %ctors run"]
    B --> C["Core identity: SGRegisterPages, environment log, signing check, update watch (setting hooks)"]
    B --> D["SGLog / SGRequireClasses per hook file"]
    B --> E["Look selection: SGUIMode dispatch_once"]
    E -->|"iOS 18+ and Redesigned UI on"| F["Redesigned %ctors run %init; Native %ctors return"]
    E -->|"otherwise"| G["Native %ctors run %init; Redesigned %ctors return"]
    B --> H["Shared %ctors run (no look gate)"]
    B --> I["Flag forcers registered (Features, Redesign, AdBlock, Search, Lyrics, AI)"]
    B --> J["Pixie: forced remote-download flags if engine loaded"]
    J --> K["Spotify reads config flags via Flags.x provider"]
    K --> L["Settings pages built lazily from ModSettings/Pages"]
    L --> M["Mod Settings ctor: SGRegisterPages, SGCheckSigningOnce, SGLogEnvironmentState, SGWatchForUpdates"]
```

## Look selection

`Core/SGUIMode.m` reads the stored `spotifyglass.redesign` switch once per launch:

- `SGRedesignAvailable()` returns YES only on iOS 18.0+ (`@available(iOS 18.0, *)`).
- `SGRedesignedUIStored()` returns `SGRedesignAvailable() && SGFlag(SGKeyRedesign, NO)`.
- `SGRedesignedUI()` caches the stored answer with `dispatch_once` and logs `ui: redesigned` or
  `ui: native` (with a note when iOS is below 18).
- `SGNativeUI()` is `!SGRedesignedUI()`.

Below iOS 18 the stored key is left alone, both runtime functions answer native, the Appearance
switch shows “Needs iOS 18” and the tour greys out the redesign card. A phone that updates to
iOS 18 gets its stored redesign back. The obsolete `spotifyglass.redesign.untested`
acknowledgement written by PwEevee v1.0.2 is removed whenever settings are read; the stored
redesign switch and unrelated preferences are preserved.

Liquid Glass is optional and detected separately in `Core/SGCapabilities.h` (Foundation-only inline
helpers):

- `SGLiquidGlassAvailable()` checks that `NSClassFromString(@"UIGlassEffect")` responds to
  `effectWithStyle:`; `SGTintedLiquidGlassAvailable()` also checks instances respond to
  `setTintColor:`.
- `SGLiquidGlassScrollEdgeAvailable()` checks `UIScrollView` instances respond to
  `topEdgeEffect` and `UIScrollEdgeEffectStyle` responds to `softStyle`.
- `SGGlassMaterialFor(liquidGlass, reduceTransparency)` selects `Solid` under Reduce Transparency,
  otherwise `Liquid` when available and `Blur` on iOS 18; `SGRTabBarFallbackAppearance` becomes
  opaque dark with no blur under Reduce Transparency; `SGRedesignSupportedOnVersion` mirrors the
  iOS 18 floor for host tests.

`Core/SGGlass.m` and `Redesigned/Kit/SGRGlass.m` turn these into effects, panes, the dark material
tab bar appearance and filled capsule buttons on iOS 18. `@available(iOS 26.0, *)` remains only
around the iOS 26 API calls for compile-time safety, never as the redesign's availability gate.

The Native/Redesigned split is enforced at constructor level:

- `Native/` hook files begin `%ctor` with `if (!SGNativeUI()) return;` (for example
  `Native/Home/HomeGradient.x` uses `if (!SGNativeUI() || !SGFlag(SGKeyHomeGradient, NO)) return;`).
- `Redesigned/` hook files begin `%ctor` with `if (!SGRedesignedUI()) return;`.
- `Redesigned/*Field.x` and `Kit/SGRGlassDesign.x` register their flag forcers with
  `SGRedesignForceFlags(owner, flags)` before that gate, so settings rows can report locked flags
  for the stored look; the forcer returns nil unless the relevant look is active, and `%init` still
  runs only after the gate. `Kit/SGRGlassDesign.x` installs the `prefersLiquidGlassNavigationBar`
  hook only when `SGLiquidGlassAvailable()`; scroll-edge hooks gate on
  `SGLiquidGlassScrollEdgeAvailable()`.

## `%ctor` inventory (by layer)

The tree contains Logos constructors (`%ctor`) and plain C constructors. Counting is useful for
audits; use `grep -rn '^%ctor' tweak/Sources` for the live list.

| Layer | Hook/ctor files | Gate or condition | Registration / notes |
|---|---|---|---|
| `Native/` | hook ctors | `SGNativeUI()` plus feature switch where applicable | Hook only Spotify's own screens |
| `Redesigned/` | hook ctors (incl. flag-first field/kit ctors) | `SGRedesignedUI()` (after flag registration for field/kit) | Redesign Kit, screens and players |
| `Shared/` | constructors | No look gate; feature switch or engine presence | Works under either look |
| `App/` | `App/ModSettings.x`, `App/Onboarding/Onboarding.x` | Settings ctor always; onboarding only until seen | Settings ctor also calls `SGRegisterPages()`, `SGCheckSigningOnce()`, `SGLogEnvironmentState()`, `SGWatchForUpdates()` |
| `Diagnostics/` | `Diagnostics.x`, `PlayerState.x` | FLEX/debug build only (plus `SGIsDebugBuild()`) | Not in release tweak behavior |

Plain C constructors (`__attribute__((constructor))`) are used where Logos is unnecessary or a hook
is not involved:

- `Shared/AIContent/AIContent.m` — registers the AI-content flag forcer (non-overriding).
- `Shared/ListeningStats/ListeningStats.m` — creates the play recorder and adds it as a player
  state observer; also observes `UIApplicationWillTerminateNotification` to flush the TSV log.
- `Shared/Pixie/PixieDownloads.m` — `forceRemoteDownloads()` checks for the engine's downloader
  symbol, reads `SAPOfflineBackupPatched()`, and registers a non-overriding flag forcer for the
  remote-downloads flags plus the offline-listening toggle when the backup patch is present.

Other modules that register state or forcers in `%ctor`/constructors:

- `Shared/Flags/Flags.x` hooks Spotify's flag provider and consults `SGForcedFlagValue`.
- `Shared/AdBlock/AdBlock.m`, `Shared/AdBlock/Clutter.m`, `Shared/LyricsSources/LyricsSources.m` and
  `Redesigned/Kit/SGRedesign.m` register forcers through `SGRegisterFlagForcer`.
- `Shared/Pixie/OfflineLyrics.x` returns early from `%ctor` when no lyrics source is enabled; on
  the main queue's first turn it checks whether Pixie's offline-lyrics patch is present before
  reading or writing Spotify's `lyrics_offline.sqlite3`.
- `Shared/LockScreenLyrics/LockScreenLyrics.x` returns early when `SGFlag(SGKeyLockScreenLyrics, NO)`
  is off; otherwise it hooks `MPNowPlayingInfoCenter` and starts a timer lazily when playback is
  reported.
- `Shared/Player/KeyCommands.x` resolves
  `ContainerUI_RootUIInternalImpl.RootViewController` with `objc_getClass` and calls `%init` with the
  resolved class; if missing it logs and skips shortcuts.
- `Shared/Player/SpeedPitch.x`, `Shared/AudioEffects/AudioEffects.x` and
  `Shared/Haptics/MusicHaptics.x` rebind Spotify's imports of Core Audio C functions
  (`AudioUnitSetProperty`, `AudioOutputUnitStart`) via `SGRebindImport` before calling `%init`. Each
  replacement chains to the previously installed replacement.

## Hook registration helpers

- `%init;` — Logos registers the class hooks in the current file. For a runtime-resolved class name
  (with dots not valid in Logos identifiers), the constructor passes the Class:
  `%init(ContainerUI_RootUIInternalImpl_RootViewController = root);`.
- `SGRequireClasses(@[@"ClassA", ...])` — logs each class missing on the running Spotify build.
  It does not throw; a feature whose required class is absent stays inactive while other hooks run.
- `SGRegisterPages()` (called in `App/ModSettings.x`) — registers `SGPage` as a page Spotify's
  navigation stack accepts (`Settings/SGPage.m`), so pushed pages behave like Spotify's own.
- `MGLog` / `SGLog` — logs via `os_log` with the `[spotifyglass]` prefix; `SGLogLong` splits long
  dumps.

## Startup side effects

- Environment logging (`SGLogEnvironmentState()` in `App/ModSettings.x`) logs the Spotify version,
  support classification, EeveeSpotify presence and Live Activities plist state once at launch.
- Signing check (`SGCheckSigningOnce()`) checks whether the signature's App ID allows opening from
  the lock-screen card; a warning row appears on Mod Settings and the tour defers its sheet until
  the tour finishes.
- Update watch (`SGWatchForUpdates()`) starts the update notice observer; the update check runs
  from `SGModSettingsPage()` and respects a six-hour cache.
- State migrations run on first read/launch: `SGMigrateKey` moves old `.redesign.` keys for
  controls, music haptics, Live Activity; `SGLyricsMigrateLegacyKeys` converts old Musixmatch
  switches into a source order; `SGDSPSetGraphicEqPath` migrates the old Graphic EQ folder key;
  `SGUIMode` removes the obsolete `spotifyglass.redesign.untested` key.
- `SGKeyStock` is set by Reset all settings so unset switches read off after a reset.

## What is not initialized

- Chroma account, Hub, Workshop, themes/looks, server-backed features: not implemented and remain
  blocked per the feature matrix.
- Spotify 9.2.8-specific paths: unsupported and fail-closed in the pipeline; environment warnings
  report the version as unsupported.
- Pixie engine UI when the engine is absent: `SGPixieSettingsPage()` falls back to an explanatory
  page; download rows do not appear. The build pipeline is expected to include Pixie by default.

## Related documents

- [Hooking and runtime resolution](hooking-and-runtime-resolution.md)
- [Settings and preferences](settings-and-preferences.md)
- [Spotify compatibility](spotify-compatibility.md)
- [Pixie](pixie.md)
