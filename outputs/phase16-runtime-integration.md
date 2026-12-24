# Phase 16 runtime integration

Date: 23 December 2026. This document separates what is wired in source and seen in a simulator
harness from what has been verified in Spotify or on a physical device. **No Spotify runtime or
physical-device test was possible in this environment; simulator stubs are not runtime evidence.**

## Application entry point and navigation

- `tweak/Sources/App/ModSettings.x` adds a localized **Workshop** row (`workshop.title`, icon
  `square.grid.2x2`) to the Mod Settings root after Player. Its value is `SGWorkshopSummary()` from
  `App/WorkshopPages.h`, for example "N available".
- The row opens `SGWorkshopPage()`, built with the existing `SGModPage` look/components and
  `SGLocalized` strings (53 `workshop.*` keys in ten languages added to
  `Shared/Localization/SGLocalization.m`). No second settings store or UI framework was added.
- The Workshop root has a category section with six rows in order:
  1. Shaders (`shaders`)
  2. Lyrics shaders (`lyrics-shaders`)
  3. Tab-bar styles (`tab-bar-styles`)
  4. Lock-screen styles (`lock-screen-styles`)
  5. Presets (`presets`)
  6. Audio presets (`audio-presets`)

  Each row shows the usable item count; a second section has Reload, Problem reports (the existing
  `SGProblemReportsPage()`), the local Workshop folder path, item counts and a load-issue section
  when files were rejected.
- Category pages list valid/usable items with selected markers and a reason for invalid or
  incompatible items. Tapping an item calls `[SGWorkshopCatalog selectContent:error:]`; a failure
  shows a localized alert (`workshop.ok`) and leaves the previous selection intact. When an applied
  item is marked `requiresRestart` (a lock-screen style that enables lyrics, or a preset that turns
  lock-screen lyrics on), the page calls the existing
  `SGLookNoteRestartNeededFor(SGKeyLockScreenLyrics)` tracker. Toggling the Workshop shader switch
  applies live through `SGShaderCatalog setEnabled:` and sets `noRestart = YES`, so it does not
  raise a false restart count.

## Category integration

| Surface | What the Workshop page does | Existing system reused |
| --- | --- | --- |
| Shaders | Shaders in the player switch (`spotifyglass.shader.enabled`); row to open `SGShaderSettingsPage()` for live Metal preview, import/export and per-shader controls; content rows select through `SGShaderCatalog`. Local legacy `spotium.shader` files are recognized by the shader adapter and imported/selected through the shader catalogue. | `SGShaderCatalog`, `SGShaderMetalView`, `SGShaderSettingsPage`, existing `spotifyglass.shader.*` keys. |
| Lyrics shaders | Rows Default / Pillars / Neon plus local `lyrics-shaders` entries; apply writes `spotifyglass.lyrics.style`; posts `SGRLyricsTextDidChangeNotification` after apply/reload. | Existing lyrics style preference and notification. No new lyrics source. |
| Tab-bar styles | Rows Default / Apple icons / Icons only / Apple icons + icons only plus local entries; apply writes `spotifyglass.redesign.tabBar.appleIcons` and `spotifyglass.redesign.navbar.hideLabels` (via `SGKeyTabBarIconsOnly`); calls `SGRRefreshTabBar()`. | Existing tab-bar preference keys and refresh hook. |
| Lock-screen styles | Rows Off / Classic lines / Split lines / Calm gaps plus local entries; apply writes only `spotifyglass.lockScreenLyrics`, `.splitLines` and `.breakSeconds`. Turning lyrics on marks `requiresRestart` because the existing hook reads it at Spotify launch. | Existing lock-screen lyrics feature and preferences. No CSS/HTML replacement, no private interfaces. |
| Presets | Built-in `aurora-neon`, `focus-pillars`, `bass-boost` and local saved presets; applying runs the atomic preset engine; Save current preset prompts for a name and writes a local envelope under `<Workshop>/presets/`. Applying a preset refreshes lyrics and tab-bar surfaces. | Existing preference keys and audio preset loader; snapshot/rollback including DPS audio state. |
| Audio presets | Rows for existing built-in and user presets; selecting loads through the audio engine's own `SGDSPLoadBuiltInPreset` / `SGDSPLoadUserPreset` with rollback on failure; row opens `SGDSPPresetsPage()`. | Existing audio effects preset list/loader and page. |

Unsupported settings in a local preset are rejected at validation, not ignored. Unknown lock-screen
fields (including any CSS/HTML) are rejected. Local files that fail decode, validation, asset checks
or compatibility appear in the load-issue list and are not selectable.

## Shader renderer integration and real inputs

The shader renderer already existed before Phase 16 and remains the same stack:

- `tweak/Sources/Redesigned/Player/PlayerField.x` attaches `SGShaderMetalView` over the existing
  `SGRArtworkField` in the player's background plane. The view is hidden until Metal is ready; if
  the shader is disabled, unavailable or fails, the existing artwork field shows through.
- `Shared/Shader/SGShaderMetalView.m` consumes the genuine artwork image (`setArtworkImage:`),
  playback/track state via existing hooks (`trackIdentifier`, `paused`), source-verified audio
  analysis from the existing RemoteIO/haptics render-notify path (`SGShaderAudioFeed` in
  `MusicHaptics.x`), and the existing karaoke lyrics progress pipeline (`SGShaderLyrics`). No new
  Spotify audio, artwork or playback API was invented.
- Phase 16 connects Workshop selection to this same `SGShaderCatalog`; the shader adapter validates
  payloads with `SGShaderDefinition` before selection/import, keeps the Prism built-in and fallback,
  and rejects conflicting ids or invalid parameters before any render/import side effect.
- `SGShaderMetalView` remains off the main thread for renderer preparation/draw work on its render
  queue; the timer drives submission on the main run loop. The Prism fallback and
  `handleRenderFailure:` path are unchanged. `setArtworkImage:` invalidates the unchanged-frame
  cache so a new cover renders even when preview time/frame state is otherwise fixed.

**Integration boundary that is not verified:** the wiring from Spotify's real player views,
artwork loading, playback state, audio buffers and lyrics to `SGShaderMetalView` is source-level
only here. There is no Spotify 9.2.4 runtime test and no device test proving those hooks fire in the
shipping app. The renderer remains independently usable in the shader harness (simulator selftest
uses generated artwork and stub audio/lyrics).

### Timer vs display link

The request loop uses an `NSTimer` in common run-loop modes with rate adjustment for low power,
thermal state, Reduce Motion and paused playback. `CADisplayLink` was reviewed and **not adopted**:
the existing lifecycle, thermal, low-power and paused/Reduce Motion rate policy is built around the
timer, and no on-device measurement showed a benefit for changing to a display link for this
deployment target. This is recorded as a reviewed decision, not a runtime performance claim.

An unchanged-frame skip was added before submission: if viewport pixels, the frame-state blob and
the shader definition dictionary match the last submitted frame, the frame is not submitted again.
The skip is cleared by `refreshShader`, by a new submission, and by `setArtworkImage:` (a new
artwork input is not skipped even with a fixed preview time). It avoids needless GPU work for
static reduced-motion or paused inputs. Its correctness is checked by the shader simulator suite;
no performance speedup is claimed without measurement.

## Presets: real application and rollback

`SGWorkshopPreset.m` validates the whole payload before writing. It allowlists existing Spotium
keys only; audio effects are represented by the optional `audioPreset` object handled through
`SGWorkshopAudioPresetAdapter`. Shader-id validation uses the shader catalogue owned by the Workshop
catalog (the preset adapter is initialized with it), not a hard-coded shared catalogue. On apply it
snapshots every target preference (including absence), captures the audio-effects state with
`SGDSPValuesSnapshot()` and writes through existing setters. If an audio preset load fails, it
restores the preferences and `SGDSPRestoreValues()` snapshot, so an invalid preset cannot leave
partial settings. Saving reads the current supported settings with
`SGWorkshopPresetCurrentPayload()` and stores a `spotium.workshop` envelope in the Workshop
`presets/` directory.

The host tests exercise valid, invalid, incomplete, outdated-version, incompatible, unsupported-key
and rollback paths using test defaults and audio stubs. Simulator tests apply a preset through the
real UI code, but still run in the standalone harness with stubbed Spotify/audio context.

## Diagnostics integration

The Workshop root links to the existing local Problem reports page; it does not duplicate that
page or add upload. Phase 16 fixed real report-store defects in
`Shared/Diagnostics/SGProblemReportStore.{h,m}`:

- Report decoding rejects boolean `format`, empty `kind` and an invalid `createdAt` that does not
  parse as ISO-8601.
- Deleting all reports now removes every top-level regular non-symlink `.json` file (including
  malformed or oversized files hidden from the list), and clears a stale pending crash flag.
- No network, telemetry or automatic export path exists; export remains explicit and
  user-initiated from the existing page.

## Evidence matrix

| Area | Host-tested | Static/source-verified | Simulator-tested | Spotify-runtime-tested | Device-tested |
| --- | --- | --- | --- | --- | --- |
| Workshop model, manifest, catalog, adapters | Yes (`harness/phase16/test.sh`) | Yes | Category page flows (stubs) | No | No |
| Preset validation/apply/rollback | Yes | Yes | Preset apply via stubs | No | No |
| Shader renderer and Workshop selection | Yes (existing shader host checks) | Yes | Yes (shader harness selftest/render + Workshop case) | No | No |
| Lyrics / tab-bar / lock-screen adapters | Yes | Yes | Lyrics + tab-bar apply cases; lock-screen rows static/source | No | No |
| Audio preset adapter | Yes with audio stubs | Yes | Page/link with stubs | No | No |
| Diagnostics lifecycle | Yes (42 checks) | Yes | Link from Workshop page | No | No |
| Settings entry and localization | Localization checks + static | Yes | Yes (Mod Settings > Workshop) | No | No |

All simulator observations come from the standalone harness apps
(`Phase14LookHarness` / `ShaderHarness`) with stubbed Spotify, audio and player context. They show
the real Spotium view-controller code runs in a simulator, not that the features work inside
Spotify 9.2.4. The source-foundation gate remains BLOCKED 10/77; see
`outputs/phase16-remaining-blockers.md`.
