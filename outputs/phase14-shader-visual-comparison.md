# Phase 14 shader visual comparison

Date: 23 December 2026
Scope: compare the clean-room Spotium Metal shader captures with preserved Chroma reference images.
This is a visual review of simulator-harness output, not an in-Spotify or device capture.

## 1. Evidence reviewed

### Chroma references (preserved, read-only)

- `docs/media/shaders.webp`: Chroma player screen showing a dark interface with a tall,
  lava-lamp-like 3D shader object/vessel behind the player controls. The shader sits as a central
  object, not as a full-screen colour background; the surrounding screen stays dark for controls.
- `docs/media/tab-bar-shader.webp`: pink/purple illustrated tab-bar shader with a glass overlay
  behind the tab bar. Spotium has no tab-bar shader; this remains blocked (CH-AC-15).
- `outputs/chroma-contact-sheets/06-player-01.jpg`: Chroma normal player settings screenshot; no
  explicit in-player shader picker is visible in that frame.
- Chroma research (`outputs/chroma-ui-specification.md`, `outputs/chroma-dependencies.md`):
  - player shaders named on the Chroma homepage include Frutiger Aero, Campfire, Car Radio,
    Skywriting, Kinetic Type, Depth, Prism, Ribbons, Caustics, Waterfall, Lush Pulse; HDR is noted
    separately;
  - Hub/Workshop items (player shaders, tab-bar shaders, lyrics shaders, lock-screen styles, audio
    presets) are Plus/server-gated; the shader editor runs in a browser and uses server compile;
  - shaders are compiled/server-connected; the IPA has no standalone `.metal`/`.metallib`.
- The Chroma images show Chroma, not Spotium. They cannot verify Spotium behaviour.

### Spotium captures (simulator harness, 23 December 2026)

Directory: `outputs/phase14-shader-screenshots/` (see `manifest.json` for hashes and stats).
Each PNG is 1170x2532.

- 5 raw live Metal renders: `shader-prism.png`, `shader-caustics.png`, `shader-pulse.png`,
  `shader-aurora.png`, `shader-liquid.png`.
- 5 mock-player captures: the same renders with a clearly labelled simulator overlay
  (`Now Playing`, synthetic gradient cover, title `Midnight Bloom`, artist `Spotium Harness`, mock
  lyric line, progress bar and transport icons).
- 2 settings captures: `settings.png` (top of the real Shaders settings page) and
  `settings-controls.png` (scrolled to actions, sliders and switches).

The overlay is **not** Spotify's player. It tests legibility and layering only.

## 2. What the captures show

- **Raw Prism**: soft refracted bands with concentric airy rings; light pastel/blue/pink palette.
- **Raw Caustics**: bright white-blue water-light interference bands on deep blue; strongest
  contrast of the five.
- **Raw Pulse**: warm rose/red radial rings and a darker vignette; the calmest composition.
- **Raw Aurora**: dark navy/blue night field with green-blue curtain bands and small star specks;
  visibly much darker than the others.
- **Raw Liquid**: green/orange/red lava-lamp style concentric blobs and highlights; warm, high
  saturation.
- **Mock-player captures**: the cover, title, lyric line and transport remain readable over every
  shader. The soft shoulder and vignette keep the lower control area from clipping while colour and
  motion still show around the controls.
- **Settings page**: a live Prism preview card at the top, a working "Shaders in the player" switch
  (on), "Random shader on track change" (off), the installed-shader list with Selected marker, and
  after scrolling: Next shader/Random shader, Speed/Intensity/Artwork mix sliders, Audio reactive
  and Lyrics reactive switches, Favourite this shader and Reset to defaults.

Measured image checks (`manifest.json`):

- Pairwise mean absolute RGB differences between raw shaders: 38.74 to 71.07 (all five are visually
  and numerically distinct).
- Mock overlay changes each raw capture by 26.48 to 40.83 (overlay is actually present and visible).
- Settings scroll changes the screenshot by 26.57 (scrolled controls are a different view).
- All 12 PNGs pass non-blank and unique-colour checks.

## 3. Chroma versus Spotium: what is similar

| Aspect | Chroma reference | Spotium clean-room capture | Assessment |
|---|---|---|---|
| Moving colour effect behind player UI | Yes, visible behind Chroma player controls | Yes, real Metal frames behind the mock player controls | Similar intent |
| Dark, legible player chrome | Dark player surface; controls stay readable | Dark mock chrome over colour; text and transport remain readable | Similar goal |
| Palette tied to artwork | Chroma uses shader/artwork palettes (evidence from research, not pixel-inspected here) | Optional artwork texture plus palette; `artworkMix` slider | Similar concept, different implementation |
| Lava-lamp/organic motion | `shaders.webp` shows a tall lava-lamp-like central object | Liquid template shows concentric lava blobs over the full screen | Closest thematic match only |
| Preview/settings management | Chroma has picker/editor/Workshop tied to its service | Clean-room Shaders page with live Metal preview, sliders, favourites, JSON import/export | Different UI and scope |
| Audio/lyrics reactivity | Chroma karaoke/lyrics shaders are server/Plus features | Approximate audio analysis and existing-pipeline lyric progress | Same idea, no Chroma store or timing engine |

## 4. Chroma versus Spotium: what is different

1. **Composition:** the main Chroma player reference (`shaders.webp`) shows a tall 3D shader object
   on a dark screen. Spotium draws a full-screen background colour field behind player controls.
   The composition is therefore not matched.
2. **Shader content and names:** Spotium's five templates are clean-room MSL written for this
   project. Some names (Prism, Caustics, Pulse) coincide with generic words or Chroma homepage
   names, but the code, formulas, palettes and motion are not copies or reconstructions of those
   Chroma shaders. No Chroma WGSL, `manifest.json`, compiled binary or artwork was used.
3. **Format and service:** Chroma uses WGSL + server compilation, Hub/Workshop and a browser
   editor; Spotium uses local `spotium.shader` JSON, five embedded Metal templates, no network and
   no Workshop. There is no format compatibility.
4. **Settings UI:** Chroma's player shader picker/editor screens are not available in the preserved
   captures (the player settings capture shows normal Chroma player settings). Spotium's Shaders
   page is a new clean-room screen, not a pixel reconstruction of a Chroma screen.
5. **Tab-bar shaders and HDR:** Chroma has a tab-bar shader visual (`tab-bar-shader.webp`) and HDR
   output; Spotium implements neither.
6. **Lyric shaders:** Chroma lists named lyric shaders and a store; Spotium only modulates its five
   templates with existing lyric line/word progress, with no browser/store.
7. **Capture surface:** Spotium captures use a simulator mock overlay and synthetic cover, not
   Spotify's real player or real album art.

## 5. Verdict

- **Similar mood/intent:** yes. Both show a live, colourful, audio/lyrics-aware shader effect behind
  a dark player UI, with controls kept legible.
- **Pixel-perfect or shape parity with Chroma:** **no** - not pixel-perfect and not shape-matched.
  The full-screen Spotium field differs from Chroma's central 3D object in `shaders.webp`.
- **Format/feature parity with Chroma:** **no** - no WGSL, no Chroma manifest compatibility, no
  Workshop/Hub/editor/Visualizer/HDR/tab-bar shader.
- **In-Spotify or device visual verification:** **not done** - the full app cannot be built until
  the foundation gate is unblocked and physical-device tests are not allowed in this session.

## 6. What to check on device later

1. Open the redesigned player on Spotify 9.2.4 with a track playing and the Shaders switch on.
   Confirm the shader is visible behind the real controls, cover and lyric line.
2. Check that the cover palette is picked up when the track changes, and that pause shows the calm
   drift and play resumes normal motion.
3. Play a track with timed lyrics; confirm Aurora/Prism/Pulse respond to line and word progress.
4. Toggle Shaders off and back on; confirm the existing artwork field returns immediately and no
   playback interruption occurs.
5. Check low power mode, Reduce Motion and thermal throttling behaviour on hardware, and measure
   battery/GPU cost.
6. Compare the real player composition with `docs/media/shaders.webp` if shape parity is wanted;
   reaching Chroma's central-object look would need a separate design change.
