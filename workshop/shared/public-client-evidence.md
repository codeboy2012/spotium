# Public client bundle evidence

All chunks below were served anonymously from `https://chroma.pw/_next/static/chunks/` on **23 December 2026** with HTTP 200. They were fetched to `/tmp` for static inspection, hashed, and **not copied into this repository**. Chroma code is under PolyForm Strict 1.0.0 per Chroma's public terms and GitHub LICENSE.

There are **44 public chunk files** in the metadata inventory: **40 JavaScript** and **4 CSS**. The table below lists the files central to Workshop findings; the full 44-file list with URL, byte size, SHA-256 and inspection relevance is in [`../assets/public-client-files.json`](../assets/public-client-files.json). Other chunks were fetched for completeness and not individually analysed in depth.

## Primary chunks

| Filename | Bytes | SHA-256 (from inventory) | What was learned |
| --- | ---: | --- | --- |
| `2h482blayqju-.js` | 104,009 | `9990bc6adbe2cb46a17cffaa0fa28b2eac92eaf40ce9537d9c81f4331f7c94a6` | Shader contract 1 wrapper/prelude; manifest + source validators for player, tab-bar and logo; frame layout helpers |
| `2mm5szijxrxoy.js` | 61,190 | `702bbad676b42a720fe7708950a500ddb1647f6a1a5da3c2baa9593c0cf85b44` | Lyrics shader contract 1 wrapper/prelude; manifest/source validator; glyph/word/lineMap helpers |
| `3k6dq3b6admps.js` | 142,761 | `66bf8eb130b912df0ef87f7aadf574d9d07481d02486840a47d0fda205f2de51` | Lock-screen card renderer/checker (engine version 1); 16 built-in styles; CSS/HTML diagnostics; sample card data |
| `3ihhr6bunzd9k.js` | see inventory | see inventory | Shader editor fields, `ParamFields`, debug/readout helpers, no-params copy |
| `0r6i-14qkii5y.js` | 30,529 | `14ca465125d97108a6bf4a959ccf3bf0fc47acd9b0e7ed71f56afb0c48d31583` | Homepage sound-preset cards; effect value descriptors; preview preset normalization; waveform drawing |
| `2mlvwsr4dx1_1.js` | 52,470 | `dc3ee3eb2358adc885bc3fbc7de51ccdff2bc2ad56963be908d46533d9e154f1` | iPod audio-preset preview UI; effects/files labels; `by <author>` / Chroma official display rules |
| `2mqzgohxbzyv5.js` | 70,880 | `d5660fae853553abc9160cf1d4c0fc5ad0ae12c5fc9a13b5016ec06e15211271` | Player/bar/lyrics preview hooks; device frames; lyrics params UI; iPod preset preview |
| `2tsahyzdrwp7j.js` | 30,252 | `4790cac08c7f660194cd9ed4a4a9714b406df11db0054e11a50c91b0d8209ab5` | Preview devices (`LockDevice`, `LyricsDevice`, `PlayerDevice`, `BarDevice`); references to `previewLyricsSourceAction` and `previewSourceAction` (not called) |
| `0e3jgq9us4lg0.js` | 45,716 | `04753e1aeb7c13cc9be4cfd843efc2aff6136e9bd834f2898d6287775999bc8a` | Lyrics capture/preview helpers, sample cover/palette code, preview utilities |
| `0l9yjd3u34wcy.js` | 47,736 | `a75cf651fc16a3d3fe7b79bc5137d8521c23dfebb1a0b6a758fbc6ebeeea80dd` | LyricsRunner preview code (module 220105) and demo timing data |
| `0831hz4_-zhdi.js` | 15,541 | `587c58a1e786e5a643e1195674c3c04fa3843d190dcdba4cb2c01c8833ee83ee` | Public Workshop shell: New menu, routes, server-action names for creating shader/lyrics shader/lock style; presets saved-in-app notice |
| `42jtpx7u5ep63.js` | 7,470 | `3018be63af1115ee2e62540329627a99a08f09bb09edbbb7103df17e6a85fef0` | Shell action references (`createShaderAction`, `createLyricsShaderAction`, `createStyleAction`, `heartTileAction`, `signOutAction`); action names only |

Hashes were recomputed from the fetched bytes and copied from `public-client-files.json`; if a doc hash and the inventory ever differ, the inventory is authoritative.

## What the public client reveals

### Shader and lyrics shader contracts

- `2h482blayqju-.js` embeds a WGSL template/wrapper ("contract 1") and validators. Decoded code comments mention `CONTRACT.md`, but no public `CONTRACT.md` was located (guessed URL `/CONTRACT.md` returned 404). Contract summaries are extracted into [`../shaders/contract-notes.md`](../shaders/contract-notes.md) and [`../lyrics/contract-notes.md`](../lyrics/contract-notes.md).
- The public preview compiles shaders for WebGPU/WebGL previews using a `ChromaFrame` uniform, built-in texture bindings and helper libraries. This is **website preview code**; the native app's execution environment is not verified.
- The editor UI exposes "Publish" in the homepage demo and server-action creation paths in the Workshop shell. The handlers themselves were not invoked.

### Lock-screen style engine

- `3k6dq3b6admps.js` contains the card renderer, CSS engine/tokenizer, HTML template compiler and 16 built-in style CSS/template definitions. The engine reports `ENGINE_VERSION 1`, renders a 1080×1440 card and enforces the CSS/template character limits summarised in [`../lock-screen/style-format-notes.md`](../lock-screen/style-format-notes.md).
- This proves the **public website** can execute a locked-down CSS/HTML card style in its preview. It does not prove the native iOS app uses this engine or that styles can control the system lock screen.

### Audio presets

- `2mlvwsr4dx1_1.js` and `2mqzgohxbzyv5.js` render iPod-style preset cards with hearts, published date, author, effects summaries, files and a curve graph. The display fields are catalogued in [`../audio-presets/format-notes.md`](../audio-presets/format-notes.md).
- `0r6i-14qkii5y.js` maps public preview setting names/ranges (post gain, limiter, compander, EQ, graphic EQ, reverb, widening, crossfeed, tube, file effects) and builds the five homepage demo presets as `settings` dictionaries.
- These are preview/display structures. The Workshop server bundle format and the native app's import/export representation remain unknown.

### Workshop shell behaviour observed as names and strings

- New menu labels seen in the public shell: `Shader`, `Lyrics shader`, `Tab bar shader`, `Lock screen style`, and optional `Look`, `Logo`, `Cover`; preset notice `Presets are saved in the app` and detail `Audio effects › Save as preset. They show up here once saved.`
- Public routes seen in markup: `/workshop`, `/workshop/yours`, `/workshop/u/<handle>`, `/workshop?chart=all`, `/looks/new`, `/logos/new`, `/covers/new`, plus sign-in routes.
- Server-action identifiers/names are references in client bundles only. They were **not called**, and their server payloads, auth requirements and storage formats were not inspected.

## Limitations and anti-overclaiming notes

- The JS is minified; findings are based on static extraction and reading. No source maps were fetched or checked.
- Site bundles are dated by response headers to 23 December 2026; they may be newer or older than any Chroma app build. App 1.2.0 release notes (3 December 2026) describe tab-bar shaders and Spotify 9.2.4 support, but app runtime behaviour was not tested.
- No authentication bypass was attempted. No gated route, server action or private endpoint was called.
- Facts are separated from inferences throughout the archive. Where a conclusion depends on reading minified code, confidence is stated in the category notes and schemas.
