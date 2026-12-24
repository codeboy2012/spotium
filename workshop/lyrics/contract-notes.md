# Lyrics shader contract notes — observed, not official

**Evidence:** publicly served chunk `https://chroma.pw/_next/static/chunks/2mm5szijxrxoy.js` (61,190 bytes; SHA-256 `702bbad676b42a720fe7708950a500ddb1647f6a1a5da3c2baa9593c0cf85b44`), retrieved 23 December 2026, plus preview modules `2tsahyzdrwp7j.js`, `0e3jgq9us4lg0.js`, `0l9yjd3u34wcy.js`, `2mqzgohxbzyv5.js`. These are rules from the **public website preview/validator**, not a published Chroma specification; the native app may differ. No code is redistributed.

Inferred JSON Schema: [`../schemas/inferred-lyrics-shader-manifest.schema.json`](../schemas/inferred-lyrics-shader-manifest.schema.json).

## 1. Entry points and semantics

- `fn lyric(p: vec2f) -> vec4f` is **required**. It draws a lyric line box; `p` is in points with y down.
- `fn background(p: vec2f) -> vec4f` is **optional**, but required in source when manifest `background: "required"`.
- Output is **premultiplied sRGB**.
- Contract version: `contract: 1`; manifest `kind` must be `"lyrics"`.

## 2. Manifest fields

| Field | Rules observed |
| --- | --- |
| `contract` | Must be `1` |
| `kind` | Must be `"lyrics"` |
| `name` | 1–40 characters |
| `description` | ≤200 characters |
| `fps` | 30, 60 or 120; default 60 |
| `font` | Required object: `family` (required, 1–64, must exist in supplied font pack), optional `weight` 100–900 (default 400), `italic` boolean (default false), `case` `none|upper|lower` (default none), `tracking` -0.1..0.5 (default 0), `size` 0.6–1.6 (default 1), `lineHeight` 1–2 (default 1.2). No other keys |
| `layout` | Optional object: `align` `start|center|end` (default start), `spacing` 0.5–3 (default 1), `pad` 0.25–2 (default 1). No other keys |
| `background` | `"optional"` (default) or `"required"` |
| `backgroundScale` | 0.25–1; default 0.5 |
| `uses` | Unique subset of `audio, tilt, artwork, previous, lineMap, touch, images` |
| `params` | float, toggle or color **only** (no `choice`). Max 16 slots total; colour costs 3, others 1. IDs `^[a-z][A-Za-z0-9]{0,31}$`, unique, not WGSL keywords; label 1–32; float min<max/default-in-range/step rules. Allowed keys are `id,label,type,min,max,default,step` (float) and `id,label,type,default` (toggle/color); `group` is not accepted |
| `animated` | Boolean |
| `images` | Max 4; requires `uses:"images"` and vice versa. Filename `^[A-Za-z0-9][A-Za-z0-9._-]{0,47}\.webp$`; `filter` linear/nearest; optional `[cols, rows]` frames with each 1–64, product ≤64; sides 2–2048 px; budget 4,194,304 pixels and 2,097,152 bytes. `mips` is **not** allowed |

All other top-level keys are rejected. A separate lyrics manifest byte cap was not extracted; the general 16,384-byte cap may apply and must be verified before implementation.

## 3. Source rules

- WGSL source maximum: **131,072 bytes**.
- Entry names fixed to `lyric` and, when present, `background`; no `textureSample`; preprocessor supports `//#if <use>` / `//#endif`; user code cannot declare bindings/attributes or use manifest-disallowed fields. Code references are inferred by regex and must be covered by `uses`.
- The prelude supplies `ChromaFrame`, glyph/word/line-data textures, helpers and bindings.

## 4. Frame inputs observed

- **View/time:** resolution, viewSize, pixelRatio, time, deltaTime, frameIndex, safeArea, column, anchor, em, landscape, preview, backgroundOn, backgroundScale, reduceMotion, lowPower.
- **Track/timing:** position, duration, progress, playing, rate, sinceTrackChange, trackSeed, lineCount, focusLine, focus, timing, inBreak, nextLineIn, sinceLineChange, heard.
- **Audio/motion:** tilt, beatPhase, level, bass, mid, treble, beat, beatCount, bpm, energy, brightness, motion, gyro.
- **Lyric style:** color0/1/2, accent, sungColor, unsungColor, dim, glow, fade.
- **Sight helpers:** sightCount, sightRects[16], sightLines[16].
- **Inputs:** paramSlots (16 slots), touchCount, touchDown, sinceTouch, touches[4], touchTimes[4], tap, pinch and related gestures.
- **Media:** artworkReady, previousReady (via `previous` use), lineMapReady, imageReady[4], imagesReady, spares.

Named texture bindings observed: frame (group 0), sampler, glyphs, words (u32 data), lineData, sound, artwork, previous, lineMap, images0..3. Helpers include `chromaViewPoint`, `chromaPixel`, `chromaGlyphs`, `chromaGlyph`, `chromaGlyphAt`, `chromaAgeAt`, lyric/word helpers, spectrum/wave/key, artwork/previous/lineMap accessors, image/sprite/tile/fit helpers, `chromaParam`, `chromaOver`, `chromaHalo`, `chromaHsv`, `chromaHash`, `chromaNoise`, `chromaFbm`. Signatures and source are not reproduced here.

## 5. Preview and timing evidence

- Public preview code exposes `setShader(source, manifest)` and a `LyricsRunner` using a `ChromaFrame` uniform, line-map and glyph/word data.
- Demo tracks seen in public preview modules: Captain Glouglou contest, Road 1 Chill, Blue Skies, Autumn (credited in client demo data to Komiku and HoliznaCC0); sample lyric variants include plain, short, long, intro/gap, Czech, Japanese, Arabic. These are **demo fixtures in website code**, not Workshop entries or a standard lyric file format.
- No official lyric timing file syntax (e.g. LRC/word-level metadata) was published in accessible material. How Workshop lyric shaders receive real song lyrics in the native app is unknown.

## 6. What remains unknown

- Official documentation/schema, server validation, manifest cap for lyrics, native runtime equivalence, GPU portability/performance.
- All actual Workshop lyrics entries, previews, counts and download/export bundles.
- Whether font packs are bundled per style or globally; the font pack list was not extracted.
- Whether custom lyric timing sources beyond the host app's lyric pipeline are supported.
