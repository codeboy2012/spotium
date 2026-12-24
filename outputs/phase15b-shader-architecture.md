# Phase 15B shader architecture

The shader workstream is an independent, clean-room renderer. It does not consume Chroma
binaries, private shader packages, scripts or network endpoints.

## Components

- **`SGShaderMetalView`** (`Shared/Shader/SGShaderMetalView.{h,m}`) — `CAMetalLayer`-backed
  `UIView` with a run-loop timer (not a `CADisplayLink`, so it does not drag the player's 120 Hz
  transitions) and a serial render queue. It handles lifecycle, pause state, artwork updates,
  track-change selection, preview mode, status reporting and cleanup. On failure it hides itself
  so the normal artwork field remains visible.
- **`SGShaderRenderer`** (`SGShaderRenderer.{h,m}`) — owns the Metal device (from the layer or
  the system default), command queue, runtime-compiled MSL library via
  `newLibraryWithSource:options:error:`, pipeline states, artwork texture, fallback and render
  statistics. If the Prism pipeline fails, the renderer reports failure; another failed template
  falls back to Prism.
- **`SGShaderSource`** (`SGShaderSource.{h,m}`) — one MSL source with five templates: Prism,
  Caustics, Pulse, Aurora and Liquid. Each frame receives time, aspect, artwork, audio values,
  lyric progress, palette and user parameters.
- **`SGShaderAudio`** (`SGShaderAudio.{h,m}`) — accepts explicitly available render-notify audio
  samples and exposes decayed level, bass, treble and beat values. It does not capture audio
  itself.
- **`SGShaderLyrics`** (`SGShaderLyrics.{h,m}`) — exposes lyric progress only when the existing
  lyric source provides lines; otherwise the lyric contribution is off.
- **`SGShaderCatalog` / `SGShaderDefinition` / `SGShaderTypes`** — built-in definitions plus
  validated local JSON manifests. Validation covers format, identifier, template, speed, enabled
  state and palette; it rejects unknown keys, unsupported templates, path traversal, duplicate
  identifiers, oversized input and attempts to remove built-ins. No scripts execute and no
  remote shader source is loaded.
- **`App/ShaderPages.m`** — Spotium settings pages for selection, previews, favorites, reset,
  import/export and on-device status. The preview drives the real `SGShaderMetalView` in
  `forcePreview` mode with a fixed preview time for deterministic screenshots.
- **`Redesigned/Player/PlayerField.x`** — source integration. A shader view is attached over the
  existing artwork field in the player's background plane, gated by the shader setting. Paused
  state, track identity and artwork are forwarded. If the shader is off or fails, the normal
  artwork field stays visible. This integration is source-verified and built, not runtime-tested
  in Spotify.

## Frame inputs and fallback

The renderer uses artwork colours, synthetic or analysed audio levels, lyric progress and user
parameters. The player hook never blocks playback on the renderer. A missing or failed pipeline
for any template other than Prism falls back to Prism; a failed renderer hides the shader view.
No shader makes network requests or runs external code.

## Verification boundary

`harness/shader/` builds host tests, static source checks and an iOS simulator app. The simulator
injects deterministic artwork, animation time, synthetic audio and lyric progress, then renders
Prism, Caustics, Pulse, Aurora, Liquid and the settings preview. This proves the renderer,
catalog/manifest validation, fallback logic and settings preview separately from Spotify.

It does not prove Spotify 9.2.4 player integration. HDR, the Visualizer, tab-bar shaders, lyric
shaders and remote shader stores are outside this renderer. The `harness/player` harness stubs
`SGShaderMetalView` because it builds the player source with UIKit only; `harness/phase9/test.sh`
confirms that harness builds. See `outputs/phase15b-shader-test-results.md` for exact commands and
counts.
