# Phase 14 shader workstream audit

Date: 23 December 2026
Scope: "Make Chroma's shader functionality work in Spotium" inside the Phase 14 clean-room workstream.

## 1. Result in one page

Spotium now has a real Metal shader path for the redesigned player:

- A runtime-compiled Metal renderer draws five clean-room fragment templates (`prism`, `caustics`,
  `pulse`, `aurora`, `liquid`) over the existing full-screen player background plane.
- Audio values come from the already-authorized RemoteIO render-notify callback in
  `Shared/Haptics/MusicHaptics.x`. Lyrics values come from the existing `Shared/Lyrics/Lyrics.h`
  pipeline. No Spotify audio API was invented.
- A **Shaders** page under Settings > Player (redesigned look only) gives a live Metal preview,
  master switch, selection, random-on-track-change, per-shader sliders, favourites, reset, remove
  and JSON manifest import/export.
- The master switch defaults to **off**. Disabled, unavailable, compile failure or render failure
  hides the shader view and leaves the existing artwork field/backdrop visible.
- The render loop uses a 30 fps run-loop timer, not a `CADisplayLink`, so the player's 120 Hz
  transitions are not capped (project trap in `AGENTS.md`).

What is **not** done and is not claimed:

- Chroma's WGSL shaders and `manifest.json` packages are **not** loaded or executed. Chroma's
  server compiler, Hub, Workshop and lyrics-shader endpoints are private/service-gated and were
  not used.
- Chroma's Visualizer backgrounds, HDR output, tab-bar shaders and authoring/debug UI are not
  implemented.
- No full Spotium build or in-Spotify runtime test was possible: the foundation gate stays
  fail-closed and no authorized decrypted Spotify 9.2.4 IPA is present. Physical-device testing was
  not performed.
- Verification reached source, host/static and iOS 26.3 simulator-harness levels only.

## 2. Constraints checked

| Constraint | Result | Evidence |
|---|---|---|
| Real rendering, no static-only fake | Simulator selftest compiles and draws all five pipelines; each 1.6 s capture renders 47 frames, and raw captures differ pairwise | `harness/shader/main.m`, `harness/shader/check_screenshots.py`, `outputs/phase14-shader-test-results.md` |
| Integrate in the real player | `SGShaderMetalView` is added over `SGRArtworkField` in `Redesigned/Player/PlayerField.x`; artwork, pause state and track changes are forwarded | `tweak/Sources/Redesigned/Player/PlayerField.x` |
| Failure does not break playback | View stays hidden until Metal is ready; compile/pipeline failure, unavailable drawable or command-buffer error sets `hidden = YES` and stops the timer; the existing field remains | `SGShaderMetalView.m`, `SGShaderRenderer.m`, selftest `fallback_*` checks |
| iOS 18 compatibility | Shader files use Metal/MetalKit/UIKit APIs available on iOS 18 and are compiled with the iOS 17 simulator target; no iOS 26-only API is used | `harness/shader/build.sh`, `SGShaderMetalView.m` |
| No invented Spotify audio APIs | Only the existing RemoteIO render-notify hook is extended to feed a lock-free analyzer when shaders are active | `Shared/Haptics/MusicHaptics.x` lines 125-182 |
| No duplicated lyric timing | `SGShaderLyrics.m` calls `SGKaraokePlayingTrack`, `SGKaraokeLinesForTrack`, `SGKaraokePositionMs`, `SGKaraokeDelayMs`, `SGKaraokeLeadLine` | `SGShaderLyrics.m`, `tweak/Sources/Shared/Lyrics/Lyrics.h` |
| Clean-room, no copied Chroma binaries/assets | All Metal source is embedded Spotium source using `MTLDevice newLibraryWithSource`; no Chroma files or resources were copied | `tweak/Sources/Shared/Shader/` |
| Declarative manifests only | `spotium.shader` v1 whitelists keys and templates; no arbitrary MSL/WGSL, scripts or URLs | `SGShaderDefinition.m` |
| Layer rules | `Shared/Shader` imports only Foundation/UIKit/Metal/MetalKit/QuartzCore/Core; `App/ShaderPages` uses App/Shared APIs; `scripts/check-layers.sh` passes | layer check run in test results |
| Branding and docs rules | No verified/device claims; branding audit allow-list checked | final check log |

## 3. Chroma source and capability audit

Reference evidence (preserved, read-only):

- `docs/media/shaders.webp`: Chroma player with a dark screen and a tall, lava-lamp-like 3D shader
  object behind the player controls.
- `docs/media/tab-bar-shader.webp`: illustrated pink/purple tab-bar shader with a glass overlay.
- `outputs/chroma-contact-sheets/06-player-01.jpg`: Chroma normal player settings; no explicit
  in-player shader picker is visible in that capture.
- `outputs/chroma-ui-specification.md`, `outputs/chroma-dependencies.md`,
  `outputs/chroma-evidence-index.json`: Chroma 1.3 shader delivery is described as WGSL source
  plus `manifest.json`, compiled by a private server; Hub, Workshop and lyric-shader endpoints are
  Plus/server-gated.

Audit conclusion: the Chroma shader service contract and assets are unavailable. Any claim of
WGSL/manifest compatibility, Workshop browsing or server compilation would be false. Spotium
therefore implements a separate clean-room model: validated local JSON manifests that select one
of five built-in Metal templates. The format name is `spotium.shader`, version 1. It does not
parse or execute WGSL.

## 4. Security and data-safety audit

| Risk | Control | Source |
|---|---|---|
| Huge/malicious file | Import limit 32 KB (`SGShaderMaxBytes = 32768`), checked before parse | `SGShaderCatalog.m` |
| Path traversal / bad id | id regex `^[a-z0-9][a-z0-9._-]{0,63}$`; file name must equal id + `.json` | `SGShaderDefinition.m`, `SGShaderCatalog.m` |
| Unknown fields or executable content | Strict key allow-list; unknown keys rejected; only template names, numbers, booleans, strings and palette integers accepted | `SGShaderDefinition.m` |
| Arbitrary shader code/scripts/URLs | No source, URL, script or binary fields exist; renderer compiles only embedded Spotium MSL templates chosen by enum | `SGShaderSource.m`, `SGShaderRenderer.m` |
| Resource abuse | Max 64 imported shaders; speed 0.10-4.00, intensity 0.20-2.00, artworkMix 0.00-1.00; palette 3 or 4 values in 0x000000-0xFFFFFF | `SGShaderDefinition.m`, `SGShaderCatalog.m` |
| Symlinks / non-regular files | Directory and file checks reject symlinks and non-regular files (`NSURLIsSymbolicLinkKey`, `NSURLIsRegularFileKey`) | `SGShaderCatalog.m` |
| Overwriting built-ins | Imported id conflict rejected, including clash with built-in ids; only imported shaders can be removed | `SGShaderCatalog.m`, selftest |
| Malformed stored overrides | `setOverrideValue` validates key, range and identifier and keeps the old value on failure | `SGShaderCatalog.m`, host/selftest checks |
| Network/service leakage | Catalog and renderer contain no `NSURLSession`/`NSURLConnection`/Chroma endpoint strings; static checks assert this | static checks |
| Render failure | Errors on the render queue hop to main, set `hidden = YES`, stop the timer, keep the status message and log, never touch playback | `SGShaderMetalView.m` |

Bounded risks:

- Imported manifests are still user-chosen local files. The document picker opens them as a copy
  (`asCopy:YES`) and the picker file is deleted after import if needed. Inside the sandbox the file
  can only affect shader colour/motion settings, not track playback, lyrics timing or Spotify data.
- The renderer accepts only compile-time-constant MSL; runtime `newLibraryWithSource` is used for
  the five embedded templates, not user text. A Metal compiler failure falls back to the existing
  player field.

## 5. Runtime and integration audit

- **Audio**: `MusicHaptics.x` computes `shaderWanted = SGShaderAudioWanted()` and calls
  `SGShaderAudioFeed` for mono audio even when Music Haptics is off; silence is fed when the
  RemoteIO callback marks `kAudioUnitRenderAction_OutputIsSilence`. The original haptics analyzer is
  unchanged and still only runs when listening.
- **Audio approximation**: RMS level, bass via a 140 Hz low-pass, treble via a 2.5 kHz high-pass,
  and a conservative low-frequency onset beat detector (0.22 s refractory, 0.35 s startup guard).
  These are approximations, not Spotify beat metadata or a tempo map.
- **Lyrics**: `SGShaderLyricsRead` reads the existing karaoke pipeline and computes only display
  progress: line progress, word progress when word timing exists, and a short line-change energy
  pulse. Missing or late lyrics degrade to zeros/line-only progress; no timing is invented.
- **Player field**: `SGShaderMetalView` is created with the field in `PlayerField.x`, added as a
  subview on top of `SGRArtworkField` and brought to the front inside that field; it receives
  artwork images, paused state and track id; layout resizes it with the field. When disabled or
  failed the view hides and the artwork field's own drawing remains visible.
- **Artwork**: optional `MTKTextureLoader` texture of the current cover; `artworkMix` controls how
  much cover colour/shape is used. If loading fails, the shader still renders from its palette.
- **Aspect and scale**: `CAMetalLayer` drawable is sized with the view's screen scale capped at 2.0,
  starting at 0.75 scale; adaptive drawable scale moves between 0.4 and 1.0 from skipped-frame
  pressure (down after repeated skipped frames, up when none are skipped).
- **Threading**: preparation is async; a serial render queue (`spotium.shader.render`) issues GPU
  commands; UI state changes are marshalled to main. Audio snapshot uses lock-free atomics.
- **Frame pacing**: `NSTimer` on the main run loop in common modes, with tolerance 12%. Intervals:
  30 fps normal, 15 fps low power or serious/critical thermal state, 6 fps paused, 1 fps Reduce
  Motion. A timer does not cap ProMotion refresh, unlike a low-rate `CADisplayLink`.
- **Lifecycle**: notification observers cover foreground/background, window movement, pause,
  low-power mode, thermal state, Reduce Motion, catalog selection changes and shader settings
  changes. The view hides itself when inactive and stops the timer.
- **Memory**: renderer releases textures and command objects through ARC; timer block uses a weak
  self; `dealloc` stops the timer and releases the audio-wanted retain. No dynamic pipeline cache
  per frame: pipelines are built once per template and cached, with fallback to Prism.

Residual runtime risks (unverified until the foundation gate is unblocked):

- Real Spotify RemoteIO callback timing and audio session interruption behaviour inside Spotify.
- Real player view hierarchy/lifecycle: only the source integration was compiled into the tweak;
  the simulator harness renders the real `SGShaderMetalView` and a mock player overlay, not
  Spotify's own player.
- Physical GPU load, thermal/battery behaviour and device frame pacing.
- Whether any Spotify 9.2.4 layout change covers the view or changes field ordering.

## 6. Feature audit against the request

| Requested capability | Status | Note |
|---|---|---|
| Real Metal renderer | Implemented, simulator verified | Five pipelines compile and draw in the simulator selftest |
| Player integration | Implemented in source, runtime unverified | `PlayerField.x` integration; full app build blocked |
| Audio reactive | Implemented, harness verified with synthetic audio | Fed from existing RemoteIO render-notify hook; beat is an approximation |
| Lyrics reactive | Implemented, harness verified with stub lyric pipeline | Uses existing lyrics functions; no duplicated timing |
| Shader selection and management | Implemented | Shaders page: selection, random, shuffle on track change, favourites |
| Import/export | Implemented with narrow safe manifest format | Not Chroma WGSL/manifest compatible |
| Chroma compatibility | Unavailable, not claimed | Private server/Hub/Workshop/lyrics-shader service missing |
| Safe fallback | Implemented, simulator verified | Hidden view and existing field on disable/failure |
| Visual verification | Done in simulator, compared with Chroma images | Similar mood only, not pixel parity or shape parity |
| No fake/static-only shaders | Satisfied | Real Metal draws and pairwise image differences verified |
| Tests | Host 66, static 130, simulator 60, screenshots 12 | Final counts in `outputs/phase14-shader-test-results.md` |
| Docs and deliverables | This file plus architecture, compatibility JSON, test results, visual comparison | Updated maintained docs listed below |

## 7. Files delivered in code

- `tweak/Sources/Shared/Shader/SGShaderTypes.h` - preference keys, templates, errors, constants.
- `tweak/Sources/Shared/Shader/SGShaderDefinition.{h,m}` - manifest parse, defaults, overrides.
- `tweak/Sources/Shared/Shader/SGShaderCatalog.{h,m}` - built-ins, import/export, storage, selection.
- `tweak/Sources/Shared/Shader/SGShaderAudio.{h,m}` - lock-free audio analyzer.
- `tweak/Sources/Shared/Shader/SGShaderLyrics.{h,m}` - lyric progress adapter.
- `tweak/Sources/Shared/Shader/SGShaderSource.{h,m}` - five embedded Metal fragment shaders.
- `tweak/Sources/Shared/Shader/SGShaderRenderer.{h,m}` - Metal pipelines, uniforms, textures, stats.
- `tweak/Sources/Shared/Shader/SGShaderMetalView.{h,m}` - CAMetalLayer view, timer, lifecycle, fallback.
- `tweak/Sources/App/ShaderPages.{h,m}` - Shaders settings page and preview.
- `tweak/Sources/App/Pages.m` - Settings > Player > Shaders row (redesigned only).
- `tweak/Sources/Redesigned/Player/PlayerField.x` - player integration.
- `tweak/Sources/Shared/Haptics/MusicHaptics.x` - audio feed from render notify.
- `tweak/Makefile` - links Metal and MetalKit.
- `harness/shader/` - host, static, simulator tests and screenshot checks.

## 8. Test and verification evidence

See `outputs/phase14-shader-test-results.md` for commands, exit codes and measured values, and
`outputs/phase14-shader-visual-comparison.md` for the visual review. `outputs/phase14-full-feature-audit.json`,
`outputs/phase14-feature-implementation-plan.md` and `docs/research/feature-matrix.md` are
regenerated so CH-AC-13, CH-AC-14 and CH-AC-16 show the partial clean-room status and CH-AC-15
remains blocked.

## 9. Limitations and blocked items

1. Chroma's WGSL compiler service, Hub, Workshop and lyrics-shader stores are unavailable. No WGSL
   or Chroma `manifest.json` compatibility is implemented or claimed.
2. Player Visualizer backgrounds, HDR and tab-bar shaders remain unimplemented/blocked.
3. The full Spotium app could not be built, installed or launched because the foundation gate is
   fail-closed. Real Spotify player integration is source-level only until authorized inputs exist.
4. Physical-device tests were not run. GPU load, thermal and battery numbers are simulator
   measurements, not device measurements.
5. The player screenshots use a clearly labelled simulator mock overlay, not Spotify's real player.
