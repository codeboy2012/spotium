# Public media and provenance

All files in `assets/screenshots/` and `assets/recordings/` were captured on **24 December
2026** in an **iPhone 16e, iOS 26.3 Simulator** from the
current source tree. They are simulator-harness renders, **not** screenshots or recordings from
inside Spotify, and **not** physical-device evidence.

## What each capture shows

| Public file | Harness and what is real | What is a fixture |
|---|---|---|
| `assets/screenshots/player-look-simulator.jpg` | `harness/player` (`PlayerHarness`): real `Redesigned/Player`, `Redesigned/Kit` and `SGRKaraokeView` sources compiled for the simulator. | Mock Spotify view-tree skeleton, artwork, title/artist/lyrics fixtures and mock status-bar environment. |
| `assets/screenshots/player-lyrics-simulator.jpg` | Same player harness with the real karaoke lyrics view open. | Same fixtures; original lyric test data, not a real song. |
| `assets/recordings/player-lyrics-simulator.mp4` | The same player harness: the lyrics view opens over the player. Trimmed to ~5 s, 444×960 portrait H.264, no audio. | Same fixtures. |
| `assets/screenshots/settings-home-simulator.jpg` | `harness/phase14` (`Phase14LookHarness`): real `SGLook`/`SGModPage`/`LookPages` sources and the current settings look. | Spotify/network stubs and the harness-drawn mini-player/tab-bar dock behind the page. |
| `assets/screenshots/settings-lyrics-style-simulator.jpg` | Same settings harness: real Lyrics style page (Default, Pillars, Neon). | Same stubs and mock dock. |
| `assets/recordings/settings-lyrics-style-simulator.mp4` | Same settings harness: selecting the **Pillars** lyrics style card. Trimmed to ~3 s, 444×960 portrait H.264, no audio. | Same stubs and mock dock. |
| `assets/screenshots/settings-vibrations-simulator.jpg` | Same settings harness: real Vibrations page. | Same stubs and mock dock. |
| `assets/screenshots/workshop-simulator.jpg` | Same settings harness: real local Workshop page and catalogue sources. | Same stubs and mock dock. |

## How they were captured

- `harness/player/build.sh` (now selects the host simulator architecture) and `harness/phase14/build.sh`
  were rebuilt from the current sources, installed on the booted iPhone 16e iOS 26.3 simulator, and
  launched with `xcrun simctl`.
- Screenshots were taken with `xcrun simctl io <udid> screenshot`, resampled to 780 px wide JPEG
  (quality 86) with `sips`.
- Recordings were captured with `xcrun simctl io <udid> recordVideo --codec=h264`, then converted
  to H.264 MP4 with `avconvert` (`Preset960x540`, metadata filter on, no audio track). The
  simulator output is portrait **444×960**; the preset name does not mean the result is landscape.
  Always check real output dimensions (for example with `avmediainfo`) before writing them here.
- The settings recording selects the Pillars card through the harness action
  `card=1.0:1`; the player recording uses the default `lyrics` scenario, which opens the lyrics
  view about two seconds after launch.

## What is deliberately not here

- No Chroma screenshots, Chroma recordings, contact sheets, raw Chroma ODS archive or 665 MB of
  reference media are copied into this folder.
- The legacy WebP images from earlier PwEevee/Chroma-related documentation are preserved only in
  `docs/detailed/research-and-evidence/legacy-media/` with a clear historical warning.
- Native look and Audio effects pages are not in the public gallery yet: no genuine capture
  exists for them. Do not fill those gaps with Chroma, legacy or generated art.
- No app images were generated, mocked or retouched. No recording is presented as a real-device
  or in-Spotify run.
- The README uses the existing 180 px `assets/branding/AppIcon.appiconset/AppIcon-iphone-60x60@3x.png`
  for its 96 px header icon. The 1.5 MB `docs/icon.png` stays byte-identical to
  `assets/branding/spotium-icon-1024.png` because the branding test and upstream icon URL expect it.

Capture protocol for future agents: `agents/procedures/simulator-media.md`.
