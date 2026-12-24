# Phase 14 shader workstream test results

Date: 23 December 2026
Host: macOS 26.7.3 x86_64, Xcode 26.3 (17C529), Theos at `$HOME/theos`
Simulator: booted iPhone 16e, iOS 26.3, UDID `8DAE7A45-D729-4B0B-8798-F5EF893A55B2`
Build target for the harness app: `x86_64-apple-ios17.0-simulator` (no iOS 26-only shader API is used;
the redesign floor remains iOS 18).

## 1. Main command and result

```sh
sh harness/shader/test.sh
```

Final run: **exit 0**, "shader checks passed (host + static + simulator)".

| Stage | Result |
|---|---|
| Host checks (`harness/shader/host_main.m`, Foundation CLI) | **66 checks, 0 failed** |
| Static source checks (`harness/shader/static_checks.py`) | **130 checks, 0 failed** |
| Simulator selftest (`harness/shader/main.m`, real Metal) | **60 checks, 0 failed, passed=True** |
| Simulator captures (`check_screenshots.py`) | **12/12 files, all checks passed** |
| Pairwise shader difference | 10/10 pairs differ; min 38.74 (pulse vs liquid), max 71.07 (caustics vs aurora) |
| Mock overlay difference | All five mock-player captures differ from raw captures (26.48 to 40.83) |
| Settings scroll difference | `settings.png` vs `settings-controls.png`: 26.57 |

`check_screenshots.py` checks: non-blank PNGs, unique-colour floor, pairwise shader difference,
mock overlay difference/presence, settings scroll change, and matching renderer status JSON.
`manifest.json` records SHA-256, dimensions, mean/std RGB, sampled unique colours, pairwise
differences and final statuses.

## 2. Host checks (66)

`harness/shader/host_main.m` compiles the real `SGShaderDefinition.m`, `SGShaderCatalog.m`,
`SGShaderAudio.m`, `Core/SGPrefs.m` and `Core/SGLog.m` with macOS clang
(`-fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter`). It covers:

- Built-in definitions/count and manifest JSON round trip.
- Rejections: invalid JSON, file > 32 KB, unknown key, traversal id, other format
  (`chroma.shader`), unknown template, out-of-range speed, wrong type, bad palette, float version
  (`1.5`), fractional palette entry, intensity below 0.20.
- Defaults/types: `author` omitted defaults to `Unknown`; omitted `audioReactive`/`lyricsReactive`
  default to true; explicit false stays false; intensity 0.20 is accepted.
- Catalog: five built-ins, default selection, import, duplicate rejection, built-in id conflict
  rejection, export, select/readback, override set/validate/effective/reset, favourite, random
  prefers favourite, next, missing selection rejection, custom removal, built-in not removable,
  bad-file warning, filename/id mismatch skipped, symlink file skipped, 64-shader cap (65th
  rejected with limit error), URL import accepts a regular file and rejects a symlink.
- Audio: wanted retain/release, level/bass from a 70 Hz synthetic tone, beat transient,
  bass > treble, silence decay, reset to zero, invalid feed ignored, refcount never negative.

## 3. Static checks (130)

`harness/shader/static_checks.py` verifies source invariants, including:

- No Chroma WGSL claim, no network/Workshop calls, no URL/WebView usage in the shader code or
  settings page; no Chroma endpoint in catalog/renderer.
- Strict manifest allow-list, size limit 32 KB, 64 imported shader cap, safe identifier regex,
  palette/range validation, symlink/non-regular-file rejection, filename/id match.
- All five templates present in `SGShaderSource.m`; embedded MSL only.
- Audio feed in `MusicHaptics.x` works before the haptics-only gate and handles silence; wanted
  retain/release calls; lock-free atomics.
- Lyrics adapter calls the existing `SGKaraoke*` functions rather than duplicating timing.
- Player integration in `PlayerField.x` (artwork, paused, track id, layout, fallback field).
- View fails closed: hidden on disable/failure; prepare async; render queue; audio reset on hide;
  renderer reports nil drawable and asynchronous command-buffer errors through `failureHandler`
  so the opaque layer hides instead of covering the fallback field with black.
- View uses a 30 fps run-loop timer, **not** a `CADisplayLink` (checked explicitly against
  `[CADisplayLink`, `preferredFrameRateRange`, `preferredFramesPerSecond`) to avoid the project's
  120 Hz transition trap.
- Settings page exposes preview, master switch, random switch, import/export, sliders and
  audio/lyrics switches; no misleading source editor or Workshop browser.

## 4. Simulator selftest (60 checks)

Built `harness/shader/build/ShaderHarness.app` from the real shader sources, `ShaderPages.m`,
Phase 14 look sources and Spotify stubs; installed as bundle `com.vojta.shaderharness`.

All 60 checks passed. Groups:

| Group | Checks | Notes |
|---|---:|---|
| Manifest/catalog | 35 | 2 built-in + 5 round trips + 8 rejection checks + 20 catalog checks |
| Audio analyzer | 7 | `audio_wanted_retained/released`, `audio_level_bass`, `audio_beat_transient`, `audio_bass_gt_treble`, `audio_silence_decays`, `audio_reset_zero` |
| Lyrics adapter | 5 | `lyrics_progress`, `lyrics_unavailable`, `lyrics_line_only_fallback`, `lyrics_live_read`, `lyrics_nil_degrades` |
| Live Metal view | 8 | `metal_view_renders`, `metal_view_ready`, `metal_frames_stats`, `metal_prism_drawn`, `metal_switch_caustics`, `metal_switch_pulse`, `metal_switch_aurora`, `metal_switch_liquid` |
| Fallback/pause | 5 | `fallback_disabled_hides_view`, `fallback_reenabled_shows_view`, `pause_state_stored`, `resume_state_stored`, `fallback_render_failure_hides_view` (forced render failure hides view and sets `Shader stopped`) |
| **Total** | **60** | 0 failed |

Final selftest log values: `metal_view_renders` saw `status=Metal ready (5 shader templates)`,
585x1266 drawable, GPU 1.52 ms at first sample; all four shader switches incremented frames and
reported the expected template kind. `fallback_render_failure_hides_view` confirmed a forced
render failure hides the view with status `Shader stopped: Harness forced render failure`.

Harness fixes found by test runs:

- Metal completion handler must be added before `commit` (fixed in `SGShaderRenderer.m`).
- The simulator idle timer could lock the device during long capture runs, backgrounding the app
  and causing blank screenshots or fallback-hide results. The harness now sets
  `idleTimerDisabled = YES`; the settings capture waits for a `settings_ready.json` marker written
  after the page is laid out instead of a fixed sleep.

## 5. Captures (12 PNGs)

Directory: `outputs/phase14-shader-screenshots/` (each PNG is 1170x2532).

| Capture | What it shows | Mean RGB | Std RGB | Sampled colours |
|---|---|---|---|---|
| `shader-prism.png` | Raw live Prism render | 116.2, 129.6, 127.7 | 43.9, 37.7, 53.8 | 11368 |
| `shader-caustics.png` | Raw live Caustics render | 98.7, 134.9, 154.1 | 51.6, 43.5, 35.2 | 8739 |
| `shader-pulse.png` | Raw live Pulse render | 118.8, 81.9, 89.2 | 55.0, 44.5, 36.5 | 7471 |
| `shader-aurora.png` | Raw live Aurora render | 48.9, 54.9, 77.2 | 25.2, 29.2, 41.7 | 8139 |
| `shader-liquid.png` | Raw live Liquid render | 114.5, 104.9, 63.5 | 49.1, 41.3, 22.8 | 12138 |
| `shader-prism-player-mock.png` | Prism + clearly labelled mock player overlay | 116.6, 89.5, 121.0 | 58.5, 42.5, 52.9 | 10595 |
| `shader-caustics-player-mock.png` | Caustics + mock overlay | 122.0, 118.2, 140.1 | 63.8, 56.5, 45.7 | 8800 |
| `shader-pulse-player-mock.png` | Pulse + mock overlay | 119.0, 71.7, 96.2 | 66.4, 47.3, 41.6 | 8844 |
| `shader-aurora-player-mock.png` | Aurora + mock overlay | 81.7, 55.1, 79.5 | 69.5, 42.4, 45.4 | 7902 |
| `shader-liquid-player-mock.png` | Liquid + mock overlay | 124.2, 92.9, 77.0 | 61.4, 50.7, 39.4 | 11102 |
| `settings.png` | Real Shaders settings page top | 36.6, 32.7, 32.6 | 49.1, 39.4, 39.2 | 1964 |
| `settings-controls.png` | Real Shaders settings page scrolled to controls | 31.2, 29.0, 29.5 | 40.2, 34.2, 34.8 | 406 |

Mock player overlay (in `harness/shader/main.m`): label "Now Playing", a synthetic gradient/square
cover, title "Midnight Bloom", artist "Spotium Harness", one mock lyric line, progress bar and
transport icons. It is **not** Spotify's player; it exists to check shader legibility under UI.

## 6. Performance measurements (simulator only)

Each `render` capture fixes time at 4 s, uses the real `SGShaderMetalView` with synthetic audio and
lyrics, runs 1.6 s, then writes status JSON. Each run recorded 47 frames in 1.6 s at 0.75 render
scale (585x1266), 0 skipped frames, status `Metal ready (5 shader templates)`.

| Capture | Frames | FPS | GPU ms | CPU ms |
|---|---|---|---|---|
| `status-prism.json` | 47 | 29.86 | 0.53 | 0.046 |
| `status-caustics.json` | 47 | 29.90 | 0.53 | 0.043 |
| `status-pulse.json` | 47 | 29.87 | 0.43 | 0.043 |
| `status-aurora.json` | 47 | 29.86 | 0.71 | 0.042 |
| `status-liquid.json` | 47 | 29.89 | 0.75 | 0.073 |
| `status-prism-mock.json` | 47 | 30.02 | 2.90 | 0.046 |
| `status-caustics-mock.json` | 47 | 29.87 | 0.86 | 0.074 |
| `status-pulse-mock.json` | 47 | 30.04 | 0.95 | 0.042 |
| `status-aurora-mock.json` | 47 | 30.19 | 0.67 | 0.042 |
| `status-liquid-mock.json` | 47 | 29.97 | 1.00 | 0.044 |

These are host-simulator numbers on the build machine's GPU (Metal 4 capable host). They are not
Spotify app, iPhone or battery measurements. GPU ms includes simulator/Metal overhead and varies
between runs (observed range across runs: roughly 0.4-3 ms).

## 7. Build and repository checks

| Check | Result |
|---|---|
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | **exit 0**; `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` (2,745,986 bytes; SHA-256 `9c8a96bc72c85d498d165305a297f27b89fafdda41931fb8d13ad1b72ecb9838`) |
| `sh scripts/check-layers.sh` | **exit 0** |
| `python3 scripts/branding-audit.py --quiet` | **exit 0** after narrow rules for `harness/shader/` negative tests and clean-room comments in `Shared/Shader/`; UI footnote no longer names Chroma |
| `sh harness/phase14/test.sh` (full, booted iOS 26.3 simulator) | **exit 0**; 51 helper checks, 9/9 static tests, 23/23 simulator cases, 0 failures (run after shader integration and the timer change). After the final shader parser/fallback hardening, `PHASE14_SKIP_SIM=1 sh harness/phase14/test.sh` re-ran **exit 0** with 9/9 static tests OK. |
| `sh harness/regression/test.sh` | **exit 0**; 7,963 checks, 0 failures |
| `python3 scripts/validate-docs.py` | **exit 0**: documentation validation OK, 41 maintained Markdown files, 41 required files, 85 feature IDs, no broken links or unsupported claims |
| `python3 scripts/generate-feature-matrix.py --check` | **exit 0**: feature-matrix.md is up to date (85 IDs) |
| `python3 scripts/validate-chroma-evidence.py` | **exit 0**: OK (307 screenshots, 31 clips, 403 evidence records, 85 feature IDs) |
| `sh harness/branding/test.sh` | **exit 0**: 11 branding audit cases passed, 0 failures |
| `sh scripts/check-layers.sh` | **exit 0** |
| `python3 -m py_compile ...` on updated Python scripts | **exit 0** |

## 8. Not verified / limitations

- **Spotify runtime: not verified.** The full Spotium app cannot be built or launched because the
  foundation gate is fail-closed and no authorized IPA is available. Player integration was checked
  by source/static checks and by rendering the real view over a simulator mock overlay only.
- **Physical device: not tested** (prohibited in this session). GPU load, thermal state handling and
  battery use on hardware are unverified.
- **Audio path:** the analyzer itself is checked with synthetic samples in host and harness tests.
  The real `MusicHaptics.x` RemoteIO feed inside Spotify was not executed; compile/link in the tweak
  package passed.
- **Lyrics path:** simulator uses original stand-in functions matching the declared karaoke API;
  the real Spotify lyrics runtime was not exercised.
- **Chroma:** WGSL packages, Chroma `manifest.json`, server compiler, Hub, Workshop, lyric-shader
  store, Visualizer/HDR and tab-bar shaders were not tested because they are unavailable or not
  implemented.
- Intermediate runs hit a simulator idle-lock flake (fixed in the harness) and one static-check
  pattern mismatch after switching from `CADisplayLink` to `NSTimer` (fixed). The final run listed
  above passed all stages.
