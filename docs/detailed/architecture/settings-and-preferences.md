# Settings and preferences

Spotium stores its preferences in Spotify's standard `NSUserDefaults` (`Core/SGPrefs.h`,
`Core/SGPrefs.m`) and presents them through its own page framework under Mod Settings
(`Settings/SGPage`, `Settings/SGModPage`, `Settings/SGPageStyle`, `Settings/SGGlowSwitch`). No
Spotium account or server-side settings exist.

This page owns the **implementation reference**: keys, defaults, migration and apply rules.
User-facing descriptions of pages and switches live in the
[settings reference](../../guides/settings-reference.md); if the two disagree, source wins.

## Key rules

- Every feature key starts with `spotifyglass.`, declared in the header of the feature that owns it
  (`#define SGKey… @"spotifyglass.…"`). This lets Reset all settings remove all feature keys by
  prefix without maintaining a list.
- **Deliberate exceptions:** `spotipw.usage` (`SGKeyUsage` in `App/About/About.h`) is kept outside
  the prefix so Reset all settings neither turns the daily update check off nor undoes an opt-out.
  Persisted legacy `spotipw.*` folder names and keys (see [Stored files](#stored-files-and-paths))
  are kept for compatibility and are not feature switches.
- `SGKeyStock` (`spotifyglass.stock`) is written by the reset. `SGFlag` returns the switch's
  fallback only when the key is unset **and** `SGKeyStock` is not set; after a reset every unset
  switch reads off. The stock key itself remains so a second launch still reads stock.
- Flag overrides use `spotifyglass.flag.<Spotify flag key>` (`SGFlagOverridePrefix` in
  `Core/SGPrefs.m`); nil removes the override.
- Imported keys from older builds are moved once with `SGMigrateKey(from, to)` (only when `from`
  exists and `to` does not). Migrated examples: control/music haptics and Live Activity keys from
  `spotifyglass.redesign.*` to shared `spotifyglass.*`; old Musixmatch switches migrate into the
  lyrics source order; the Graphic EQ folder key migrates on first read. The obsolete
  `spotifyglass.redesign.untested` acknowledgement written by PwEevee v1.0.2 is removed when
  settings are read; `spotifyglass.redesign` and unrelated keys are left untouched.

## Accessors

| Function | Behaviour |
|---|---|
| `SGFlag(key, fallback)` | Stored bool if present; otherwise `fallback`, unless `SGKeyStock` is set (then NO) |
| `SGEnabled(key)` | `SGFlag(key, YES)` — unset switch is on (hides/on-by-default features) |
| `SGHidden(key)` | `SGFlag(key, NO)` — unset switch is off (opt-in features) |
| `SGSetEnabled(key, on)` | Stores a bool |
| `SGInt(key, fallback)` / `SGSetInt` | Integer choice index (choice rows) |
| `SGFlagOverride(key)` / `SGSetFlagOverride` | Spotify remote-config flag override |
| `SGRestartSpotify()` | `synchronize` then exits the app after 0.3 s so launch-read switches reload |

`SGModRow` constructors encode the default: `SGSwitchRow`/`SGEnabled` are on until switched off;
`SGHideRow`/`SGHidden` and `SGOptionRow` are off until switched on; `SGFlagRow` forces on and
`SGKillRow` forces off; `SGUnstableRow` warns before enabling.

## When settings apply

| Behaviour | Features | Notes |
|---|---|---|
| **Read at launch (restart needed)** | Most hide/switch features, `spotifyglass.redesign`, lyric source on/off, AI content flags, environment-sensitive features | Pages show `SGRestartNote`; the Appearance redesign switch offers to restart |
| **Apply immediately** | Audio effects (sliders/choices as dragged), Vibrations/Button taps, Music Haptics, Live Activity, Web Player, Local Files, tab editor rows (through `SGRRefreshTabBar`), mini-player rows (through `SGRRefreshNowPlayingBar`), Home gradient colour/strength/height (not its switch), lyrics display options (word timing, romanisation, delay, translation size/language, landscape), per-output preset/delay choices, listening stats recording switch | Hooks re-read keys, or the page applies through the feature's setter |
| **Read once per launch by hook** | A switch checked in `%ctor` (`LockScreenLyrics.x`, `HomeGradient.x`, many hide rows) | Changing it in settings does not re-register hooks until restart |

The Lyrics delay slider applies while dragged; per-output delay reads the current audio output's
value when `spotifyglass.lyricsDelayPerOutput` is on and a stored value exists, else the global
delay. Per-output audio presets apply on route changes through `AutoEq.m`'s single
`AVAudioSessionRouteChangeNotification` observer.

## Mod Settings structure

`App/ModSettings.x` injects a “Mod Settings” row into Spotify's Settings list, the side drawer's
list, and (by holding Home on the tab bar) the root page. `SGRegisterPages()` registers `SGPage`
so it can be pushed on Spotify's navigation stack (`SGShowPage` presents it if not pushable).

Root page layout (built by `SGModSettingsPage` in `App/ModSettings.x`):

1. Optional signing warning row.
2. Environment warning rows (`SGEnvironmentWarningRows()`): unsupported version, injected
   EeveeSpotify, missing `NSSupportsLiveActivities` (iOS 17+), missing `MusicHapticsSupported`,
   `UIDesignRequiresCompatibility=true` with the redesign stored on iOS 26+ (Liquid Glass
   available). Tapping a row shows an alert; no launch alert. `SGLogEnvironmentState()` logs
   version support/EeveeSpotify/Live Activities once at startup.
3. **Mod Info** row (opens About; value is `SG_VERSION`).
4. **Appearance** section (`SGAppearanceSection` in `App/Pages.m`): Redesigned UI glow switch
   (iOS 18+; otherwise “Needs iOS 18”), stored look's accent colour, native AMOLED, app font
   row, app icon row. There are no Liquid Glass-specific settings to hide or disable: Liquid
   Glass is automatic on iOS 26+, and iOS 18 uses system-material/solid fallbacks. The obsolete
   `spotifyglass.redesign.untested` key is cleaned up while `spotifyglass.redesign` and unrelated
   appearance settings are preserved.
5. Parts section: **Navbar**, **Player**, **Audio effects**, **AI content**, **Listening stats**,
   **Web Player**, **Local Files**, **Pixie Download Manager**, **Live Activity** (iOS 17+), and
   **Home & Library** only in the native/stored-native look.
6. **Premium, ads & privacy** and **Labs**.
7. **All flags** (searchable; Auto/Off/On or value fields).
8. **Mod** section: updates/about row(s), welcome tour again, reset all settings, links.

`App/Pages.m` composes the Player page (shared sections plus look-specific Now playing bar/Queue &
devices or Now playing; native player screen sections; Vibrations; Lock screen widget; Blocked
artists; Gestures; AirPods gestures; Hold cover for 2× speed; Game Mode; Lyrics), the Lyrics page
(sources section, imported LRC, Spicy key row when available, lyrics for every track, show source
in redesign, lock-screen lyrics, glass lyrics card in native, Keep screen on, redesign display
section with word timing, romanised, delay, delay per output, text sizes, translation language,
meanings, landscape and auto-hide; translation section; lock screen widget), and the Appearance
section. Pages use `SGRedesignedUIStored()` to show the stored look's rows. The Player and Now
playing bar pages include **Hide Switch to video** (`SGKeyHideSwitchToVideo`,
`spotifyglass.hide.switchToVideo`); the Premium, ads & privacy page states that **Hide ads** only
filters app ad requests on this device and that server-controlled audio ads are not blocked.
Sliders, option rows and toggles that are read on each tick (lyrics delay, Keep screen on via
`SGLyricsAwakeRefresh()`, Hold cover for 2× speed, Game Mode, Clean shared links) apply without a
restart.

The **Listening stats** page (`Shared/ListeningStats/ListeningStatsPage.m`) is drawn in the Phase 13
look: Week/Month/Year/All segmented control, period heading and summary, circular When you listen
polar plot (`SGListeningChartView`, local hour each play ended in, daypart summary, accessibility
label), Today / Current streak / Best streak / Mostly rows, Top tracks/artists/albums and a History
page. Period starts use the local calendar (`NSCalendar.currentCalendar`; the week follows the
calendar's `firstWeekday`); streaks count local days with at least one play and a current run ends
today or yesterday. Record plays, import (`Streaming_History_Audio_Spotium.json`), export and erase
are kept from Phase 7. Pure helpers live in `SGPlayLog.h/.m` and `Shared/LookExtras/SGLookPrefs.m`
(host-tested by `harness/phase8` and `harness/phase13`); the page and chart are not device-tested.

## Phase 13 settings look

The presentation layer is split by layer rules:

- `tweak/Sources/Settings/SGLook.h` and `tweak/Sources/Settings/SGLook.m` — UIKit-only primitives: `SGLookStyle` (pure black page,
  dark interface style, inset cards), `SGLookPreviewCard`/`SGLookTextSample`, `SGLookCustomRow`,
  `SGLookSwitchRow`, `SGLookPills`, `SGLookChoiceCards`, `SGLookSwatchGrid`, look fonts/card/hairline
  colours, section header/footer views and the floating restart bar with `SGLookNoteRestartNeeded`.
- `tweak/Sources/Settings/SGModPage.h` and `tweak/Sources/Settings/SGModPage.m` — adds `look`, `lookView`/`lookHeight` custom rows,
  `reloadLook`, `replaceSections:`, `searchable` (`UISearchController` filtering rows/sections) and
  restart-bar presentation. `SGChoicePage` honours the checkmark style.
- `tweak/Sources/Shared/LookExtras/SGLookPrefs.h` and `tweak/Sources/Shared/LookExtras/SGLookPrefs.m` — Foundation-only preference keys
  (`spotifyglass.*`) and pure helpers for word timing, largest-line ordering, stats periods/texts,
  duration/plays text and sleep presets/summary. The Mac harness compiles it directly.
- `tweak/Sources/App/LookPages.h` and `tweak/Sources/App/LookPages.m` — feature pages that combine Shared/Redesigned keys
  (accent, Liquid Glass, checkmarks, lyrics style/timing/translation/pronunciation/meanings,
  lock-screen lyrics, Home/Search/Library, tab bar/mini player, updates, backup/reset, sleep timer,
  vibrations). The AI content page lives in `Shared/AIContent/AIContent.m` so its legacy entry point
  keeps working.
- `tweak/Sources/Redesigned/Navbar/TabPicker.m` — Add a Tab page (Name, Choose a Link, icon grid,
  dispatcher validation) replacing the old picker entry point.

Phase 14 hardened this layer after rendered simulator inspection:

- All look primitives (`SGLookPills`, `SGLookChoiceCards`, `SGLookSwatchGrid`, `SGLookSwitchRow`,
  `SGLookPreviewCard`, hero/lyric previews, restart bar) lay out from `bounds` in `layoutSubviews`
  instead of hardcoded 320pt/inset-20 frames. `SGLookSwitchRowInfo` adds an info-button alert;
  `SGLookHeroPreview`/`SGLookLyricPreview` replace generic samples.
- Restart bookkeeping uses distinct per-row identifiers (`SGLookNoteRestartNeededFor(row.key)` when
  `row.noRestart` is false), `SGLookRestartChangeCount()` (unique identifiers, never decremented
  until restart) and `SGLookRestartTitle()` ("1 change needs a restart" / "N changes need a
  restart"). The bar is hosted on the navigation controller's view, not the scrolling table, and
  its button calls `SGRestartSpotify()`. Live rows set `noRestart = YES`.
- `SGModPage` hides emptied sections (`sectionEmptied:`) so dependent controls (e.g. Meanings
  source, Split/Gap) do not leave dangling headers; look pages reload the real page rather than a
  detached local holder; Forms use card colours; checkmark style 3 renders `circle.fill` (Dot).
- `FontImport.m` fits its table header only when width changes, avoids unconditional
  `tableHeaderView` reassignment (the Phase 13 black-screen/layout loop), rebuilds the footer only
  when text changes and tints the table with the accent.
- `TabPicker.m` uses an icon-only responsive five-column grid with accessibility labels;
  `AIContent.m` has an AI/Likely AI preview, Off/On badge pills, a master info row and a live
  `Include likely AI` row.
- Duplicate Phase 13 lyric keys were removed: `SGKeyLyricsTranslationOn` and
  `SGKeyLyricsPronunciationOn` now alias the live redesign keys
  (`spotifyglass.redesign.lyricsTranslation` / `...lyricsPronunciation`). `SGKeyTabBarFade` and
  `SGKeyMiniArtist` are wired to the `Fade under the tab bar` and `Artist under the title` rows
  in `SGLookTabBarPage`; `TabBar.x` draws a touch-through `SGRTabBarFadeView` gradient underlay
  inside Spotify's tab bar, and `NowPlayingBar.x` overlays the artist line under the mini-player
  title using `SGPlayerState` plus a player observer for track changes. `SGRRefreshNowPlayingBar()`
  restyles the loaded bar in place, so mini-player cover/controls/artist rows no longer need a
  restart. These hooks are build/simulator checked only and have not been viewed in Spotify.

Phase 21 added dependent-row behaviour and full-length notes to the same framework:

- An unavailable row whose `visible` block reads a switch stays in its section dimmed and disabled
  instead of vanishing. Disabled switches and sliders let hit-testing pass through to the row so a
  tap shakes the controlling switch row, gives a light haptic and a VoiceOver announcement, and
  scrolls the switch into view when needed; the slider also carries the localized hint. Rows name a cross-section
  parent with `controllingRow`; otherwise the nearest preceding enabled switch row in the section
  controls them. Status, action and choice-dependent rows set `hidesWhenUnavailable = YES` and keep
  the old hide behaviour (for example Web Player tunnel status, problem-report actions, translator
  choice rows and the look/channel-selected accent and auto-update rows).
- `Settings/SGModPage` cannot import `Shared/Localization`; the App layer installs the localized
  hint formatter through `SGModPageSetDependentHintProvider` in `LookPages.m`.
- Card switches (`SGLookSwitchRowInfo`) carry `isSwitch` metadata and are measured by
  `SGLookSwitchRowHeight(subtitle, hasInfo, width)`; long switch notes, slider subtitles, native
  `SGFillCell` subtitles and section/page notes wrap without an ellipsis or line cap.
- `Mod > Licenses` lists Spotium and the third-party components from `Shared/Legal/SGLicenseCatalog`
  and opens a dark, selectable, non-editable full-text viewer. `tweak/Sources/Shared/Legal/SGLicenseTexts.h`
  and `tweak/Sources/Shared/Legal/SGLicenseTexts.m` are generated
  verbatim from the tracked licence files by `scripts/generate-license-texts.py`; all new licence
  strings and the dependent-row hint are localized in the ten App Language languages.

Keys read by Core (`spotifyglass.appearance.topEdge`, `spotifyglass.appearance.glassTouch`) are read
as string literals there because Core cannot import Settings. Keys are all under `spotifyglass.*` so
export, import and reset sweep them. Phase 14 rendered and compared the settings pages in a
standalone iPhone 16e iOS 26.3 simulator harness only; no full Spotify runtime or device
verification was performed. See `outputs/phase14-completion-report.md`.

## Flag forcing and overrides

`Core/SGFlagForce.h` is the registry:

- `SGRegisterFlagForcer(beatsOverride, atLaunch, locked)`. `atLaunch` supplies the value for the
  running app; `locked` (optional) supplies a value for settings rows, which then show it and
  ignore taps.
- Lookup order: forcers with `beatsOverride = YES` (the redesign's flags and locked settings
  rows), then an All flags override, then other forcers. Within each group, registration order.
- `Shared/Flags/Flags.x` hooks Spotify's configuration provider and hands it
  `SGForcedFlagValue(key)`; `FlagsPage.m` lists all flags from the generated
  `Shared/Flags/SGFlagList.m` and shows overrides; `FlagPages.m` builds the Labs page.
- Forcers: redesign flags (`Redesigned/Kit/SGRedesign.m`, beats overrides), AI content
  (`Shared/AIContent/AIContent.m`, non-overriding), ad/upsell/Search clutter
  (`Shared/AdBlock/AdBlock.m`, `Shared/AdBlock/Clutter.m`), lyrics flags while a source is on
  (`Shared/LyricsSources/LyricsSources.m`), Pixie remote-download flags
  (`Shared/Pixie/PixieDownloads.m`, non-overriding).

## Feature keys (reference)

The full user-facing reference is [docs/guides/settings-reference.md](../../guides/settings-reference.md).
Core groups:

- Look/appearance: `spotifyglass.redesign`, `spotifyglass.accent`, `spotifyglass.amoled`,
  `spotifyglass.homeGradient`, `spotifyglass.font`, `spotifyglass.font.family`,
  `spotifyglass.font.files`, `spotifyglass.font.name`, `spotifyglass.font.file`,
  `spotifyglass.onboarding.seen`.
- Lyrics: `spotifyglass.lyricsProviders`, `spotifyglass.lyricsAllTracks`,
  `spotifyglass.lyricsCredit`, `spotifyglass.lyricTranslationLanguage` (actual key
  `spotifyglass.lyricsTranslationLanguage`), `spotifyglass.lyricsSimulateWords`,
  `spotifyglass.lyricsRomanised`, `spotifyglass.lyricsDelay`,
  `spotifyglass.lyricsDelayPerOutput`, `spotifyglass.lyrics.output`, `spotifyglass.lockScreenLyrics`,
  `spotifyglass.lyricsCard`, `spotifyglass.lyricsMeanings`, `spotifyglass.lyrics.translator`,
  `spotifyglass.lyrics.cloud.provider`, `spotifyglass.lyrics.translateEverySong`,
  `spotifyglass.lockscreen.animatedartwork`, `spotifyglass.lockscreen.artworksources`,
  `spotifyglass.localFiles.lrcLinks`.
- Player/audio: all `spotifyglass.dsp.*` audio-effect keys (see
  [Audio effects](audio-effects.md)), `spotifyglass.audioPresets`, `spotifyglass.audioOutputs`,
  `spotifyglass.audioOutputs.followed`, `spotifyglass.audioOutputPresets`,
  `spotifyglass.haptics.*`, `spotifyglass.gestures*`, `spotifyglass.headgestures*`,
  `spotifyglass.sleepTimer.fade`, `spotifyglass.liveActivity*`, `spotifyglass.webplayer*`.
- Privacy/utilities: `spotifyglass.blockTelemetry`, `spotifyglass.adblock.*`,
  `spotifyglass.artistBlock*`, `spotifyglass.localFiles.edits`, `spotifyglass.stats.record`,
  `spotifyglass.ai.*`, `spotifyglass.update.notice`, `spotipw.usage`.

(`#define SGKeyLyricsTranslationLanguage` is `spotifyglass.lyricsTranslationLanguage`; some user
pages/tests use shorter wording. Always treat the `#define` in the owning header as authoritative.)

## Backup, import and reset

`App/About/Backup.m` exports selected `spotifyglass.*` settings to JSON through the share sheet and
imports them back, replacing what is set and restarting. Reset all settings (`App/ModSettings.x`)
removes all keys with the `spotifyglass.` prefix and writes `spotifyglass.stock`, then restarts.
It does not touch files in Application Support/Documents (listening log, audio-effect files,
fonts, local files, offline lyrics) or the `spotipw.usage` key.

## Stored files and paths

| Data | Path | Owner |
|---|---|---|
| Mood/feature settings, flag overrides | `NSUserDefaults` (`spotifyglass.*`, `spotifyglass.flag.*`, `spotipw.usage`) | `Core/SGPrefs.m`, features |
| Listening log | `Application Support/Spotium/Listening.tsv` | `Shared/ListeningStats/SGPlayLog.m` |
| Imported fonts | `Application Support/Spotium/Font/` | `Shared/Fonts/FontImport.m` |
| Imported LRC files | through Files/Documents (see `Shared/LyricsSources/LocalLyrics.m`) | `LocalLyrics` |
| Audio-effect file libraries | `Documents/spoti.pw/Audio effects/<Convolver\|DDC\|Liveprog>` | `Shared/AudioEffects/AudioEffectsFiles.m` |
| AutoEq index cache | `Caches/spoti.pw/AutoEq/` | `Shared/AudioEffects/AutoEq.m` (approx.; source reads the caches directory) |
| Local-file covers | `Application Support/spoti.pw/Local file covers/` | `Shared/LocalFiles/LocalFiles.m` |
| Local audio files | Spotify's `Documents/` (recursive scan; skips hidden and `spoti.pw`) | `Shared/LocalFiles/LocalFiles.m` |
| Pixie offline lyrics | `Application Support/lyrics_offline.sqlite3` (Spotify's own table + `spotium_lyrics_projection_v1`) | `Shared/Pixie/OfflineLyricsStore.swift` |
| Pixie engine data | managed by Pixie (native offline service, downloads, export/diagnostics) | `vendor/vitrine-pixie/` |

Do not put secrets in these folders; settings exports and listening exports can contain personal
data.

## Related documents

- [Overview](overview.md)
- [Lyrics](lyrics.md)
- [Audio effects](audio-effects.md)
- [Pixie](pixie.md)
- [User settings reference](../../guides/settings-reference.md)


## Full Chroma reconstruction pass update (23 December 2026)

- `Settings/SGLook.{h,m}` now owns the reconstructed Chroma-like look palette (`SGLookAccent()`
  default `#FF375F`; `SGLookBlue()` `#0A84FF`), neutral near-black mock preview cards, compact
  Spotify hero preview, centred lyric preview, circular glass back button, swatch/pill styling and
  the styled restart bar. `SGModPage.m` applies accent switches/sliders and blue chevrons/ticks;
  `SGPageStyle.{h,m}` exposes `SGBarsHeight(UIView *)` so the restart bar sits above the live
  mini-player/tab bar; `SGInsetForBars()` uses the same measurement.
- Update channel separation is implemented in the App layer (`App/About/UpdateChannel.{h,m}`):
  production defaults to PwEevee; testing disables update checks and returns no endpoint; the raw
  testing resource base is compiled only when `SG_UPDATE_CHANNEL=testing` and
  `SG_ENABLE_TESTING_RESOURCES=1`; unknown/mistyped channels compile to `unknown` and fail closed
  (no update checks, endpoint or testing base). `Update.m` guards all
  update calls/statuses with this boundary and clears the in-flight flag on failure. Layer rules
  are unchanged (Shared cannot import Settings/App; Core reads glass keys as string literals).

### Shader settings storage (clean-room shader workstream)

- Keys: `spotifyglass.shader.enabled` (BOOL, default NO), `spotifyglass.shader.selected`
  (NSString shader id, validated with `prism` fallback), `spotifyglass.shader.shuffleOnTrack`
  (BOOL, default NO), `spotifyglass.shader.favorites` (comma-separated ids) and
  `spotifyglass.shader.overrides` (per-shader slider/switch overrides dictionary).
- Imported manifests: `Application Support/spotium/shaders/<id>.json`, at most 64 files, each at
  most 32 KB. Files are parsed strictly as `spotium.shader` version 1; unknown keys, unsupported
  templates, symlinks, bad ids and out-of-range values are rejected or skipped with a warning.
- The Shaders page lives in `App/ShaderPages.{h,m}` and is reachable only from the redesigned
  Player page in `App/Pages.m`. The catalog and change notification
  (`spotifyglass.shader.didChange`) live in `Shared/Shader/SGShaderCatalog.{h,m}` so the player view
  and settings page see the same state.
- Rendering and audio/lyrics adapters are in `Shared/Shader/`; the player view is attached in
  `Redesigned/Player/PlayerField.x`; audio is fed from the existing RemoteIO render-notify hook in
  `Shared/Haptics/MusicHaptics.x`. Chroma's WGSL format and services are not used. See
  [shader architecture](../../../outputs/phase14-shader-architecture.md).
