# Screenshot and recording gallery audit

Date: 24 December 2026
Public media root: [`assets/`](../../assets/README.md)

## Classification of every visual asset considered

| Asset | Classification | Evidence / provenance | README treatment |
|---|---|---|---|
| `assets/screenshots/player-look-simulator.jpg` | Current simulator screenshot — **not physical device, not inside Spotify** | `harness/player` (`PlayerHarness`) rendering real Redesigned player/Kit/karaoke sources with fixtures; 780×1688 JPEG, 132,570 bytes (~129 KB) | **Main interface** |
| `assets/screenshots/player-lyrics-simulator.jpg` | Current simulator screenshot | Same player harness with real karaoke lyrics view; 780×1688, 135,573 bytes (~132 KB) | **Music playback** |
| `assets/screenshots/settings-home-simulator.jpg` | Current simulator screenshot | `harness/phase14` (`Phase14LookHarness`) real settings look/SGLook pages with stubs and mock dock; 780×1688, 141,617 bytes (~138 KB) | **Settings and customization** |
| `assets/screenshots/settings-lyrics-style-simulator.jpg` | Current simulator screenshot | Same settings harness, Lyrics style page; 780×1688, 116,110 bytes (~113 KB) | **Settings and customization** |
| `assets/screenshots/settings-vibrations-simulator.jpg` | Current simulator screenshot | Same settings harness, Vibrations page; 780×1688, 158,449 bytes (~155 KB) | **Settings and customization** |
| `assets/screenshots/workshop-simulator.jpg` | Current simulator screenshot | Same settings harness, local Workshop page and catalogue; 780×1688, 190,459 bytes (~186 KB) | **Workshop and shaders** |
| `assets/recordings/player-lyrics-simulator.mp4` | Current simulator recording | Player harness: lyrics view opens over player; 444×960 portrait, H.264, no audio, 5.000 s, 512,049 bytes (~500 KB) | **Music playback** |
| `assets/recordings/settings-lyrics-style-simulator.mp4` | Current simulator recording | Settings harness: selects the Pillars lyrics style; 444×960 portrait, H.264, no audio, 2.798 s, 35,196 bytes (~34 KB) | **Settings and customization** |

Both recordings' dimensions and durations were reconfirmed with `avmediainfo` on 24 December
2026 (444×960, 5.000 s and 2.798 s), matching `assets/README.md`.

## Exclusions and restrictions

- **No current physical-device or Spotify-runtime capture exists.** Every public image and
  recording was captured on 24 December 2026 in an iPhone 16e, iOS 26.3 Simulator harness. The
  README states this above the gallery and labels each item “simulator”.
- **Fixtures are disclosed:** track/artist/artwork/lyrics/dock fixtures are listed in
  `assets/README.md`; screens use real source files. Simulator evidence is not Spotify runtime or
  device verification.
- **No Chroma screenshots, recordings, contact sheets or raw ODS media** are in `assets/` or
  used as Spotium proof. Legacy WebP art (22 files) remains isolated under
  `docs/detailed/research-and-evidence/legacy-media/` with a historical warning and is not shown
  in the README gallery.
- **No obsolete mockups or unverified images** are shown. The Native look and Audio effects
  pages are omitted because no genuine capture exists; the README says so and does not substitute
  generated, legacy or Chroma art.
- No user was asked for screenshots, no Chroma Plus screenshots were required, and no media was
  fabricated, retouched or generated for this pass.
- Size limits in the validator pass: screenshots ≤500 KB, recordings ≤1,500 KB.

## Gap and validator check

- README gallery sections use only categories with authentic evidence: **Main interface**,
  **Music playback**, **Settings and customization**, **Workshop and shaders**.
- Every file in `assets/screenshots/` and `assets/recordings/` appears in the README and has a
  provenance entry in `assets/README.md`; every public filename contains `simulator`; no
  Chroma/legacy filename appears in public assets.
- Validator checks still require simulator labels in image alt text/filenames, gallery
  provenance links, media filename policy and the “simulator harness” disclosure.
- All image/recording relative links in `README.md` and `assets/README.md` resolve (see
  [LINK-VALIDATION.md](LINK-VALIDATION.md)).

## Remaining limitations

- The gallery has no genuine Native look, Audio effects, queue/player-other-page or shader-screen
  capture yet. Adding one requires a real harness/device capture following
  `agents/procedures/simulator-media.md`; it would then need a new provenance row.
- No physical-device screenshots are claimed or present.
