# Shader contract notes (player, tab-bar, logo) — observed, not official

**Evidence:** publicly served chunk `https://chroma.pw/_next/static/chunks/2h482blayqju-.js` (104,009 bytes; SHA-256 `9990bc6adbe2cb46a17cffaa0fa28b2eac92eaf40ce9537d9c81f4331f7c94a6`), retrieved 23 December 2026. Scope note: these are rules implemented in the **public website preview/validator**, not a published Chroma specification. The native iOS app, server upload validation and future site builds may differ. The contract prelude and validator were inspected temporarily; no code is copied into this archive.

An inferred JSON Schema is at [`../schemas/inferred-shader-manifest.schema.json`](../schemas/inferred-shader-manifest.schema.json).

## 1. Entry points and rendering semantics

| Kind | Manifest marker | WGSL entry point(s) | Output / coordinates |
| --- | --- | --- | --- |
| Player | `kind` omitted | `fn chroma(uv: vec2f) -> vec4f` | `uv` bottom-left origin, sRGB display colour; alpha ignored for player |
| Tab bar | `kind: "bar"` | 1–3 of `fn behind`, `fn glass`, `fn front` `(uv: vec2f) -> vec4f`, matching `layers` | Premultiplied sRGB with alpha; layer IDs behind=0, glass=1, front=2 |
| Logo | `kind: "logo"` | `fn chroma(uv: vec2f) -> vec4f` | Premultiplied sRGB with alpha; `pad` manifest field |

Optional `fn chromaUpdate(slot: u32, old: vec4f) -> vec4f` is allowed only with `uses: ["state"]` for persistent per-slot state.

## 2. Manifest fields (contract 1)

Manifest byte caps observed: **16,384** for player/tab-bar, **8,192** for logo. `contract` must equal `1`; `name` is 1–40 characters; `description` ≤200.

| Field | Applies to | Rules / defaults observed |
| --- | --- | --- |
| `fps` | player, bar, logo | Player: 30, 60 or 120, default 60. Bar: 30 or 60, default 60. Logo: 30 or 60, default 30 |
| `scale` | player, bar | 0.25–1; default 0.6 (player), 0.5 (bar). Not allowed for logo |
| `uses` | all | Unique names from the per-kind allowlist. Code that reads fields outside declared uses is rejected. Validator normalizes `layout`+`bar` for bar shaders and `logo` for logo shaders; `choice` is added when choice params exist |
| `params` | all | Float/toggle/color for all; `choice` also allowed for player/bar. Logo max 6 entries. Slot budget 16; 32 with `params32` (colour costs 3 slots, others 1). IDs unique and matching `^[a-z][A-Za-z0-9]{0,31}$` (not a WGSL keyword); label 1–32; group optional 1–32 |
| `needsLyrics` | player only | Boolean |
| `libs` | all | List of `name` or `name@version`; available: `hash:1`, `noise:1`, `sdf:1`, `color:1`, `ease:1`, `digits:1`. `noise@1` needs `hash@1`; unknown names/versions and duplicates rejected |
| `texts` | player only | Max 8 entries; requires `uses:"texts"` and vice versa |
| `images` | player, bar (not logo) | Player max 4, bar max 2; requires `uses:"images"` and vice versa |
| `layers` | bar only | Required; 1–3 unique of `behind`, `glass`, `front` |
| `overflow` | bar only | Integer 0–120, default 24 |
| `idle` | bar only | One of 0, 10, 30, default 0 |
| `pad` | logo only | 0–0.5, default 0.25 |
| `values` | logo only | Default value overrides keyed by param id |
| `preset` | logo only | `{id, version, tags?}`; id `^[a-z][a-z0-9-]{0,31}$`, version integer ≥1, ≤8 lowercase tags `^[a-z]{1,24}$` |

Bar shaders reject `needsLyrics`, `texts`, `pad`, `values` and `preset`. Logo shaders reject `scale`, `needsLyrics`, `texts` and `images`. Bar `images` use the normal image input fields (`id`, `file`, `filter`, `frames`, `mips`); the validator's internal image allowlist also contains derived fields (`slot`, `hash`, `width`, `height`, `bytes`) from normalized/upload metadata.

### `uses` names observed

Full set in the player validator: `clip, tilt, previous, text, lyrics, device, params32, touch, layout, state, smooth, texts, choice, disc, logo, photo, mips, phase, images, hdr`.

- **Bar allowed:** `tilt, previous, device, params32, touch, layout, state, smooth, choice, mips, phase, images, hdr, bar`. Bar rejects `clip, text, lyrics, disc, logo, photo` (and does not use `texts`).
- **Logo allowed:** `tilt, smooth, hdr, mips` only (plus implicit `logo` after normalization).
- The prelude exposes helper functions and data fields guarded by these uses; using a guarded field without declaring its use is an error.

### Parameter types

- `float`: `min < max`, `default` inside range, optional `step > 0` and ≤ `max - min`.
- `toggle`: boolean default.
- `color`: `#rrggbb` default (case sensitivity not exhaustively tested).
- `choice` (player/bar only): 2–16 unique options, labels 1–24 chars; `default` is an index or matching label (normalized to index).

### Text entries (player only)

Allowed keys: `id`, `template`, `font`, `size`, `weight`, `maxWidth`. `template` is 1–200 chars on one line. Placeholders: `{title}`, `{artist}`, `{album}`, `{context}`, `{elapsed}`, `{remaining}`, `{duration}`, `{progress}`, `{bpm}`, `{key}`, `{lyricLine}`, `{nextLyricLine}`, `{time}`, `{date}`; doubled braces give literal braces. `font` defaults to `system`; built-ins are `system`, `system-rounded`, `system-serif`, `system-mono`, otherwise a font-pack family. `size` 6–160 (default 17); `weight` 100–900 or named weights (default 400); optional `maxWidth` 10–2000.

### Images

- Filename regex: `^[A-Za-z0-9][A-Za-z0-9._-]{0,47}\.webp$`; unique ids/filenames.
- `filter`: `linear` (default) or `nearest`; `mips` allowed only with linear.
- `frames`: optional `[cols, rows]`, each 1–64, product ≤64 and must divide image dimensions.
- Sides 2–2048 px.
- **Player budget:** max 4 images, 4,194,304 pixels total, 2,097,152 bytes total. **Bar budget:** max 2 images, 1,048,576 pixels total, same byte total. Max upload request observed: 5,242,880 bytes; draft limit 8 files (client-side).
- Validator requires manifest `uses:"images"` exactly when images are declared.

## 3. WGSL source rules observed

- Source cap **131,072 bytes** for player/bar (and lyrics); **32,768 bytes** for logo. NUL bytes rejected.
- Preprocessor blocks: `//#if <use>`, `//#if !<use>`, `//#if +<use>`, `//#endif`.
- User WGSL may not use attributes `@vertex`, `@fragment`, `@group`, `@binding` and similar template-owned declarations, may not call `textureSample`/`textureSampleBias` (use level/helper variants), may not use `enable`/`requires`/`diagnostic`/`override`, and may only use module-scope `var<private>` (no other module-scope vars).
- Entry point names are required and checked; reserved names `frame`, `params`, `chroma`/`Chroma`/`CHROMA_` prefixed identifiers and redefinition of provided/disallowed built-ins are checked. Use-specific code references are inferred by regex and must match manifest `uses`.

## 4. Frame inputs, bindings and helpers (summary)

The prelude supplies `ChromaFrame` and helper functions so shaders do not declare their own bindings. Observed `ChromaFrame` data groups include:

- **View/time:** resolution, focus, focusRadius, time, deltaTime, frameIndex, motion, safeArea, isTablet, aspectRatio, pixelsPerPoint, landscape, tilt, tiltSmooth.
- **Audio:** level, bass, mid, treble, beat, beatCount, bpm, energy, brightness, levelSmooth, bassSmooth, beatPhase, beatConfidence, headroom.
- **Track:** position, duration, progress, playing, sinceTrackChange, trackSeed, key[3], color0/1/2, accent.
- **Lyrics:** lyricsReady, lyricsTiming, lyricIndex, lyricCount, lyricLines[4], lyricWords[96].
- **Params/state:** paramSlots[4] plus more up to 31 when `params32` is declared; persistent state slots (`STATE_SLOTS 16`).
- **Tab bar:** barLayer, barContracted, barHandOff, barShown, barCanvas, barRect, barTab, barPress, barMorph, barInfo, barTrack, barRadii[8], barReserved[85].
- **Touches/elements:** touches[4], touchTimes[4], tap, touchCount, touchDown, sinceTouch, pinch; elementRects[32], elementStates[32], touchElements[4]; labelRects/labelSizes[8], labelChars[2]; tap/down/up counts and per-element flags (`tapElement`, `downElement`, new taps/downs/ups). Element indices 0–31; only 32 elements exist in `elementRects`/`elementStates` even though more named elements are documented.
- **Auxiliary media flags:** discReady, discReal, logoReady, logoAspect, logoReal, photoReady, imageReady/imagesReady/spares.

Bindings observed: group 0 frame uniform, sampler, cover, clip, text, sound, previous, lyrics, state, labels, disc, discMaterial, logo, photo, image0..3. Public JS notes cover 256×256 rgba8, text 1024×384 r8 (3 rows), sound 256×2 r16float (128 bands/256 waveform samples), labels 8 values per text, lyric rows 4 with 24 words, logo max 1024×512, frame uniform 3,616 bytes. Treat these as **public website preview details**, not official SDK constants.

Helper families exposed by the prelude/libs (names observed; signatures not reproduced here): spectrum/wave/key sampling (`chromaSpectrum`, `chromaWave`, `chromaKey`), point/pixel and cover helpers, clip/artwork, text/labels, lyrics helpers (`chromaLyric`, `chromaLyricWord`, `chromaLyricSung`, `chromaLyricWordAt`), previous-frame, HDR, params, safe area, touched-element queries/SDF, tab-bar helpers (`chromaBarPoint`, `chromaBarRadius`, bar element helpers), disc/logo/photo helpers, image helpers (`chromaImage*`, sprite/tile/blur), plus library helpers from `hash`, `noise`, `sdf`, `color`, `ease`, `digits`. Exact prelude source is not copied (PolyForm Strict 1.0.0).

## 5. Named elements observed

- **Player:** `cover, title, artist, context, close, more, progress, knob, elapsed, remaining, play, previous, next, shuffle, repeat, like, lyrics, queue, devices, share, controls, lyricsCard`.
- **Tab bar:** `capsule, cover, title, artist, progress, play, previous, next, like, lyrics, queue, devices, shuffle, repeat, info, island0..5, tab0..5, lit, bubble, lens`. Constants `CHROMA_BAR_*` exist; maximum 6 islands and 6 tabs.

Indices and names come from helper strings in the public preview bundle. Whether every element is present on every device/tab-bar layout was not verified.

## 6. Categories, previews and gaps

- Homepage showcase/examples and asset links: [`public-examples.json`](public-examples.json).
- Category redirect metadata: [`redirect-metadata.json`](redirect-metadata.json).
- Tab-bar-specific limits and layers: [`../tab-bar/contract-notes.md`](../tab-bar/contract-notes.md).
- Lyrics shader contract: [`../lyrics/contract-notes.md`](../lyrics/contract-notes.md).

**Unknown / unauthorised:** official schema documents, server-side validation, how shaders are packaged for download, whether previews in the native app match this web engine, runtime performance, GPU portability (Metal vs WebGPU/WGSL), whether all preview helpers behave identically on iOS, and all actual Workshop entries.
