# Phase 15B shader test results

## Commands and results

Environment: macOS x86_64 host, Xcode 26.3; simulator iPhone 16e iOS 26.3, UDID
`8DAE7A45-D729-4B0B-8798-F5EF893A55B2`; harness app built for x86_64 iOS 17.0 simulator.

| Command | Exit | Result |
| --- | ---: | --- |
| `sh harness/shader/test.sh` | 0 | host 66 checks, 0 failed; static 130 checks, 0 failed; simulator selftest 60 checks, 0 failed, passed=True; screenshots 12/12 files, all checks passed |
| `SHADER_SKIP_SIM=1 sh harness/shader/test.sh` | 0 | host 66 checks, 0 failed; static 130 checks, 0 failed |

## Simulator detail

`sh harness/shader/test.sh` rebuilt `harness/shader/build/ShaderHarness.app` and ran:

- `-- selftest --`: `selftest: 60 checks, 0 failed, passed=True`, writing `selftest.json`. Coverage
  includes manifest validation, catalog selection, favorites and removal, custom shader
  import/export validation, audio reference counting and decay, lyric progress, renderer
  preparation, Metal pipeline fallback, animated frames, shader switching, artwork upload,
  cleanup and the settings preview.
- Rendering passes: `prism`, `caustics`, `pulse`, `aurora`, `liquid` and the settings page.
- Screenshot validation: 12/12 files present in `outputs/phase14-shader-screenshots/`. All 10
  pairwise mean-difference checks passed, confirming the five templates produce distinct frames.
  Exact difference values vary between runs and are not recorded as fixed values.
- Final line: `shader checks passed (host + static + simulator)`.

## Supporting build checks

- `sh harness/phase9/test.sh` exits 0; its `player harness build` item builds the real
  `PlayerField.x` hook source against the player harness and its stubs, including the shader view
  stub.
- `env -u MAKELEVEL THEOS=/Users/codeboy2012/theos gmake -C tweak clean package` exits 0 and
  builds the arm64 tweak containing the Shader sources and settings pages.
- `sh scripts/check-layers.sh tweak/Sources` exits 0.

## What is not verified

- No Spotify 9.2.4 runtime, real Spotify player, real audio render-notify stream, real lyrics
  feed or physical device was used. The simulator uses declared synthetic artwork, time, audio and
  lyrics.
- HDR, Visualizer, tab-bar shaders, lyric shaders, remote shader stores and Chroma shader assets
  are not implemented. The renderer is partial progress for CH-AC-14 and CH-AC-16.
- The frozen foundation bucket for CH-AC-14 and CH-AC-16 remains `blocked_missing_source` because
  Chroma's original assets are unavailable; the clean-room implementation is Spotium-owned.
