# Tab-bar shader contract notes — observed, not official

**Evidence:** public homepage; redirect shell for `/workshop/tab-bar`; shader contract 1 validator and bar-specific helpers in public client chunk `2h482blayqju-.js` (104,009 bytes; SHA-256 `9990bc6adbe2cb46a17cffaa0fa28b2eac92eaf40ce9537d9c81f4331f7c94a6`); preview helpers in `2mqzgohxbzyv5.js`. All findings are from **public website preview code**, not an official spec and not verified in the native app. Shared manifest rules are in [`../shaders/contract-notes.md`](../shaders/contract-notes.md).

## Bar-specific manifest rules

| Item | Observed rule |
| --- | --- |
| Marker | `kind: "bar"` required |
| Entry functions | 1–3 layer functions from `fn behind(uv) -> vec4f`, `fn glass(uv) -> vec4f`, `fn front(uv) -> vec4f`, matching `layers` |
| `layers` | Required array, 1–3 unique entries of `behind`, `glass`, `front` |
| Layer IDs | behind=0, glass=1, front=2; prelude also exposes a `LAYER` wrapper |
| Output | Premultiplied sRGB with alpha; `uv` bottom-left origin |
| `fps` | 30 or 60; default 60 |
| `scale` | 0.25–1; default 0.5 |
| `overflow` | Integer 0–120; default 24 |
| `idle` | One of 0, 10, 30; default 0 |
| Images | Max 2; 1,048,576 pixels and 2,097,152 bytes total; requires `uses:"images"` |
| Params | float/toggle/color/choice; 16 slots (32 with `params32`); colour costs 3 |
| `libs` | `hash`, `noise`, `sdf`, `color`, `ease`, `digits` at version 1; noise needs hash |
| Source cap | 131,072 bytes WGSL; manifest cap 16,384 bytes |
| Rejected | `needsLyrics`, `texts`, `pad`, `values`, `preset`; uses `clip`, `text`, `lyrics`, `disc`, `logo`, `photo` |

`uses` permitted for bar shaders: `tilt, previous, device, params32, touch, layout, state, smooth, choice, mips, phase, images, hdr, bar`. The validator normalizes `layout` and `bar` into the effective uses list; a `uses:"touch"` declaration is needed to read touch fields. Unknown or duplicate uses are errors.

## Tab-bar inputs and elements

- Bar-specific frame fields observed: `barLayer`, `barContracted`, `barHandOff`, `barShown`, `barCanvas`, `barRect`, `barTab`, `barPress`, `barMorph`, `barInfo`, `barTrack`, `barRadii[8]`, `barReserved[85]`.
- General inputs available to bar shaders include time/tilt/track palette/audio fields (`color0/1/2`, accent, level/bass/mid/treble/beat/bpm/energy, etc.), touch and element data, params, images and persistent state (16 state slots).
- **Named bar elements:** `capsule, cover, title, artist, progress, play, previous, next, like, lyrics, queue, devices, shuffle, repeat, info, island0..5, tab0..5, lit, bubble, lens`. Constants prefixed `CHROMA_BAR_*` exist; observed maxima are 6 islands and 6 tabs.
- **Layer helpers:** `chromaBarPoint`, `chromaBarRadius` and bar element helpers are exposed by the prelude in addition to general element SDF/queries. Signatures and prelude source are not copied here.

## What the layer names mean

The public category description says: "Shaders drawn in the tab bar's glass, behind it, on it or in front, moving with the music and the taps." The three layer functions match the public site's `behind` / `glass` / `front` layer order. This describes **shader layer order in Chroma's rendering**, not proof that a third-party app can inject layers inside the system tab bar's Liquid Glass material. See the Spotium feasibility analysis in [`../compatibility/feature-compatibility.md`](../compatibility/feature-compatibility.md).

## Integration expectations and unknowns

- A host must supply the bar geometry (`barRect`, radii, element rects), touch/tap info, track/audio state, palette and a Metal/WebGPU surface into which the layer shader can draw. None of the native host APIs is public.
- How the native app composites layers with real tab-bar icons, selection bubble and touch hit-testing is unknown. The public preview likely simulates the bar; do not treat simulated geometry as the runtime contract.
- Actual Workshop tab-bar entries, names, authors, screenshots, permissions and bundles are inaccessible: `/workshop/tab-bar` → 307 `/signin`; declared OG image `/og/workshop-tab-bar.png` → 404.
