# Phase 14 shader architecture

Date: 23 December 2026
Status: clean-room local Metal shader system for the redesigned player. Source, host/static and
iOS 26.3 simulator-harness verified; Spotify runtime and physical device unverified.

## 1. Design goals and boundaries

1. Draw real, moving Metal shaders behind the player controls with low GPU/battery cost.
2. Use only existing Spotium data paths: the RemoteIO render-notify hook owns audio samples, and the
   existing karaoke functions own lyrics timing.
3. Never break playback: the shader layer is optional, hidden until ready, and falls back to the
   existing player background on any error.
4. Keep it clean-room and safe: no arbitrary shader source, no network, no copied Chroma assets or
   binaries, no fake Chroma Workshop.
5. Stay compatible with iOS 18 and the project's layer/import rules.

Not in scope: Chroma WGSL execution, Chroma manifest compatibility, private server compilation,
Workshop/Hub browsing, Visualizer backgrounds, HDR, tab-bar shaders and an on-device shader editor.

## 2. Layer placement

```text
Core/SGPrefs.h, Core/SGLog.h
        ^
Shared/Shader/SGShaderTypes.h
Shared/Shader/SGShaderDefinition.{h,m}
Shared/Shader/SGShaderCatalog.{h,m}
Shared/Shader/SGShaderAudio.{h,m}      <- fed by Shared/Haptics/MusicHaptics.x
Shared/Shader/SGShaderLyrics.{h,m}     <- calls Shared/Lyrics/Lyrics.h functions
Shared/Shader/SGShaderSource.{h,m}
Shared/Shader/SGShaderRenderer.{h,m}
Shared/Shader/SGShaderMetalView.{h,m}
        ^                                      ^
Redesigned/Player/PlayerField.x        App/ShaderPages.{h,m}
                                               ^
                                         App/Pages.m
```

- Shader files live in `Shared/` because the audio hook and player view are shared infrastructure
  and the settings page in `App/` needs the catalog. `Shared/Shader` imports only Foundation,
  UIKit, Metal, MetalKit, QuartzCore, Core and `Shared/Lyrics/Lyrics.h`; it does not import App or
  Redesigned.
- `PlayerField.x` already belongs to `Redesigned/` and imports `Shared/`; it owns the view placement.
- `App/ShaderPages.m` renders the settings page in the App layer and uses `App/SGLook` primitives.
- `scripts/check-layers.sh` passes with these files.

## 3. Components

| Component | Responsibility |
|---|---|
| `SGShaderTypes.h` | Preference keys (`spotifyglass.shader.enabled`, `.selected`, `.shuffleOnTrack`, `.favorites`), `SGShaderTemplate` enum, error codes, `SGShaderMaxBytes = 32768`, `SGShaderMaxCustomShaders = 64`, target FPS constants, uniform/state structs. |
| `SGShaderDefinition` | Immutable shader definition; built-in definitions; strict manifest parsing and validation; effective definition with per-shader overrides; JSON export; palette/range helpers. |
| `SGShaderCatalog` | Singleton catalog of five built-ins plus imported manifests; selection, next/random with favourites preference, overrides, favourites, import/export, removal, persistence, change notification. |
| `SGShaderAudio` | Lock-free audio snapshot written on the audio render thread, read on main; wanted retain/release counter; RMS, bass, treble, beat, energy; decay when feed stops. |
| `SGShaderLyrics` | Reads the existing karaoke pipeline and returns line index/progress, word progress, line-change pulse and availability. |
| `SGShaderSource` | Five embedded MSL fragment shaders as raw string literals, plus the shared vertex shader. |
| `SGShaderRenderer` | Owns `MTLDevice`, command queue, pipeline cache with Prism fallback, sampler, optional artwork texture, uniform packing, draw, frame stats and error reporting. |
| `SGShaderMetalView` | `UIView` backed by `CAMetalLayer`; 30 fps run-loop timer; lifecycle/notification observers; adaptive drawable scale; hides on failure; preview mode. |
| `SGShaderPages` | Settings page: live preview, master switch, selection list, random switches, sliders, favourite/reset, import/export/remove, explanatory note. |
| `MusicHaptics.x` | Feeds mono samples or silence to `SGShaderAudio` from the existing RemoteIO render notify callback even when the haptics analyzer is off. |
| `PlayerField.x` | Adds `SGShaderMetalView` over `SGRArtworkField` in the full-screen player field; forwards cover image, paused state and track id; resizes in layout. |

## 4. Data flow

```text
RemoteIO render notify (MusicHaptics.x)
  -> mono samples / silence
  -> SGShaderAudioFeed / SGShaderAudioFeedSilence (audio thread)
  -> lock-free atomic snapshot
  -> SGShaderMetalView frame timer (main)
       + SGShaderLyricsRead() (existing SGKaraoke* functions)
       + current artwork image
       + SGShaderCatalog effective definition
  -> SGShaderRenderer (serial "spotium.shader.render" queue)
  -> SGShaderSource MSL pipeline (compiled once per template)
  -> CAMetalLayer drawable
```

### 4.1 Audio path

- `MusicHaptics.x` already receives render-notify callbacks with mono samples and a timestamp. The
  patch adds `#import "Shared/Shader/SGShaderAudio.h"` and checks `SGShaderAudioWanted()` at the top
  of the callback path. If wanted, it feeds samples via `SGShaderAudioFeed`, or
  `SGShaderAudioFeedSilence` when the Audio Unit flags `OutputIsSilence`.
- `SGShaderAudioWanted()` is a reference-counted flag: the shader view retains it while it is
  visible, active, audio-reactive, not paused and not in Reduce Motion; it releases on hide, pause,
  failure, dealloc or disable.
- The analyzer uses atomics for level, bass, treble, beat, energy, raw bass and feed clock. There
  are no locks on the audio thread.
- Approximation formulas:
  - level: mono sample RMS x 3.0, clamped to 1, attack ~35 ms and release ~220 ms;
  - bass: one-pole low-pass at 140 Hz, RMS x 5.0, smoothed with fast attack and 220 ms release;
  - treble: 2.5 kHz high-pass residual, RMS x 4.0, fast attack and 120 ms release;
  - beat: low-frequency onset when raw bass exceeds 0.18, exceeds a slow baseline by 1.45x + 0.06,
    has passed a 0.35 s start guard and the 0.22 s cooldown; beat decays with a 150 ms time
    constant. This is a conservative approximation, not tempo/beat metadata.
  - If the feed stops, the consumer speeds up decay after 250 ms and returns all zeros after 2 s, so
    audio never stays frozen after playback stops.
- The existing haptics analyzer (`SGMusicAnalyzerProcess`) still runs only when haptics listening
  is active; shader audio works independently.

### 4.2 Lyrics path

`SGShaderLyricsRead` calls the existing functions declared in `Shared/Lyrics/Lyrics.h`:
`SGKaraokePlayingTrack`, `SGKaraokeLinesForTrack`, `SGKaraokePositionMs`, `SGKaraokeDelayMs` and
`SGKaraokeLeadLine`. It does not parse lyrics or estimate line timing. Outputs:

- `available`: false with zeros when there is no track/lines, when the renderer reads nil state, or
  when the pipeline cannot provide timing;
- `lineIndex` and `lineProgress` (0..1 within the current line);
- `wordProgress` from word timing when present, otherwise a line-only fallback that holds a neutral
  value;
- `energy` (short pulse on line change) for a lyric-reactive accent.

### 4.3 Renderer path

- `SGShaderRenderer` compiles the embedded MSL vertex and five fragment functions with
  `newLibraryWithSource` on its serial queue. Each template gets a `MTLRenderPipelineState` and a
  fragment uniform buffer. A missing/failed template pipeline falls back to Prism; if Prism also
  fails, the view reports a prepare error and stays hidden.
- Uniform layout: 8 `float4` values. `p0` = (time, aspect, spare, spare), `p1` = (level, bass,
  treble, beat), `p2` = (line progress, word progress, lyric energy, lyric available), `p3` =
  reserved/zero, `c0..c3` = palette colours with alpha carrying artwork mix/speed/intensity/audio-
  reactive, and `c4` carries lyrics-reactive, artwork-present and spare values. The template is
  selected by choosing its pipeline, not by a uniform.
- The artwork texture is optional (`MTKTextureLoader`, clamp-to-edge sampler). If it fails to load,
  `hasArtwork = 0` and the shaders use their palette only.
- After drawing, the renderer reads GPU/CPU frame durations and updates stats for the status JSON
  and adaptive scale. Output includes a soft shoulder/vignette (`col *= 0.86; col /= 1 + col*0.16`)
  to reduce clipping and keep player controls legible.
- Template roles:
  - `prism` - flowing refracted colour bands over the artwork palette;
  - `caustics` - water-light interference tinted by artwork;
  - `pulse` - radial rings driven by bass/beat;
  - `aurora` - slow curtains swept by lyric progress/energy;
  - `liquid` - slow lava-lamp blobs with specular highlights.

## 5. View lifecycle, refresh and fallback

State is derived from: master switch, selected definition, Metal ready, failure, `window != nil`,
app active, paused, low power, thermal state and Reduce Motion.

| Condition | View | Timer | Audio wanted |
|---|---|---|---|
| Master switch off / no selection / unsupported | hidden | stopped | released |
| Not in a window / app in background | hidden | stopped | released |
| Active and preparing | hidden | stopped | released |
| Active and Metal ready | visible | running at state rate | retained when audio-reactive and active |
| Render or compile failure | hidden | stopped | released |
| Paused | visible (calm drift) | running at 6 fps | released |
| Low power or thermal serious/critical | visible | running at 15 fps | retained when active |
| Reduce Motion | visible (static frame refreshed on change) | running at 1 fps | released |

- **Frame timer instead of CADisplayLink**: `NSTimer` on the main run loop in common modes, with a
  12% tolerance. Target interval is 1/30 s, 1/15 s low power/thermal, 1/6 s paused, 1 s Reduce
  Motion. `AGENTS.md` warns that a display link capped at 60 Hz drags the player's 120 Hz
  transitions down; a run-loop timer avoids that trap. The timer only submits GPU work; UI state
  changes are marshalled to main.
- **Adaptive drawable scale**: starts at 0.75, range 0.4-1.0. The view steps the scale down by
  0.12 after repeated skipped frames (more than 10 since the last adjustment) and up by 0.08 when
  none were skipped. Low power/thermal caps it at 0.65 and Reduce Motion at 0.5. The drawable size
  is computed from view bounds and screen scale (capped at 2.0).
- **Async prepare**: Metal setup runs off the main thread; success or failure returns to main. If
  the view is released while preparing, completion is ignored safely.
- **Fallback**: the shader view is added as a subview on top of `SGRArtworkField`'s own drawing and
  brought to front inside that field, so hiding it reveals the existing field/backdrop. Prepare
  failure, an unavailable drawable or an asynchronous command-buffer error (`failureHandler`)
  all hide the view and stop the timer. Failure never touches playback state, audio session or
  Spotify views.
- **Status text**: shows `Shaders are off`, `No shader is selected`, `Preparing Metal shader`,
  `Metal ready (5 shader templates)` or `Shader stopped: <reason>` in the settings preview/summary.

## 6. Manifest format (`spotium.shader`, version 1)

A shader is a JSON object. Keys:

| Key | Type | Rule |
|---|---|---|
| `format` | string | Must be `spotium.shader` |
| `version` | integer | Must be whole integer `1` (floats such as `1.5` are rejected) |
| `id` | string | `^[a-z0-9][a-z0-9._-]{0,63}$`; cannot match a built-in id on import |
| `name` | string | Required display name, 1-60 characters |
| `author` | string | Optional (non-empty if present, max 60); omitted defaults to `Unknown` |
| `summary` | string | Optional, max 240 characters |
| `template` | string | One of `prism`, `caustics`, `pulse`, `aurora`, `liquid` |
| `palette` | array | 3 or 4 whole integers (fractions and booleans rejected), each 0x000000-0xFFFFFF (24-bit RGB) |
| `speed` | number | Optional, default 1.0, range 0.10-4.00 |
| `intensity` | number | Optional, default 1.0, range 0.20-2.00 |
| `artworkMix` | number | Optional, default 0.4, range 0.00-1.00 |
| `audioReactive` | boolean | Optional, default true |
| `lyricsReactive` | boolean | Optional, default true |

Unknown keys are rejected. `SGShaderDefinition` also rejects non-object JSON, wrong types,
non-integer version/palette values, unsupported versions, unsupported templates, out-of-range
numbers, bad palette lengths/values and files over 32 KB. Import from a file URL rejects symlinks
and non-regular files; loading the shader folder ignores symlinks and files whose name does not
match the manifest id.

Built-in definitions (all read-only; per-shader overrides stored separately):

| id | Template | Palette (hex) | Speed | Intensity | Artwork mix | Audio | Lyrics |
|---|---|---|---|---|---|---|---|
| `prism` | prism | FF375F, 5E5CE6, 32D7E8, FFB340 | 0.90 | 1.00 | 0.55 | yes | yes |
| `caustics` | caustics | 1D8FE0, 5CF2D6, 173A64, E7FBFF | 0.75 | 1.00 | 0.40 | yes | no |
| `pulse` | pulse | FF375F, 7C4DFF, 0A84FF, FF9F0A | 1.00 | 1.10 | 0.35 | yes | yes |
| `aurora` | aurora | 30D158, 40C8E0, 5E5CE6, BF5AF2 | 0.65 | 0.95 | 0.45 | no | yes |
| `liquid` | liquid | 0B3B34, 1ED760, FF5A1F, FFD166 | 0.70 | 1.00 | 0.25 | yes | no |

Storage and import/export:

- Custom manifests live in `Application Support/spotium/shaders/<id>.json` (sandboxed app
  container), max 64 files.
- Load skips symlinks/non-regular files and records a warning for bad files; bad files never crash
  the page.
- Import uses `UIDocumentPickerViewController` with JSON content types and `asCopy:YES`; rejected
  files show an alert. Export serialises the selected definition to
  `TemporaryDirectory/SpotiumShaders/<id>.json` and opens `UIActivityViewController`.
- Imported shaders can be removed (with confirmation); built-ins cannot be removed. Reset clears
  the per-shader overrides.

## 7. Settings UI and keys

`App/Pages.m` adds a **Shaders** row to the redesigned Player settings page (`SGPageRow`, value
`SGShaderSummary()`), symbol `sparkles`. The page (`SGShaderSettingsPage`) contains:

1. Live `SGShaderMetalView` preview (`forcePreview = YES`) with a caption naming the selected shader
   and noting that sound and lyrics shape it when available.
2. **Shaders in the player** master switch (`spotifyglass.shader.enabled`, default off).
3. **Random shader on track change** switch (`spotifyglass.shader.shuffleOnTrack`, default off).
4. **Installed shaders** list showing all built-ins and imported manifests with Selected/Favourite
   indicators; tapping selects.
5. Action rows: **Next shader**, **Random shader** (favourites are preferred when any exist).
6. Selected-shader settings: Speed, Intensity, Artwork mix sliders; **Audio reactive** and
   **Lyrics reactive** switches; **Favourite this shader**; **Reset to defaults**; **Remove imported
   shader** for custom entries.
7. **Import and export**: **Import shader file**, **Export selected shader**; optional skipped-file
   warning row; import/export footnotes explain the local manifest format and that Chroma WGSL
   packages/Workshop need a private service that Spotium does not have.
8. Explanatory footer: five clean-room Metal templates, imported shaders reuse the same templates,
   no WGSL, no fake Workshop.

Preference keys:

- `spotifyglass.shader.enabled` - BOOL master switch (default NO; fallback is the existing field).
- `spotifyglass.shader.selected` - NSString shader id (validated; falls back to `prism`).
- `spotifyglass.shader.shuffleOnTrack` - BOOL random shader on track change (default NO).
- `spotifyglass.shader.favorites` - comma-separated id list.
- `spotifyglass.shader.overrides` - stored per-shader overrides dictionary.
- In-memory notification `spotifyglass.shader.didChange` publishes catalog/selection changes to live
  views. The Shaders page refreshes itself after its own actions; the preview view observes the
  notification directly.

## 8. Player integration details

`Redesigned/Player/PlayerField.x`:

- Adds `SGShaderMetalView` as a subview on top of `SGRArtworkField` (kept last in the field's
  subviews), stores it under `kShaderViewKey` and a weak `sg_shaderView` reference.
- On artwork updates (`showArtwork`), forwards the image to the shader view so the cover palettes
  the effect.
- Forwards paused state and track identifier; on track change requests random selection only when
  `shuffleOnTrack` is enabled (random respects favourites).
- In `viewDidLayoutSubviews`, sets the shader view frame to the field bounds.
- The existing `SGRArtworkField` stays in place as the fallback layer; disabling shaders restores
  the previous appearance without rebuilding the player.

## 9. Testing architecture

`harness/shader/`:

- `host_main.m` builds against macOS Foundation and exercises manifest parsing/rejection, catalog
  import/export/limits/selection/favourites/overrides, parser defaults/rejections, symlink/filename/cap URL checks and the audio analyzer: 66 checks.
- `static_checks.py` checks source invariants: no WGSL claim/network/Workshop calls, fail-closed
  paths, manifest security, audio hook, lyrics adapter, player integration, view fallback, timer
  choice (no CADisplayLink cap), renderer failure handler and UI controls: 130 checks.
- `main.m` builds a simulator app from real shader/App sources plus stubs for Spotify lyrics
  functions. Modes: `selftest` (60 checks, including live Metal pipelines and disable/render-failure fallback),
  `render` (real `SGShaderMetalView` at full screen, optional synthetic audio/lyrics and a clearly
  labelled mock player overlay; writes status JSON), and `settings` (real `SGShaderSettingsPage`).
- `check_screenshots.py` validates 12 PNG captures: not blank, shader captures differ pairwise,
  overlay images differ from raw captures and show expected overlay colours, settings scroll view
  changes; writes `manifest.json` with hashes and colour stats.
- `test.sh` runs host, static, simulator selftest, captures and screenshot validation. Measured
  simulator values are recorded in `outputs/phase14-shader-test-results.md`.

## 10. Known limitations

- Chroma's WGSL packages, `manifest.json`, private compile endpoint, Hub, Workshop and lyric-shader
  store are unavailable; no compatibility layer exists.
- Tab-bar shaders, Visualizer backgrounds and HDR are not implemented (CH-AC-15 remains blocked).
- No arbitrary MSL/WGSL authoring, on-device compiler debugging or server streaming is implemented.
- Real Spotify player runtime, physical GPU/thermal/battery behaviour and audio-session interruption
  cases are unverified until the foundation gate is unblocked and device testing is allowed.
- Simulator screenshots use a mock player overlay; they verify the view and legibility but are not
  in-Spotify captures.
